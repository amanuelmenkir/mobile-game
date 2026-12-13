extends Node2D
const Art = preload("res://scripts/reward_illustration.gd")
var stamps := [false,false,false]
var remaining := 0.0

func present(earned: Dictionary) -> void:
    stamps = [earned.has("collection"),earned.has("rescue"),earned.has("stash")]
    remaining = 3.2
    show()
    queue_redraw()

func _process(delta: float) -> void:
    if remaining <= 0: return
    remaining = maxf(0,remaining-delta)
    modulate.a = minf(remaining*3,1)
    if remaining == 0: hide()

func _draw() -> void:
    draw_rect(Rect2(0,0,123,43),Color("514a3c"))
    for i in 3:
        Art.star(self,Vector2(24+i*37,21),14,stamps[i])
