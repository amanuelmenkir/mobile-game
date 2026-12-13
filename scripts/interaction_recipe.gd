extends Resource
const Beat = preload("res://scripts/interaction_beat.gd")
@export var id: StringName
@export var approach_x := 0.0
@export var facing := 0
@export_range(-1, 1) var ladder_direction := 0
@export var interrupt_before_contact := true
@export var beats: Array[Beat] = []
