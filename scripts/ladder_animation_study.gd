extends Node2D

const Motion = preload("res://scripts/ladder_contact_motion.gd")
const Renderer = preload("res://scripts/ladder_actor_visual.gd")
const LADDER = preload("res://assets/environment/hollow_gaol/ladder.png")
const PAPER := Color("dfd4b4")
const UP := Rect2(860, 175, 160, 58)
const DOWN := Rect2(860, 249, 160, 58)
const PAUSE := Rect2(860, 323, 160, 58)
const GUIDES := Rect2(860, 397, 160, 58)
const ORIGIN := Vector2(590, 500)
const SCALE := 1.65
const BASE := Vector2(561, 521)

var motion := Motion.new()
var actor := Renderer.new()
var guides := false

func _ready() -> void:
    add_child(actor)
    actor.scale = Vector2.ONE * SCALE
    motion.seek(0.0)
    update_actor()

func _process(delta: float) -> void:
    if motion.playing:
        motion.advance(delta)
        update_actor()

func update_actor() -> void:
    actor.position = ORIGIN + (motion.root - BASE) * SCALE
    actor.present(motion)
    queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        tap(make_canvas_position_local(event.position))
    elif event is InputEventScreenTouch and event.pressed:
        tap(make_canvas_position_local(event.position))
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_UP: play(1)
            KEY_DOWN: play(-1)
            KEY_SPACE: motion.playing = not motion.playing
            KEY_LEFT: scrub(-1.0 / 30.0)
            KEY_RIGHT: scrub(1.0 / 30.0)
            KEY_G: guides = not guides
        queue_redraw()

func tap(point: Vector2) -> void:
    if UP.has_point(point):
        play(1)
    elif DOWN.has_point(point):
        play(-1)
    elif PAUSE.has_point(point):
        motion.playing = not motion.playing
    elif GUIDES.has_point(point):
        guides = not guides
    queue_redraw()

func play(travel_direction: int) -> void:
    if motion.playing:
        return
    var entry_y := motion.ground if travel_direction > 0 else motion.platform
    if not is_equal_approx(motion.root.y, entry_y):
        if travel_direction == motion.direction and motion.cursor < motion.duration():
            motion.playing = true
        return
    motion.begin(travel_direction)
    update_actor()

func scrub(delta: float) -> void:
    motion.playing = false
    motion.seek(motion.cursor + delta)
    update_actor()

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1152, 648), Color("293236"))
    var font := ThemeDB.fallback_font
    draw_string(font, Vector2(82, 101), "Ladder study", HORIZONTAL_ALIGNMENT_LEFT, -1, 37, PAPER)
    draw_string(font, Vector2(84, 137), "Assassin · contact and weight transfer", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PAPER)
    draw_string(font, Vector2(84, 575), "↑ / ↓  Travel     Space  Pause     ← / →  Step     G  Contacts", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, PAPER)
    button(UP, "Climb")
    button(DOWN, "Slide down")
    button(PAUSE, "Pause" if motion.playing else "Resume")
    button(GUIDES, "Hide contacts" if guides else "Show contacts")
    draw_set_transform(ORIGIN - BASE * SCALE, 0.0, Vector2.ONE * SCALE)
    draw_line(Vector2(454,521), Vector2(679,521), Color("887960"), 4.0, true)
    draw_line(Vector2(550,304), Vector2(652,304), Color("887960"), 4.0, true)
    draw_texture(LADDER, Vector2(535,304))
    if guides:
        for index in motion.points.size():
            draw_circle(motion.anchors[index], 2.9, Color("b9a075"), false, 0.9, true)
            draw_circle(motion.points[index], 1.7, Color("e6cf94") if motion.planted[index] else Color("94aba0"), true, -1.0, true)

func button(area: Rect2, text: String) -> void:
    draw_rect(area, Color("464b42"))
    draw_rect(area.grow(-3), Color("8e8062"), false)
    draw_string(ThemeDB.fallback_font, area.position + Vector2(0,37), text,
        HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 20, PAPER)
