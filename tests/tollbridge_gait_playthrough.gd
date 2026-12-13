extends SceneTree

const Bridge = preload("res://scenes/tollbridge.tscn")
const Timing = preload("res://scripts/interaction_controller.gd")
const Gait = preload("res://scripts/grounded_gait.gd")
const DT := 1.0 / 60.0

var level
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok:
        print("PASS ", description)
    else:
        failures += 1
        push_error(description)

func tap_deck(x: float) -> void:
    var event := InputEventScreenTouch.new()
    event.position = level.get_global_transform_with_canvas() * Vector2(x, 345)
    event.pressed = true
    root.push_input(event, true)

func stride(destination: float, ticks: int) -> void:
    tap_deck(destination)
    var actor = level.actor
    var last_half := -1
    var last_plant := 0.0
    var drift := 0.0
    var frames := {}
    var aligned := true
    for tick in ticks:
        var old_x: float = level.feet.x
        level._process(DT)
        var dx: float = level.feet.x - old_x
        if is_zero_approx(dx):
            break
        var direction := signf(dx)
        var sprite: AnimatedSprite2D = actor.sprite
        aligned = aligned and actor.position == level.feet and sprite.flip_h == (direction < 0)
        aligned = aligned and not sprite.is_playing() and sprite.animation == &"walk"
        frames[sprite.frame] = true
        var phase := Timing.frame_center(sprite.sprite_frames, sprite.animation, sprite.frame)
        var half := floori(phase * 2)
        var plant: float = actor.contact_offset.global_position.x + direction * Gait.support_x(phase, actor.walking_stride)
        if half == last_half:
            drift = maxf(drift, absf(plant-last_plant))
        last_half = half
        last_plant = plant
    check(aligned and frames.size() == 12, "all twelve walk cels face travel and share the gameplay anchor toward %.0f" % destination)
    check(drift < 0.01, "planted boot drift toward %.0f is %.4f px per tick" % [destination, drift])

func stopped(x: float, facing_left: bool) -> void:
    for tick in 30:
        level._process(DT)
    var actor = level.actor
    check(level.feet.x == x and actor.position == level.feet and actor.current_state == &"idle"
        and actor.sprite.flip_h == facing_left and actor.contact_offset.position == Vector2.ZERO,
        "idle settles at %.0f with the last movement facing" % x)

func run() -> void:
    level = Bridge.instantiate()
    root.add_child(level)
    level.set_process(false)
    stride(445, 100)
    stopped(445, false)
    stride(900, 100)
    stride(528, 100)
    stopped(528, true)
    stride(270, 45)
    stride(690, 100)
    stopped(690, false)
    quit(1 if failures else 0)
