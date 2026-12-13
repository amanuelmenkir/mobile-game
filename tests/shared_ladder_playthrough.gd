extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Study = preload("res://scenes/ladder_animation_study.tscn")
const STEP := 1.0 / 60.0
var failures := 0
var level
var study

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)

func tap(at: Vector2, touch: bool) -> void:
    if touch:
        var event := InputEventScreenTouch.new()
        event.position = at
        event.pressed = true
        root.push_input(event, true)
    else:
        var event := InputEventMouseButton.new()
        event.position = at
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        root.push_input(event, true)

func assert_trip(direction: int, touch: bool) -> void:
    study.motion.begin(direction)
    tap(Vector2(563,350),touch)
    var matched := true
    var visible := true
    var locked := false
    var previous: Vector2 = level.player.position()
    var max_move := 0.0
    for frame in 230:
        level._process(STEP)
        study._process(STEP)
        var now: Vector2 = level.player.position()
        max_move = maxf(max_move, now.distance_to(previous))
        previous = now
        var runtime = level.interaction.ladder_motion
        if not runtime:
            break
        var painter = level.assassin_visual.ladder_actor
        matched = matched and runtime.get_script() == study.motion.get_script()
        matched = matched and painter.get_script() == study.actor.get_script()
        matched = matched and runtime.cursor == study.motion.cursor and runtime.points == study.motion.points
        matched = matched and runtime.planted == study.motion.planted and runtime.root == study.motion.root
        visible = visible and painter.visible and not level.assassin_visual.sprite.visible and now == runtime.root
        if frame == 50:
            level.process_tap(Vector2(650, 552))
            locked = level.interaction.ladder_motion == runtime and not level.has_queued_move
    check(matched and visible and max_move < 7.0, "direction %d uses the study's timing, full-body renderer and exact rung samples" % direction)
    check(locked, "mid-ladder tap cannot replace the committed route")
    var floor_id := 1 if direction > 0 else 0
    var ground := Vector2(560, 304 if floor_id == 1 else 521)
    check(level.player.floor_id == floor_id and level.player.position() == ground
        and level.assassin_visual.sprite.visible and not level.assassin_visual.ladder_actor.visible,
        "direction %d restores ordinary rendering at the authored landing" % direction)

func run() -> void:
    root.size = Vector2i(1152,648)
    study = Study.instantiate()
    root.add_child(study)
    study.hide()
    study.set_process(false)
    study.set_process_unhandled_input(false)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    level.guard.left = 740.0
    tap(Vector2(563,350),false)
    level._process(STEP)
    tap(Vector2(135,570),true)
    check(not level.interaction.recipe and level.player.target_x == 135.0,
        "retargeting cancels the approach before the ladder begins")
    level.player.land(Vector2(560,521),0)
    for attempt in 2:
        assert_trip(1, attempt == 1)
        assert_trip(-1, attempt == 0)
    level.player.land(Vector2(560,304),1)
    tap(Vector2(625,528),true)
    for frame in 160:
        level._process(STEP)
    check(level.player.floor_id == 0 and absf(level.player.x-625)<0.1, "floor destination slides down and resumes walking")
    level.player.land(Vector2(560,521),0)
    tap(Vector2(563,350),true)
    level._process(0.75)
    check(level.interaction.ladder_motion != null, "reset fixture has started a climb")
    tap(Vector2(1090,30),true)
    check(level.player.position() == Vector2(98,521) and not level.interaction.ladder_motion
        and level.assassin_visual.sprite.visible and not level.assassin_visual.ladder_actor.visible,
        "reset during traversal clears the ladder actor and restores movement")
    quit(1 if failures else 0)
