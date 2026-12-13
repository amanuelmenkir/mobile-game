extends SceneTree

const Guard = preload("res://scripts/guard.gd")
const Level = preload("res://scenes/level_01.tscn")
const STEP := 1.0 / 60.0
const FLOOR := 521.0
var failures := 0
var walls: Array[Rect2] = []

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

func run() -> void:
    var guard := Guard.new()
    for tick in 20:
        check_distance(guard)
    check(guard.state == Guard.PATROL and guard.detection_progress() > 0 and guard.detection_progress() < 1,
        "vision accumulates normally before threshold at a distance")
    for tick in 18:
        guard.update(STEP, Vector2(920, FLOOR), false, true, walls)
    check(guard.state == Guard.ALERT, "visual threshold still alerts the gaoler")

    for state in [Guard.PATROL, Guard.INVESTIGATE, Guard.SEARCH, Guard.RETURN_TO_PATROL, Guard.CHASE]:
        guard = Guard.new()
        guard.direction = 1
        guard.state = state
        var hit := guard.update(STEP, Vector2(770, FLOOR), false, true, walls, 758.0)
        check(hit and guard.direction == -1 and guard.state == Guard.CAPTURE and guard.visible_seconds == 0.0,
            "%s catches physical contact from behind before the suspicion meter fills" % state)
    guard = Guard.new()
    guard.awareness.patrol_speed = 0.0
    check(guard.update(STEP, Vector2(829, FLOOR), false, true, walls, 735.0)
        and is_equal_approx(guard.contact_anchor.x, 761.0),
        "sweep catches a crossing whose endpoints are both outside physical reach")
    guard = Guard.new()
    check(not guard.update(STEP, Vector2(785, 304), false, false, walls), "upper gallery contact is excluded")
    check(not guard.update(STEP, Vector2(785, FLOOR), true, true, walls), "valid hiding excludes physical contact")
    guard = Guard.new()
    var partition: Array[Rect2] = [Rect2(789, 415, 4, 111)]
    check(not guard.update(STEP, Vector2(799, FLOOR), false, true, partition), "a solid wall blocks physical contact")
    guard.contact.response = guard.contact.Response.DISABLED
    check(not guard.update(STEP, Vector2(790, FLOOR), false, true, walls), "a non-contact enemy profile does not capture")

    var level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    level.guard.direction = 1
    level.player.land(Vector2(750, FLOOR), 0)
    level.player.go_to(875.0)
    level.player.velocity = level.player.speed
    for tick in 12:
        level._process(STEP)
        if level.attempts == 1:
            break
    check(level.attempts == 1 and level.player.x < level.guard.x and level.player.velocity == 0.0
        and level.guard.state == Guard.CAPTURE, "maximum walking speed stops at first physical contact")
    var line: String = level.capture_line
    var capture_x: float = level.player.x
    level.begin_capture()
    level.process_tap(Vector2(900, 550))
    check(level.attempts == 1 and level.capture_line == line and level.player.x == capture_x,
        "contact locks input and holds one capture dialogue")
    await create_timer(1.8).timeout
    check(level.defeat_dialogue.visible and level.capture_line == line, "paired capture reaches the defeat screen")
    level.process_tap(level.defeat_dialogue.retry.get_global_rect().get_center())
    check(level.attempts == 0 and level.player.x == 98 and level.guard.state == Guard.PATROL,
        "Retry restores the encounter")
    quit(1 if failures else 0)

func check_distance(guard: Guard) -> void:
    if guard.update(STEP, Vector2(920, FLOOR), false, true, walls):
        check(false, "distance should not trigger contact")
