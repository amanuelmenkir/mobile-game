extends SceneTree

const LEVEL = preload("res://scenes/level_01.tscn")
const EnemyDialogue = preload("res://scripts/enemy_dialogue.gd")
const GAOLER = preload("res://data/enemies/gaoler_dialogue.tres")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, scenario: String) -> void:
    if ok:
        print("PASS ", scenario)
    else:
        push_error(scenario)
        failures += 1

func run() -> void:
    root.size = Vector2i(1152, 648)
    var level = LEVEL.instantiate()
    root.add_child(level)
    level.set_process(false)
    var view = level.defeat_dialogue

    var previous := ""
    for encounter in range(4):
        level.player.x = 895.0
        level.player.target_x = 895.0
        for frame in range(110):
            level._process(1.0 / 60.0)
        var selected: String = level.capture_line
        check(GAOLER.capture_dialogue.has(selected) and selected != previous, "capture %d selects a gaoler line distinct from the previous one" % (encounter + 1))
        check(not view.visible and view.quote.text.is_empty(), "capture dialogue stays offscreen before collapse is complete")
        await create_timer(1.6).timeout
        check(view.visible and view.speaker.text == "Gaoler" and view.quote.text.contains(selected), "completed defeat presents the gaoler and selected line")
        check(Rect2(72, 42, 1008, 564).encloses(view.parchment.get_global_rect()), "parchment stays inside the logical safe inset")
        await create_timer(0.2).timeout
        check(view.quote.text.contains(selected) and level.capture_line == selected, "visible dialogue stays stable")
        var retry := InputEventMouseButton.new()
        retry.position = view.retry.get_global_rect().get_center()
        retry.button_index = MOUSE_BUTTON_LEFT
        retry.pressed = true
        root.push_input(retry, true)
        check(not view.visible and view.quote.text.is_empty() and level.capture_line.is_empty() and level.attempts == 0, "Retry clears onscreen dialogue and capture state")
        previous = selected

    var future := EnemyDialogue.new()
    future.enemy_id = &"watchkeeper"
    future.display_name = "Watchkeeper"
    future.defeat_dialogue = PackedStringArray(["Mind the stairs, next time."])
    level.guard.dialogue = future
    level.begin_capture()
    await create_timer(1.6).timeout
    check(view.visible and view.speaker.text == "Watchkeeper" and view.quote.text.contains("Mind the stairs, next time."), "another enemy uses the same panel with optional defeat fallback")
    quit(1 if failures else 0)
