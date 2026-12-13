extends Resource
## A discovery card registered by stable event ID.

enum Motion { LIFT, DISSOLVE }

@export var id: StringName
@export var icon: Texture2D
@export var title: String
@export var message: String
@export_range(2.0, 3.0, 0.1) var duration := 2.6
@export var motion: Motion = Motion.LIFT
@export var priority := 0
@export var treasure := false
