extends Node2D

const SEAL = preload("res://assets/environment/hollow_gaol/seal.png")
const FRAMES = preload("res://assets/characters/assassin/sprite_frames.tres")
const Timing = preload("res://scripts/interaction_controller.gd")
const BONE := Color("dfd4b4")
const GUIDE := Color("82775d")
const ANCHOR := Vector2(576, 460)

@onready var actor := $Actor
@onready var handling := $Actor/ItemHandling
var clips := FRAMES.get_animation_names()
var selected := 0
var frame := 0
var elapsed := 0.0
var facing := 1
var playing := true

func _ready() -> void:
    selected = clips.find("idle")
    actor.scale = Vector2(3, 3)
    present()

func _process(delta: float) -> void:
    if not playing:
        return
    var clip := StringName(clips[selected])
    elapsed = fposmod(elapsed + delta, Timing.clip_duration(FRAMES, clip))
    var next := Timing.frame_at(FRAMES, clip, elapsed / Timing.clip_duration(FRAMES, clip))
    if next != frame:
        frame = next
        present()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        change_clip(-1 if event.position.x < 576 else 1)
        return
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.keycode:
        KEY_LEFT: change_clip(-1)
        KEY_RIGHT: change_clip(1)
        KEY_SPACE: playing = not playing
        KEY_F: facing = -facing
        KEY_UP, KEY_DOWN:
            playing = false
            frame = posmod(frame + (1 if event.keycode == KEY_UP else -1), FRAMES.get_frame_count(clips[selected]))
            elapsed = Timing.frame_center(FRAMES, clips[selected], frame) * Timing.clip_duration(FRAMES, clips[selected])
    present()

func change_clip(direction: int) -> void:
    selected = posmod(selected + direction, clips.size())
    elapsed = 0.0
    frame = 0
    present()

func present() -> void:
    var clip := StringName(clips[selected])
    actor.present_sample(ANCHOR, clip, facing, frame)
    if (clip == &"seal_reach" and frame >= 3) or clip == &"seal_open" or (clip == &"seal_stow" and frame < 5):
        handling.take(SEAL)
    else:
        handling.stow()
    handling.present_cel(clip, frame, facing)
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1152, 648), Color("282f31"))
    draw_line(Vector2(90, ANCHOR.y), Vector2(1062, ANCHOR.y), GUIDE)
    draw_line(ANCHOR - Vector2(0, 290), ANCHOR + Vector2(0, 16), Color("4a5553"))
    var font := ThemeDB.fallback_font
    draw_string(font, Vector2(90, 96), "ASSASSIN  /  %s" % clips[selected], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, BONE)
    draw_string(font, Vector2(90, 134), "Cel %02d of %02d   ·   Facing %s" % [frame + 1, FRAMES.get_frame_count(clips[selected]), "right" if facing > 0 else "left"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, BONE)
    draw_string(font, Vector2(90, 553), "← → Clip     ↑ ↓ Cel     Space Play / pause     F Mirror", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, BONE)
    draw_string(font, Vector2(90, 585), "Touch left or right half to browse clips", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, BONE)
