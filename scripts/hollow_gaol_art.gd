extends Node2D
## Visual-only children share the level's 1152×648 coordinates.

@export var ambient_motion := true

@onready var bell: Sprite2D = $Props/Bell
@onready var curtain_open: Sprite2D = $Props/HideOpen
@onready var curtain_closed: Sprite2D = $Props/HideClosed
@onready var seal: Sprite2D = $Props/Seal
@onready var lever: Sprite2D = $Props/WinchLever
@onready var gate_bars: Sprite2D = $Props/GateBars
@onready var gate_raised: Sprite2D = $Props/GateRaised
@onready var descent_chain: Sprite2D = $Traversal/DescentChain
@onready var portrait: Sprite2D = $Props/Secret
@onready var ambience := $Atmosphere
@onready var drive: Node2D = $Props/WinchDrive
@onready var chain: Sprite2D = $Foreground/Chains

var elapsed := 0.0
var lift_height := 0.0
var bell_motion: Tween
var gate_motion: Tween
var curtain_motion: Tween
var descent_motion: Tween
var target_motion: Tween
var target_sprite: Sprite2D

@onready var closed_gate_position := gate_bars.position

func _ready() -> void:
    drive.draw.connect(draw_drive)
    descent_chain.position.x += 10.0
    descent_chain.offset.x -= 10.0
    reset_interaction_motion()
    ambience.sample(elapsed)
    set_process(ambient_motion)

func present(occupied: bool, gate_open: bool) -> void:
    if not curtain_motion or not curtain_motion.is_running():
        curtain_open.visible = not occupied
        curtain_closed.visible = occupied
    if not gate_motion or not gate_motion.is_running():
        lever.rotation_degrees = 63.0 if gate_open else 0.0
        gate_bars.visible = not gate_open
        gate_raised.visible = gate_open

func show_target_feedback(action: StringName, item: Sprite2D) -> void:
    clear_target_feedback()
    if item:
        target_sprite = item
    else:
        match action:
            &"bell": target_sprite = bell
            &"hide": target_sprite = curtain_open
            &"emerge": target_sprite = curtain_closed
            &"gate": target_sprite = $Props/GateArch
            &"winch": target_sprite = $Props/Winch
            &"ladder_up", &"ladder_down": target_sprite = $Traversal/Ladder
            &"ledge": target_sprite = $Traversal/BrokenLedge
            &"drop": target_sprite = descent_chain
    if not target_sprite:
        return
    target_motion = create_tween().set_trans(Tween.TRANS_SINE)
    target_motion.tween_property(target_sprite, "self_modulate", Color(1.23, 1.17, 1.08), 0.10)
    target_motion.tween_property(target_sprite, "self_modulate", Color.WHITE, 0.32)

func clear_target_feedback() -> void:
    if target_motion and target_motion.is_valid():
        target_motion.kill()
    if target_sprite:
        target_sprite.self_modulate = Color.WHITE
        target_sprite = null

func ring_bell() -> void:
    reset_ringing()
    bell_motion = create_tween()
    for degrees in [13.0, -11.0, 8.0, -6.0, 4.0, -2.0, 0.0]:
        bell_motion.tween_property(bell, "rotation_degrees", degrees, 0.11).set_trans(Tween.TRANS_SINE)

func reset_ringing() -> void:
    if bell_motion and bell_motion.is_valid():
        bell_motion.kill()
    bell.rotation = 0.0

func play_interaction_cue(cue: StringName, occupied: bool, seal_taken: bool, gate_open: bool) -> void:
    match cue:
        &"bell": ring_bell()
        &"curtain": move_curtain(occupied)
        &"winch":
            if seal_taken and not gate_open:
                raise_gate()
        &"chain": sway_descent_chain()

func move_curtain(occupied: bool) -> void:
    if curtain_motion and curtain_motion.is_valid():
        curtain_motion.kill()
    var incoming := curtain_open if occupied else curtain_closed
    var outgoing := curtain_closed if occupied else curtain_open
    incoming.show()
    outgoing.show()
    incoming.modulate.a = 0.0
    incoming.skew = -0.12 if occupied else 0.12
    curtain_motion = create_tween().set_parallel()
    curtain_motion.tween_property(incoming, "modulate:a", 1.0, 0.19)
    curtain_motion.tween_property(incoming, "skew", 0.0, 0.19).set_trans(Tween.TRANS_SINE)
    curtain_motion.tween_property(outgoing, "modulate:a", 0.0, 0.16)
    curtain_motion.chain().tween_callback(func():
        outgoing.hide()
        outgoing.modulate.a = 1.0
    )

func raise_gate() -> void:
    gate_bars.show()
    gate_raised.hide()
    gate_motion = create_tween().set_parallel()
    gate_motion.tween_property(lever, "rotation_degrees", 63.0, 0.26).set_trans(Tween.TRANS_SINE)
    gate_motion.tween_method(show_gate_height, lift_height, 92.0, 0.42).set_delay(0.08).set_trans(Tween.TRANS_QUAD)
    gate_motion.chain().tween_callback(func():
        gate_bars.hide()
        gate_raised.show()
    )

func show_gate_height(lift: float) -> void:
    lift_height = lift
    drive.queue_redraw()
    var rise := roundf(lift)
    gate_bars.region_enabled = true
    gate_bars.region_rect = Rect2(0, rise, gate_bars.texture.get_width(), gate_bars.texture.get_height() - rise)
    gate_bars.position = closed_gate_position - Vector2(0, 6 * lift / 92.0)

func chain_center_at(y: float) -> float:
    var anchor := descent_chain.global_position
    return -tan(descent_chain.global_rotation) * maxf(0.0, y - anchor.y)

func sway_descent_chain() -> void:
    if descent_motion and descent_motion.is_valid():
        descent_motion.kill()
    descent_motion = create_tween()
    for angle in [0.028, -0.019, 0.011, 0.0]:
        descent_motion.tween_property(descent_chain, "rotation", angle, 0.15).set_trans(Tween.TRANS_SINE)

func reset_interaction_motion() -> void:
    clear_target_feedback()
    reset_ringing()
    for tween in [gate_motion, curtain_motion, descent_motion]:
        if tween and tween.is_valid():
            tween.kill()
    for curtain in [curtain_open, curtain_closed]:
        curtain.modulate.a = 1.0
        curtain.skew = 0.0
    descent_chain.rotation = 0.0
    if lift_height > 0.0:
        gate_bars.show()
        gate_raised.hide()
        gate_motion = create_tween().set_parallel()
        gate_motion.tween_property(lever, "rotation_degrees", 0.0, 0.32)
        gate_motion.tween_method(show_gate_height, lift_height, 0.0, 0.38).set_trans(Tween.TRANS_SINE)
        gate_motion.chain().tween_callback(finish_closing)
    else:
        finish_closing()

func finish_closing() -> void:
    show_gate_height(0.0)
    gate_bars.region_enabled = false

func draw_drive() -> void:
    # The drive and chain consume one phase derived from actual bar travel.
    var angle := lift_height * 0.065
    for spoke in 6:
        var ray := Vector2.from_angle(angle + spoke * TAU / 6)
        drive.draw_line(ray * 8, ray * 17, Color("8d7c5d"), 1.8, true)
    drive.draw_line(Vector2(15, 6), Vector2(43, 35), Color("383632"), 3.0, true)
    for link in 6:
        var fraction := fposmod(float(link) + lift_height * 0.08, 6.0) / 6.0
        var location := Vector2(15, 6).lerp(Vector2(43, 35), fraction)
        drive.draw_arc(location, 2.0, PI, TAU, 7, Color("92866b"), 1.0, true)

func _process(delta: float) -> void:
    elapsed += delta
    ambience.sample(elapsed)
    chain.rotation = sin(elapsed * 0.85) * 0.016
    if not bell_motion or not bell_motion.is_running():
        bell.rotation = sin(elapsed * 1.45) * 0.018
    if not curtain_motion or not curtain_motion.is_running():
        var curtain := curtain_closed if curtain_closed.visible else curtain_open
        curtain.skew = sin(elapsed * 1.22) * 0.016

