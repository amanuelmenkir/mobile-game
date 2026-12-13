extends Node2D
## Deterministic one-screen proof of concept. All coordinate targets are scene-space.
## No third-party assets; character placeholders are intentionally replaceable.
const EnemyDialogue = preload("res://scripts/enemy_dialogue.gd")
const Player = preload("res://scripts/character.gd")
const Guard = preload("res://scripts/guard.gd")
const Contact = preload("res://scripts/enemy_contact.gd")
const Awareness = preload("res://scripts/guard_awareness.gd")
const Collectible = preload("res://scripts/collectible_definition.gd")
const CollectibleSequences = preload("res://scripts/collectible_sequences.gd")
const Gait = preload("res://scripts/grounded_gait.gd")
const Controller = preload("res://scripts/interaction_controller.gd")
const Recipe = preload("res://scripts/interaction_recipe.gd")
const GaolInteractions = preload("res://scripts/hollow_gaol_interactions.gd")
const WIDTH := 1152.0
const HEIGHT := 648.0
const BONE := Color("dfd4b4")
const SLATE := Color("677179")
const OCHRE := Color("b39b6e")
const BELL_SOUND_X := 320.0
const CLOSED_GATE := Rect2(1047, 405, 81, 114)

enum CapturePhase { NONE, GRABBED, STRIKE, HURT, COLLAPSE, DEFEATED }

@export_range(25.0, 500.0) var vision_range := 150.0
@export_range(15.0, 160.0) var field_of_view := 44.0
@export_range(1.0, 450.0) var chase_speed := 215.0
@export_range(8.0, 36.0) var capture_distance := 24.0
@export var sight_blockers: Array[Rect2] = []
@export var guard_dialogue: EnemyDialogue
@export var guard_contact: Contact
@export var guard_awareness: Awareness = Awareness.new()

var capture_phase := CapturePhase.NONE
var capture_speaker := ""
var capture_line := ""
# Keep only the last line per enemy type across Retry.
var previous_capture_lines: Dictionary[StringName, String] = {}

var player = Player.new()
var guard = Guard.new()
var interaction := Controller.new()
var guard_inspection := Controller.new()
var recipes := GaolInteractions.create()
var queued_recipe: Recipe
var queued_destination := 0.0
var has_queued_move := false
var exit_pending := false
var objective_item: bool:
    get: return collectibles.inventory.has(&"seal")
var portcullis_open := false
var winch_examined := false
var bell_used := false
var secrets: int:
    get: return int(collectibles.inventory.has(&"secret"))
var completed := false
var attempts := 0
var message := ""
var message_time := 0.0

@onready var assassin_visual := $AssassinVisual
@onready var collectibles := $Collectibles
@onready var item_handling := $AssassinVisual/ItemHandling
@onready var gaoler_visual := $GaolerVisual
@onready var gaoler_vision := $GaolerVisual/VisionCone
@onready var world_art := $WorldArt
@onready var defeat_dialogue := $DefeatDialogue
@onready var objectives := $Objectives
@onready var raccoon := $HiddenRaccoon
@onready var chapter_results := $ChapterResults
@onready var discoveries := $DiscoveryNotifications
@onready var tutorial := $Tutorial
@onready var overlay: Node2D = $Overlay

func _ready() -> void:
    overlay.draw.connect(draw_overlay)
    interaction.contact.connect(on_interaction_contact)
    collectibles.collected.connect(on_collectible_committed)
    objectives.changed.connect(discoveries.announce)
    raccoon.found.connect(func(id: StringName):
        tutorial.learn(id)
        objectives.complete(id))
    interaction.landed.connect(on_interaction_landed)
    defeat_dialogue.retry_requested.connect(restart)
    assassin_visual.sprite.animation_finished.connect(advance_defeat)
    gaoler_visual.sprite.frame_changed.connect(on_attack_frame)
    gaoler_visual.sprite.animation_finished.connect(on_gaoler_animation_finished)
    configure_guard()
    update_visuals(0.0)
    update_guard_feedback(vision_blockers())
    update_world_art()
    queue_redraw()

func on_collectible_committed(item: Collectible) -> void:
    objectives.complete(item.id)
    tutorial.learn(&"interact")
    tutorial.learn(&"collect")
    message_time = 0.0

func _process(delta: float) -> void:
    if completed or capture_phase != CapturePhase.NONE:
        return
    message_time = maxf(0.0, message_time - delta)
    var start_x: float = player.x
    var was_grounded: bool = player.floor_id == 0 and player.mode == "walk"
    player.update(delta)
    if not is_equal_approx(start_x, player.x):
        tutorial.learn(&"walk")
    var blockers := vision_blockers()
    if not completed:
        var previous_guard_x: float = guard.x
        var previous_state: StringName = guard.state
        var on_lower_lane: bool = player.floor_id == 0 and player.mode == "walk"
        var prior_x: float = start_x if was_grounded and on_lower_lane else player.x
        var eligible: bool = on_lower_lane and (guard.contact.interrupts_interactions or not interaction.beat)
        if guard.update(delta, player.position(), player.hidden, on_lower_lane, blockers, prior_x, eligible):
            player.land(guard.contact_anchor, 0)
            begin_capture()
        else:
            advance_interaction(delta)
            if previous_state != Guard.ALERT and guard.state == Guard.ALERT:
                tutorial.offer(&"guard")
                notify("The gaoler has spotted you!", 2.0)
            advance_guard_inspection(delta, previous_state)
            if not completed:
                update_visuals(guard.x - previous_guard_x, player.x - start_x, delta)
    update_guard_feedback(blockers)
    update_world_art()
    queue_redraw()
    overlay.queue_redraw()

func advance_interaction(delta: float) -> void:
    var active := interaction.recipe
    interaction.advance(delta, player.position(), assassin_visual.sprite_frames)
    if interaction.ladder_motion or (interaction.beat and interaction.beat.travel):
        player.place_on_path(interaction.sample_anchor)
    if active and not interaction.recipe:
        collectibles.complete(active.id)
        if exit_pending:
            completed = true
            objectives.complete(&"escape")
            tutorial.learn(&"escape")
            tutorial.suspend()
            discoveries.dismiss()
            raccoon.cancel_reaction()
            assassin_visual.hide()
            chapter_results.present(objectives.completed, discoveries.collected_items(objectives.completed))
            exit_pending = false
        elif has_queued_move:
            has_queued_move = false
            var next_recipe := queued_recipe
            queued_recipe = null
            navigate_to(queued_destination, next_recipe)

func on_interaction_contact(action: StringName, cue: StringName) -> void:
    if collectibles.definition(action):
        collectibles.contact(action, cue)
        return
    world_art.play_interaction_cue(cue, player.hidden, objective_item, portcullis_open)
    execute_action(String(action))

func on_interaction_landed(anchor: Vector2, floor_id: int) -> void:
    player.land(anchor, floor_id)
    if interaction.recipe.id == &"ladder_up":
        tutorial.learn(&"interact")
        tutorial.learn(&"traverse")
        tutorial.offer(&"collect")
        tutorial.offer(&"raccoon")
    elif interaction.recipe.id == &"ledge":
        tutorial.learn(&"span")
    match interaction.recipe.id:
        &"ledge": notify("The stone lip held your weight.")
        &"drop": notify("You slipped down to the lower passage.")

func advance_guard_inspection(delta: float, previous_state: StringName) -> void:
    var inspecting: bool = guard.state == Guard.SEARCH and is_equal_approx(guard.x, BELL_SOUND_X) and is_equal_approx(guard.search_x, BELL_SOUND_X)
    if not inspecting:
        guard_inspection.clear()
        return
    if previous_state != Guard.SEARCH:
        guard_inspection.request(GaolInteractions.bell_inspection(guard.x))
    guard_inspection.advance(delta, Vector2(guard.x, Guard.FLOOR_Y), gaoler_visual.sprite_frames)

func vision_blockers() -> Array[Rect2]:
    var blockers := sight_blockers.duplicate()
    if not portcullis_open:
        blockers.append(CLOSED_GATE)
    return blockers

func update_guard_feedback(blockers: Array[Rect2]) -> void:
    gaoler_vision.present(guard, blockers, not completed and capture_phase == CapturePhase.NONE)

func update_world_art() -> void:
    world_art.present(player.hidden, portcullis_open)

func update_visuals(guard_displacement: float, player_displacement := 0.0, delta := 0.0) -> void:
    update_assassin_visual(player_displacement, delta)
    var guard_walking := not is_zero_approx(guard_displacement)
    var guard_state: StringName = &"walk" if guard_walking else &"idle"
    match guard.state:
        Guard.ALERT:
            guard_state = &"alert"
        Guard.CHASE:
            if guard_walking:
                guard_state = &"chase"
            elif gaoler_visual.current_state == &"alert":
                guard_state = &"alert"
        Guard.INVESTIGATE:
            guard_state = &"investigate" if guard_walking else &"listen"
        Guard.SEARCH:
            guard_state = &"investigate" if guard_walking else &"search"
        Guard.RETURN_TO_PATROL:
            if guard_walking:
                guard_state = &"return_to_patrol"
    var guard_anchor := Vector2(guard.x, Guard.FLOOR_Y)
    if guard_inspection.beat:
        gaoler_visual.present_sample(guard_anchor, guard_inspection.beat.animation, guard.direction, guard_inspection.sample_frame)
    elif guard_walking:
        var running := guard_state in [&"chase", &"investigate"]
        gaoler_visual.present_gait(guard_anchor, guard_state, guard.direction, guard_displacement, running)
    elif guard_state == &"idle":
        gaoler_visual.present_rest(guard_anchor, guard.direction, delta)
    else:
        gaoler_visual.present(guard_anchor, guard_state, guard.direction)

func update_assassin_visual(player_displacement: float, delta: float) -> void:
    if interaction.ladder_motion:
        assassin_visual.clear_suspicion()
        item_handling.clear()
        assassin_visual.present_ladder(interaction.ladder_motion)
        return
    if interaction.beat:
        assassin_visual.clear_suspicion()
        if interaction.recipe.facing != 0:
            player.facing = interaction.recipe.facing
        var clip := interaction.beat.animation
        var correction := travel_contact_offset(clip)
        assassin_visual.present_sample(player.position(), clip, player.facing, interaction.sample_frame, correction)
        item_handling.position = assassin_visual.contact_offset.position
        item_handling.present_cel(clip, interaction.sample_frame, player.facing)
        return
    if player.hidden:
        assassin_visual.clear_suspicion()
        assassin_visual.present(player.position(), &"hide", player.facing)
    else:
        var on_lower_lane: bool = player.floor_id == 0 and player.mode == "walk"
        var pursuit: bool = guard.state in [Guard.ALERT, Guard.CHASE]
        var reaction: StringName = assassin_visual.suspicion_pose(
            guard.detection_progress() if on_lower_lane else 0.0,
            on_lower_lane and pursuit and guard.can_see(player.position(), false, true, vision_blockers()),
            (guard.x - player.x) * player.facing > 0.0, delta)
        if not is_zero_approx(player_displacement):
            var state := &"walk"
            var turn: StringName = assassin_visual.turn_clip(
                player.facing, player.velocity, player.target_x - player.x, delta)
            if not reaction.is_empty():
                state = assassin_visual.reaction_clip(state, reaction)
            elif not turn.is_empty():
                state = turn
            elif absf(player.target_x - player.x) < 18.0:
                state = &"walk_stop"
            elif absf(player.velocity) < player.speed * 0.8:
                state = &"walk_start"
            assassin_visual.present_gait(player.position(), state, player.facing, player_displacement)
        else:
            assassin_visual.present_rest(player.position(), player.facing, delta, reaction)
    item_handling.position = assassin_visual.contact_offset.position
    item_handling.present_cel(assassin_visual.sprite.animation, assassin_visual.sprite.frame, player.facing)

func travel_contact_offset(clip: StringName) -> Vector2:
    if clip in [&"chain_grab", &"chain_slide", &"chain_release"]:
        var grip_weight := 1.0
        if clip == &"chain_grab":
            grip_weight = smoothstep(0.60, 0.84, interaction.cel_phase)
        elif clip == &"chain_release":
            grip_weight = 1.0 - smoothstep(0.12, 0.52, interaction.cel_phase)
        var grip := player.position() - Vector2(0, 56)
        return Vector2(world_art.chain_center_at(grip.y) * grip_weight, 0)
    var cycle := interaction.beat.cycle_distance
    if cycle <= 0:
        return Vector2.ZERO
    var center := Controller.frame_center(assassin_visual.sprite_frames, clip, interaction.sample_frame)
    var phase := minf(interaction.cel_phase, 0.999999)
    return Vector2(player.facing * (Gait.support_x(phase, cycle) - Gait.support_x(center, cycle)), 0)

func configure_guard() -> void:
    if guard_contact:
        guard.contact = guard_contact.duplicate()
    guard.dialogue = guard.contact.dialogue as EnemyDialogue if guard.contact.dialogue else guard_dialogue
    if guard_awareness != null:
        guard.awareness = guard_awareness
    guard.vision_range = vision_range
    guard.field_of_view = field_of_view
    guard.chase_speed = chase_speed
    guard.capture_distance = guard.contact.reach if guard_contact and is_equal_approx(capture_distance, 24.0) else capture_distance

func begin_capture() -> void:
    if capture_phase != CapturePhase.NONE:
        return
    guard.state = Guard.CAPTURE
    assassin_visual.clear_suspicion()
    capture_phase = CapturePhase.GRABBED
    world_art.clear_target_feedback()
    raccoon.cancel_reaction()
    tutorial.suspend()
    discoveries.dismiss()
    choose_capture_dialogue(guard.dialogue)
    gaoler_vision.hide()
    attempts += 1
    interaction.clear()
    collectibles.cancel()
    item_handling.clear()
    update_world_art()
    guard_inspection.clear()
    has_queued_move = false
    queued_recipe = null
    exit_pending = false
    player.target_x = player.x
    player.velocity = 0.0
    player.facing = -guard.direction
    message_time = 0.0
    assassin_visual.present(player.position(), guard.contact.player_reaction, player.facing)
    gaoler_visual.present(Vector2(guard.x, Guard.FLOOR_Y), guard.contact.enemy_grab, guard.direction)

func choose_capture_dialogue(dialogue: EnemyDialogue) -> void:
    if dialogue == null:
        return
    capture_speaker = dialogue.display_name
    capture_line = dialogue.pick_capture_line(previous_capture_lines.get(dialogue.enemy_id, ""))
    if not capture_line.is_empty():
        previous_capture_lines[dialogue.enemy_id] = capture_line

func advance_defeat() -> void:
    match capture_phase:
        CapturePhase.GRABBED:
            capture_phase = CapturePhase.STRIKE
            gaoler_visual.present(Vector2(guard.x, Guard.FLOOR_Y), guard.contact.enemy_attack, guard.direction)
        CapturePhase.HURT:
            capture_phase = CapturePhase.COLLAPSE
            assassin_visual.present(player.position(), &"collapse", player.facing)
        CapturePhase.COLLAPSE:
            capture_phase = CapturePhase.DEFEATED
            assassin_visual.present(player.position(), guard.contact.defeat_pose, player.facing)
            defeat_dialogue.present(capture_speaker, capture_line)

func on_attack_frame() -> void:
    if gaoler_visual.sprite.animation == guard.contact.enemy_attack and gaoler_visual.sprite.frame >= 2:
        play_impact()

func play_impact() -> void:
    if capture_phase == CapturePhase.STRIKE:
        capture_phase = CapturePhase.HURT
        assassin_visual.present(player.position(), &"hurt", player.facing)

func on_gaoler_animation_finished() -> void:
    if gaoler_visual.sprite.animation == guard.contact.enemy_attack and capture_phase != CapturePhase.NONE:
        play_impact()
        gaoler_visual.present(Vector2(guard.x, Guard.FLOOR_Y), guard.contact.enemy_grab, guard.direction)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        process_tap(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        process_tap(event.position)
    elif event is InputEventKey and event.pressed and not event.echo and capture_phase == CapturePhase.NONE:
        if event.keycode == KEY_R:
            restart()
        elif event.keycode == KEY_H:
            show_hint()

func process_tap(screen_pos: Vector2) -> void:
    var point: Vector2 = make_canvas_position_local(screen_pos)
    if capture_phase != CapturePhase.NONE:
        if capture_phase == CapturePhase.DEFEATED and defeat_dialogue.accepts_retry(point):
            restart()
        return
    if completed:
        match chapter_results.action_at(point):
            &"replay": restart()
            &"chapters": get_tree().change_scene_to_file(chapter_results.chapters_path)
            &"comic": chapter_results.Adventure.reader(get_tree(), chapter_results.chapter, chapter_results.save_path)
        return
    if tutorial.handle_tap(point):
        return
    if point.y < 71.0:
        if point.x > 1030.0:
            restart()
        elif point.x > 925.0:
            show_hint()
        return
    if interaction.ladder_motion:
        return
    point = $InteractionIndicator.resolve_tap(point)
    if raccoon.try_tap(get_global_transform() * point):
        return
    # A repeated platform tap may become a same-side tap just before recovery ends.
    if is_crossing_span() and interaction.beat and GaolInteractions.on_either_gallery(point):
        return
    # The walkable strip belongs to navigation even where a prop's larger tap box overlaps it.
    if player.floor_id == 1 and GaolInteractions.opposite_gallery(player.x, point):
        request_action("ledge", 1)
        return
    var collectible: Collectible = collectibles.at_point(point)
    if collectible:
        request_collectible(collectible)
        return
    # Each clickable region extends beyond its painted silhouette to aid touchscreen input.
    if hit(point, Vector2(318, 478), Vector2(70, 85)):
        request_action("bell", 0)
    elif hit(point, Vector2(485, 480), Vector2(78, 90)):
        request_action("hide", 0)
    elif hit(point, Vector2(563, 410), Vector2(66, 244)) and not (player.floor_id == 1 and absf(point.y-521) < 36 and absf(point.x-563) > 28):
        if player.floor_id == 0:
            request_action("ladder_up", 0)
        else:
            request_action("ladder_down", 1)
    elif hit(point, Vector2(846, 271), Vector2(66, 98)):
        request_action("ledge", 1)
    elif hit(point, Vector2(970, 259), Vector2(75, 95)):
        request_action("winch", 1)
    elif hit(point, Vector2(1014, 415), Vector2(61, 226)):
        request_action("drop", 1)
    elif hit(point, Vector2(1085, 477), Vector2(92, 95)):
        request_action("gate", 0)
    else:
        if player.floor_id == 0 and point.y > 390.0:
            tutorial.offer(&"interact")
            navigate_to(point.x)
        elif player.floor_id == 1 and absf(point.y-Player.FLOOR_Y[0]) < 36 and not GaolInteractions.east_of_span(player.x):
            request_action("ladder_down",1)
            if interaction.recipe == recipes["ladder_down"]:
                has_queued_move = true
                queued_recipe = null
                queued_destination = point.x
        elif player.floor_id == 1 and point.y < 350.0:
            var east := GaolInteractions.east_of_span(player.x)
            var platform_point := Vector2(point.x, Player.FLOOR_Y[1])
            if GaolInteractions.opposite_gallery(player.x, platform_point):
                request_action("ledge", 1)
            else:
                navigate_to(clampf(point.x, GaolInteractions.EAST_LANDING.x, 1100.0) if east else clampf(point.x, 560.0, GaolInteractions.WEST_LANDING.x))

func hit(point: Vector2, center: Vector2, radii: Vector2) -> bool:
    return absf(point.x - center.x) <= radii.x and absf(point.y - center.y) <= radii.y

func request_action(action: String, expected_floor: int) -> void:
    var item: Collectible = collectibles.definition(StringName(action))
    if item:
        request_collectible(item)
        return
    if player.mode != "walk":
        return
    if player.floor_id != expected_floor:
        notify("Reach the other passage first.")
        return
    var east := GaolInteractions.east_of_span(player.x)
    if action == "ledge":
        if not is_crossing_span():
            tutorial.offer(&"span")
            var crossing: Recipe = recipes["ledge_west" if east else "ledge_east"]
            navigate_to(crossing.approach_x, crossing)
        return
    if action == "ladder_down" and east:
        notify("Cross the ledge first.")
        return
    if action in ["winch", "drop"] and not east:
        notify("Cross the ledge first.")
        return
    if action == "hide" and not player.hidden:
        tutorial.offer(&"hide")
    var recipe_key := action
    if action == "hide" and player.hidden:
        recipe_key = "emerge"
    elif action == "gate" and portcullis_open and objective_item:
        recipe_key = "escape"
    var recipe: Recipe = recipes[recipe_key]
    navigate_to(recipe.approach_x, recipe)

func request_collectible(item: Collectible) -> void:
    if player.mode != "walk" or (interaction.recipe and interaction.recipe.id == item.id):
        return
    if player.floor_id != item.floor_id:
        notify("Reach the other passage first.")
        return
    if item.gallery_side >= 0 and int(GaolInteractions.east_of_span(player.x)) != item.gallery_side:
        notify("The item is on the other side of the gap.")
        return
    if collectibles.inventory.has(item.id):
        notify(item.collected_message)
        return
    if item.category == Collectible.Category.SPECIAL_UNIQUE and not item.custom_sequence:
        push_error("Special collectible requires a recipe: " + String(item.id))
        return
    tutorial.offer(&"collect")
    var recipe := CollectibleSequences.recipe_for(item)
    navigate_to(recipe.approach_x, recipe)

func is_crossing_span() -> bool:
    return interaction.recipe != null and interaction.recipe.id == &"ledge"

func navigate_to(destination: float, recipe: Recipe = null) -> void:
    if not interaction.cancel():
        # A tap during ground recovery takes effect when the current action finishes.
        if player.mode == "walk" and not exit_pending:
            has_queued_move = true
            queued_destination = destination
            queued_recipe = recipe
        return
    has_queued_move = false
    queued_recipe = null
    if player.hidden and (recipe == null or recipe.id != &"emerge"):
        has_queued_move = true
        queued_destination = destination
        queued_recipe = recipe
        var emerge: Recipe = recipes["emerge"]
        begin_navigation(emerge.approach_x, emerge)
    else:
        begin_navigation(destination, recipe)

func begin_navigation(destination: float, recipe: Recipe) -> void:
    collectibles.start(recipe.id if recipe else &"")
    if recipe:
        interaction.request(recipe)
        var item: Collectible = collectibles.definition(recipe.id)
        var item_sprite: Sprite2D = collectibles.sprite_for(item) if item else null
        world_art.show_target_feedback(recipe.id, item_sprite)
    else:
        world_art.clear_target_feedback()
    player.go_to(destination)

func execute_action(action: String) -> void:
    match action:
        "bell":
            tutorial.learn(&"interact")
            tutorial.offer(&"guard")
            tutorial.offer(&"hide")
            bell_used = true
            if guard.distract(BELL_SOUND_X):
                notify("The cracked bell tolls. The gaoler comes to investigate!", 5.0)
            else:
                notify("The cracked bell tolls. The gaoler keeps his eyes on you.", 3.0)
        "hide":
            tutorial.learn(&"interact")
            tutorial.learn(&"guard")
            tutorial.learn(&"hide")
            player.hidden = true
            notify("You tuck into the dark recess. Tap elsewhere to emerge.")
        "emerge":
            player.hidden = false
            notify("You emerge.")
        "ladder_up":
            tutorial.offer(&"traverse")
            notify("Climbing the iron rungs...")
        "ladder_down":
            notify("Sliding down the iron rails...")
        "ledge":
            notify("You hang beneath the crumbling gallery...")
        "winch":
            winch_examined = true
            if not objective_item:
                notify("The winch is locked with a bone-shaped socket.")
            elif not portcullis_open:
                portcullis_open = true
                objectives.complete(&"gate_open")
                tutorial.offer(&"escape")
            else:
                notify("The gate is already open.")
        "drop":
            notify("Descending the chain...")
        "gate":
            if portcullis_open and objective_item:
                exit_pending = true
            else:
                notify("The iron gate is shut. Its chain leads up to the gallery.", 5.0)

func restart() -> void:
    player = Player.new()
    guard = Guard.new()
    configure_guard()
    capture_phase = CapturePhase.NONE
    capture_speaker = ""
    capture_line = ""
    defeat_dialogue.clear()
    portcullis_open = false
    winch_examined = false
    bell_used = false
    completed = false
    attempts = 0
    interaction.clear()
    collectibles.reset()
    objectives.clear()
    discoveries.reset()
    raccoon.reset()
    chapter_results.clear()
    assassin_visual.show()
    tutorial.suspend()
    tutorial.resume()
    guard_inspection.clear()
    has_queued_move = false
    queued_recipe = null
    exit_pending = false
    assassin_visual.reset_motion()
    gaoler_visual.reset_motion()
    message = ""
    message_time = 0.0
    update_visuals(0.0)
    update_guard_feedback(vision_blockers())
    world_art.reset_interaction_motion()
    update_world_art()
    queue_redraw()
    overlay.queue_redraw()

func show_hint() -> void:
    if portcullis_open:
        notify("Hint: Follow the open passage.", 5.0)
    elif winch_examined:
        notify("Hint: Look closely at the shape of the winch socket.", 5.0)
    else:
        notify("Hint: Tap an object to see how it works.", 5.0)

func notify(value: String, duration: float = 3.5) -> void:
    message = value
    message_time = duration
    overlay.queue_redraw()

func _draw() -> void:
    if interaction.recipe and not interaction.beat and not interaction.ladder_motion:
        draw_arc(Vector2(player.target_x, Player.FLOOR_Y[player.floor_id] + 2), 13, 0, TAU, 30, OCHRE, 2)

func draw_overlay() -> void:
    var base := Vector2(guard.x, 521.0)
    if capture_phase == CapturePhase.NONE and not completed:
        preload("res://scripts/gaoler_vision.gd").draw_meter(overlay, guard, base)
    draw_ui()

func draw_ui() -> void:
    overlay.draw_rect(Rect2(0, 0, WIDTH, 73), Color("1d2528"))
    overlay_label("THE HOLLOW GAOL", Vector2(72, 14), 23, BONE)
    overlay.draw_rect(Rect2(940, 10, 87, 48), Color("454a46"))
    overlay.draw_rect(Rect2(1040, 10, 99, 48), Color("454a46"))
    overlay_label("HINT", Vector2(959, 19), 18, BONE)
    overlay_label("RESET", Vector2(1053, 19), 18, BONE)
    if message_time > 0.0:
        var width := ThemeDB.fallback_font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
        overlay.draw_rect(Rect2(72, 88, minf(width, 1008.0), 44), Color("272b2c", 0.91))
        overlay_label(message, Vector2(90, 95), 20, BONE)

func overlay_label(value: String, at: Vector2, font_size: int, tint: Color) -> void:
    overlay.draw_string(ThemeDB.fallback_font, at + Vector2(0, float(font_size)), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)



func offer_interactions() -> void:
    if completed or capture_phase != CapturePhase.NONE or tutorial.settings_open or player.mode != "walk" or interaction.beat or interaction.ladder_motion: return
    var pin = $InteractionIndicator
    var selection: StringName = interaction.recipe.id if interaction.recipe else &""
    pin.context(player.position(),selection)
    var east := GaolInteractions.east_of_span(player.x)
    if player.floor_id == 0:
        gaol_prompt("bell","operate",Vector2(318,478))
        gaol_prompt("emerge" if player.hidden else "hide","exit" if player.hidden else "hide",Vector2(485,480))
        gaol_prompt("ladder_up","up",Vector2(570,490))
        gaol_prompt("gate","exit" if objective_item and portcullis_open else "inspect",Vector2(1085,477))
    else:
        if not east: gaol_prompt("ladder_down","down",Vector2(563,289))
        var landing: Vector2 = GaolInteractions.EAST_LANDING if east else GaolInteractions.WEST_LANDING
        pin.offer(&"ledge",&"cross",landing,Vector2(846,271),null,landing-Vector2(0,17))
        if east:
            gaol_prompt("winch","operate" if objective_item and not portcullis_open else "inspect",Vector2(970,259))
            gaol_prompt("drop","down",Vector2(1014,370))
    for item in collectibles.definitions:
        if item.floor_id == player.floor_id and (item.gallery_side < 0 or item.gallery_side == int(east)) and not collectibles.inventory.has(item.id):
            pin.offer(item.id,&"pickup",item.interaction_position,item.hit_area.get_center())

func gaol_prompt(id: StringName, kind: StringName, hotspot: Vector2) -> void:
    $InteractionIndicator.offer(id,kind,Vector2(recipes[id].approach_x,Player.FLOOR_Y[player.floor_id]),hotspot)
