extends Resource
const Recipe = preload("res://scripts/interaction_recipe.gd")

enum Category { SATCHEL_SMALL, SATCHEL_MEDIUM, FLAT_SATCHEL, ARTWORK, SPECIAL_UNIQUE }

@export var id: StringName
@export var display_name: String
@export var world_sprite: NodePath
@export var hit_area: Rect2
@export var interaction_position: Vector2
@export var floor_id := 0
@export var gallery_side := -1
@export var facing := 1
@export var category: Category
@export var dimensions: Vector2
@export var hand_offset := Vector2(-8,-1)
@export var item_scale := Vector2.ONE
@export_range(0.25, 1.0, 0.01) var insertion_scale := 1.0
@export var inventory_commit_event: StringName = &"inventory_committed"
@export var world_removal_event: StringName = &"hand_contact"
@export var inspection_animation: StringName
@export var custom_sequence: Recipe
@export var collected_message: String
