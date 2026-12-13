extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Definition = preload("res://scripts/collectible_definition.gd")
const Sequences = preload("res://scripts/collectible_sequences.gd")
var level
var failures := 0
var events: Array[StringName] = []

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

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

func advance(count := 1) -> void:
    for tick in count:
        level._process(1.0 / 60.0)

func pose(clip: StringName, frame: int) -> bool:
    var sprite: AnimatedSprite2D = level.assassin_visual.sprite
    for tick in 320:
        advance()
        if sprite.animation == clip and (frame < 0 or sprite.frame == frame):
            return true
    return false

func reach_ladder() -> bool:
    for tick in 320:
        advance()
        if level.interaction.ladder_motion:
            return true
    return false

func settle() -> bool:
    var empty := true
    for tick in 320:
        advance()
        empty = empty and not level.item_handling.has_item()
        if not level.interaction.recipe and is_equal_approx(level.player.x, level.player.target_x):
            return empty and empty_handed()
    return false

func empty_handed() -> bool:
    return not level.item_handling.has_item() and not level.item_handling.visible

func setup_portrait() -> void:
    level.restart()
    level.player.land(Vector2(145, 521), 0)
    events.clear()

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    var rig = level.item_handling
    var items = level.collectibles
    var frame_sprite: Sprite2D = level.world_art.portrait
    items.lifecycle.connect(func(event: StringName, id: StringName):
        if id == &"secret":
            events.append(event)
    )
    for touch in [false, true]:
        setup_portrait()
        tap(Vector2(185, 479), touch)
        check(pose(&"artwork_reach", 2) and level.player.position() == Vector2(166, 521)
            and frame_sprite.visible, "portrait approaches from the left before removing the frame")
        check(pose(&"artwork_reach", 3) and level.secrets == 0 and not frame_sprite.visible
            and rig.laid_item.get_parent() == rig.hand_attachment
            and rig.laid_item.global_position.distance_to(frame_sprite.global_position + frame_sprite.texture.get_size() / 2) < 0.1,
            "portrait transfers to the hand at its exact wall position via %s" % ("touch" if touch else "mouse"))
        tap(Vector2(185, 479), touch)
        check(not level.has_queued_move, "repeated portrait tap does not enqueue another pickup")
        check(pose(&"artwork_open", 2) and rig.carrying() and rig.laid_item.scale == Vector2.ONE,
            "portrait is lifted at full size before shrinking near the pouch")
        check(pose(&"artwork_stow", 4) and rig.carrying() and rig.laid_item.scale.x < 0.5
            and rig.front.get_index() > rig.hand_attachment.get_index() and level.secrets == 0,
            "portrait fits behind the pouch front before commitment")
        check(pose(&"artwork_stow", 5) and not rig.carrying() and level.secrets == 0,
            "portrait is fully obscured while inventory is still pending")
        check(pose(&"artwork_close", 4) and level.secrets == 1 and not rig.has_item(),
            "closed flap commits the portrait and clears its sprite")
        check(settle(), "portrait pickup returns to idle empty-handed")
        check(events == [&"interaction_started", &"hand_contact", &"item_attached",
            &"world_item_removed", &"storage_opened", &"item_stored",
            &"inventory_committed", &"interaction_completed"], "portrait lifecycle fires once in order")
        tap(Vector2(185, 479), touch)
        check(not level.interaction.recipe and level.secrets == 1, "collected portrait cannot be picked up again")

        tap(Vector2(563, 350), touch)
        check(reach_ladder() and empty_handed() and settle() and level.player.floor_id == 1,
            "ladder ascent remains empty-handed after the portrait")
        tap(Vector2(738, 264), touch)
        check(pose(&"seal_close", 4) and not rig.has_item() and items.inventory.size() == 2,
            "seal also commits into the satchel once alongside the portrait")
        check(settle(), "seal pickup returns to idle empty-handed")
        tap(Vector2(650, 315), touch)
        check(pose(&"walk", -1) and empty_handed() and settle() and level.player.x == 650,
            "assassin walks empty-handed after collecting both items")
        for landing in [926.0, 824.0]:
            tap(Vector2(846, 271), touch)
            check(pose(&"hang_traverse", 1) and empty_handed() and settle() and level.player.x == landing,
                "assassin hangs and lands empty-handed at %s" % landing)
        tap(Vector2(563, 350), touch)
        check(reach_ladder() and empty_handed() and settle() and level.player.floor_id == 0,
            "assassin descends empty-handed after both pickups")
        tap(Vector2(485, 480), touch)
        check(settle() and level.player.hidden and empty_handed(), "assassin hides with no attached items")
        tap(Vector2(780, 550), touch)
        advance(540)
        check(level.attempts == 1, "gaoler catches the assassin after he emerges from hiding")
        check(not frame_sprite.visible and items.inventory.size() == 2 and empty_handed(),
            "capture preserves committed inventory and empty hands")
        await create_timer(1.8).timeout
        check(level.defeat_dialogue.visible and empty_handed(), "defeat finishes with empty hands")
        tap(level.defeat_dialogue.retry.get_global_rect().get_center(), touch)
        check(frame_sprite.visible and level.world_art.seal.visible and items.inventory.is_empty() and empty_handed(),
            "Retry restores both world items and clears the hand")
        tap(Vector2(185, 479), touch)
        check(pose(&"artwork_open", 2), "portrait can be collected again after Retry")
        tap(Vector2(1090, 30), touch)
        check(frame_sprite.visible and level.world_art.seal.visible and items.inventory.is_empty() and empty_handed(),
            "reset restores both world items with no hand sprite")

    setup_portrait()
    tap(Vector2(185, 479), false)
    check(pose(&"artwork_stow", 5), "portrait reaches the precommit concealment cel")
    level.begin_capture()
    check(frame_sprite.visible and empty_handed() and level.secrets == 0,
        "capture before commit restores the portrait and clears the hand")

    var sprite_frames: SpriteFrames = level.assassin_visual.sprite.sprite_frames
    for category in range(Definition.Category.SPECIAL_UNIQUE):
        var definition := Definition.new()
        definition.category = category
        var recipe := Sequences.recipe_for(definition)
        for beat in recipe.beats:
            check(sprite_frames.has_animation(beat.animation)
                and sprite_frames.get_frame_count(beat.animation) > beat.contact_frame,
                "category %d has the authored cel for %s" % [category, beat.object_cue])
    var special := Definition.new()
    special.id = &"magic_item"
    special.category = Definition.Category.SPECIAL_UNIQUE
    special.custom_sequence = Sequences.recipe_for(items.definition(&"secret"))
    check(Sequences.recipe_for(special).id == special.id and special.custom_sequence.id == &"secret",
        "custom unique recipes are copied and bound to the configured ID")
    quit(1 if failures else 0)




