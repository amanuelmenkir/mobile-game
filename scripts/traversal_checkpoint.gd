extends RefCounted
## Only committed puzzle changes are stored. Playback and pending interactions are transient.
var anchor: Vector2
var flags := {}

func remember(at: Vector2, committed: Dictionary) -> void:
    anchor = at
    flags = committed.duplicate(true)

func restore(committed: Dictionary) -> Vector2:
    committed.clear()
    committed.merge(flags,true)
    return anchor
