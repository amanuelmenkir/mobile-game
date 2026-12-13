extends SceneTree

const LEVEL = preload("res://scenes/level_01.tscn")
const SAVE := "user://chapter_results_regression.cfg"
var failures := 0
var level

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

func press(point: Vector2, touch: bool) -> void:
    var scene := current_scene as Node2D
    var position := scene.get_global_transform_with_canvas() * point
    if touch:
        var event := InputEventScreenTouch.new()
        event.position = position
        event.pressed = true
        root.push_input(event, true)
    else:
        var event := InputEventMouseButton.new()
        event.position = position
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        root.push_input(event, true)

func step(ticks: int) -> void:
    for tick in ticks:
        level._process(1.0 / 60.0)

func collect_portrait(touch: bool) -> void:
    level.player.land(Vector2(148, 521), 0)
    press(Vector2(185, 479), touch)
    step(80)

func collect_seal(touch: bool) -> void:
    level.player.land(Vector2(689, 304), 1)
    press(Vector2(738, 264), touch)
    step(85)

func escape(touch: bool) -> void:
    level.player.land(Vector2(962, 304), 1)
    press(Vector2(970, 259), touch)
    step(85)
    level.player.land(Vector2(1060, 521), 0)
    press(Vector2(1085, 477), touch)
    var walking_out := false
    for tick in 130:
        step(1)
        if level.interaction.beat and level.interaction.beat.animation == &"walk":
            walking_out = true
            check(not level.chapter_results.visible, "exit walk precedes the results folio")
            break
    step(75)
    check(walking_out and level.completed and not level.assassin_visual.visible, "escape animation reaches the passage")

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = LEVEL.instantiate()
    root.add_child(level)
    current_scene = level
    level.set_process(false)
    var results = level.chapter_results
    results.save_path = SAVE
    var fixture := ConfigFile.new()
    fixture.set_value("hollow_gaol", "best_achievements", [&"escape", &"seal"])
    check(fixture.save(SAVE) == OK, "result test starts with an isolated legacy escape-star record")
    var notice = level.discoveries
    check(not notice.visible and not results.visible, "fresh scene does not show rewards or missing slots")
    collect_portrait(false)
    check(notice.current.id == &"secret" and notice.revealed.size() == 1 and not level.objective_item,
        "portrait reward shows only the committed portrait")
    notice.set_process(false)
    notice._process(0.85)
    check(notice.elapsed >= 0.73 and notice.visible, "reward reaches its gold-star settling stage")
    notice._process(2.3)
    check(not notice.visible and level.secrets == 1, "portrait reward disappears independently of inventory")
    collect_seal(true)
    check(notice.current.id == &"seal" and notice.revealed.size() == 2,
        "seal reward can display the earlier portrait beside it")
    escape(true)
    check(results.visible and results.earned == [&"seal", &"secret"] and results.treasures.size() == 2,
        "escape with both items earns two collectible stars and shows both treasures")
    results.reveal.pause()
    for index in 2:
        results.elapsed = 0.53 + 0.25 * index
        var visible_stars := 0
        for slot in 2:
            visible_stars += int(results.star_elapsed(slot) >= 0)
        check(visible_stars == index + 1, "star %d arrives in its own reveal beat" % (index + 1))

    press(Vector2(693, 490), false)
    check(not results.visible and not level.completed and level.assassin_visual.visible
        and level.collectibles.inventory.is_empty(), "mouse Replay clears the attempt and restores the assassin")
    collect_seal(false)
    escape(false)
    check(level.objectives.completed.has(&"escape") and not results.earned.has(&"escape"), "escape progresses the story without awarding a star")
    check(results.earned == [&"seal"] and results.treasures.size() == 1
        and results.treasures[0].id == &"seal", "portrait-free escape shows only the seal and its one earned star")
    var records := ConfigFile.new()
    check(records.load(SAVE) == OK and records.get_value("hollow_gaol", "best_achievements").size() == 2
        and records.get_value("hollow_gaol", "last_achievements").size() == 1
        and records.get_value("hollow_gaol", "last_treasures") == [&"seal"],
        "saved last result and best result remain distinct after replay")

    press(Vector2(693, 490), true)
    check(level.raccoon.visible and not level.raccoon.discovered, "Replay restores the hidden raccoon")
    var started: Vector2 = level.player.position()
    press(Vector2(660, 281), true)
    var raccoon = level.raccoon
    check(raccoon.reacting and not level.objectives.completed.has(&"raccoon")
        and not notice.visible and level.player.position() == started,
        "raccoon reacts immediately without moving the player or awarding early")
    var motion: Tween = raccoon.motion
    press(Vector2(660, 281), false)
    check(raccoon.motion == motion, "repeat taps cannot start a second scurry")
    motion.pause()
    motion.custom_step(0.24)
    check(raccoon.sprite.position.x < 0.0 and raccoon.visible, "raccoon scurries toward its cover")
    motion.custom_step(0.44)
    check(not raccoon.visible and notice.current.id == &"raccoon"
        and level.objectives.completed.has(&"raccoon") and level.collectibles.inventory.is_empty(),
        "finishing the scurry awards an optional discovery without changing inventory")
    check(level.tutorial.configuration.get_value("learned", "raccoon", false), "pet tutorial is retired separately")
    collect_portrait(true)
    collect_seal(false)
    escape(false)
    check(results.earned == [&"seal", &"secret", &"raccoon"]
        and results.treasures.size() == 3 and results.treasures[2].id == &"raccoon",
        "raccoon is represented in the chapter result with its own star")
    check(records.load(SAVE) == OK and records.get_value("hollow_gaol", "best_achievements").size() == 3,
        "raccoon star is saved with the chapter result")

    root.size = Vector2i(768, 432)
    await process_frame
    press(Vector2(861, 490), true)
    await scene_changed
    check(current_scene.name == &"Chapters", "touch Chapters reaches the real chapter selection scene")
    press(Vector2(823, 235), false)
    await scene_changed
    check(current_scene.name == &"TheHollowGaol" and not current_scene.completed,
        "selecting the available chapter starts a fresh attempt")
    quit(1 if failures else 0)

