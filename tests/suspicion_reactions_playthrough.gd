extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Character = preload("res://scripts/character.gd")
const STEP := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

func run() -> void:
    root.size = Vector2i(1152, 648)
    var level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    level.guard.vision_range = 340.0
    level.guard.awareness = level.guard.awareness.duplicate()
    level.guard.awareness.alert_range = 340.0
    level.guard.awareness.chase_range = 340.0
    level.guard.awareness.patrol_speed = 0.0
    level.guard.x = 680.0
    var anchor := Vector2(765, 521)
    level.player.land(anchor, 0)
    var reference := Character.new()
    reference.land(anchor, 0)
    level.process_tap(Vector2(925, 553))
    reference.go_to(925.0)
    var visual = level.assassin_visual
    var frames: SpriteFrames = visual.sprite_frames
    var motions: Array[StringName] = []
    var exact := true
    var phase_continuous := true
    var phase := 0.0
    for tick in 42:
        level._process(STEP)
        reference.update(STEP)
        var clip: StringName = visual.sprite.animation
        if not motions.has(clip):
            motions.append(clip)
        exact = exact and level.player.position().is_equal_approx(reference.position())
        exact = exact and is_equal_approx(level.player.velocity, reference.velocity)
        phase_continuous = phase_continuous and (visual.gait.phase >= phase or phase > 0.9)
        phase = visual.gait.phase
    check(motions.has(&"walk_glance_back"), "low suspicion uses a glance toward the gaoler behind")
    check(motions.has(&"walk_braced") and motions.has(&"walk_tense"), "rising suspicion braces the torso and tucks both hands")
    check(exact and phase_continuous and level.player.target_x == 925.0,
        "normal speed, acceleration, target and continuous stride survive suspicion escalation")
    var weights_match := true
    for clip in [&"walk_glance_front", &"walk_glance_back", &"walk_braced", &"walk_tense"]:
        weights_match = weights_match and frames.get_frame_count(clip) == frames.get_frame_count(&"walk")
        for index in frames.get_frame_count(&"walk"):
            weights_match = weights_match and frames.get_frame_duration(clip, index) == frames.get_frame_duration(&"walk", index)
    check(weights_match, "every reaction uses the neutral gait timing")
    level.process_tap(Vector2(790, 553))
    check(level.player.target_x == 790.0, "retargeting during high suspicion immediately updates the destination")
    level.guard.state = &"patrol"
    level.guard.left = 600.0
    level.guard.direction = -1
    level.guard.lost_sight_seconds = 2.0
    for tick in 42:
        level._process(STEP)
    check(not String(visual.sprite.animation).contains("tense") and not String(visual.sprite.animation).contains("braced"),
        "animation returns to neutral after sight and suspicion fade")
    level.player.hidden = true
    level._process(STEP)
    check(visual.sprite.animation == &"hide", "valid concealment takes visual priority")
    level.restart()
    visual.clear_suspicion()
    check(visual.suspicion_pose(0.20, false, true, STEP) == &"glance_front",
        "the alternate glance faces ahead when the gaoler is in front")
    check(visual.suspicion_pose(0.20, false, false, STEP) == &"glance_back",
        "the glance direction follows the gaoler relative to travel")
    quit(1 if failures else 0)

