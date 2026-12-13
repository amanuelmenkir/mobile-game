extends Control
## The level owns input and capture state. This panel presents one frozen result.

signal retry_requested

const DESIGN_MARGIN := Vector2(72, 42)
const PANEL_SIZE := Vector2(640, 310)

@onready var parchment: Panel = $Parchment
@onready var speaker: Label = $Parchment/Speaker
@onready var quote: Label = $Parchment/Quote
@onready var retry: Button = $Parchment/Retry

func _ready() -> void:
    get_viewport().size_changed.connect(update_layout)
    retry.pressed.connect(func(): retry_requested.emit())

func present(enemy_name: String, line: String) -> void:
    speaker.text = enemy_name
    quote.text = "“%s”" % line if not line.is_empty() else ""
    update_layout()
    show()
    retry.grab_focus()

func clear() -> void:
    hide()
    speaker.text = ""
    quote.text = ""

func accepts_retry(point: Vector2) -> bool:
    return visible and retry.get_global_rect().has_point(point)

func update_layout() -> void:
    var viewport_rect := get_viewport_rect()
    size = viewport_rect.size
    var area := viewport_rect.grow_individual(-DESIGN_MARGIN.x, -DESIGN_MARGIN.y, -DESIGN_MARGIN.x, -DESIGN_MARGIN.y)
    if OS.has_feature("mobile"):
        var safe_pixels := Rect2(DisplayServer.get_display_safe_area())
        if safe_pixels.has_area():
            var safe_area := get_viewport().get_screen_transform().affine_inverse() * safe_pixels
            var intersection := area.intersection(safe_area)
            if intersection.has_area():
                area = intersection
    parchment.size = PANEL_SIZE.min(area.size)
    parchment.position = area.get_center() - parchment.size * 0.5
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.10, 0.86))
