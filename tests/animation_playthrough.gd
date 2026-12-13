extends SceneTree
## Run with Godot --headless --fixed-fps 60 --script res://tests/animation_playthrough.gd.

const LEVEL = preload("res://scenes/level_01.tscn")
var level
var assassin: AnimatedSprite2D
var gaoler: AnimatedSprite2D
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func tap(x: float, y: float) -> void:
    if "--touch" in OS.get_cmdline_user_args():
        var touch := InputEventScreenTouch.new()
        touch.position = Vector2(x, y)
        touch.pressed = true
        root.push_input(touch, true)
        return
    var event := InputEventMouseButton.new()
    event.position = Vector2(x, y)
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = true
    root.push_input(event, true)

func step(seconds: float) -> void:
    for frame in range(roundi(seconds * 60.0)):
        level._process(1.0 / 60.0)

func finish_action() -> void:
    for frame in range(430):
        if not level.interaction.recipe and not level.has_queued_move:
            return
        level._process(1.0 / 60.0)

func reach_pose(name: StringName) -> bool:
    for frame in range(240):
        if assassin.animation == name:
            return true
        level._process(1.0 / 60.0)
    return false

func reach_ladder(direction: int) -> bool:
    for frame in 240:
        level._process(1.0 / 60.0)
        if level.interaction.ladder_motion:
            return level.interaction.ladder_motion.direction == direction
    return false

func check(condition: bool, scenario: String) -> void:
    if not condition:
        failures += 1
        push_error(scenario)
    else:
        print("PASS ", scenario)

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = LEVEL.instantiate()
    root.add_child(level)
    level.set_process(false)
    level.chapter_results.save_path = "user://animation_playthrough_results_test.cfg"
    assassin = level.assassin_visual.sprite
    gaoler = level.gaoler_visual.sprite

    check(assassin.animation == &"idle", "assassin starts idle")
    tap(420, 550)
    step(0.5)
    check(level.player.x > 98 and assassin.animation == &"walk" and not assassin.flip_h, "F01 tap right starts walk")
    check(gaoler.animation == &"walk", "gaoler patrol starts walk")
    var walk_frame := assassin.frame
    var guard_frame := gaoler.frame
    await create_timer(0.22).timeout
    check(assassin.frame == walk_frame and gaoler.frame == guard_frame, "grounded poses hold when physical movement is paused")
    tap(78, 550)
    step(0.12)
    check(assassin.flip_h and level.player.velocity < 0.0, "left retarget brakes and then faces the new stride")
    tap(405, 550)
    step(0.12)
    check(not assassin.flip_h and level.player.velocity > 0.0, "right retarget resumes movement without an instant reversal")
    step(2.0)
    check(absf(level.player.x - 405.0) <= 1.0 and assassin.animation == &"idle", "arrival returns to idle")

    tap(318, 478)
    step(0.7)
    check(level.bell_used and level.guard.state == &"investigate" and gaoler.flip_h, "F02 bell diverts gaoler")
    tap(485, 480)
    step(4.0)
    check(level.player.hidden and level.attempts == 0 and assassin.animation == &"hide", "F03 hide pose and concealment")
    check(level.guard.state == &"search" and gaoler.animation == &"search", "gaoler looks around at the bell")
    tap(563, 350)
    check(reach_ladder(1), "F04 climb up")
    finish_action()
    check(level.player.floor_id == 1 and assassin.animation == &"idle", "F04 reach upper floor")
    tap(563, 350)
    check(reach_ladder(-1), "F04 climb down uses the shared ladder sampler")
    finish_action()
    check(level.player.floor_id == 0, "F04 reach lower floor")

    tap(738, 264)
    check(level.message.contains("other passage"), "F13 wrong floor gives feedback")

    # Try the winch before collecting the seal, then reset to replay the puzzle.
    tap(563, 350)
    finish_action()
    tap(970, 259)
    check(level.message.contains("Cross the ledge"), "F13 wrong route gives feedback")
    tap(846, 271)
    check(reach_pose(&"hang_traverse") and level.player.position().y > 304.0 and not assassin.flip_h, "F07 hang pose stays under ledge")
    finish_action()
    check(level.player.floor_id == 1 and level.player.x == 926.0 and assassin.animation == &"idle", "F07 landing remains on far gallery")
    tap(970, 259)
    finish_action()
    check(not level.portcullis_open and level.message.contains("locked"), "F06 winch needs the seal")
    tap(980, 30)
    check(level.message.begins_with("Hint"), "F12 hint")
    tap(1090, 30)
    check(level.secrets == 0 and level.player.x == 98.0 and not level.objective_item, "F12 reset restores initial state")

    tap(780, 550)
    step(9.0)
    check(level.attempts == 1 and assassin.animation == &"captured", "F10 guard catches the assassin")
    await create_timer(1.8).timeout
    check(assassin.animation == &"defeated", "F10 defeat finishes before retry")
    tap(550, 425)
    check(level.player.x == 98.0 and level.guard.x == 785.0, "F10 retry restores player and patrol")

    tap(185, 479)
    finish_action()
    tap(185, 479)
    finish_action()
    check(level.secrets == 1, "F11 portrait is collectible once")

    for attempt in range(3):
        tap(563, 350)
        finish_action()
        tap(738, 264)
        finish_action()
        check(level.objective_item, "F05 seal enters inventory")
        tap(738, 264)
        finish_action()
        check(level.message.contains("empty") and level.objective_item, "F05 seal is collectible once")
        tap(846, 271)
        finish_action()
        tap(970, 259)
        finish_action()
        check(level.portcullis_open, "F08 seal opens the gate")
        tap(1014, 415)
        check(reach_pose(&"chain_slide") and not level.interaction.beat.reverse_cycle, "F09 chain descent uses its own slide poses")
        finish_action()
        tap(1085, 477)
        finish_action()
        check(level.completed, "F09 escape completes level")
        tap(697, 491)
        check(not level.completed and level.assassin_visual.sprite == assassin and level.gaoler_visual.sprite == gaoler, "F14 replay %d resets state and reuses visual nodes" % (attempt + 1))

    quit(1 if failures else 0)
