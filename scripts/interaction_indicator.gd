extends Node2D
## The parent offers only actionable targets during this signal, in level coordinates.
signal query
const Profile = preload("res://scripts/interaction_prompt.gd")
const GLYPHS = preload("res://assets/ui/interaction_woodcuts.svg")
const ACTIONS := [&"pickup",&"inspect",&"up",&"down",&"operate",&"hide",&"exit",&"cross"]
@export var profiles: Array[Profile] = []
var accepting := false
var rules := {}
var current: StringName
var kind: StringName
var anchor := Vector2.ZERO
var tap_point := Vector2.ZERO
var bubble := Vector2.ZERO
var age := 0.0
var observer := Vector2.ZERO
var selected: StringName
var best_id: StringName
var best_kind: StringName
var best_priority := 0
var best_distance := INF
var best_selected := false
var custom_icon: Texture2D

func _ready() -> void:
    for profile in profiles:
        rules[profile.target_id] = profile

func context(feet: Vector2, selection: StringName) -> void:
    accepting = true
    observer = feet
    selected = selection

func offer(id: StringName, action: StringName, approach: Vector2, hotspot: Vector2, rule: Profile = null, pointer := Vector2.INF) -> void:
    if not rule: rule = rules.get(id)
    var chosen := id == selected
    var distance := approach.distance_squared_to(observer)
    var radius := rule.radius if rule else 65.0
    var trigger := rule.trigger if rule else Profile.Trigger.BOTH
    if chosen and trigger == Profile.Trigger.PROXIMITY: chosen = false
    if not chosen and (trigger == Profile.Trigger.SELECTION or distance > radius*radius): return
    var priority := rule.priority if rule else 0
    if best_id != &"":
        if best_selected != chosen:
            if best_selected: return
        elif priority < best_priority or (priority == best_priority and distance >= best_distance): return
    best_selected = chosen
    best_priority = priority
    best_distance = distance
    best_id = id
    best_kind = ACTIONS[rule.action-1] if rule and rule.action else action
    custom_icon = rule.icon if rule else null
    anchor = hotspot if not pointer.is_finite() else pointer
    tap_point = hotspot

func _process(delta: float) -> void:
    best_id = &""
    selected = &""
    accepting = false
    query.emit()
    if accepting:
        for marker in get_tree().get_nodes_in_group(&"interaction_prompt_targets"):
            if marker.available and marker.prompt and marker.is_visible_in_tree() and get_parent().is_ancestor_of(marker):
                offer(marker.prompt.target_id, &"inspect", to_local(marker.to_global(marker.approach_offset)),
                    to_local(marker.global_position), marker.prompt)
    if current != best_id or kind != best_kind: age = 0
    current = best_id
    kind = best_kind
    visible = current != &""
    if not visible: return
    age += delta
    bubble = anchor + Vector2(22,-55 + sin(age*3)*2)
    queue_redraw()

func resolve_tap(point: Vector2) -> Vector2:
    # Revalidate a presented bubble if a pickup, capture or modal just changed.
    if visible and point.distance_squared_to(bubble) <= 24*24:
        var shown := current
        _process(0)
        if current == shown: return tap_point
    return point

func _draw() -> void:
    if current == &"": return
    var pop := lerpf(0.82,1.0,smoothstep(0,0.12,age))
    draw_set_transform(bubble,0,Vector2.ONE*pop)
    var ink := Color("493a30")
    var parchment := Color("efdeb6")
    draw_colored_polygon(PackedVector2Array([Vector2(-12,12),Vector2(-13,29),Vector2(5,18)]),ink)
    draw_colored_polygon(PackedVector2Array([Vector2(-9,14),Vector2(-11,24),Vector2(2,17)]),parchment)
    draw_circle(Vector2.ZERO,22,ink,true,-1,true)
    draw_circle(Vector2.ZERO,20,parchment,true,-1,true)
    draw_circle(Vector2.ZERO,17,Color("87593e"),true,-1,true)
    var rect := Rect2(-14,-14,28,28)
    if custom_icon: draw_texture_rect(custom_icon,rect,false)
    else:
        var index := ACTIONS.find(kind)
        if index >= 0: draw_texture_rect_region(GLYPHS,rect,Rect2(index*32,0,32,32))
