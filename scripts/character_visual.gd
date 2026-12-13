extends Node2D
## Scene position is authoritative. Contact correction only moves the painted cel.
const LadderRenderer = preload("res://scripts/ladder_actor_visual.gd")
const Timing = preload("res://scripts/interaction_controller.gd")
const Gait = preload("res://scripts/grounded_gait.gd")

@export var sprite_frames: SpriteFrames
@export var walking_stride := 88.0
@export var running_stride := 104.0

@onready var contact_offset: Node2D = $ContactOffset
@onready var sprite: AnimatedSprite2D = $ContactOffset/AnimatedSprite2D
@onready var pose: AnimationPlayer = $AnimationPlayer

var ladder_actor: LadderRenderer
var current_state: StringName
var sampled := false
var gait := Gait.new()
var resting_time := 0.0
var gait_frame := 0
var planted_offset := Vector2.ZERO
var was_stepping := false
var glance_time := 0.0
var glance_used := false
var reaction_strength := 0.0
var turn_remaining := 0.0
var idle_age := 0.0

func turn_clip(facing: int, velocity: float, remaining: float, delta: float) -> StringName:
    if was_stepping and gait.direction != facing:
        turn_remaining = 0.075
    elif turn_remaining > 0.0:
        turn_remaining = maxf(0.0, turn_remaining - delta)
    if turn_remaining > 0.0:
        return &"walk_turn_pivot"
    if absf(remaining) > 1.0 and velocity * remaining < 0.0:
        return &"walk_turn_lead"
    return &""

func suspicion_pose(progress: float, confirmed: bool, toward_guard: bool, delta: float) -> StringName:
    if progress <= 0.01 and not confirmed:
        glance_used = false
    if progress >= 0.12 and not glance_used:
        glance_used = true
        glance_time = 0.19
    var high := confirmed or progress >= (0.48 if reaction_strength > 0.5 else 0.62)
    reaction_strength = move_toward(reaction_strength, 1.0 if high else 0.0, delta * 8.0)
    glance_time = maxf(0.0, glance_time - delta)
    if reaction_strength >= 0.72:
        return &"tense"
    if reaction_strength >= 0.18:
        return &"braced"
    if glance_time > 0.0:
        return &"glance_front" if toward_guard else &"glance_back"
    return &""

func reaction_clip(base: StringName, reaction: StringName) -> StringName:
    if reaction.is_empty():
        return base
    var variant := StringName(String(base) + "_" + String(reaction))
    return variant if sprite_frames.has_animation(variant) else base

func clear_suspicion() -> void:
    glance_time = 0.0
    glance_used = false
    reaction_strength = 0.0

func _ready() -> void:
    sprite.sprite_frames = sprite_frames

func present(anchor: Vector2, state: StringName, facing: int) -> void:
    was_stepping = false
    resting_time = 0.0
    contact_offset.position = Vector2.ZERO
    position = anchor
    sprite.flip_h = facing < 0
    if current_state == state and not sampled:
        return
    start_pose(state)

func present_ladder(motion: LadderRenderer.Motion) -> void:
    if not ladder_actor:
        ladder_actor = LadderRenderer.new()
        add_child(ladder_actor)
    position = motion.root
    current_state = &""
    was_stepping = false
    resting_time = 0.0
    idle_age = 0.0
    turn_remaining = 0.0
    contact_offset.position = Vector2.ZERO
    sprite.pause()
    sprite.hide()
    ladder_actor.present(motion)

func start_pose(state: StringName, sample_driven := false) -> void:
    if ladder_actor:
        ladder_actor.hide()
    sprite.show()
    sampled = sample_driven
    current_state = state
    # Cell height can grow beneath the pose. Keep the same upper registration
    # so the extra space never shifts hands away from a traversal contact.
    var texture := sprite_frames.get_frame_texture(state, 0)
    sprite.offset.y = texture.get_height() * 0.5 - 104.0
    if sample_driven:
        sprite.pause()
        sprite.animation = state
    else:
        sprite.play(state)
    pose.play(state if pose.has_animation(state) else &"ground")
    pose.advance(0.0)

func present_sample(anchor: Vector2, state: StringName, facing: int, frame: int, correction := Vector2.ZERO) -> void:
    was_stepping = false
    idle_age = 0.0
    turn_remaining = 0.0
    show_cel(anchor, state, facing, frame, correction)

func show_cel(anchor: Vector2, state: StringName, facing: int, frame: int, correction: Vector2) -> void:
    if current_state != state or not sampled:
        start_pose(state, true)
    position = anchor
    sprite.flip_h = facing < 0
    contact_offset.position = correction
    if sprite.frame != frame:
        sprite.set_frame_and_progress(frame, 0.0)

func present_gait(anchor: Vector2, state: StringName, facing: int, displacement: float, running := false) -> void:
    if not was_stepping:
        gait.reset()
    was_stepping = true
    idle_age = 0.0
    resting_time = 0.0
    gait.advance(displacement, facing, running_stride if running else walking_stride)
    gait_frame = Timing.frame_at(sprite_frames, state, gait.phase)
    var center := Timing.frame_center(sprite_frames, state, gait_frame)
    planted_offset = Vector2(gait.plant_correction(center), 0)
    show_cel(anchor, state, facing, gait_frame, planted_offset)

func present_rest(anchor: Vector2, facing: int, delta: float, reaction: StringName = &"") -> void:
    var settlement := &"settle_run" if is_equal_approx(gait.stride, running_stride) else &"settle"
    settlement = reaction_clip(settlement, reaction)
    if was_stepping and sprite_frames.has_animation(settlement):
        resting_time += delta
        if resting_time < 0.13:
            # Every gait cel has a small adjacent weight-transfer pose. The last
            # contact holds briefly before that pose closes the stance.
            if resting_time < 0.035:
                return
            var weight_transferred := resting_time >= 0.08
            var settling_cel := gait_frame * 2 + int(weight_transferred)
            show_cel(anchor, settlement, facing, settling_cel, Vector2.ZERO if weight_transferred else planted_offset)
            return
    var state := reaction_clip(&"idle", reaction)
    if reaction.is_empty() and sprite_frames.has_animation(&"idle_listen"):
        idle_age += delta
        var beat := fposmod(idle_age, 10.0)
        if beat >= 5.4 and beat < 6.275:
            state = &"idle_listen"
        elif beat >= 2.1 and beat < 2.2:
            state = &"idle_blink"
    present(anchor, state, facing)

func reset_motion() -> void:
    idle_age = 0.0
    turn_remaining = 0.0
    clear_suspicion()
    gait.reset()
    was_stepping = false
    resting_time = 0.0
