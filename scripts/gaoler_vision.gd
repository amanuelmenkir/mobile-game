extends Node2D
## The points are local to the gaoler's feet. Each ray uses the detection blocker query.
const Guard = preload("res://scripts/guard.gd")
const SIGHT_IDLE := Color(0.58, 0.65, 0.57, 0.27)
const SIGHT_SUSPICIOUS := Color(0.74, 0.66, 0.46, 0.31)
const SIGHT_CONFIRMED := Color(0.66, 0.35, 0.41, 0.39)

@export var resting_color := SIGHT_IDLE
@export var wary_color := SIGHT_SUSPICIOUS
@export var alarm_color := SIGHT_CONFIRMED
@export var tint_partial_sight := false

var outline := PackedVector2Array()
var tint := SIGHT_IDLE

func present(guard: Guard, blockers: Array[Rect2], enabled: bool) -> void:
    visible = enabled
    if not enabled:
        return
    var sight := guard.vision_profile()
    var half_angle := deg_to_rad(sight.y * 0.5)
    var facing := guard.facing_angle()
    var eye := guard.sight_origin()
    var segments := ceili(sight.y / 4.0)
    var angles := PackedFloat32Array()
    for index in range(segments + 1):
        angles.append(lerpf(-half_angle, half_angle, float(index) / segments))
    # Include both sides of each corner so the fan follows occluder silhouettes.
    for wall in blockers:
        for corner in [wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(wall.position.x, wall.end.y)]:
            var offset: Vector2 = corner - eye
            var relative_angle := wrapf(offset.angle() - facing, -PI, PI)
            if absf(relative_angle) < half_angle:
                angles.append(maxf(relative_angle - 0.0001, -half_angle))
                angles.append(minf(relative_angle + 0.0001, half_angle))
    angles.sort()

    var local_eye := eye - Vector2(guard.x, Guard.FLOOR_Y)
    outline = PackedVector2Array([local_eye])
    for angle in angles:
        var ray := Vector2.from_angle(facing + angle)
        var distance := Guard.clipped_ray_length(eye, ray, sight.x, blockers)
        if distance > 0.01:
            var point := local_eye + ray * distance
            if not point.is_equal_approx(outline[-1]):
                outline.append(point)

    tint = wary_color if tint_partial_sight and guard.visible_seconds > 0 else resting_color
    match guard.state:
        Guard.INVESTIGATE, Guard.SEARCH: tint = wary_color
        Guard.ALERT, Guard.CHASE: tint = alarm_color
    queue_redraw()

func _draw() -> void:
    if outline.size() < 3:
        return
    var colors := PackedColorArray()
    colors.resize(outline.size())
    colors.fill(Color(tint, tint.a * 0.63))
    colors[0] = tint
    draw_polygon(outline, colors)

static func draw_meter(overlay: CanvasItem, guard: Guard, base: Vector2) -> void:
    var marker: String = guard.reaction_marker()
    if not marker.is_empty():
        var confirmed := marker == "!"
        var pigment := Color("784651") if confirmed else Color("796b51")
        var center := base + Vector2(0, -113)
        draw_guard_marker(overlay, marker, center, pigment)
        var progress: float = guard.detection_progress()
        if not confirmed and progress > 0.0:
            overlay.draw_arc(center, 16, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, Color("dfd4b4"), 2.0, true)

static func draw_guard_marker(overlay: CanvasItem, glyph: String, center: Vector2, pigment: Color) -> void:
    overlay.draw_circle(center, 14, Color("302c2a"), true, -1.0, true)
    overlay.draw_circle(center, 12, pigment, true, -1.0, true)
    var width := ThemeDB.fallback_font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
    overlay.draw_string(ThemeDB.fallback_font, center + Vector2(-width * 0.5, 8), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("dfd4b4"))

