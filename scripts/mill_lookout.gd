extends "res://scripts/guard.gd"
## A fixed window sentry looks across the yard as the vanes turn.
var gaze := PI / 2

func facing_angle() -> float:
    return gaze

func watch(anchor: Vector2, delta: float, cover: Array[Rect2]) -> bool:
    var seen := can_see(anchor, false, true, cover)
    update_sight_meter(seen, delta)
    if seen and detection_progress() >= 1.0:
        state = ALERT
        return true
    return false
