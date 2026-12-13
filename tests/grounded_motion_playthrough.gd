extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Gait = preload("res://scripts/grounded_gait.gd")
const Timing = preload("res://scripts/interaction_controller.gd")
const STEP := 1.0 / 60.0

var failures := 0
var level

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, description: String) -> void:
    if condition:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

func plant_x(visual: Node2D) -> float:
    var gait_controller = visual.gait
    var center := Timing.frame_center(visual.sprite_frames, visual.sprite.animation, visual.sprite.frame)
    return visual.contact_offset.global_position.x + gait_controller.direction * Gait.support_x(center, gait_controller.stride)

func measure_walk(destination: float, facing: int) -> void:
    var visual: Node2D = level.assassin_visual
    level.player.go_to(destination)
    var observed: Dictionary = {}
    var prior_foot_x := 0.0
    var prior_half := -1
    var speed_changes := false
    var checks := 0
    var max_slide := 0.0
    var settle_pose := false
    for tick in range(240):
        level._process(STEP)
        var state: StringName = visual.sprite.animation
        if state == &"settle":
            settle_pose = true
        if state in [&"walk_start", &"walk", &"walk_stop"] and visual.gait.direction == facing:
            var half := floori(visual.gait.phase * 2)
            var x := plant_x(visual)
            observed[visual.sprite.frame] = true
            speed_changes = speed_changes or state == &"walk_stop"
            if half == prior_half:
                checks += 1
                max_slide = maxf(max_slide, absf(x - prior_foot_x))
            prior_half = half
            prior_foot_x = x
        else:
            prior_half = -1
        if level.player.x == destination and state == &"idle":
            break
    check(checks > 20 and observed.size() == 12 and max_slide < 0.01, "direction %d locks the support foot between gait cels at multiple speeds (%.4f px error)" % [facing, max_slide])
    check(speed_changes and settle_pose and level.player.position() == Vector2(destination, 521), "direction %d brakes and settles on the original ground anchor" % facing)

func measure_rungs() -> void:
    level.restart()
    level.player.land(Vector2(560, 521), 0)
    level.request_action("ladder_up", 0)
    var visual: Node2D = level.assassin_visual
    var max_drift := 0.0
    var samples := 0
    for tick in 240:
        level._process(STEP)
        var motion = level.interaction.ladder_motion
        if not motion:
            continue
        for limb in motion.points.size():
            if motion.planted[limb]:
                samples += 1
                max_drift = maxf(max_drift, motion.points[limb].distance_to(motion.anchors[limb]))
    check(samples > 20 and max_drift < .01 and level.player.floor_id == 1,
        "runtime ladder hands and boots hold their rung anchors (%.4f px error)" % max_drift)

func run() -> void:
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    level.player.land(Vector2(155, 521), 0)
    measure_walk(430, 1)
    measure_walk(155, -1)

    level.player.go_to(430)
    for tick in range(25):
        level._process(STEP)
    var velocity: float = level.player.velocity
    level.player.go_to(155)
    level._process(STEP)
    check(level.player.velocity > 0.0 and level.player.velocity < velocity, "a reverse tap brakes before changing actual movement direction")
    check(level.assassin_visual.sprite.animation == &"walk_turn_lead" and not level.assassin_visual.sprite.flip_h,
        "head and shoulders anticipate the turn while the feet are still braking")
    var pivoted := false
    for tick in range(10):
        level._process(STEP)
        pivoted = pivoted or level.assassin_visual.sprite.animation == &"walk_turn_pivot"
    check(pivoted, "the first steps in the new direction use the pivot pose")
    check(level.player.velocity < 0.0 and level.assassin_visual.sprite.flip_h, "mirrored gait and movement agree after the turn")

    var gaoler: Node2D = level.gaoler_visual
    var guard_origin: Vector2 = gaoler.position
    gaoler.reset_motion()
    gaoler.present_gait(guard_origin, &"chase", 1, 0.0, true)
    var first_support := plant_x(gaoler)
    gaoler.present_gait(guard_origin + Vector2(15, 0), &"chase", 1, 15.0, true)
    check(absf(plant_x(gaoler) - first_support) < 0.01 and gaoler.sprite_frames.get_frame_count(&"chase") == 12, "gaoler run uses a planted foot and a distinct twelve-cel stride")
    level.restart()
    var idle_visual = level.assassin_visual
    check(idle_visual.sprite_frames.get_frame_count(&"idle") == 5, "idle breathing uses five registered poses")
    var stationary := true
    var beats: Dictionary = {}
    for tick in 400:
        level._process(STEP)
        stationary = stationary and idle_visual.position == Vector2(98, 521)
        beats[idle_visual.sprite.animation] = true
    check(stationary and beats.has(&"idle_blink") and beats.has(&"idle_listen"),
        "blink and listening break up idle without moving the foot anchor")
    measure_rungs()
    quit(1 if failures else 0)
