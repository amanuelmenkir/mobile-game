extends Node2D
## Optional environmental discovery. Input routing and progression live in the level.

signal found(id: StringName)

@export var discovery_id: StringName = &"raccoon"
@export var hit_area := Rect2(-28, -41, 58, 41)
@export var refuge := Vector2(-48, -28)

@export var grounded_escape := false
const TRAPPED = preload("res://assets/tollbridge/raccoon_trapped.png")
const FREED = preload("res://assets/tollbridge/raccoon_free.png")
const REACH = preload("res://assets/tollbridge/raccoon_reach.png")
const GATHER = preload("res://assets/tollbridge/raccoon_gather.png")
const GROUND_SCALE := 0.40
const PEEK = preload("res://assets/ui/raccoon_peek.svg")
const STARTLED = preload("res://assets/ui/raccoon_startled.svg")
const STRIDE = preload("res://assets/ui/raccoon_stride.svg")
const BOUND = preload("res://assets/ui/raccoon_bound.svg")

@onready var sprite: Sprite2D = $Animal
var motion: Tween
var reacting := false
var discovered := false
var phase := 0.0:
    set(value):
        phase = value
        sprite.texture = STARTLED if phase < 0.20 else (STRIDE if int(phase * 12) % 2 == 0 else BOUND)

func _ready() -> void:
    if grounded_escape:
        reset()

func ground_pose(t: float) -> void:
    var run := smoothstep(0.19,0.79,t)
    var turn := sin(PI*smoothstep(0.10,0.20,t))
    sprite.position = Vector2(refuge.x * run,0)
    sprite.flip_h = refuge.x < 0 and t >= 0.15
    sprite.scale = Vector2(GROUND_SCALE*(1.0-0.26*turn),GROUND_SCALE)
    if t < 0.19:
        sprite.texture = FREED
    else:
        sprite.texture = REACH if int(absf(sprite.position.x)/8.0)%2 == 0 else GATHER

func present_snare(free: bool, seconds: float) -> void:
    if reacting or discovered:
        return
    sprite.texture = FREED if free else TRAPPED
    var breath := sin(seconds * (2.9 if free else 4.8))
    sprite.scale = Vector2(GROUND_SCALE,GROUND_SCALE*(1.0+0.025*breath))

func try_tap(point: Vector2) -> bool:
    if discovered or not hit_area.has_point(to_local(point)):
        return false
    if reacting:
        return true
    reacting = true
    sprite.texture = STARTLED
    motion = create_tween()
    if grounded_escape:
        ground_pose(0.0)
        motion.tween_method(ground_pose,0.0,0.8,0.76)
        motion.tween_callback(finish)
        return true
    motion.tween_property(sprite, "position:y", -27.0, 0.11).set_trans(Tween.TRANS_SINE)
    motion.tween_callback(func(): sprite.flip_h = refuge.x < 0.0)
    motion.tween_property(self, "phase", 1.0, 0.44)
    motion.parallel().tween_property(sprite, "position", refuge + Vector2(0, -22), 0.44).set_trans(Tween.TRANS_QUAD)
    motion.parallel().tween_property(sprite, "modulate:a", 0.0, 0.16).set_delay(0.28)
    motion.tween_callback(finish)
    return true

func finish() -> void:
    reacting = false
    discovered = true
    hide()
    found.emit(discovery_id)

func cancel_reaction() -> void:
    if reacting:
        reset()

func reset() -> void:
    if motion and motion.is_valid():
        motion.kill()
    reacting = false
    discovered = false
    phase = 0.0
    sprite.position = Vector2(0, -20)
    if grounded_escape:
        sprite.offset.y = -54
        sprite.position = Vector2.ZERO
        sprite.scale = Vector2.ONE * GROUND_SCALE
    sprite.flip_h = false
    sprite.modulate.a = 1.0
    sprite.texture = TRAPPED if grounded_escape else PEEK
    show()

