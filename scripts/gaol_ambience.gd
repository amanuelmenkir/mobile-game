extends Node2D
## Decorative cels, local light washes and water marks on their own layer.

const FLAMES: Array[Texture2D] = [
    preload("res://assets/environment/hollow_gaol/flame_0.png"),
    preload("res://assets/environment/hollow_gaol/flame_1.png"),
    preload("res://assets/environment/hollow_gaol/flame_2.png"),
]

@onready var candles: Node2D = $Candles
@onready var cloth: Sprite2D = $Cloth
@onready var rat: Sprite2D = $Rat
@onready var flecks: Node2D = $Flecks

var elapsed := 0.0

func _ready() -> void:
    flecks.draw.connect(draw_flecks)
    sample(0.0)

func sample(time: float) -> void:
    elapsed = time
    for index in candles.get_child_count():
        var flame := candles.get_child(index) as Sprite2D
        var phase := elapsed * (5.5 + index * 0.7) + index * 2.0
        flame.texture = FLAMES[int(phase) % FLAMES.size()]
        flame.modulate.a = 0.88 + 0.12 * sin(phase * 1.6)
    cloth.skew = 0.045 * sin(elapsed * 1.28)
    var progress := (fposmod(elapsed, 24.0) - 18.0) / 1.2
    rat.visible = progress >= 0.0 and progress <= 1.0
    if rat.visible:
        rat.position = Vector2(610.0 + 93.0 * progress, 506.0 + signf(sin(elapsed * 28.0)))
        rat.scale.y = 0.94 + 0.06 * sin(elapsed * 28.0)
    queue_redraw()
    flecks.queue_redraw()

func _draw() -> void:
    for index in candles.get_child_count():
        var base: Vector2 = candles.get_child(index).position + Vector2(8, 16)
        var opacity := 0.035 + 0.012 * sin(elapsed * (4.4 + 0.67 * index) + index)
        var wash := PackedVector2Array([base + Vector2(-35,6), base + Vector2(-23,-24),
            base + Vector2(0,-36), base + Vector2(26,-18), base + Vector2(38,15),
            base + Vector2(19,38), base + Vector2(-18,32)])
        draw_colored_polygon(wash, Color(0.77, 0.54, 0.28, opacity))

func draw_flecks() -> void:
    for index in 11:
        var x := 224.0 + fposmod(index * 47.5 + elapsed * (3.1 + index % 3), 585.0)
        var y := 154.0 + fposmod(index * 53.2 - elapsed * 2.4, 270.0)
        var opacity := 0.12 + 0.055 * sin(elapsed * 1.3 + index)
        flecks.draw_circle(Vector2(x, y), 0.7 + (index % 3) * 0.2, Color(0.79, 0.70, 0.54, opacity))
    var fall := fposmod(elapsed + 1.7, 5.6)
    if fall < 0.83:
        var y := 413.0 + 124.0 * pow(fall / 0.83, 2)
        flecks.draw_line(Vector2(827, y), Vector2(827, y + 4), Color(0.53, 0.65, 0.65, 0.46), 1.0, true)
    elif fall < 2.0:
        var spread := (fall - 0.83) / 1.17
        for ring in 2:
            var radius := 2.0 + 14.0 * spread - 1.8 * ring
            var color := Color(0.61, 0.69, 0.66, 0.24 * (1.0 - spread))
            flecks.draw_line(Vector2(827 - radius, 541 + ring), Vector2(827 + radius, 541 + ring), color, 1.0, true)
