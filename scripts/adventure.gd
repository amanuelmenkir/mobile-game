extends RefCounted
## Catalog paths are also used to migrate completed chapters from older saves.
const GAOL = preload("res://data/chapters/hollow_gaol.tres")
const BRIDGE = preload("res://data/chapters/tollbridge.tres")
const CAMP = preload("res://data/chapters/goblin_camp.tres")
const MILL = preload("res://data/chapters/bandit_windmill.tres")
const CHAPTERS = [GAOL, BRIDGE, CAMP, MILL]
const MENU := "res://scenes/chapter_selection.tscn"

static func completed(path: String, id: StringName) -> bool:
    var record := ConfigFile.new()
    return record.load(path) == OK and record.has_section_key(String(id), "last_achievements")

static func unlocked(path: String, chapter: Resource) -> bool:
    return ResourceLoader.exists(chapter.scene_path, "PackedScene") and (chapter.requires_chapter == &"" or completed(path, chapter.requires_chapter))

static func comic(path: String, chapter: Resource, ending := "") -> Dictionary:
    if not completed(path, chapter.id):
        return {}
    var data = load(chapter.comic_path) if ResourceLoader.exists(chapter.comic_path) else null
    if not data or data.chapter_id != chapter.id:
        return {}
    var panels = data.branches.get(ending, data.panels)
    if not panels is Array or panels.size() < 3 or panels.size() > 5:
        return {}
    return {"panels": panels, "title": data.title, "next_chapter_id": data.next_chapter_id}

static func reader(tree: SceneTree, chapter: Resource, path: String, gallery := false) -> void:
    var record := ConfigFile.new()
    record.load(path)
    var data := comic(path, chapter, record.get_value("adventure", "ending", ""))
    if data.is_empty():
        tree.change_scene_to_file(MENU)
        return
    var reader_scene := load("res://scenes/story_comic.tscn") as PackedScene
    var page := reader_scene.instantiate()
    page.sequence = data
    page.destination = MENU
    if not gallery:
        for candidate in CHAPTERS:
            if String(candidate.id) == data.get("next_chapter_id", "") and unlocked(path, candidate):
                page.destination = candidate.scene_path
    tree.change_scene_to_node(page)
