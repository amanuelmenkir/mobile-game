extends Node2D
## Both the ladder study and gameplay render this same full-body pose.

const Motion = preload("res://scripts/ladder_contact_motion.gd")
const BODY = preload("res://assets/characters/assassin/ladder_study_torso.svg")
const UPPER = preload("res://assets/characters/assassin/sleeve/upper.svg")
const LOWER = preload("res://assets/characters/assassin/sleeve/lower.svg")
const HAND = preload("res://assets/characters/assassin/sleeve/hand.svg")
var motion: Motion

func present(sample: Motion) -> void:
    motion = sample
    show()
    queue_redraw()

func _draw() -> void:
    if not motion:
        return
    var hips := Vector2(0,-30) + motion.torso_offset
    limb(hips + Vector2(-5,0), motion.points[3] - motion.root - Vector2(0,3), 7, Color("464f42"), -5)
    limb(hips + Vector2(5,0), motion.points[2] - motion.root - Vector2(0,3), 7, Color("50594b"), 6)
    for index in range(2,4):
        var boot: Vector2 = motion.points[index] - motion.root
        draw_colored_polygon(PackedVector2Array([boot + Vector2(-5,-6), boot + Vector2(2,-5),
            boot + Vector2(5,-2), boot + Vector2(5,0), boot + Vector2(-5,0)]), Color("374046"))
    draw_set_transform(motion.torso_offset, motion.tilt)
    draw_texture(BODY, Vector2(-50,-104))
    draw_set_transform(Vector2.ZERO)
    # The raised forearm crosses the hood as the hand wraps around the rung.
    draw_arm(1)
    draw_arm(0)

func draw_arm(index: int) -> void:
    var hand: Vector2 = motion.points[index] - motion.root
    var side := 1 if index == 0 else -1
    var shoulder := Vector2(side * 7, -55).rotated(motion.tilt) + motion.torso_offset
    var elbow := shoulder.lerp(hand, 0.55) + Vector2(side * 4.5, 0)
    draw_sleeve(UPPER, shoulder, elbow)
    draw_sleeve(LOWER, elbow, hand)
    draw_set_transform(hand, (hand - elbow).angle())
    draw_texture(HAND, Vector2(-4,-4))
    draw_set_transform(Vector2.ZERO)

func draw_sleeve(texture: Texture2D, start: Vector2, finish: Vector2) -> void:
    var axis := finish - start
    draw_set_transform(start, axis.angle(), Vector2(axis.length() / 16.0, 1))
    draw_texture(texture, Vector2(-3,-6))

func limb(start: Vector2, finish: Vector2, width: float, pigment: Color, bend: float) -> void:
    var elbow := start.lerp(finish,0.55) + Vector2(bend, 0)
    var outer := PackedVector2Array()
    var inner := PackedVector2Array()
    var control := elbow * 2.0 - (start + finish) * 0.5
    for step in range(9):
        var t := step / 8.0
        var a := start.lerp(control, t)
        var b := control.lerp(finish, t)
        var centre := a.lerp(b, t)
        var normal := (b - a).normalized().orthogonal()
        var radius := width * lerpf(0.54, 0.36, t)
        outer.append(centre + normal * (radius + sin(t * PI) * 0.7))
        inner.append(centre - normal * radius)
    inner.reverse()
    outer.append_array(inner)
    draw_colored_polygon(outer, pigment)
    draw_line(elbow, elbow + Vector2(signf(bend) * 2, -1), pigment.lightened(0.15), 1, true)

