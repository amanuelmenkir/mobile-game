extends SceneTree
## Run with Godot --headless --fixed-fps 60 --script res://tests/stealth_playthrough.gd.

const LEVEL = preload("res://scenes/level_01.tscn")
const Guard = preload("res://scripts/guard.gd")
const Level = preload("res://scripts/dungeon_level.gd")
const PHASE = Level.CapturePhase

var level
var assassin: AnimatedSprite2D
var gaoler: AnimatedSprite2D
var poses: Array[StringName] = []
var defeat_frames: Dictionary = {}
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func tap(point: Vector2, touch := false) -> void:
    if touch:
        var event := InputEventScreenTouch.new()
        event.position = point
        event.pressed = true
        root.push_input(event, true)
    else:
        var event := InputEventMouseButton.new()
        event.position = point
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        root.push_input(event, true)

func step(seconds: float) -> void:
    for frame in range(roundi(seconds * 60.0)):
        level._process(1.0 / 60.0)

func check(condition: bool, scenario: String) -> void:
    if condition:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func place_player(x: float, floor_id := 0) -> void:
    level.player.x = x
    level.player.target_x = x
    level.player.floor_id = floor_id

func record_pose() -> void:
    poses.append(assassin.animation)
    record_frame()

func record_frame() -> void:
    if assassin.animation in [&"hurt", &"collapse"]:
        defeat_frames["%s:%d" % [assassin.animation, assassin.frame]] = true

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = LEVEL.instantiate()
    level.vision_range = 155.0
    level.chase_speed = 220.0
    level.capture_distance = 22.0
    root.add_child(level)
    level.set_process(false)
    assassin = level.assassin_visual.sprite
    gaoler = level.gaoler_visual.sprite
    assassin.animation_changed.connect(record_pose)
    assassin.frame_changed.connect(record_frame)

    var blockers: Array[Rect2] = [Rect2(822, 415, 20, 100)]
    var clear: Array[Rect2] = []
    var target := Vector2(900, Guard.FLOOR_Y)
    check(level.guard.can_see(target, false, true, clear), "forward target is visible")
    check(not level.guard.can_see(Vector2(695, Guard.FLOOR_Y), false, true, clear), "rear target is outside field of view")
    check(not level.guard.can_see(Vector2(1000, Guard.FLOOR_Y), false, true, clear), "target beyond configurable range is invisible")
    check(not level.guard.can_see(target, false, true, blockers), "solid wall blocks the sight segment")
    check(not level.guard.can_see(target, true, true, clear), "concealed target is invisible")
    check(not level.guard.can_see(Vector2(900, 304), false, false, clear), "upper gallery is outside the lower pursuit lane")

    place_player(1065)
    level.guard.x = 1010.0
    level.guard.state = Guard.CHASE
    level.guard.last_seen_x = 1010.0
    step(0.05)
    check(level.capture_phase == PHASE.NONE and level.guard.x <= 1010.0, "closed portcullis blocks sight and chase target updates")

    level.restart()
    level.guard.x = 630.0
    level.guard.direction = -1
    level.guard.left = 480.0
    place_player(555.0)
    step(0.60)
    var alert_x: float = level.guard.x
    check(level.guard.state == Guard.ALERT and gaoler.animation == &"alert" and assassin.animation == &"idle_tense", "ordinary patrol spots the assassin and both characters react")
    check(gaoler.sprite_frames.get_frame_count(&"alert") == 4, "four spotting poses are configured")
    await create_timer(0.40).timeout
    check(gaoler.frame == 3, "spotting animation reaches its fourth frame")
    tap(Vector2(485, 480), true)
    step(0.45)
    check(level.guard.x == alert_x, "guard stays paused during the alert pose")
    step(0.25)
    check(level.player.hidden and assassin.animation in [&"tuck", &"hide"], "touch input reaches cover during the alert")
    step(0.62)
    check(level.guard.state == Guard.SEARCH and level.capture_phase == PHASE.NONE, "losing sight at the alcove starts a search")

    level.restart()
    level.guard.x = 660.0
    level.guard.left = 480.0
    level.guard.direction = -1
    place_player(560.0)
    step(0.02)
    tap(Vector2(563, 350))
    step(3.1)
    check(level.player.floor_id == 1 and level.capture_phase == PHASE.NONE, "ladder preserves elevation and evades capture")
    check(level.gaoler_visual.position.y == Guard.FLOOR_Y, "gaoler stays on the lower passage")

    level.restart()
    level.collectibles.inventory[&"seal"] = level.collectibles.definition(&"seal")
    level.portcullis_open = true
    level.collectibles.inventory[&"secret"] = level.collectibles.definition(&"secret")
    level.bell_used = true
    place_player(895.0)
    step(0.60)
    alert_x = level.guard.x
    step(0.57)
    check(level.guard.state == Guard.CHASE and level.capture_phase == PHASE.NONE, "alert leads to chase without capture at detection range")
    step(0.15)
    check(level.guard.x > alert_x and gaoler.animation == &"chase" and level.capture_phase == PHASE.NONE, "gaoler closes distance on foot")
    check(gaoler.sprite_frames.get_frame_count(&"chase") == 12, "twelve distinct running frames are configured")
    step(0.5)
    var capture_x: float = level.player.x
    check(level.capture_phase == PHASE.GRABBED and absf(level.guard.x - capture_x) <= level.capture_distance, "capture starts only within configured reach")
    check(assassin.animation == &"captured" and gaoler.animation == &"capture", "both characters enter coordinated capture")
    tap(Vector2(400, 550), true)
    tap(Vector2(550, 425))
    step(1.0)
    check(level.player.x == capture_x and level.attempts == 1 and level.capture_phase == PHASE.GRABBED, "capture suppresses gameplay and premature retry")
    await create_timer(0.32).timeout
    check(gaoler.animation == &"attack" and level.capture_phase == PHASE.STRIKE, "gaoler strike begins after the grab")
    await create_timer(0.2).timeout
    check(assassin.animation == &"hurt" and level.capture_phase == PHASE.HURT, "assassin reacts on the impact frame")
    await create_timer(0.38).timeout
    check(assassin.animation == &"collapse" and level.capture_phase == PHASE.COLLAPSE, "collapse plays before the overlay")
    await create_timer(0.8).timeout
    check(level.capture_phase == PHASE.DEFEATED and assassin.animation == &"defeated", "game over follows the final collapse frame")
    check(defeat_frames.size() == 9, "all nine hurt and collapse frames play")
    check(poses.has(&"captured") and poses.has(&"hurt") and poses.has(&"collapse"), "all coordinated stages were played")
    tap(Vector2(550, 425), true)
    check(level.capture_phase == PHASE.NONE and level.guard.state == Guard.PATROL and level.guard.x == 785.0, "touch Retry restores the guard")
    check(level.player.x == 98.0 and not level.player.hidden and level.player.floor_id == 0, "Retry restores the assassin")
    check(not level.objective_item and not level.portcullis_open and not level.bell_used and level.secrets == 0, "Retry clears puzzle and inventory progress")
    check(level.attempts == 0 and level.interaction.recipe == null and level.guard.chase_speed == 220.0 and level.guard.vision_range == 155.0, "Retry clears transient state and retains tuning")

    quit(1 if failures else 0)

