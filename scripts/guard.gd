extends RefCounted
class_name FolkloreGuard

const EnemyDialogue = preload("res://scripts/enemy_dialogue.gd")
const Contact = preload("res://scripts/enemy_contact.gd")
const Awareness = preload("res://scripts/guard_awareness.gd")

const PATROL := &"patrol"
const INVESTIGATE := &"investigate"
const SEARCH := &"search"
const ALERT := &"alert"
const CHASE := &"chase"
const CAPTURE := &"capture"
const RETURN_TO_PATROL := &"return_to_patrol"

const FLOOR_Y := 521.0
const EYE_HEIGHT := 69.0
const TARGET_HEIGHT := 61.0
# Two points on the visible body. At close range the cone may miss the chest
# while still covering the shoulders.
const SIGHT_HEIGHTS := [69.0, TARGET_HEIGHT]

enum Sight { CONCEALED, OTHER_LANE, OUTSIDE_CONE, OBSTRUCTED, VISIBLE }


var dialogue: EnemyDialogue
var awareness := Awareness.new()
var eye_offset := Vector2(0, -EYE_HEIGHT)
var vision_range := 150.0
var field_of_view := 44.0
var chase_speed := 215.0
var capture_distance := 24.0
var contact: Contact = Contact.new()
var contact_anchor := Vector2.ZERO

var x := 785.0
var left := 670.0
var right := 885.0
var direction := 1
var lane_speed := 0.0
var state := PATROL
var sound_x := 0.0
var listen_remaining := 0.0
var alert_seconds := 0.0
var lost_sight_seconds := 0.0
var last_seen_x := 0.0
var search_x := 0.0
var search_remaining := 0.0
var search_turn_remaining := 0.0
var visible_seconds := 0.0
var debug_remaining := 0.0
var debug_state: StringName
var debug_sight := -1
var debug_direction := 0

func sight_origin() -> Vector2:
    return Vector2(x + direction * eye_offset.x, FLOOR_Y + eye_offset.y)

func vision_profile() -> Vector2:
    match state:
        INVESTIGATE: return Vector2(awareness.investigate_range, awareness.investigate_angle)
        SEARCH: return Vector2(awareness.search_range, awareness.search_angle)
        ALERT: return Vector2(awareness.alert_range, awareness.alert_angle)
        CHASE: return Vector2(awareness.chase_range, awareness.chase_angle)
        RETURN_TO_PATROL: return Vector2(awareness.return_range, awareness.return_angle)
    return Vector2(vision_range, field_of_view)

func facing_angle() -> float:
    return 0.0 if direction > 0 else PI

func can_see(player_anchor: Vector2, concealed: bool, on_lower_lane: bool, blockers: Array[Rect2]) -> bool:
    return sample_sight(player_anchor, concealed, on_lower_lane, blockers) == Sight.VISIBLE

func sample_sight(player_anchor: Vector2, concealed: bool, on_lower_lane: bool, blockers: Array[Rect2]) -> Sight:
    if concealed:
        return Sight.CONCEALED
    if not on_lower_lane:
        return Sight.OTHER_LANE
    var origin := sight_origin()
    var profile := vision_profile()
    var min_dot := cos(deg_to_rad(profile.y * 0.5))
    var forward := Vector2.from_angle(facing_angle())
    var result := Sight.OUTSIDE_CONE
    for height: float in SIGHT_HEIGHTS:
        var offset := player_anchor - Vector2(0.0, height) - origin
        var distance := offset.length()
        if is_zero_approx(distance) or distance > profile.x or forward.dot(offset) < distance * min_dot:
            continue
        if clear_sight(origin, offset, blockers):
            return Sight.VISIBLE
        result = Sight.OBSTRUCTED
    return result

func detection_progress() -> float:
    return clampf(visible_seconds / awareness.detection_threshold, 0.0, 1.0)

func reaction_marker() -> String:
    match state:
        ALERT, CHASE: return "!"
        INVESTIGATE, SEARCH: return "?"
        PATROL, RETURN_TO_PATROL:
            return "?" if visible_seconds > 0.0 else ""
    return ""

func clear_sight(origin: Vector2, offset: Vector2, blockers: Array[Rect2]) -> bool:
    var distance := offset.length()
    return clipped_ray_length(origin, offset.normalized(), distance, blockers) >= distance

## A rectangle's entry point along a ray, using its two axis intervals.
static func clipped_ray_length(origin: Vector2, ray: Vector2, max_distance: float, blockers: Array[Rect2]) -> float:
    var nearest := max_distance
    for wall in blockers:
        var enter := 0.0
        var leave := nearest
        for axis in range(2):
            if is_zero_approx(ray[axis]):
                if origin[axis] < wall.position[axis] or origin[axis] > wall.end[axis]:
                    leave = -1.0
                    break
                continue
            var a := (wall.position[axis] - origin[axis]) / ray[axis]
            var b := (wall.end[axis] - origin[axis]) / ray[axis]
            enter = maxf(enter, minf(a, b))
            leave = minf(leave, maxf(a, b))
        if enter <= leave:
            nearest = enter
    return nearest

func distract(source_x: float) -> bool:
    if state in [ALERT, CHASE, CAPTURE]:
        return false
    state = INVESTIGATE
    sound_x = source_x
    face(sound_x)
    lane_speed = 0.0
    listen_remaining = awareness.listen_seconds
    return true

func update(delta: float, player_anchor: Vector2, concealed: bool, on_lower_lane: bool,
        blockers: Array[Rect2], previous_player_x := INF, allow_contact := true) -> bool:
    if state == CAPTURE:
        return false
    contact.reach = capture_distance
    var before := Vector2(x, FLOOR_Y)
    var previous := player_anchor
    if is_finite(previous_player_x):
        previous.x = previous_player_x
    var eligible := allow_contact and on_lower_lane and not concealed
    var hit := contact.first_contact(before, before, previous, previous, eligible, blockers)
    if hit >= 0.0:
        return register_contact(before, previous)

    update_awareness(delta, player_anchor, concealed, on_lower_lane, blockers)
    var after := Vector2(x, FLOOR_Y)
    hit = contact.first_contact(before, after, previous, player_anchor, eligible, blockers)
    if hit >= 0.0:
        return register_contact(before.lerp(after, hit), previous.lerp(player_anchor, hit))
    return false

func register_contact(enemy_anchor: Vector2, player_anchor: Vector2) -> bool:
    x = enemy_anchor.x
    face(player_anchor.x)
    lane_speed = 0.0
    contact_anchor = player_anchor
    state = CAPTURE
    return true

func update_awareness(delta: float, player_anchor: Vector2, concealed: bool, on_lower_lane: bool,
        blockers: Array[Rect2]) -> void:
    var sight := sample_sight(player_anchor, concealed, on_lower_lane, blockers)
    var visible := sight == Sight.VISIBLE
    update_sight_meter(visible, delta)

    trace_detection(delta, player_anchor, sight)
    if state == ALERT:
        alert_seconds -= delta
        if visible:
            last_seen_x = player_anchor.x
        if alert_seconds <= 0.0:
            state = CHASE
            lost_sight_seconds = awareness.lost_sight_seconds
        return
    if state == CHASE:
        pursue(delta, player_anchor, visible)
        return

    if visible and visible_seconds + 0.000001 >= awareness.detection_threshold:
        state = ALERT
        lane_speed = 0.0
        alert_seconds = awareness.alert_seconds
        last_seen_x = player_anchor.x
        trace_detection(0.0, player_anchor, sight)
        return

    # A real sighting interrupts the sound route while the gaoler assesses it.
    # Without this pause he can stride past a stationary target before confirming.
    if visible and awareness.pause_to_listen_on_sighting and state in [INVESTIGATE, SEARCH]:
        lane_speed = 0.0
        return

    match state:
        INVESTIGATE:
            if listen_remaining > 0.0:
                listen_remaining = maxf(0.0, listen_remaining - delta)
            else:
                move_along_lane(sound_x, awareness.investigate_speed, delta)
                if is_equal_approx(x, sound_x):
                    begin_search(sound_x, awareness.bell_search_seconds)
        SEARCH:
            update_search(delta)
        RETURN_TO_PATROL:
            move_along_lane(left, awareness.return_speed, delta)
            if is_equal_approx(x, left):
                state = PATROL
                direction = 1
        PATROL:
            var endpoint := right if direction > 0 else left
            move_along_lane(endpoint, awareness.patrol_speed, delta)
            if is_equal_approx(x, endpoint):
                direction = -direction
    return

func update_sight_meter(visible: bool, delta: float) -> void:
    if visible:
        visible_seconds = minf(awareness.detection_threshold, visible_seconds + delta)
    else:
        visible_seconds = move_toward(visible_seconds, 0.0, delta * awareness.detection_decay_rate)

func trace_detection(delta: float, player_anchor: Vector2, sight: Sight) -> void:
    if not awareness.debug_detection:
        return
    debug_remaining -= delta
    if debug_remaining > 0.0 and debug_state == state and debug_sight == sight and debug_direction == direction:
        return
    debug_remaining = 0.2
    debug_state = state
    debug_sight = sight
    debug_direction = direction
    var distance := sight_origin().distance_to(player_anchor - Vector2(0.0, TARGET_HEIGHT))
    print("[gaoler vision] state=%s facing=%s angle_deg=%.0f distance=%.1f visible=%s obstructed=%s result=%s progress=%.0f%% (%.3f/%.3fs)" % [
        state, "right" if direction > 0 else "left", rad_to_deg(facing_angle()), distance,
        sight == Sight.VISIBLE, sight == Sight.OBSTRUCTED, Sight.keys()[sight],
        detection_progress() * 100.0, visible_seconds, awareness.detection_threshold,
    ])

func pursue(delta: float, player_anchor: Vector2, visible: bool) -> void:
    if visible:
        last_seen_x = player_anchor.x
        lost_sight_seconds = awareness.lost_sight_seconds
        var stop_x := last_seen_x - direction * minf(18.0, capture_distance)
        if absf(last_seen_x - x) > capture_distance:
            move_along_lane(stop_x, chase_speed, delta)
    if not visible:
        lost_sight_seconds -= delta
        move_along_lane(last_seen_x, chase_speed, delta)
        if lost_sight_seconds <= 0.0:
            begin_search(last_seen_x, awareness.trail_search_seconds)

func begin_search(destination: float, seconds: float) -> void:
    state = SEARCH
    search_x = destination
    search_remaining = seconds
    search_turn_remaining = awareness.search_turn_seconds

func update_search(delta: float) -> void:
    if not is_equal_approx(x, search_x):
        move_along_lane(search_x, awareness.investigate_speed, delta)
        return
    search_remaining -= delta
    search_turn_remaining -= delta
    if search_remaining <= 0.0:
        state = RETURN_TO_PATROL
    elif search_turn_remaining <= 0.0:
        search_turn_remaining += awareness.search_turn_seconds
        direction = -direction

func face(destination: float) -> void:
    if not is_equal_approx(x, destination):
        direction = 1 if destination > x else -1

func move_along_lane(destination: float, speed: float, delta: float) -> void:
    var previous_facing := direction
    face(destination)
    if previous_facing != direction:
        lane_speed = 0.0
    var remaining := absf(destination - x)
    const LANE_RATE := 2300.0
    var wanted := minf(speed, sqrt(2.0 * LANE_RATE * remaining))
    var next_speed := move_toward(lane_speed, wanted, LANE_RATE * delta)
    x = move_toward(x, destination, (lane_speed + next_speed) * 0.5 * delta)
    lane_speed = 0.0 if is_equal_approx(x, destination) else next_speed
