extends Node2D

const Event = preload("res://scripts/discovery_event.gd")
const Art = preload("res://scripts/reward_illustration.gd")
const PAPER = preload("res://assets/ui/caught_parchment.svg")
const INK := Color("392d24")
const ENTER := 0.23
const EXIT := 0.42
const FRAME := Rect2(682, 75, 396, 82)
const REWARD_END := 1078.0

signal presented(id: StringName)

@export var events: Array[Event] = []
var current: Event
var waiting: Array[Event] = []
var seen: Dictionary[StringName, bool] = {}
var elapsed := 0.0
var revealed: Array[Event] = []

func _ready() -> void:
    hide()
    set_process(false)

func announce(id: StringName) -> void:
    if seen.has(id):
        return
    for event in events:
        if event.id == id:
            seen[id] = true
            if current:
                enqueue(event)
            else:
                present(event)
            return

func enqueue(event: Event) -> void:
    for index in waiting.size():
        if event.priority > waiting[index].priority:
            waiting.insert(index, event)
            return
    waiting.append(event)

func present(event: Event) -> void:
    current = event
    if event.treasure:
        revealed.append(event)
    elapsed = 0.0
    show()
    set_process(true)
    animate_card()
    presented.emit(event.id)

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= current.duration:
        if waiting.is_empty():
            dismiss()
        else:
            present(waiting.pop_front())
        return
    animate_card()

func animate_card() -> void:
    var entry := smoothstep(0.0, ENTER, elapsed)
    var exit := smoothstep(0.0, EXIT, current.duration - elapsed)
    modulate.a = entry * exit
    position.y = lerpf(-11.0, 0.0, entry) - 4.0 * (1.0 - exit) if current.motion == Event.Motion.LIFT else 0.0
    queue_redraw()

func dismiss() -> void:
    waiting.clear()
    current = null
    hide()
    set_process(false)
    queue_redraw()

func reset() -> void:
    dismiss()
    seen.clear()
    revealed.clear()

func _draw() -> void:
    if not current:
        return
    if current.treasure:
        draw_reward()
        return
    var at := FRAME.position
    draw_texture_rect(PAPER, FRAME, false)
    if current.icon:
        var dimensions := current.icon.get_size()
        var size := dimensions * (44.0 / maxf(dimensions.x, dimensions.y))
        draw_texture_rect(current.icon, Rect2(at + Vector2(39, 41) - size / 2.0, size), false)
    var x := 73.0 if current.icon else 24.0
    var font := ThemeDB.fallback_font
    if not current.title.is_empty():
        draw_string(font, at + Vector2(x, 34), current.title, HORIZONTAL_ALIGNMENT_LEFT, FRAME.size.x - x - 16, 21, INK)
    var baseline := 57.0 if not current.title.is_empty() else 46.0
    draw_string(font, at + Vector2(x, baseline), current.message,
        HORIZONTAL_ALIGNMENT_LEFT, FRAME.size.x - x - 16, 17, INK)


func draw_reward() -> void:
    var recent: Array[Event] = revealed.slice(-3)
    var width := 246.0 + 64.0 * recent.size()
    var card := Rect2(REWARD_END - width, 78, width, 106)
    draw_texture_rect(PAPER, card, false)
    var origin := card.position + Vector2(14, 11)
    for index in recent.size():
        var event: Event = recent[index]
        var area := Rect2(origin + Vector2(index * 64, 0), Vector2(57, 84))
        var arrival := smoothstep(0.12, 0.50, elapsed) if event == current else 1.0
        var stamp := smoothstep(0.48, 0.67, elapsed) if event == current else 1.0
        var settle := smoothstep(0.67, 0.85, elapsed) if event == current else 1.0
        Art.mount(self, area)
        Art.icon(self, event.icon, area.position + Vector2(28 + 7 * (1.0 - arrival), 28 - 15 * (1.0 - arrival)),
            48 * (0.82 + 0.18 * arrival), arrival)
        if stamp > 0.0:
            Art.star(self, area.position + Vector2(28, 65), 13 * (0.55 + 0.60 * stamp - 0.15 * settle), true,
                -0.26 * (1.0 - stamp), stamp)
    var label_at := origin + Vector2(recent.size() * 64 + 7, 34)
    var text_width := card.end.x - label_at.x - 11
    var font := ThemeDB.fallback_font
    draw_string(font, label_at, current.title, HORIZONTAL_ALIGNMENT_LEFT, text_width, 20, INK)
    if not current.message.is_empty():
        draw_string(font, label_at + Vector2(0, 23), current.message, HORIZONTAL_ALIGNMENT_LEFT, text_width, 14, INK)

func collected_items(progression: Dictionary) -> Array[Event]:
    var items: Array[Event] = []
    for event in events:
        if event.treasure and progression.has(event.id):
            items.append(event)
    return items

