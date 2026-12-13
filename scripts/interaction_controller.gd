extends RefCounted
## The actor owns navigation. Feed its authoritative anchor into advance().
## Frame timestamps come from SpriteFrames, including per-frame holds.
const Recipe = preload("res://scripts/interaction_recipe.gd")
const LadderMotion = preload("res://scripts/ladder_contact_motion.gd")
const Beat = preload("res://scripts/interaction_beat.gd")

signal contact(action: StringName, object_cue: StringName)
signal landed(anchor: Vector2, floor_id: int)

var recipe: Recipe
var ladder_motion: LadderMotion
var beat: Beat
var committed := false
var sample_anchor := Vector2.ZERO
var sample_frame := 0
var cel_phase := 0.0
var beat_index := -1
var beat_elapsed := 0.0
var beat_origin := Vector2.ZERO
var event_sent := false

func request(next: Recipe) -> bool:
    if not cancel():
        return false
    recipe = next
    return true

func cancel() -> bool:
    if ladder_motion or (recipe and beat and (committed or not recipe.interrupt_before_contact)):
        return false
    clear()
    return true

func clear() -> void:
    ladder_motion = null
    recipe = null
    beat = null
    committed = false
    beat_index = -1

func advance(delta: float, anchor: Vector2, frames: SpriteFrames) -> void:
    if not recipe:
        return
    if recipe.ladder_direction != 0:
        advance_ladder(delta, anchor)
        return
    if not beat:
        if absf(anchor.x - recipe.approach_x) > 0.05:
            return
        next_beat(anchor)
    var remaining := delta
    while beat:
        var duration := clip_duration(frames, beat.animation)
        var travel_distance := beat_origin.distance_to(beat.target) if beat.travel else 0.0
        if beat.travel and beat.travel_speed > 0.0:
            duration = maxf(travel_distance / beat.travel_speed, 0.001)
        var step := minf(remaining, duration - beat_elapsed)
        beat_elapsed += step
        remaining -= step
        var ratio := clampf(beat_elapsed / duration, 0.0, 1.0)
        var cel_position := ratio
        if beat.travel:
            var eased := ratio if beat.cycle_distance > 0.0 else smoothstep(0.0, 1.0, ratio)
            if beat.travel_ease >= 0.0:
                eased = lerpf(ratio, smoothstep(0.0, 1.0, ratio), beat.travel_ease)
            sample_anchor = beat_origin.lerp(beat.target, eased)
            if beat.cycle_distance > 0.0:
                cel_position = fposmod((beat.cycle_offset + travel_distance * eased) / beat.cycle_distance, 1.0)
        if beat.reverse_cycle:
            cel_position = 1.0 - cel_position
        cel_phase = cel_position
        sample_frame = frame_at(frames, beat.animation, cel_phase)
        if not event_sent and beat.contact_frame >= 0 and sample_frame >= beat.contact_frame:
            committed = true
            event_sent = true
            contact.emit(recipe.id, beat.object_cue)
        if ratio < 1.0:
            return
        if beat.arrival_floor >= 0:
            landed.emit(sample_anchor, beat.arrival_floor)
        next_beat(sample_anchor)
        if remaining <= 0.000001:
            return

func advance_ladder(delta: float, anchor: Vector2) -> void:
    if not ladder_motion:
        if absf(anchor.x - recipe.approach_x) > 0.05:
            return
        ladder_motion = LadderMotion.new()
        ladder_motion.landing_x = recipe.approach_x
        ladder_motion.begin(recipe.ladder_direction)
        committed = true
        contact.emit(recipe.id, &"")
    ladder_motion.advance(delta)
    sample_anchor = ladder_motion.root
    if not ladder_motion.playing:
        landed.emit(sample_anchor, 1 if recipe.ladder_direction > 0 else 0)
        clear()

func next_beat(anchor: Vector2) -> void:
    beat_index += 1
    if beat_index >= recipe.beats.size():
        clear()
        return
    beat = recipe.beats[beat_index]
    beat_origin = anchor
    sample_anchor = anchor
    beat_elapsed = 0.0
    sample_frame = 0
    cel_phase = 0.0
    event_sent = false

static func clip_duration(frames: SpriteFrames, animation: StringName) -> float:
    var units := 0.0
    for frame in range(frames.get_frame_count(animation)):
        units += frames.get_frame_duration(animation, frame)
    return maxf(0.001, units / frames.get_animation_speed(animation))

static func frame_at(frames: SpriteFrames, animation: StringName, ratio: float) -> int:
    var remaining := ratio * clip_duration(frames, animation) * frames.get_animation_speed(animation)
    var last := frames.get_frame_count(animation) - 1
    for frame in range(last):
        remaining -= frames.get_frame_duration(animation, frame)
        if remaining < 0.0:
            return frame
    return last

static func frame_center(frames: SpriteFrames, animation: StringName, frame: int) -> float:
    var units := frames.get_frame_duration(animation, frame) * 0.5
    for previous in range(frame):
        units += frames.get_frame_duration(animation, previous)
    return units / (clip_duration(frames, animation) * frames.get_animation_speed(animation))
