extends Resource
@export var comic_id: StringName
@export var chapter_id: StringName
@export var title: String
@export var next_chapter_id: StringName
@export var panels: Array[Dictionary] = []
## Each ending supplies its entire 3–5 panel reading order, including shared panels.
@export var branches: Dictionary = {}
