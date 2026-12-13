extends SceneTree

const LEVEL = preload("res://scenes/level_01.tscn")
const SAVE := "user://tutorial_regression.cfg"
var failures := 0
var level

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, label: String) -> void:
    if condition:
        print("PASS ", label)
    else:
        failures += 1
        push_error(label)

func tap(point: Vector2, touch := false) -> void:
    var screen: Vector2 = level.get_global_transform_with_canvas() * point
    if touch:
        var event := InputEventScreenTouch.new()
        event.pressed = true
        event.position = screen
        root.push_input(event, true)
    else:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        event.position = screen
        root.push_input(event, true)

func advance(count: int) -> void:
    for tick in count:
        level._process(1.0 / 60.0)

func spawn() -> void:
    level = LEVEL.instantiate()
    level.get_node("Tutorial").save_path = SAVE
    root.add_child(level)
    level.set_process(false)
    level.chapter_results.save_path = "user://objective_tutorial_playthrough_results_test.cfg"
    level.tutorial.set_process(false)
    level.world_art.set_process(false)

func run() -> void:
    var initial := ConfigFile.new()
    initial.set_value("settings", "hints_enabled", true)
    check(initial.save(SAVE) == OK, "tutorial test starts with an isolated settings file")
    root.size = Vector2i(1152, 648)
    spawn()
    var tutorial = level.tutorial
    var state = level.objectives
    var art = level.world_art
    var notice = level.discoveries
    notice.set_process(false)
    var cards: Array[StringName] = []
    notice.presented.connect(func(id: StringName): cards.append(id))
    var updates: Array[StringName] = []
    state.changed.connect(func(id: StringName): updates.append(id))
    check(state.completed.is_empty() and not level.has_node("ObjectiveTracker")
        and not notice.visible and level.message.is_empty(), "fresh HUD reveals no objectives or collectibles")
    check(state.definitions[1].optional, "portrait is optional in underlying progression")
    check(tutorial.active and tutorial.active.id == &"walk", "fresh tutorial starts with walking")
    tap(Vector2(1042, 587), true)
    check(not tutorial.active, "touch dismisses the tutorial")
    tap(Vector2(143, 570))
    advance(24)
    check(level.player.x > 98 and tutorial.active and tutorial.active.id == &"interact",
        "walking works while a contextual prompt is visible")
    check(tutorial.configuration.get_value("learned", "walk", false),
        "walking retires its lesson separately from level progress")
    tutorial.dismiss()
    tap(Vector2(143, 570), true)
    check(not tutorial.active, "a seen lesson is not repeated")

    tap(Vector2(185, 479), true)
    for tick in 100:
        advance(1)
        if level.item_handling.carrying():
            break
    check(level.item_handling.carrying() and state.completed.is_empty() and not notice.visible, "portrait stays undisclosed until inventory commit")
    advance(60)
    check(state.completed.has(&"secret") and not level.item_handling.has_item() and updates == [&"secret"],
        "portrait commits to the satchel exactly once")
    check(cards == [&"secret"] and notice.current.id == &"secret", "portrait opens one illustrated discovery card")
    notice.set_process(false)
    notice._process(2.8)
    check(notice.visible and notice.modulate.a < 1.0, "card fades near the end of its display window")
    notice._process(0.3)
    check(not notice.visible and level.secrets == 1, "card expires while the portrait stays in inventory")
    tap(Vector2(185, 479))
    advance(10)
    check(updates == [&"secret"] and cards == [&"secret"] and not notice.visible, "duplicate pickup does not repeat discovery feedback")

    level.player.land(Vector2(719, 304), 1)
    tap(Vector2(738, 264))
    advance(68)
    check(state.completed.has(&"seal") and updates == [&"secret", &"seal"] and cards == [&"secret", &"seal"],
        "seal discovery appears after closing the satchel")
    notice.set_process(false)
    notice._process(0.3)
    check(notice.visible and notice.modulate.a == 1.0, "seal card reaches readable opacity")
    tap(Vector2(742, 110), true)
    check(level.player.target_x == 742.0, "touch passes through the displayed card")
    level.player.land(Vector2(968, 304), 1)
    tap(Vector2(970, 259), true)
    advance(85)
    check(tutorial.active and tutorial.active.id == &"escape",
        "opening the gate introduces the immediate escape route")
    art.gate_motion.pause()
    art.gate_motion.custom_step(0.22)
    check(level.portcullis_open and art.lift_height > 0.0 and art.lift_height < 92.0 and art.drive.position == Vector2(968, 266),
        "bar travel drives the winch assembly from its mounted pivot")
    art.gate_motion.custom_step(0.4)
    check(state.completed.has(&"gate_open") and notice.waiting.size() == 1 and notice.waiting[0].id == &"gate_open",
        "gate opening queues its temporary milestone behind the seal")
    notice.announce(&"gate_open")
    notice._process(2.8)
    check(cards == [&"secret", &"seal", &"gate_open"] and notice.waiting.is_empty(),
        "queued milestone is presented once when the first card expires")
    notice.set_process(false)
    notice._process(2.7)
    check(not notice.visible and level.objective_item and level.portcullis_open,
        "the milestone fades while the seal and open gate remain")
    level.player.land(Vector2(1083, 521), 0)
    tap(Vector2(1085, 477), true)
    advance(85)
    check(level.completed and state.completed.has(&"escape") and updates == [&"secret", &"seal", &"gate_open", &"escape"]
        and tutorial.configuration.get_value("learned", "escape", false)
        and tutorial.suspended and not notice.visible, "escape completes the last objective and shows victory")
    tap(Vector2(697, 491), true)
    check(not level.completed and state.completed.is_empty() and not notice.visible and notice.seen.is_empty() and not tutorial.active, "replay clears discovery state and keeps tutorial history")
    art.gate_motion.pause()
    art.gate_motion.custom_step(0.15)
    check(not level.portcullis_open and art.lift_height > 0.0 and art.lift_height < 92.0,
        "gate closes visually while gameplay already reads the reset state")
    art.gate_motion.custom_step(0.3)
    check(art.lift_height == 0.0 and not art.gate_bars.region_enabled, "gate settles fully closed")
    var blocked: Array[Rect2] = level.vision_blockers()
    var position: Vector2 = level.player.position()
    var candle: Sprite2D = art.ambience.candles.get_child(0)
    var initial_flame := candle.texture
    art.ambience.sample(18.4)
    check(candle.texture != initial_flame and art.ambience.rat.visible and not is_zero_approx(art.ambience.cloth.skew),
        "flame, cloth and rat sample their separate presentation layers")
    check(level.vision_blockers() == blocked and level.player.position() == position,
        "ambient sampling leaves blockers and navigation anchors intact")

    root.size = Vector2i(768, 432)
    await process_frame
    tap(Vector2(863, 35), true)
    check(tutorial.settings_open, "settings respond to simulated touch at 768 x 432")
    tap(Vector2(450, 270), true)
    check(not tutorial.enabled, "settings disable guidance")
    level.free()
    spawn()
    tutorial = level.tutorial
    check(not tutorial.enabled and not tutorial.active, "guidance preference persists across fresh level instances")
    check(tutorial.configuration.get_value("learned", "walk", false)
        and tutorial.configuration.get_value("learned", "escape", false), "practiced lessons persist across fresh level instances")
    tap(Vector2(863, 35))
    tap(Vector2(455, 345))
    check(tutorial.enabled and tutorial.active and tutorial.active.id == &"walk", "replay setting explicitly restores the introductory lesson")
    check(not tutorial.configuration.has_section("learned"), "replaying guidance clears practiced lessons")
    tap(Vector2(980, 30))
    check(level.message.begins_with("Hint") and not level.message.to_lower().contains("seal")
        and not level.message.to_lower().contains("portrait"), "help gives controls without advance collectible spoilers")
    level.begin_capture()
    check(tutorial.suspended and not tutorial.active, "capture suppresses tutorial presentation")
    notice = level.discoveries
    notice.reset()
    notice.announce(&"seal")
    notice.announce(&"secret")
    notice.announce(&"gate_open")
    check(notice.current.id == &"seal" and notice.waiting[0].id == &"gate_open"
        and notice.waiting[1].id == &"secret", "queued cards honor priority without interrupting the active card")
    level.restart()
    check(not notice.visible and notice.waiting.is_empty() and notice.seen.is_empty(), "reset clears active and queued notices")
    quit(1 if failures else 0)

