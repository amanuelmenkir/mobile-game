extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Guard = preload("res://scripts/guard.gd")
const Vision = preload("res://scripts/gaoler_vision.gd")
const FLOOR := Guard.FLOOR_Y
const BELL := 320.0
const NO_TARGET := Vector2(0, FLOOR)

var failures := 0
var empty: Array[Rect2] = []

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, scenario: String) -> void:
    if ok:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func advance(guard: Guard, elapsed: float, target := NO_TARGET, concealed := true, lower := true, walls: Array[Rect2] = []) -> bool:
    for frame in range(roundi(elapsed * 60.0)):
        if guard.update(1.0 / 60.0, target, concealed, lower, walls):
            return true
    return false

func run() -> void:
    var level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    var guard: Guard = level.guard
    var view: Vision = level.gaoler_vision
    var patrol := guard.vision_profile()
    check(view.get_parent() == level.gaoler_visual and view.z_index < level.gaoler_visual.z_index and view.tint == Vision.SIGHT_IDLE, "patrol cone follows the gaoler behind the actors")

    level.execute_action("bell")
    level._process(1.0 / 60.0)
    var investigate := guard.vision_profile()
    check(guard.state == Guard.INVESTIGATE and guard.direction == -1 and guard.x == 785.0, "bell turns the gaoler toward sound and pauses to listen")
    check(investigate.y > patrol.y and view.tint == Vision.SIGHT_SUSPICIOUS and level.gaoler_visual.sprite.animation == &"listen", "investigation widens the cone and plays the listening pose")
    check(guard.last_seen_x == 0.0, "bell does not set a visual target")
    advance(guard, 2.65)
    check(guard.state == Guard.SEARCH and guard.x == BELL, "gaoler walks to the bell and starts a stationary search")
    var first_facing := guard.direction
    advance(guard, 1.0)
    check(guard.state == Guard.SEARCH and guard.x == BELL and guard.direction == -first_facing, "bell search turns to look in both directions")
    advance(guard, 16.0)
    check(guard.state == Guard.PATROL and guard.x >= guard.left and guard.x <= guard.right, "unconfirmed search ends and restores the patrol route")

    guard = Guard.new()
    guard.distract(BELL)
    var exposed := Vector2(710, FLOOR)
    advance(guard, 0.3, exposed, false)
    check(guard.state == Guard.INVESTIGATE, "a brief glimpse during investigation does not immediately start a chase")
    advance(guard, 0.22, exposed, true)
    check(guard.state == Guard.INVESTIGATE and guard.visible_seconds == 0, "hiding breaks an investigation sighting")
    guard = Guard.new()
    guard.distract(BELL)
    advance(guard, 0.8, exposed, false)
    check(guard.state == Guard.ALERT and guard.last_seen_x == exposed.x and not guard.distract(BELL), "sustained vision confirms the assassin and overrides sound investigation")
    view.present(guard, empty, true)
    check(view.tint == Vision.SIGHT_CONFIRMED, "confirmed sight changes the cone to burgundy")

    guard = Guard.new()
    guard.x = 800.0
    var target := Vector2(895, FLOOR)
    var wall: Array[Rect2] = [Rect2(850, 362, 22, 158)]
    check(guard.can_see(target, false, true, empty) and not guard.can_see(target, false, true, wall), "opaque wall blocks detection")
    view.present(guard, wall, true)
    var far_x := 0.0
    for point in view.outline:
        far_x = maxf(far_x, point.x)
    check(is_equal_approx(far_x, 50.0), "the rendered cone terminates against the same blocker")
    view.present(guard, empty, true)
    var upper_edge := view.outline[1] - view.outline[0]
    check(is_equal_approx(upper_edge.length(), patrol.x) and is_equal_approx(absf(rad_to_deg(upper_edge.angle())), patrol.y * 0.5), "rendered cone edge uses the detection range and half-angle")
    check(not guard.can_see(Vector2(813, FLOOR + 32.0), false, true, empty) and not guard.can_see(target, false, false, empty), "patrol respects angular and elevation constraints")

    advance(guard, 0.60, target, false)
    advance(guard, 0.57, target, false)
    check(guard.state == Guard.CHASE, "confirmed sight progresses from alert to pursuit")
    var seen := guard.last_seen_x
    advance(guard, 0.68, Vector2(450, FLOOR), true)
    check(guard.state == Guard.SEARCH and guard.search_x == seen and absf(guard.x - seen) <= 0.1, "lost pursuit searches the last observed location instead of following the hidden player")
    advance(guard, 2.6)
    check(guard.state == Guard.RETURN_TO_PATROL, "trail search expires before returning to patrol")
    advance(guard, 3.0)
    check(guard.state == Guard.PATROL, "gaoler resumes patrol after losing the trail")

    guard = Guard.new()
    target = Vector2(890, FLOOR)
    check(advance(guard, 2.0, target, false) and guard.state == Guard.CAPTURE and absf(guard.x - target.x) <= guard.capture_distance, "confirmed pursuit still captures within physical reach")
    level.restart()
    check(level.guard.state == Guard.PATROL and view.visible and view.tint == Vision.SIGHT_IDLE, "Retry restores patrol feedback")
    quit(1 if failures else 0)
