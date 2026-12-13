extends Control

var sequence := {}
var destination := "res://scenes/chapter_selection.tscn"
var index := 0
var leaving := false
var fade: Tween

func _ready() -> void:
    $Back.pressed.connect(turn.bind(-1))
    $Next.pressed.connect(turn.bind(1))
    $Skip.pressed.connect(finish)
    $Page.pressed.connect(turn.bind(1))
    if sequence.is_empty():
        finish.call_deferred()
        return
    display_panel()

func turn(direction: int) -> void:
    if index + direction >= sequence.panels.size():
        finish()
        return
    index = maxi(0, index + direction)
    display_panel()

func display_panel() -> void:
    var panel: Dictionary = sequence.panels[index]
    $Illustration.texture = panel.get("illustration")
    $Fallback.visible = $Illustration.texture == null
    $Fallback.text = "Storyboard sketch pending"
    $Caption.text = panel.caption
    $Progress.text = "%s     %d / %d" % [sequence.title, index + 1, sequence.panels.size()]
    $Back.disabled = index == 0
    $Next.text = "Continue" if index == sequence.panels.size() - 1 else "Next  ›"
    if fade:
        fade.kill()
    $Illustration.modulate.a = 0.65
    fade = create_tween()
    fade.tween_property($Illustration, "modulate:a", 1.0, 0.18)

func finish() -> void:
    if leaving:
        return
    leaving = true
    get_tree().change_scene_to_file(destination)

func _input(event: InputEvent) -> void:
    if leaving or sequence.is_empty() or not event is InputEventScreenTouch or not event.pressed:
        return
    for button in [$Back, $Skip, $Next, $Page]:
        if Rect2(Vector2.ZERO, button.size).has_point(button.make_canvas_position_local(event.position)):
            get_viewport().set_input_as_handled()
            if not button.disabled:
                button.pressed.emit()
            return
