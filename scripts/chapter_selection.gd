extends Node2D

const Adventure = preload("res://scripts/adventure.gd")
const Records = preload("res://scripts/chapter_records.gd")
const Paper = preload("res://assets/ui/caught_parchment.svg")
const Art = preload("res://scripts/reward_illustration.gd")
@export var chapter: Resource
var leaving := false
var pages: Array = []

func _ready() -> void:
    for item in Adventure.CHAPTERS:
        pages.append({
            "unlocked": Adventure.unlocked(Records.PATH, item),
            "finished": Adventure.completed(Records.PATH, item.id),
            "best": Records.best_count(Records.PATH, item.id, item.achievement_ids())
        })

func _draw() -> void:
    draw_rect(Rect2(0,0,1152,648), Color("303c40"))
    draw_texture_rect(Paper, Rect2(110,44,932,560), false)
    lettering(Vector2(182,105), "Shadowed Folklore", 42)
    lettering(Vector2(185,155), "Chapters", 25)
    for i in pages.size():
        var area := Rect2(172,184+i*95,808,88)
        draw_rect(area, Color("595e50") if pages[i].unlocked else Color("797567"))
        var item: Resource = Adventure.CHAPTERS[i]
        draw_texture_rect(item.vignette, Rect2(area.position + Vector2(8,8), Vector2(105,72)), false)
        lettering(area.position + Vector2(132,43), item.title, 24, Color("f4e5c8"))
        for star in item.achievements.size():
            Art.star(self, area.position + Vector2(146 + star*31,66), 11, star < pages[i].best)
        if pages[i].finished:
            lettering(area.position + Vector2(458,61), "Read comic", 21, Color("fff0cf"))
        lettering(area.position + Vector2(635,61), "Play" if pages[i].unlocked else "Locked", 23, Color("fff0cf"))
    lettering(Vector2(188,585), "The Moonlit Spire  ·  Upcoming", 22)

func lettering(at: Vector2, value: String, font_size: int, ink := Color("46392c")) -> void:
    draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        select(make_canvas_position_local(event.position))

func select(point: Vector2) -> void:
    if leaving:
        return
    for i in pages.size():
        if Rect2(172,184+i*95,808,88).has_point(point) and pages[i].unlocked:
            leaving = true
            if point.x >= 610 and point.x < 778 and pages[i].finished:
                Adventure.reader(get_tree(), Adventure.CHAPTERS[i], Records.PATH, true)
            else:
                get_tree().change_scene_to_file(Adventure.CHAPTERS[i].scene_path)
            return
