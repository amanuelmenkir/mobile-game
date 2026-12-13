extends Node2D

const Chapter = preload("res://scripts/chapter_definition.gd")
const Event = preload("res://scripts/discovery_event.gd")
const Records = preload("res://scripts/chapter_records.gd")
const Art = preload("res://scripts/reward_illustration.gd")
const PAPER = preload("res://assets/ui/caught_parchment.svg")
const INK := Color("372c27")
const PAGE := Rect2(162, 96, 828, 456)
const REPLAY := Rect2(624, 460, 146, 62)
const CHAPTERS := Rect2(790, 460, 152, 62)
const INTRO := 0.32
const STAR_START := 0.48
const STAR_GAP := 0.25

@export var chapter: Chapter
@export var save_path := Records.PATH
@export_file("*.tscn") var chapters_path: String
var earned: Array[StringName] = []
var treasures: Array[Event] = []
const Adventure = preload("res://scripts/adventure.gd")
var replaying := false
var best := 0
var elapsed := 0.0:
    set(value):
        elapsed = value
        modulate.a = smoothstep(0.0, INTRO, elapsed)
        queue_redraw()
var reveal: Tween

func present(progress: Dictionary, loot: Array[Event]) -> void:
    if visible:
        return
    replaying = Adventure.completed(save_path, chapter.id)
    clear()
    treasures = loot
    for achievement in chapter.achievements:
        if progress.has(achievement.progression_id):
            earned.append(achievement.progression_id)
    var ids: Array[StringName] = []
    for item in treasures:
        ids.append(item.id)
    var result := Records.record(save_path, chapter.id, earned, ids, chapter.achievement_ids(), chapter.ability_unlocks)
    if result != OK:
        push_warning("Could not save chapter results: " + error_string(result))
    best = Records.best_count(save_path, chapter.id, chapter.achievement_ids())
    show()
    reveal = create_tween()
    reveal.tween_property(self, "elapsed", STAR_START + chapter.achievements.size() * STAR_GAP + 0.9,
        STAR_START + chapter.achievements.size() * STAR_GAP + 0.9)

func clear() -> void:
    if reveal and reveal.is_valid():
        reveal.kill()
    earned.clear()
    treasures = []
    elapsed = 0.0
    hide()

func action_at(point: Vector2) -> StringName:
    if not visible:
        return &""
    var local := point - Vector2(0, entrance_offset())
    if button_area(0).has_point(local):
        return &"replay"
    if replaying and button_area(1).has_point(local):
        return &"chapters"
    if button_area(2).has_point(local):
        return &"comic"
    return &""

func button_area(index: int) -> Rect2:
    if not replaying:
        return REPLAY if index == 0 else CHAPTERS
    return Rect2([615, 845, 725][index], 460, [104, 112, 113][index], 62)

func entrance_offset() -> float:
    return 19.0 * (1.0 - smoothstep(0.0, INTRO, elapsed))

func star_elapsed(index: int) -> float:
    var earned_before := 0
    for previous in index:
        if earned.has(chapter.achievements[previous].progression_id):
            earned_before += 1
    return elapsed - STAR_START - earned_before * STAR_GAP

func _draw() -> void:
    if not visible or not chapter:
        return
    var entry := smoothstep(0.0, INTRO, elapsed)
    draw_rect(Rect2(0, 0, 1152, 648), Color(0.09, 0.11, 0.14, 0.68 * entry))
    draw_set_transform(Vector2(0, entrance_offset()))
    draw_texture_rect(PAPER, PAGE, false)
    draw_line(Vector2(587, 131), Vector2(587, 521), Color("a98c66"), 1.0, true)
    draw_line(Vector2(592, 155), Vector2(592, 507), Color("efdab1"), 1.0, true)
    draw_texture_rect(chapter.vignette, Rect2(197, 255, 357, 256), false)
    text_at(chapter.title, Vector2(215, 156), 20, Color("755937"))
    text_at(chapter.heading, Vector2(213, 210), 39, INK)
    text_at(chapter.epilogue, Vector2(214, 240), 18, INK)

    var steps := maxf(1.0, float(chapter.achievements.size()))
    var spacing := minf(75.0, 291.0 / steps)
    for index in chapter.achievements.size():
        var center := Vector2(785 + (index - (steps - 1.0) * 0.5) * spacing, 187)
        var settled := earned.has(chapter.achievements[index].progression_id) and star_elapsed(index) >= 0.0
        Art.star(self, center, minf(30.0, spacing * 0.43), false)
        if settled:
            var age := star_elapsed(index)
            var arrival := smoothstep(0.0, 0.19, age)
            var relax := smoothstep(0.18, 0.34, age)
            Art.star(self, center, minf(30.0, spacing * 0.43) * (0.57 + 0.5 * arrival - 0.07 * relax),
                true, -0.22 * (1.0 - arrival), arrival)
    if elapsed >= STAR_START:
        var star_count := 0
        for index in chapter.achievements.size():
            if earned.has(chapter.achievements[index].progression_id) and star_elapsed(index) >= 0.0:
                star_count += 1
        var rating := "%d / %d stars" % [star_count, chapter.achievements.size()]
        if best > earned.size():
            rating += "    Best %d" % best
        draw_string(ThemeDB.fallback_font, Vector2(625, 239), rating,
            HORIZONTAL_ALIGNMENT_CENTER, 320, 17, Color("755937"))
    draw_line(Vector2(631, 255), Vector2(940, 255), Color("a98c66"), 1.0, true)
    text_at("What you found", Vector2(624, 293), 22, INK)
    var icons: Array[Texture2D] = []
    for treasure in treasures:
        icons.append(treasure.icon)
    var columns := mini(4, icons.size())
    var rows := ceili(icons.size() / float(maxi(1, columns)))
    var pitch := minf(65.0, 124.0 / maxf(1.0, rows))
    for index in icons.size():
        var area := Rect2(624 + (index % columns) * 80, 313 + (index / columns) * pitch, 69, pitch - 4)
        var arrival := smoothstep(0.0, 0.24, elapsed - 0.82 - index * 0.13)
        Art.mount(self, area)
        Art.icon(self, icons[index], area.get_center() + Vector2(0, 8 * (1.0 - arrival)), minf(46.0, area.size.y - 8), arrival)
    button(button_area(0), "Replay", Color("454f42"))
    if replaying:
        button(button_area(1), "Chapters", Color("584537"))
    button(button_area(2), "Continue", Color("454f42"))

func text_at(value: String, at: Vector2, size: int, ink: Color) -> void:
    draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)

func button(area: Rect2, title: String, pigment: Color) -> void:
    draw_rect(area, pigment)
    draw_rect(area.grow(-4), Color("ad9370"), false, 1.0)
    draw_string(ThemeDB.fallback_font, area.position + Vector2(0, 39), title,
        HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 19 if area.size.x < 120 else 23, Color("efddba"))
