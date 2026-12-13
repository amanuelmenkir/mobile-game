extends RefCounted
class_name FolkloreCharacter

const FLOOR_Y := {0: 521.0, 1: 304.0}
var x := 98.0
var floor_id := 0
var target_x := 98.0
var speed := 170.0
var velocity := 0.0
const ACCELERATION := 2050.0
const BRAKING := 2550.0
var mode := "walk"
var hidden := false
var facing := 1
var motion_position := Vector2.ZERO

func position() -> Vector2:
    return motion_position if mode != "walk" else Vector2(x, FLOOR_Y[floor_id])

func go_to(destination: float) -> void:
    if mode == "walk":
        target_x = clampf(destination, 75.0, 1100.0)

func place_on_path(anchor: Vector2) -> void:
    mode = "traverse"
    velocity = 0.0
    motion_position = anchor
    x = anchor.x
    target_x = x

func land(anchor: Vector2, destination_floor: int) -> void:
    place_on_path(anchor)
    mode = "walk"
    floor_id = destination_floor

func update(delta: float) -> void:
    if mode != "walk":
        return
    var remaining := target_x - x
    if is_zero_approx(remaining):
        x = target_x
        velocity = 0.0
        return
    var sign_to_target := signf(remaining)
    var wanted := sign_to_target * minf(speed, sqrt(2.0 * BRAKING * absf(remaining)))
    if velocity * wanted < 0.0:
        wanted = 0.0
    var rate := BRAKING if absf(wanted) < absf(velocity) else ACCELERATION
    var next_velocity := move_toward(velocity, wanted, rate * delta)
    var displacement := (velocity + next_velocity) * 0.5 * delta
    velocity = next_velocity
    if not is_zero_approx(displacement):
        facing = 1 if displacement > 0.0 else -1
    if displacement * sign_to_target >= absf(remaining):
        x = target_x
        velocity = 0.0
    else:
        x = clampf(x + displacement, 75.0, 1100.0)
