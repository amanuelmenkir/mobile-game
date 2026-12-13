extends SceneTree
const Level = preload("res://scenes/level_01.tscn")
const STEP := 1.0 / 60.0
var level
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, scenario: String) -> void:
    if condition:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func tap(point: Vector2, touch: bool) -> void:
    if touch:
        var event := InputEventScreenTouch.new()
        event.position = point
        event.pressed = true
        root.push_input(event, true)
    else:
        var event := InputEventMouseButton.new()
        event.position = point
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = true
        root.push_input(event, true)

func advance() -> void:
    level._process(STEP)

func place() -> void:
    level.player.land(Vector2(689,304),1)

func wait_for_pose(clip: StringName, cel: int) -> bool:
    for frame in range(130):
        advance()
        var sprite: AnimatedSprite2D = level.assassin_visual.sprite
        if sprite.animation == clip and sprite.frame == cel:
            return true
    return false

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    var rig = level.item_handling
    for touch in [false, true]:
        level.restart()
        place()
        var item_center: Vector2 = level.world_art.seal.global_position + level.world_art.seal.texture.get_size() * 0.5
        tap(Vector2(738,264), touch)
        check(wait_for_pose(&"seal_reach",2) and level.player.position() == Vector2(719,304), "reaches the shelf-facing approach anchor")
        check(level.world_art.seal.visible and not rig.carrying() and not level.objective_item, "reach leaves the seal in the niche")
        tap(Vector2(630,315), touch)
        advance()
        check(not level.interaction.recipe and level.world_art.seal.visible, "retarget before touching the seal cancels safely")
        tap(Vector2(738,264), touch)
        check(wait_for_pose(&"seal_reach",3), "grip cel plays via %s" % ("touch" if touch else "mouse"))
        check(rig.carrying() and not level.world_art.seal.visible and not level.objective_item, "grip transfers the item without updating inventory")
        check(rig.laid_item.global_position.distance_to(item_center) < 0.1, "niche and hand align at the transfer without a jump")
        tap(Vector2(738,264), touch)
        check(not level.has_queued_move, "extra taps on the seal cannot queue a duplicate pickup")
        check(wait_for_pose(&"seal_open",5) and rig.flap.scale.y < 0.0 and rig.carrying(), "free hand opens the flap while the other hand carries the seal")
        check(rig.laid_item.position == rig.profile.grip_offset and rig.laid_item.get_parent() == rig.hand_attachment, "the seal is parented to the registered hand")
        check(wait_for_pose(&"seal_stow",4) and rig.front.get_index() > rig.hand_attachment.get_index(), "seal enters behind the pouch front")
        check(rig.laid_item.global_position.y > rig.satchel_opening.global_position.y and not level.objective_item, "partway insertion is still uncommitted")
        check(wait_for_pose(&"seal_stow",5) and not rig.carrying() and rig.has_item() and not level.objective_item and not level.world_art.seal.visible, "the inserted seal stays obscured and pending until closure")
        check(wait_for_pose(&"seal_close",4) and is_equal_approx(rig.flap.scale.y,1.0) and level.objective_item and not rig.has_item(), "the closed flap commits inventory exactly once")
        for frame in range(16):
            advance()
        check(not rig.visible and level.objective_item and not level.world_art.seal.visible, "the settled character uses its painted closed satchel")
        tap(Vector2(738,264), touch)
        advance()
        check(not level.interaction.recipe and level.message.contains("empty"), "the collected seal cannot be picked up again")

    level.restart()
    place()
    tap(Vector2(738,264), false)
    check(wait_for_pose(&"seal_open",4) and rig.carrying(), "reached a precommit hold before simulated capture")
    level.begin_capture()
    check(not rig.carrying() and not level.objective_item and level.world_art.seal.visible, "ending the interaction before stow returns the item to the world")
    await create_timer(1.75).timeout
    check(level.defeat_dialogue.visible, "defeat completes after interrupting item handling")
    tap(level.defeat_dialogue.retry.get_global_rect().get_center(), true)
    check(level.capture_phase == 0 and not rig.carrying() and not level.objective_item and level.world_art.seal.visible, "touch Retry restores one available seal and a clean hand")
    place()
    tap(Vector2(738,264), true)
    check(wait_for_pose(&"seal_close",4) and level.objective_item, "second attempt can commit the seal normally")
    level.begin_capture()
    check(level.objective_item and not rig.carrying() and not level.world_art.seal.visible, "capture after commit keeps one stored seal until Retry")
    await create_timer(1.75).timeout
    tap(level.defeat_dialogue.retry.get_global_rect().get_center(), false)
    check(not level.objective_item and not rig.carrying() and level.world_art.seal.visible, "postcommit Retry restores the niche exactly once")
    quit(1 if failures else 0)
