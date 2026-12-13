extends SceneTree
## Checks visual states on puzzle actions and restart.
const LEVEL = preload("res://scenes/level_01.tscn")
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        push_error(label)
        failures += 1

func run() -> void:
    var level = LEVEL.instantiate()
    root.add_child(level)
    level.set_process(false)
    var art = level.world_art
    check(art.seal.visible and art.gate_bars.visible and not art.gate_raised.visible, "initial art shows seal and closed gate")
    var bell_anchor: Vector2 = art.bell.position
    art._process(0.4)
    check(not is_zero_approx(art.bell.rotation) and art.bell.position == bell_anchor,
        "idle bell sways around its rope pivot")
    level.request_action("bell", 0)
    art.target_motion.pause()
    art.target_motion.custom_step(0.1)
    check(art.bell.self_modulate.r > 1.0 and art.curtain_open.self_modulate == Color.WHITE,
        "target feedback highlights just the selected prop")
    art.target_motion.custom_step(0.33)
    check(art.bell.self_modulate == Color.WHITE and art.bell.position == bell_anchor,
        "target feedback clears without moving the prop")
    level.on_interaction_contact(&"bell", &"bell")
    art.bell_motion.pause()
    art.bell_motion.custom_step(0.10)
    check(absf(art.bell.rotation) > 0.01, "bell action animates the suspended bell")
    level.on_interaction_contact(&"hide", &"curtain")
    art.curtain_motion.pause()
    art.curtain_motion.custom_step(0.22)
    level.update_world_art()
    check(art.curtain_closed.visible and not art.curtain_open.visible, "hiding changes the curtain")
    level.player.hidden = false
    level.player.land(Vector2(719,304),1)
    level.request_action("seal",1)
    for frame in range(64):
        level._process(1.0 / 60.0)
    level.on_interaction_contact(&"winch", &"winch")
    art.gate_motion.pause()
    art.gate_motion.custom_step(0.55)
    level.update_world_art()
    check(not art.seal.visible and art.gate_raised.visible and not art.gate_bars.visible, "seal collection and gate opening change distinct sprites")
    check(art.lever.rotation_degrees > 0, "winch reflects puzzle progress")
    level.restart()
    check(art.bell.rotation == 0 and art.curtain_open.visible and not art.curtain_closed.visible, "reset clears bell and curtain presentation")
    art.gate_motion.pause()
    art.gate_motion.custom_step(0.41)
    check(art.seal.visible and art.gate_bars.visible and not art.gate_raised.visible and is_zero_approx(art.lever.rotation), "reset restores collectible and gate art")
    check(art.get_node("Foreground").z_index < level.overlay.z_index, "foreground stays below HUD")
    quit(1 if failures else 0)

