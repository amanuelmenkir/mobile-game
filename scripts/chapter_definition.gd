extends Resource

const Achievement = preload("res://scripts/chapter_achievement.gd")

@export var id: StringName
@export var title: String
@export var heading: String
@export var epilogue: String
@export var vignette: Texture2D
@export_file("*.tscn") var scene_path: String
@export var chapter_order: int
@export var requires_chapter: StringName
@export_file("*.tres") var comic_path: String
@export var ability_unlocks: Array[StringName] = []
@export var achievements: Array[Achievement] = []

func achievement_ids() -> Array[StringName]:
    var ids: Array[StringName] = []
    for achievement in achievements:
        ids.append(achievement.progression_id)
    return ids
