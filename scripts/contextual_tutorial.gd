extends Node2D

const Step = preload("res://scripts/tutorial_step.gd")
const SETTINGS := Rect2(811, 6, 110, 53)
const TOGGLE := Rect2(335, 244, 482, 60)
const REPLAY := Rect2(335, 315, 482, 60)
const CLOSE := Rect2(335, 386, 482, 60)
const PROMPT := Rect2(72, 565, 1008, 48)
const DISMISS := Rect2(1018, 565, 62, 48)
const PAPER := Color("dfcca4")
const INK := Color("352d28")
const PARCHMENT = preload("res://assets/ui/caught_parchment.svg")

@export var steps: Array[Step] = []
@export var save_path := "user://tutorial.cfg"
var configuration := ConfigFile.new()
var enabled := true
var settings_open := false
var active: Step
var queued: Step
var remaining := 0.0
var suspended := false

func _ready() -> void:
    configuration.load(save_path)
    enabled = configuration.get_value("settings", "hints_enabled", true)
    offer(&"walk")

func offer(id: StringName) -> void:
    if suspended or not enabled or retired(id):
        return
    for step in steps:
        if step.id == id:
            if active:
                queued = step
            else:
                show_step(step)
            return

func retired(id: StringName) -> bool:
    return configuration.has_section_key("seen", String(id)) or configuration.has_section_key("learned", String(id))

func learn(id: StringName) -> void:
    if not configuration.has_section_key("learned", String(id)):
        configuration.set_value("learned", String(id), true)
        save()
    if queued and queued.id == id:
        queued = null
    if active and active.id == id:
        dismiss()

func show_step(step: Step) -> void:
    active = step
    remaining = 6.0
    configuration.set_value("seen", String(step.id), true)
    save()
    queue_redraw()

func dismiss() -> void:
    active = null
    if queued and not suspended and enabled:
        var next := queued
        queued = null
        if not retired(next.id):
            show_step(next)
    queue_redraw()

func suspend() -> void:
    suspended = true
    settings_open = false
    queued = null
    dismiss()

func resume() -> void:
    suspended = false
    queue_redraw()

func save() -> void:
    var result := configuration.save(save_path)
    if result != OK:
        push_warning("Could not save tutorial settings: %s" % error_string(result))

func _process(delta: float) -> void:
    if active and not settings_open:
        remaining -= delta
        if remaining <= 0.0:
            dismiss()

func handle_tap(point: Vector2) -> bool:
    if SETTINGS.has_point(point):
        settings_open = not settings_open
        queue_redraw()
        return true
    if settings_open:
        if TOGGLE.has_point(point):
            enabled = not enabled
            configuration.set_value("settings", "hints_enabled", enabled)
            if not enabled:
                queued = null
                dismiss()
            save()
            if enabled:
                offer(&"walk")
        elif REPLAY.has_point(point):
            for section in ["seen", "learned"]:
                if configuration.has_section(section):
                    configuration.erase_section(section)
            enabled = true
            configuration.set_value("settings", "hints_enabled", true)
            queued = null
            settings_open = false
            dismiss()
            save()
            offer(&"walk")
        elif CLOSE.has_point(point):
            settings_open = false
        else:
            settings_open = false
            queue_redraw()
            return false
        queue_redraw()
        return true
    if active and DISMISS.has_point(point):
        dismiss()
        return true
    return false

func paint_panel(area: Rect2, text: String, ink: Color, ground: Color, size := 19) -> void:
    draw_rect(area, ground)
    draw_rect(area.grow(-2), ink, false, 1.0)
    draw_string(ThemeDB.fallback_font, area.position + Vector2(15, (area.size.y + size) * 0.5 - 4),
        text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)

func _draw() -> void:
    if suspended:
        return
    paint_panel(SETTINGS, "Settings", PAPER, Color("403832"), 17)
    if active:
        draw_texture_rect(PARCHMENT, PROMPT, false)
        var text_x := 18.0
        if active.illustration:
            var dimensions := active.illustration.get_size()
            var size := dimensions * (34.0 / maxf(dimensions.x, dimensions.y))
            draw_texture_rect(active.illustration, Rect2(PROMPT.position + Vector2(29,24) - size * 0.5, size), false)
            text_x = 56.0
        draw_string(ThemeDB.fallback_font, PROMPT.position + Vector2(text_x, 31), active.prompt,
            HORIZONTAL_ALIGNMENT_LEFT, DISMISS.position.x - PROMPT.position.x - text_x - 10, 20, INK)
        draw_line(DISMISS.position + Vector2(0,8), DISMISS.position + Vector2(0,40), Color("9b8061"), 1.0)
        draw_string(ThemeDB.fallback_font, DISMISS.position + Vector2(24,32), "×",
            HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
    if settings_open:
        var panel := Rect2(312, 174, 528, 292)
        draw_rect(panel, PAPER)
        draw_rect(panel.grow(-5), Color("806c52"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(337, 221), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, INK)
        paint_panel(TOGGLE, "Tutorial guidance   " + ("On" if enabled else "Off"), INK, Color("c6ad82"))
        paint_panel(REPLAY, "Replay tutorial guidance", INK, Color("c6ad82"))
        paint_panel(CLOSE, "Close", INK, Color("c6ad82"))
