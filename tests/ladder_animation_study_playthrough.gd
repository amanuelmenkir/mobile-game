extends SceneTree

const Motion = preload("res://scripts/ladder_contact_motion.gd")
const Study = preload("res://scenes/ladder_animation_study.tscn")
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)

func run() -> void:
    var motion := Motion.new()
    var support_ok := true
    var no_drift := true
    var rises := true
    var max_jump := 0.0
    var last_points: Array[Vector2] = []
    var before_y := INF
    for tick in range(ceili(Motion.DURATION * 240.0) + 1):
        var time := tick / 240.0
        motion.sample(time)
        if time >= Motion.MOUNT and time <= Motion.MOUNT + Motion.STEPS * Motion.STEP_TIME:
            support_ok = support_ok and (motion.planted[0] and motion.planted[3] or motion.planted[1] and motion.planted[2])
        for limb in motion.points.size():
            if motion.planted[limb]:
                no_drift = no_drift and motion.points[limb].is_equal_approx(motion.anchors[limb])
            if not last_points.is_empty():
                max_jump = maxf(max_jump, motion.points[limb].distance_to(last_points[limb]))
        rises = rises and motion.root.y <= before_y + 0.001
        before_y = motion.root.y
        last_points.assign(motion.points)
    check(support_ok, "an opposite hand and foot support every climbing step")
    check(no_drift, "planted limbs remain exactly on their rung anchors")
    check(max_jump < 5.0 and rises, "body and limb positions remain continuous across steps and platform entries")

    root.size = Vector2i(1152, 648)
    var scene = Study.instantiate()
    root.add_child(scene)
    scene.set_process(false)
    var mouse := InputEventMouseButton.new()
    mouse.position = Vector2(920, 203)
    mouse.button_index = MOUSE_BUTTON_LEFT
    mouse.pressed = true
    root.push_input(mouse, true)
    check(scene.motion.playing and scene.motion.direction == 1, "mouse starts ascent in the isolated scene")
    scene._process(1.12)
    var walk_time: float = scene.motion.cursor
    var plant: Vector2 = scene.motion.points[0]
    var touch := InputEventScreenTouch.new()
    touch.position = Vector2(920, 272)
    touch.pressed = true
    root.push_input(touch, true)
    check(scene.motion.direction == 1 and scene.motion.cursor == walk_time and scene.motion.points[0] == plant,
        "mid-rung tap preserves the committed climb")
    scene._process(5.0)
    scene.play(-1)
    scene._process(5.0)
    check(scene.motion.rail_slide and scene.motion.cursor == scene.motion.duration() and scene.motion.root.y == motion.ground, "descent settles onto the floor")
    for pass_number in 2:
        scene.play(1)
        scene._process(5.0)
        check(is_equal_approx(scene.motion.root.y, motion.platform), "repeat ascent settles onto the platform")
        scene.play(-1)
        scene._process(5.0)
        check(is_equal_approx(scene.motion.root.y, motion.ground), "repeat descent returns to the same floor")
    quit(1 if failures else 0)
