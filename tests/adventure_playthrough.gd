extends SceneTree

const Adventure = preload("res://scripts/adventure.gd")
const Records = preload("res://scripts/chapter_records.gd")
const Event = preload("res://scripts/discovery_event.gd")
const SAVE := "user://adventure_regression.cfg"
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ",description)
    else:
        failures += 1
        push_error(description)

func touch(point: Vector2) -> void:
    for pressed in [true,false]:
        var event := InputEventScreenTouch.new()
        event.position = point
        event.pressed = pressed
        root.push_input(event,true)

func settle(bridge) -> void:
    for i in 1400:
        bridge._process(1.0/60)
        if bridge.done or (bridge.feet.x == bridge.target and bridge.action == "" and not bridge.handling.recipe and not bridge.ladder and bridge.caught == 0):
            return
    check(false,"bridge input settles")

func aim(bridge, world: Vector2, mouse := false) -> void:
    var point: Vector2 = bridge.get_global_transform_with_canvas()*world
    if mouse:
        var event := InputEventMouseButton.new()
        event.position = point
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        root.push_input(event,true)
        event.pressed = false
        root.push_input(event,true)
    else:
        touch(point)
    settle(bridge)

func visit(bridge, world: Vector2, mouse := false) -> void:
    for i in 8:
        var screen: Vector2 = bridge.get_global_transform_with_canvas()*world
        if screen.x >= 12 and screen.x <= 1140:
            aim(bridge,world,mouse)
            return
        aim(bridge,Vector2(bridge.feet.x+signf(screen.x-576)*440,bridge.feet.y+44),mouse)
    check(false,"destination accessible by scrolling")

func object(bridge,id: String,mouse := false) -> void:
    visit(bridge,bridge.Layout.OBJECTS[id],mouse)

func solve(bridge,extras: bool) -> void:
    if extras:
        object(bridge,"barrel")
        for frame in 32: bridge._process(1.0/60)
        await capture("cooper")
        object(bridge,"pin")
        check(bridge.Layout.available("pin",bridge.progress) and not bridge.progress.has("pin"),"the spare can be examined before its purpose is known")
        object(bridge,"clue")
        object(bridge,"button")
    visit(bridge,Vector2(475,408))
    check(bridge.track == 1 and bridge.feet.y == 521,"west ladder descends onto service walk")
    object(bridge,"drum")
    check(bridge.progress.has("socket") and not bridge.progress.has("repaired"),"damaged winch reveals the missing part")
    visit(bridge,Vector2(475,408))
    if not extras: object(bridge,"barrel")
    object(bridge,"pin",true)
    check(bridge.progress.has("pin"),"both discovery orders allow the identified spare to be taken")
    if extras: object(bridge,"cup")
    visit(bridge,Vector2(475,408))
    object(bridge,"drum")
    check(bridge.progress.has("repaired") and not bridge.progress.has("jarred"),"fitting the cog leaves the timing to the player")
    if extras:
        object(bridge,"board")
        check(not bridge.reveal_ready("cache"),"no bell prompt while the board is turning")
        touch(bridge.get_global_transform_with_canvas()*bridge.Layout.OBJECTS.cache)
        bridge._process(1.0/60)
        check(bridge.action == "cache" and not bridge.handling.recipe,"early tap waits for the board to clear")
        settle(bridge)
        check(bridge.reveal_ready("cache") and bridge.progress.has("cache"),"queued bell pickup completes after reveal")
        object(bridge,"net")
        object(bridge,"cleat")
        object(bridge,"net")
        var reaction: Tween = bridge.get_node("Raccoon").motion
        if reaction: reaction.custom_step(0.8)
        object(bridge,"whistle")
        check(bridge.optional.count("collection") == 3 and not bridge.optional.earned.has("collection"),"three curios still give zero collection stars")
        check(bridge.optional.earned.has("rescue") and bridge.optional.earned.has("stash"),"net release and marked compartment each award a star")
    object(bridge,"drum")
    await capture("underbridge")
    visit(bridge,Vector2(1370,408))
    await capture("toll_booth")
    check(bridge.guard.x < 1050 and bridge.track == 0,"keeper investigates the weight while thief climbs the east ladder")
    object(bridge,"cover")
    check(bridge.concealed,"packing case conceals the thief")
    object(bridge,"purse")
    check(bridge.progress.has("purse") and bridge.progress.has("fragment"),"satchel commit secures the purse, key and map")
    visit(bridge,Vector2(2340,304))
    check(bridge.feet.x <= 2180 and not bridge.done,"raised gangplank blocks the right bank")
    object(bridge,"lock")
    await capture("landing")
    if extras: object(bridge,"coin")
    object(bridge,"exit")
    check(bridge.done and bridge.results.earned.size() == (3 if extras else 0),"escape results match the optional objectives completed")

func capture(label: String) -> void:
    if OS.get_environment("FOLKLORE_CAPTURE").is_empty():
        return
    for i in 15:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_environment("FOLKLORE_CAPTURE").path_join(label+".png"))

func run() -> void:
    root.size = Vector2i(1152,648)
    var blank := ConfigFile.new()
    blank.save(SAVE)
    check(not Adventure.unlocked(SAVE, Adventure.BRIDGE) and Adventure.comic(SAVE,Adventure.GAOL).is_empty(),"new save hides locked chapters and comics")
    change_scene_to_file(Adventure.GAOL.scene_path)
    await scene_changed
    var gaol = current_scene
    gaol.chapter_results.save_path = SAVE
    var empty_loot: Array[Event] = []
    gaol.completed = true
    gaol.chapter_results.present({&"seal":true},empty_loot)
    var tween: Tween = gaol.chapter_results.reveal
    gaol.chapter_results.present({},empty_loot)
    check(gaol.chapter_results.reveal == tween,"duplicate completion leaves the earned result intact")
    gaol.chapter_results.elapsed = 2
    touch(gaol.chapter_results.button_area(2).get_center())
    await scene_changed
    var reader = current_scene
    check(reader.name == &"StoryComicSequence" and reader.index == 0,"Gaol Continue opens its first story panel")
    for i in 4:
        check(reader.index == i and reader.get_node("Illustration").texture != null,"Gaol illustration %d loads" % (i+1))
        await capture("gaol_%d" % (i+1))
        if i < 3:
            touch(Vector2(550,280))
    touch(Vector2(154,581))
    check(reader.index == 2,"Back revisits the previous illustration")
    touch(Vector2(960,580))
    for i in 24:
        await process_frame
    check(reader.index == 3,"reader waits on final panel")
    touch(Vector2(960,580))
    await scene_changed
    var bridge = current_scene
    bridge.set_process(false)
    bridge.results.save_path = SAVE
    check(bridge.name == &"Tollbridge" and Adventure.unlocked(SAVE,Adventure.BRIDGE),"Continue unlocks and enters the bridge")
    await capture("bridge_start")
    var sentry = bridge.Guard.new()
    sentry.investigate(841)
    for tick in 1500:
        sentry.advance(1.0/60,1260,false)
    check(sentry.x >= sentry.patrol.x and sentry.state in [sentry.State.PATROL,sentry.State.IDLE],"unobserved distraction expires and keeper resumes patrol")
    sentry.facing = -1
    sentry.advance(0.1,sentry.x-140,true)
    check(sentry.state == sentry.State.SUSPICIOUS,"a distant sighting causes suspicion")
    sentry.advance(0.6,sentry.x-140,true)
    check(sentry.state == sentry.State.ALERT,"continued exposure causes pursuit")
    check(sentry.advance(0.01,sentry.x+10,true),"contact catches even behind the keeper")
    check(not sentry.advance(0.01,sentry.x+10,false),"physical cover protects the hidden thief")
    aim(bridge,Vector2(350,521))
    check(bridge.feet == Vector2(115,304),"tapping beyond the service walkway cannot change elevation")
    visit(bridge,Vector2(1800,304))
    check(bridge.catches == 1 and not bridge.progress.has("purse"),"walking through the guard triggers capture and resets at checkpoint")
    await solve(bridge,true)
    bridge.results.elapsed = 2
    await capture("three_stars")
    touch(bridge.results.button_area(0).get_center())
    await scene_changed
    bridge = current_scene
    bridge.results.save_path = SAVE
    bridge.set_process(false)
    check(bridge.progress.is_empty() and bridge.optional.earned.is_empty(),"Replay starts a clean bridge attempt")
    await solve(bridge,false)
    bridge.results.elapsed = 2
    await capture("bridge_results")
    touch(bridge.results.button_area(2).get_center())
    await scene_changed
    reader = current_scene
    for i in 4:
        check(reader.index == i and reader.get_node("Illustration").texture != null,"bridge illustration %d loads" % (i+1))
        await capture("bridge_%d" % (i+1))
        if i < 3:
            touch(Vector2(550,280))
    touch(Vector2(960,580))
    await scene_changed
    check(current_scene.name == &"GoblinCamp","bridge comic continues into Goblin Camp")
    var earned: Array[StringName] = []
    Records.record(SAVE,Adventure.BRIDGE.id,earned,earned,Adventure.BRIDGE.achievement_ids())
    check(Records.best_count(SAVE,Adventure.BRIDGE.id,Adventure.BRIDGE.achievement_ids()) == 3,"later replay preserves best score")
    Adventure.reader(self,Adventure.GAOL,SAVE,true)
    await scene_changed
    root.size = Vector2i(768,432)
    await process_frame
    var art = current_scene.get_node("Illustration")
    touch(art.get_global_transform_with_canvas() * (art.size * 0.5))
    check(current_scene.index == 1, "reduced landscape viewport advances with one touch")
    var skip = current_scene.get_node("Skip")
    touch(skip.get_global_transform_with_canvas() * (skip.size * 0.5))
    await scene_changed
    check(current_scene.name == &"Chapters" and Adventure.completed(SAVE,Adventure.GAOL.id),"gallery Skip preserves rewards and returns to Chapters")
    quit(1 if failures else 0)



