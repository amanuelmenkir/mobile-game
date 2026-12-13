extends SceneTree
## Exercises the real mouse and touch entry points, including taps that overlap prop hotspots.
const Level = preload("res://scenes/level_01.tscn")
const Routes = preload("res://scripts/hollow_gaol_interactions.gd")
const Guard = preload("res://scripts/guard.gd")

var level
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, scenario: String) -> void:
    if ok:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func tap(point: Vector2, touch: bool) -> void:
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

func step() -> void:
    level._process(1.0 / 60.0)

func settle() -> void:
    for tick in range(430):
        if not level.interaction.recipe and is_equal_approx(level.player.x, level.player.target_x):
            return
        step()

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    tap(Vector2(563, 350), false)
    settle()
    check(level.player.floor_id == 1 and level.player.position() == Vector2(560, 304), "ladder grants access to the west gallery")
    tap(Vector2(738, 264), true)
    settle()
    check(level.objective_item, "seal acquired before crossing")

    var guard_moved := false
    for index in range(6):
        var eastbound := index % 2 == 0
        var hotspot := index in [0, 1, 4]
        var target := Vector2(846, 271) if hotspot else (Vector2(945, 313) if eastbound else Vector2(738, 313))
        var use_touch := index in [1, 2, 4]
        var expected: Vector2 = Routes.EAST_LANDING if eastbound else Routes.WEST_LANDING
        var approach: Vector2 = Routes.WEST_LANDING if eastbound else Routes.EAST_LANDING
        var facing := 1 if eastbound else -1
        tap(target, use_touch)
        var route = level.interaction.recipe
        if route == null:
            check(false, "crossing %d accepted from platform/hotspot" % (index + 1))
            quit(1)
            return
        check(route.id == &"ledge" and route.approach_x == approach.x and route.facing == facing, "crossing %d chooses the correct approach and direction" % (index + 1))
        var old_position: Vector2 = level.player.position()
        var phases: Array[StringName] = []
        var smooth := true
        var oriented := true
        var duplicate_rejected := true
        var duplicate_cels: Array[StringName] = []
        var old_guard_x: float = level.guard.x
        for frame in range(240):
            step()
            if not level.interaction.recipe:
                break
            var current: Vector2 = level.player.position()
            smooth = smooth and current.distance_to(old_position) < 8.0
            old_position = current
            var beat = level.interaction.beat
            if beat:
                var clip: StringName = beat.animation
                if phases.is_empty() or phases[-1] != clip:
                    phases.append(clip)
                oriented = oriented and level.assassin_visual.sprite.flip_h == not eastbound
                if clip in [&"ledge_reach", &"hang_traverse", &"land"] and not duplicate_cels.has(clip):
                    duplicate_cels.append(clip)
                    var elapsed: float = level.interaction.beat_elapsed
                    tap(Vector2(846, 271), not use_touch)
                    tap(Vector2(945, 313) if eastbound else Vector2(738, 313), use_touch)
                    duplicate_rejected = duplicate_rejected and level.interaction.recipe == route and level.interaction.beat_elapsed == elapsed and not level.has_queued_move
        guard_moved = guard_moved or not is_equal_approx(old_guard_x, level.guard.x)
        check(duplicate_rejected and duplicate_cels == [&"ledge_reach", &"hang_traverse", &"land"], "crossing %d ignores duplicate taps at entry, in flight, and on landing" % (index + 1))
        check(smooth and oriented and phases == [&"ledge_reach", &"ledge_grab", &"hang_idle", &"hang_traverse", &"pull_up", &"land"], "crossing %d animates smoothly with the correct mirrored poses" % (index + 1))
        check(not level.interaction.recipe and level.player.position() == expected and level.player.floor_id == 1, "crossing %d releases control at the paired gallery anchor" % (index + 1))
        check(level.objective_item and not level.message.contains("already crossed"), "crossing %d preserves the seal and shows no one-time warning" % (index + 1))

        if index == 0:
            tap(Vector2(970, 259), true)
            settle()
            check(level.portcullis_open, "winch still consumes the seal condition on the east side")
        var walking_target := Vector2(1080, 292) if eastbound else Vector2(630, 315)
        tap(walking_target, not use_touch)
        settle()
        check(level.player.x == walking_target.x and not level.interaction.recipe, "crossing %d allows ordinary movement away from the landing" % (index + 1))

    check(guard_moved and level.guard.state == Guard.PATROL and level.attempts == 0, "guard keeps patrolling under repeated upper-gallery crossings")
    check(level.portcullis_open and level.objective_item, "return crossings preserve gate and inventory state")
    tap(Vector2(563, 350), true)
    settle()
    check(level.player.position() == Vector2(560, 521) and level.player.floor_id == 0, "ladder descent still works after returning west")
    quit(1 if failures else 0)
