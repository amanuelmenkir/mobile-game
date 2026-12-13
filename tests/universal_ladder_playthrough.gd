extends SceneTree

const Motion = preload("res://scripts/ladder_contact_motion.gd")
const Bridge = preload("res://scenes/tollbridge.tscn")
const Camp = preload("res://scenes/goblin_camp.tscn")
const STEP := 1.0 / 60
var failures := 0

func _initialize():
    run.call_deferred()

func check(ok: bool, label: String):
    if ok:
        print("PASS ",label)
    else:
        failures += 1
        push_error(label)

func press(level, position: Vector2, touch: bool):
    var event
    if touch:
        event = InputEventScreenTouch.new()
    else:
        event = InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
    event.position = level.get_global_transform_with_canvas() * position
    event.pressed = true
    root.push_input(event,true)
    event.pressed = false
    root.push_input(event,true)

func check_level(scene, is_bridge: bool):
    var level = scene.instantiate()
    root.add_child(level)
    level.set_process(false)
    if not is_bridge:
        # Keep this traversal fixture clear of the independent patrol/capture tests.
        level.guard.left = 1020
        level.guard.right = 1100
        level.guard.x = 1090
    var centers = level.Layout.LADDERS if is_bridge else level.RUNGS
    for center in centers:
        level.feet = Vector2(center,304)
        level.target = center
        if is_bridge:
            level.track = 0
            level.update_camera()
        else:
            level.up = true
        for cycle in 2:
            var destination := float(center) + 40
            press(level,Vector2(destination,521) if cycle else Vector2(center,395),cycle == 1)
            level._process(STEP)
            var slide = level.ladder
            check(slide != null and slide.rail_slide,"%s %s starts slide"%[level.name,center])
            if not slide: break
            press(level,Vector2(center+100,304),cycle == 0)
            for tick in 100:
                level._process(STEP)
                if not level.ladder: break
            check(level.feet.distance_to(Vector2(center,521)) < 0.01 and not level.ladder,"committed slide lands at the foot")
            if cycle:
                for tick in 60: level._process(STEP)
                check(is_equal_approx(level.feet.x,destination),"walk continues to tapped ground")
            press(level,Vector2(center,395),cycle == 0)
            var climbed := false
            for tick in 300:
                level._process(STEP)
                if level.ladder: climbed = not level.ladder.rail_slide
                if climbed and not level.ladder: break
            check(climbed and level.feet.distance_to(Vector2(center,304)) < 0.01,"rung climb returns to the upper landing")
    level.free()

func run():
    root.size = Vector2i(1152,648)
    for height in [72.0,430.0]:
        var motion := Motion.new()
        motion.platform = 100
        motion.ground = 100+height
        motion.center_x = 180
        motion.upper_landing_x = 190
        motion.landing_x = 174
        motion.begin(1)
        var ascent := motion.duration()
        motion.begin(-1)
        var previous := motion.root
        var aligned := true
        while motion.playing:
            motion.advance(STEP)
            aligned = aligned and motion.root.y >= previous.y and motion.root.distance_to(previous)<9
            if motion.cursor >= motion.grip_time and motion.cursor < motion.duration()-motion.settle_time:
                aligned = aligned and absf(motion.points[0].x-198)<0.01 and absf(motion.points[1].x-162)<0.01
            previous = motion.root
        check(aligned and motion.duration()<ascent and motion.root.is_equal_approx(Vector2(174,motion.ground)),"slide contacts and endpoints at height %s"%height)
    check_level(Bridge,true)
    check_level(Camp,false)
    quit(1 if failures else 0)
