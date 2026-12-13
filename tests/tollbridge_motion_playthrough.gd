extends SceneTree
const BRIDGE = preload("res://scenes/tollbridge.tscn")
const DT := 1.0/60.0
var level
var errors := 0
var output := OS.get_environment("BRIDGE_MOTION_REVIEW")

func _initialize():
    run.call_deferred()

func check(ok: bool, description: String):
    if ok:
        print("PASS ",description)
    else:
        errors += 1
        push_error(description)

func shot(label: String):
    if output.is_empty(): return
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(output.path_join(label+".png")) == OK,label)

func place(x: float, lane: int):
    level.track = lane
    level.feet = Vector2(x,521 if lane else 304)
    level.target = x
    level.update_camera()

func run():
    root.size = Vector2i(1152,648)
    level = BRIDGE.instantiate()
    root.add_child(level)
    level.set_process(false)
    var lane := 475.0
    place(lane,0)
    var mouse := InputEventMouseButton.new()
    mouse.position = level.get_global_transform_with_canvas()*Vector2(lane,395)
    mouse.button_index = MOUSE_BUTTON_LEFT
    mouse.pressed = true
    root.push_input(mouse,true)
    level._process(DT)
    var ticks := 0
    var aligned := true
    while level.ladder and ticks < 190:
        level._process(DT)
        ticks += 1
        if level.ladder and level.ladder.cursor > 0.25 and level.ladder.cursor < 0.90:
            aligned = aligned and absf(level.ladder.points[0].x-lane-18)<0.01 and absf(level.feet.x-lane)<0.01
        if ticks in [8,34,64]: await shot("slide_%02d"%ticks)
    check(aligned and level.track == 1 and level.feet == Vector2(lane,521) and ticks in range(68,73),"mouse selects a rail-aligned slide and lands on the walkway")
    var tap := InputEventScreenTouch.new()
    tap.position = mouse.position
    tap.pressed = true
    root.push_input(tap,true)
    level._process(DT)
    ticks = 0
    while level.ladder and ticks < 200:
        level._process(DT)
        ticks += 1
    check(ticks > 160 and level.track == 0 and level.feet.y == 304,"touch ascent retains rung timing and upper exit")
    var pet = level.get_node("Raccoon")
    place(1010,1)
    level._process(DT)
    check(pet.sprite.texture == pet.TRAPPED,"trapped pose beneath the lowered net")
    await shot("trapped")
    place(level.NET_APPROACH_X,1)
    level.progress.untied = true
    for tick in 24: level._process(DT)
    check(pet.sprite.texture == pet.FREED and level.props.net_lift == 1.0,"cleared net reveals the alert freed pose")
    await shot("freed")
    level.tap(pet.global_position-Vector2(0,9))
    level._process(DT)
    check(pet.reacting and pet.sprite.texture == pet.FREED,"grounded animal reacts to direct tap after release")
    pet.motion.pause()
    pet.motion.custom_step(0.09)
    await shot("rescue_startle")
    pet.motion.custom_step(0.29)
    check(pet.sprite.flip_h and pet.sprite.position.y == 0 and pet.sprite.position.x < 0,"scurry turns and stays on the walkway")
    await shot("rescue_scurry")
    pet.motion.custom_step(0.35)
    check(pet.visible and pet.sprite.global_position.x < 988,"raccoon enters the skiff before discovery")
    pet.motion.custom_step(0.1)
    check(pet.discovered and level.optional.earned.has("rescue"),"rescue stamps on entering cover")
    var g = level.guard
    place(g.x-178,0)
    g.facing = -1
    level._process(DT)
    check(level.props.expression == level.props.WARY,"sighting changes the painted face immediately")
    await shot("wary")
    for i in 37: level._process(DT)
    check(level.props.expression == level.props.SHOCK,"exclamation begins with startled face")
    await shot("shock")
    for i in 21: level._process(DT)
    check(level.props.expression == level.props.CHASE,"continued pursuit sets the aggressive face")
    await shot("pursuit")
    level.concealed = true
    level._process(DT)
    check(level.props.expression == level.props.LOST,"loss of sight starts the search reaction")
    await shot("lost")
    for i in 75: level._process(DT)
    check(level.props.expression == level.props.KEEPER,"search settles back to the resting expression")
    quit(1 if errors else 0)
