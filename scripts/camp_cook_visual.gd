extends RefCounted
## The AI owns the ground anchor. One signed stride advances per 48 world pixels.
const Guard = preload("res://scripts/guard.gd")
const WALK = preload("res://assets/goblin_camp/cook_stride.png")
const WATCH = preload("res://assets/goblin_camp/cook_watch.png")
const GRAB = preload("res://assets/goblin_camp/cook_grab.png")
const LEG = preload("res://assets/goblin_camp/cook_boot.png")
const FRONT = preload("res://assets/goblin_camp/cook_turn.png")
const STRIDE := 48.0
var last_x := 0.0
var phase := 0.0
var movement := 0.0
var turn := -1.0
var clock := 0.0
var lean := 0.0
var watch := 0.0
var reach := 0.0
var mode := &"idle"

func reset(g: Guard) -> void:
    last_x = g.x
    turn = g.direction
    phase = 0
    movement = 0
    clock = 0
    lean = 0
    watch = 0
    reach = 0
    mode = &"idle"

func advance(g: Guard, dt: float) -> void:
    var dx := g.x - last_x
    last_x = g.x
    phase = fposmod(phase + dx / STRIDE, 1.0)
    movement = move_toward(movement, minf(1, absf(dx) / maxf(dt * 26, 0.001)), dt * 9)
    turn = move_toward(turn, float(g.direction), dt * 12)
    clock += dt
    var look := 0.0
    var grab := 0.0
    var pitch := 0.0
    match g.state:
        Guard.CAPTURE:
            mode = &"catch"
            grab = 1
            pitch = 0.17
        Guard.ALERT:
            mode = &"alert"
            look = 1
            pitch = -0.10
        Guard.CHASE:
            mode = &"chase"
            look = 1
            pitch = 0.19
        Guard.INVESTIGATE, Guard.SEARCH:
            mode = &"investigate" if absf(dx) > 0.001 else &"listen"
            look = 1
            pitch = 0.085 if mode == &"investigate" else -0.04
        _:
            mode = &"walk" if absf(dx) > 0.001 else &"idle"
            if g.detection_progress() > 0:
                mode = &"suspicious"
                look = 1
                pitch = -0.04
    watch = move_toward(watch, look, dt * 7)
    reach = move_toward(reach, grab, dt * 8)
    lean = move_toward(lean, pitch, dt * 1.2)

func sole(index: int) -> Vector2:
    var p := fposmod(phase + 0.5 * index, 1.0)
    # The stance foot travels backwards exactly as far as the collision anchor
    # travels forwards. The other foot eases over it and meets the same velocity.
    var x := STRIDE * (0.25 - p)
    var height := 0.0
    if p > 0.5:
        var t := 2 * p - 1
        x += STRIDE * smoothstep(0, 1, t)
        height = -sin(PI * t) ** 2 * (7 + 3 * reach) * movement
    return Vector2(x, height)

func draw(canvas: Node2D, g: Guard) -> void:
    var anchor := Vector2(g.x, Guard.FLOOR_Y)
    var side := 1 if turn >= 0 else -1
    var width := lerpf(0.52, 1, absf(turn))
    var weight := sin(phase * TAU)
    var rise := -absf(weight) * 2.2 * movement + sin(clock * 2.3) * 0.6 * (1-movement)
    var hips := Vector2(weight * movement * 1.2, -31 + rise)
    for i in 2:
        var joint := hips + Vector2(side * (3 if i else -4), 0)
        var ankle := sole(i)
        # Shear the bent breeches with the stride while keeping the boot sole horizontal.
        var basis := Transform2D(Vector2(side * width,0), (ankle-joint)/31.0, anchor+joint)
        canvas.draw_set_transform_matrix(basis)
        var tint := Color.WHITE if i else Color(0.75,0.72,0.68)
        canvas.draw_texture_rect(LEG,Rect2(-12,-2,26,34),false,tint)
    var pivot := anchor + hips + Vector2(0, 9)
    if absf(turn) < 0.55:
        canvas.draw_set_transform(pivot, turn * 0.045)
        canvas.draw_texture_rect(FRONT,Rect2(-26,-68,52,68),false)
        canvas.draw_set_transform(Vector2.ZERO)
        return
    canvas.draw_set_transform(pivot, side * (lean + weight * movement * 0.035),Vector2(side * width,1))
    # Hips align across the three paintings. Reveal each drawing from the same pivot.
    canvas.draw_texture_rect(WALK,Rect2(-27,-68,63,68),false,Color(1,1,1,(1-watch)*(1-reach)))
    if watch > 0:
        canvas.draw_texture_rect(WATCH,Rect2(-27,-67,68,67),false,Color(1,1,1,watch*(1-reach)))
    if reach > 0:
        canvas.draw_texture_rect(GRAB,Rect2(-26,-68,75,69),false,Color(1,1,1,reach))
    canvas.draw_set_transform(Vector2.ZERO)
