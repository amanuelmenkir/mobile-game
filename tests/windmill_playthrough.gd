extends SceneTree

const Adventure = preload("res://scripts/adventure.gd")
const SAVE := "user://windmill_regression.cfg"
var mill
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, note: String) -> void:
    if ok: print("PASS ", note)
    else:
        failures += 1
        push_error(note)

func touch(point: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.position = mill.get_global_transform_with_canvas()*point
    for pressed in [true,false]:
        event.pressed = pressed
        root.push_input(event,true)

func tick() -> void:
    mill._process(1.0/60)

func visit(point: Vector2) -> void:
    touch(point)
    for i in 900:
        tick()
        if mill.done or (mill.action == "" and mill.feet.x == mill.target and not mill.handling.recipe and mill.caught == 0): return
    check(false,"walk or interaction completes")

func capture(label: String) -> void:
    var dir := OS.get_environment("FOLKLORE_CAPTURE_MILL")
    if dir.is_empty(): return
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(dir.path_join(label+".png")) == OK,"render "+label)

func play(optional: bool) -> void:
    change_scene_to_file(Adventure.MILL.scene_path)
    await scene_changed
    mill = current_scene
    mill.set_process(false)
    mill.results.save_path = SAVE
    check(mill.brooch_position().y < 400,"wheat pin starts on the suspended sack")
    await capture("yard")
    touch(mill.brooch_position())
    check(mill.get_node("Cue").text.contains("wheat pin") and not mill.progress.has("brooch") and mill.action == "", "inspect the fastening without taking it")
    if optional:
        touch(Vector2(299,500))
        mill.get_node("Raccoon").motion.custom_step(0.8)
        touch(Vector2(800,537))
        for i in 1000:
            tick()
            if mill.caught > 0: break
        check(mill.caught > 0 and not mill.progress.has("compass"),"window lookout spots a thief lingering in view")
        for i in 60: tick()
        check(mill.feet.x == 165 and mill.progress.has("raccoon"),"capture resets position and preserves committed discoveries")
    visit(mill.SPOTS.rope)
    check(mill.armed or mill.fall > 0,"rope engages the next turning sail")
    for i in 300:
        tick()
        if mill.away > 0: break
    check(mill.progress.has("spill") and not mill.get_node("VisionCone").visible,"falling sack lowers sling and draws lookout inside")
    check(mill.brooch_position() == mill.SPOTS.brooch,"the dislodged pin lands at its pickup point")
    if optional:
        await capture("spill")
        visit(mill.SPOTS.brooch)
        check(mill.progress.has("brooch"),"flour spill reveals a collectible brooch")
        for i in 440: tick()
        check(mill.away == 0 and mill.get_node("VisionCone").visible,"lookout returns to the window")
        visit(mill.SPOTS.rope)
        for i in 300:
            tick()
            if mill.away > 0: break
        check(mill.away > 0,"hoist can be used again after a missed window")
        check(mill.progress.has("brooch"),"reusing the hoist preserves the collected pin")
    visit(mill.SPOTS.compass)
    check(mill.progress.has("compass"),"compass is stowed during distraction")
    visit(mill.SPOTS.exit)
    check(mill.done and mill.results.earned.size() == (3 if optional else 1),"escape records only discovered rewards")
    if mill.done: mill.results.elapsed = 2
    await capture("results")

func run() -> void:
    if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
    check(not Adventure.unlocked(SAVE,Adventure.MILL),"Windmill is locked on a fresh save")
    await play(false)
    await play(true)
    if not mill.done:
        quit(1)
        return
    touch(mill.results.button_area(2).get_center())
    await scene_changed
    check(current_scene.name == &"StoryComicSequence","results open Windmill comic")
    for index in 4:
        check(current_scene.index == index and current_scene.get_node("Illustration").texture != null,"painted story panel %d" % (index+1))
        await capture("page%d" % (index+1))
        if index < 3: current_scene.turn(1)
    current_scene.finish()
    await scene_changed
    check(current_scene.name == &"Chapters","final page returns to Chapters")
    quit(1 if failures else 0)
