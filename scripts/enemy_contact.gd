extends Resource
## Contact along a shared traversal lane. Regions are evaluated in relative motion.

enum Response { DISABLED, CAPTURE }

@export var enemy_id: StringName
@export var response := Response.CAPTURE
@export_range(1.0, 40.0, 1.0) var reach := 24.0
@export_range(1.0, 45.0, 1.0) var vertical_tolerance := 12.0
@export var interrupts_interactions := true
@export var enemy_grab: StringName = &"capture"
@export var player_reaction: StringName = &"captured"
@export var enemy_attack: StringName = &"attack"
@export var defeat_pose: StringName = &"defeated"
@export var dialogue: Resource

func first_contact(enemy_before: Vector2, enemy_after: Vector2, player_before: Vector2,
        player_after: Vector2, eligible: bool, blockers: Array[Rect2]) -> float:
    if response == Response.DISABLED or not eligible:
        return -1.0
    var separation := player_before - enemy_before
    var travel := (player_after - enemy_after) - separation
    var limits := Vector2(reach, vertical_tolerance)
    var enter := 0.0
    var leave := 1.0
    for axis in 2:
        if is_zero_approx(travel[axis]):
            if absf(separation[axis]) > limits[axis]:
                return -1.0
            continue
        var first := (-limits[axis] - separation[axis]) / travel[axis]
        var last := (limits[axis] - separation[axis]) / travel[axis]
        enter = maxf(enter, minf(first, last))
        leave = minf(leave, maxf(first, last))
    if enter > leave:
        return -1.0
    var from := enemy_before.lerp(enemy_after, enter) - Vector2(0, 49)
    var to := player_before.lerp(player_after, enter) - Vector2(0, 49)
    for wall in blockers:
        # These physical wall rectangles share the level's coordinate space.
        var horizontal := Vector2(minf(from.x, to.x), maxf(from.x, to.x))
        if from.y >= wall.position.y and from.y <= wall.end.y and horizontal.x <= wall.end.x and horizontal.y >= wall.position.x:
            return -1.0
    return enter
