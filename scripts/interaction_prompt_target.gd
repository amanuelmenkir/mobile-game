extends Marker2D
## Attach to a prop or moving NPC. Its origin is the prop's existing tap hotspot.
## Enable alongside the actual gameplay action, including its lane/quest conditions.
const Profile = preload("res://scripts/interaction_prompt.gd")
@export var prompt: Profile
@export var approach_offset := Vector2(0,32)
@export var available := true

func _ready() -> void:
    add_to_group(&"interaction_prompt_targets")
