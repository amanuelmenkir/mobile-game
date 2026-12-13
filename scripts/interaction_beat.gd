extends Resource
## One authored pose sequence. A nonnegative contact frame creates a single commit event.
@export var animation: StringName
@export var contact_frame := -1
@export var object_cue: StringName
@export var travel := false
@export var target := Vector2.ZERO
@export_range(-1.0, 1.0) var travel_ease := -1.0
@export var travel_speed := 0.0
@export var cycle_distance := 0.0
@export var cycle_offset := 0.0
@export var reverse_cycle := false
@export var arrival_floor := -1
