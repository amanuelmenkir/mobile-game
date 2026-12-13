extends RefCounted
## Shared illustrated stamp and treasure mount for rewards and the chapter folio.

static func star(canvas: CanvasItem, center: Vector2, radius: float, earned: bool, angle := 0.0, opacity := 1.0) -> void:
    var points := PackedVector2Array()
    for index in 10:
        var distance := radius if index % 2 == 0 else radius * 0.47
        points.append(center + Vector2.from_angle(-PI / 2 + index * TAU / 10 + angle) * distance)
    var pigment := Color("d7ab60") if earned else Color("a39478")
    var ink := Color("765132") if earned else Color("8b7c66")
    pigment.a = opacity
    ink.a = opacity
    canvas.draw_colored_polygon(points, pigment)
    points.append(points[0])
    canvas.draw_polyline(points, ink, 1.5, true)

static func mount(canvas: CanvasItem, area: Rect2) -> void:
    canvas.draw_style_box(mount_style(), area)

static func mount_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("b39971")
    style.border_color = Color("846745")
    style.set_border_width_all(1)
    style.corner_radius_top_left = 24
    style.corner_radius_top_right = 24
    style.corner_radius_bottom_left = 6
    style.corner_radius_bottom_right = 6
    return style

static func icon(canvas: CanvasItem, texture: Texture2D, center: Vector2, height: float, opacity := 1.0) -> void:
    if texture:
        var dimensions := texture.get_size()
        var size := dimensions * (height / maxf(dimensions.x, dimensions.y))
        canvas.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, Color(1, 1, 1, opacity))
