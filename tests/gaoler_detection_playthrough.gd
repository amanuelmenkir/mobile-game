extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Guard = preload("res://scripts/guard.gd")
const FLOOR := Guard.FLOOR_Y
const STEP := 1.0 / 60.0

var failures := 0
var level

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, scenario: String) -> void:
    if ok:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func tap(point: Vector2) -> void:
    var event := InputEventMouseButton.new()
    event.position = point
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = true
    root.push_input(event, true)

func advance(frames: int) -> void:
    for index in range(frames):
        level._process(STEP)

func place_player(x: float) -> void:
    level.player.x = x
    level.player.target_x = x

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)

    # Original failure: the gaoler walked nearly onto the bell before he could
    # confirm the exposed assassin, leaving the question mark indefinitely.
    place_player(315.0)
    level.guard.x = 390.0
    level.guard.awareness.debug_detection = true
    tap(Vector2(318, 478))
    advance(20)
    var guard: Guard = level.guard
    var start_progress := guard.visible_seconds
    var exposed_point := Vector2(315.0 - guard.x, -Guard.SIGHT_HEIGHTS[0])
    check(level.bell_used and guard.state == Guard.INVESTIGATE and guard.reaction_marker() == "?", "ringing the bell while exposed starts investigation")
    check(Geometry2D.is_point_in_polygon(exposed_point, level.gaoler_vision.outline), "assassin's shoulder is visibly inside the drawn cone")
    check(guard.direction == -1 and level.gaoler_visual.sprite.flip_h and guard.can_see(level.player.position(), false, true, level.vision_blockers()), "left-facing sprite, rendered cone, and detection agree")
    check(start_progress > 0.0 and start_progress < 0.6, "uninterrupted exposure accrues toward the default 0.6-second threshold")
    tap(Vector2(318, 478))
    advance(15)
    check(guard.state == Guard.INVESTIGATE and guard.visible_seconds > start_progress, "ringing the bell again preserves live detection progress")
    for frame in range(30):
        if guard.state == Guard.ALERT:
            break
        advance(1)
    check(guard.state == Guard.ALERT and guard.reaction_marker() == "!", "threshold switches the question mark to the confirmed alert")
    tap(Vector2(318, 478))
    advance(1)
    check(guard.state == Guard.ALERT, "a bell cannot override confirmed visual detection")
    advance(33)
    check(guard.state == Guard.CHASE and guard.reaction_marker() == "!", "alert leads to pursuit")
    var chase_start := guard.x
    advance(3)
    check(guard.x < chase_start, "the gaoler pursues the exposed assassin toward the west")
    guard.awareness.debug_detection = false

    level.restart()
    place_player(502.0)
    level.guard.x = 570.0
    level.execute_action("bell")
    advance(13)
    guard = level.guard
    var lead := guard.visible_seconds
    tap(Vector2(485, 480))
    for frame in range(22):
        if level.player.hidden:
            break
        advance(1)
    var cover_progress := guard.visible_seconds
    advance(2)
    check(level.player.hidden and guard.state == Guard.INVESTIGATE and guard.visible_seconds > lead and guard.visible_seconds < cover_progress, "valid alcove cover causes gradual decay")
    advance(90)
    check(guard.visible_seconds == 0.0 and guard.state not in [Guard.ALERT, Guard.CHASE, Guard.CAPTURE], "guard cannot confirm a concealed target")

    level.restart()
    place_player(315.0)
    level.guard.x = 390.0
    level.sight_blockers.append(Rect2(347, 400, 8, 125))
    level.guard.awareness.listen_seconds = 2.0
    level.guard.awareness.debug_detection = true
    tap(Vector2(318, 478))
    advance(45)
    guard = level.guard
    check(guard.sample_sight(level.player.position(), false, true, level.vision_blockers()) == Guard.Sight.OBSTRUCTED, "an opaque wall obstructs both body samples")
    check(guard.state == Guard.INVESTIGATE and guard.visible_seconds == 0.0, "wall obstruction prevents buildup for longer than the threshold")
    advance(1)
    check(guard.reaction_marker() == "?", "blocked investigation never shows confirmed detection")
    level.guard.awareness.debug_detection = false

    var clear: Array[Rect2] = []
    for state in [Guard.PATROL, Guard.SEARCH, Guard.RETURN_TO_PATROL]:
        guard = Guard.new()
        guard.x = 770.0
        guard.left = 885.0 if state == Guard.RETURN_TO_PATROL else 670.0
        guard.awareness.detection_threshold = 0.75
        if state == Guard.SEARCH:
            guard.begin_search(guard.x, 2.0)
        else:
            guard.state = state
        for index in range(44):
            guard.update(STEP, Vector2(895, FLOOR), false, true, clear)
        check(guard.state == state and guard.detection_progress() < 1.0, "%s honors a custom threshold" % state)
        guard.update(STEP, Vector2(895, FLOOR), false, true, clear)
        check(guard.state == Guard.ALERT, "%s can confirm visual detection" % state)

    quit(1 if failures else 0)
