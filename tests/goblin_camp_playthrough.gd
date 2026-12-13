extends SceneTree

const Adventure = preload("res://scripts/adventure.gd")
const SAVE := "user://camp_regression.cfg"
var camp
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, note: String) -> void:
    if ok: print("PASS ",note)
    else:
        failures += 1
        push_error(note)

func visit(point: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.position = camp.get_global_transform_with_canvas()*point
    event.pressed = true
    root.push_input(event,true)
    event.pressed = false
    root.push_input(event,true)
    for frame in 1000:
        camp._process(1.0/60)
        if camp.done or (camp.feet.x == camp.target and camp.action == "" and not camp.ladder and not camp.handling.recipe and camp.caught == 0): return
    check(false,"camp action settles")

func capture(label: String) -> void:
    var dir := OS.get_environment("FOLKLORE_CAPTURE_CAMP")
    if dir.is_empty(): return
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(dir.path_join(label+".png")) == OK,"render "+label)

func vision_checks() -> void:
    var g = camp.guard
    var cone = camp.get_node("VisionCone")
    var blocks: Array[Rect2] = camp.sight_blockers
    for direction in [-1, 1]:
        g.x = 680
        g.direction = direction
        camp.update_cone()
        for distance in [50, 170, 223, 245]:
            var point: Vector2 = g.sight_origin() + Vector2(direction * distance, 0)
            var anchor: Vector2 = point + Vector2(0,69)
            var expected: bool = distance < camp.sight_distance
            check(g.can_see(anchor,false,true,blocks) == expected and
                Geometry2D.is_point_in_polygon(cone.to_local(point),cone.outline) == expected,
                "sight and painted cone agree at %d pixels facing %d" % [distance,direction])
        check(not g.can_see(Vector2(g.x-direction*50,521),false,true,blocks),"rear approach stays unseen")
        check(not g.can_see(Vector2(g.x+direction*85,380),false,true,blocks),"above cone stays unseen")
    g.x = 910
    g.direction = 1
    camp.update_cone()
    check(not g.can_see(Vector2(1020,521),false,true,blocks) and not
        Geometry2D.is_point_in_polygon(cone.to_local(Vector2(1020,452)),cone.outline),"supply crate shadows the cone and thief")
    g.x = 440
    g.field_of_view = 150
    g.vision_range = 450
    var canopy := Vector2(610,304)
    var none: Array[Rect2] = []
    check(g.can_see(canopy,false,true,none) and not g.can_see(canopy,false,true,blocks),"canopy boards intercept a steep sightline")
    camp.reset_patrol()
    g = camp.guard
    g.x = g.left + 0.1
    g.update(0.1,Vector2(80,521),false,true,blocks)
    camp.update_cone()
    check(g.direction == 1 and Geometry2D.is_point_in_polygon(cone.to_local(Vector2(862,456)),cone.outline),"cone follows patrol turnaround")
    var x_before: float = g.x
    g.update(0.2,Vector2(900,521),false,true,blocks)
    var meter: float = g.detection_progress()
    camp.update_cone()
    check(meter > 0 and meter < 1 and g.x > x_before and cone.tint == cone.wary_color,"partial sight raises amber meter while patrolling")
    g.update(0.1,Vector2(90,521),false,true,blocks)
    check(g.detection_progress() < meter and g.detection_progress() > 0,"suspicion decays gradually")
    g.distract(433)
    x_before = g.x
    g.update(0.15,Vector2(x_before-116,521),false,true,blocks)
    check(g.x < x_before and g.detection_progress() > 0,"investigation continues during a sighting")
    for tick in 70:
        g.update(1.0/60,Vector2(g.x-112,521),false,true,blocks)
    camp.update_cone()
    check(g.reaction_marker() == "!" and cone.tint == cone.alarm_color,"confirmed sight switches to red alert")
    camp.reset_patrol()
    g = camp.guard
    check(g.update(1.0/60,Vector2(g.x+20,521),false,true,blocks) and g.detection_progress() == 0,"rear contact captures immediately without sight")
    camp.reset_patrol()

func run() -> void:
    if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
    change_scene_to_file(Adventure.CAMP.scene_path)
    await scene_changed
    camp = current_scene
    camp.set_process(false)
    camp.results.save_path = SAVE
    vision_checks()
    await capture("clearing")
    camp.tap(Vector2(675,543))
    for frame in 720:
        camp._process(1.0/60)
        if camp.guard.detection_progress() >= 0.35: break
    check(camp.guard.reaction_marker() == "?", "approach on foot shows the suspicion meter")
    await capture("suspicion")
    visit(Vector2(940,543))
    check(camp.feet.x == 182 and not camp.done,"cook catches thief and returns them to camp entrance")
    visit(camp.SPOTS.dish)
    check(not camp.progress.has("bait"),"empty dish needs honey")
    visit(camp.SPOTS.honey)
    visit(camp.SPOTS.dish)
    check(camp.progress.has("bait"),"honey commits through satchel and baits the dish")
    visit(Vector2(254,402))
    check(camp.up and camp.feet.y == 304,"tree ladder reaches canopy")
    visit(camp.SPOTS.nest)
    check(camp.progress.has("opened") and not camp.progress.has("whistle"),"parting the nest leaves the whistle in place")
    for frame in 20: camp._process(1.0/60)
    await capture("nest_open")
    visit(camp.SPOTS.whistle)
    visit(Vector2(608,282))
    camp.get_node("Raccoon").motion.custom_step(0.9)
    check(camp.progress.has("raccoon") and camp.progress.has("whistle"),"both optional discoveries register")
    visit(camp.SPOTS.hive)
    check(camp.guard.state == camp.guard.INVESTIGATE,"bees draw cook away from the map")
    await capture("hive")
    visit(Vector2(697,420))
    check(not camp.up and camp.feet.y == 521,"east ladder returns to ground")
    visit(camp.SPOTS.fragment)
    visit(camp.SPOTS.exit)
    check(camp.done and camp.results.earned.size() == 3,"escape records fragment and optional finds")
    if not camp.done:
        quit(1)
        return
    camp.results.elapsed = 2
    await capture("escape")
    camp.tap(camp.results.button_area(2).get_center())
    await scene_changed
    check(current_scene.name == &"StoryComicSequence" and current_scene.sequence.panels.size() == 4,"Continue opens the four-panel camp comic")
    check(current_scene.destination == Adventure.MILL.scene_path,"comic unlocks the windmill")
    await capture("comic")
    current_scene.finish()
    await scene_changed
    check(current_scene.name == &"BanditWindmill","camp comic enters playable Windmill")
    quit(1 if failures else 0)


