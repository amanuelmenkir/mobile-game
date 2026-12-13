extends RefCounted
## Authored scene-space anchors, contact cels and traversal paths for the Hollow Gaol.
const Recipe = preload("res://scripts/interaction_recipe.gd")
const Beat = preload("res://scripts/interaction_beat.gd")

const WEST_GALLERY := Rect2(520, 304, 323, 46)
const EAST_GALLERY := Rect2(905, 304, 180, 46)
const WEST_LANDING := Vector2(824, 304)
const EAST_LANDING := Vector2(926, 304)
const WEST_GRIP := Vector2(842, 380)
const EAST_GRIP := Vector2(913, 380)

static func create() -> Dictionary:
    var chain_mount := move(&"chain_grab", Vector2(1011, 375))
    chain_mount.contact_frame = 4
    chain_mount.object_cue = &"chain"
    var chain_slide := move(&"chain_slide", Vector2(1011, 493), 275.0)
    chain_slide.travel_ease = 0.34
    var chain_release := move(&"chain_release", Vector2(1011, 521), 0.0, 0.0, 0)
    var chain_descent := action(&"drop", 1011, 1, [chain_mount, chain_slide, chain_release])
    chain_descent.interrupt_before_contact = false
    return {
        "bell": action(&"bell", 315, 1, [pose(&"bell_strike", 2, &"bell"), pose(&"bell_recover")]),
        "hide": action(&"hide", 484, 1, [pose(&"crouch", 2, &"curtain"), pose(&"tuck")]),
        "emerge": action(&"emerge", 484, 1, [pose(&"emerge", 1, &"curtain")]),
        "winch": action(&"winch", 962, 1, [pose(&"winch_turn", 3, &"winch"), pose(&"release")]),
        "gate": action(&"gate", 1060, 1, [pose(&"gate_push", 2), pose(&"release")]),
        "escape": action(&"gate", 1060, 1, [
            pose(&"gate_push", 2), move(&"walk", Vector2(1099, 521), 126.0, 88.0, 0),
        ]),
        "ladder_up": ladder(&"ladder_up", 1),
        "ladder_down": ladder(&"ladder_down", -1),
        "ledge_east": span_crossing(WEST_LANDING, WEST_GRIP, EAST_GRIP, EAST_LANDING, 1),
        "ledge_west": span_crossing(EAST_LANDING, EAST_GRIP, WEST_GRIP, WEST_LANDING, 1),
        "drop": chain_descent,
    }

static func east_of_span(x: float) -> bool:
    return x >= (WEST_GRIP.x + EAST_GRIP.x) * 0.5

static func on_either_gallery(point: Vector2) -> bool:
    return WEST_GALLERY.has_point(point) or EAST_GALLERY.has_point(point)

static func opposite_gallery(actor_x: float, point: Vector2) -> bool:
    var destination := WEST_GALLERY if east_of_span(actor_x) else EAST_GALLERY
    return destination.has_point(point)

static func span_crossing(approach: Vector2, grab: Vector2, far_grab: Vector2, landing: Vector2, floor_id: int) -> Recipe:
    var facing := 1 if landing.x > approach.x else -1
    var grip := move(&"ledge_grab", grab)
    grip.contact_frame = 2
    var crossing := action(&"ledge", approach.x, facing, [
        pose(&"ledge_reach"),
        grip,
        pose(&"hang_idle"),
        move(&"hang_traverse", far_grab, 113.0, 30.0),
        move(&"pull_up", landing, 0.0, 0.0, floor_id),
        pose(&"land"),
    ])
    crossing.interrupt_before_contact = false
    return crossing

static func ladder(id: StringName, direction: int) -> Recipe:
    var route := action(id, 560, 1, [])
    route.ladder_direction = direction
    return route

static func bell_inspection(approach: float) -> Recipe:
    return action(&"inspect_bell", approach, 0, [pose(&"inspect_bell")])

static func action(id: StringName, approach: float, facing: int, beats: Array[Beat]) -> Recipe:
    var entry := Recipe.new()
    entry.id = id
    entry.approach_x = approach
    entry.facing = facing
    entry.beats = beats
    return entry

static func pose(animation: StringName, contact_frame := -1, cue: StringName = &"") -> Beat:
    var entry := Beat.new()
    entry.animation = animation
    entry.contact_frame = contact_frame
    entry.object_cue = cue
    return entry

static func move(animation: StringName, target: Vector2, speed := 0.0, cycle := 0.0, floor_id := -1, reverse := false, offset := 0.0) -> Beat:
    var entry := pose(animation)
    entry.travel = true
    entry.target = target
    entry.travel_speed = speed
    entry.cycle_distance = cycle
    entry.arrival_floor = floor_id
    entry.reverse_cycle = reverse
    entry.cycle_offset = offset
    return entry
