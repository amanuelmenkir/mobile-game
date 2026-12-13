extends Node2D

const Adventure = preload("res://scripts/adventure.gd")
const Chapter = preload("res://data/chapters/bandit_windmill.tres")
const Lookout = preload("res://scripts/mill_lookout.gd")
const Event = preload("res://scripts/discovery_event.gd")
const Item = preload("res://scripts/collectible_definition.gd")
const Sequences = preload("res://scripts/collectible_sequences.gd")
const EXIT = preload("res://assets/tollbridge/exit.svg")
const BANDIT = preload("res://assets/windmill/lookout.png")
const SACK = preload("res://assets/windmill/flour_sack.png")
const HOIST = preload("res://assets/windmill/sack_hoist.svg")
const ICONS = {
    "compass":preload("res://assets/windmill/compass.svg"),
    "brooch":preload("res://assets/story/brooch.svg"),
    "raccoon":preload("res://assets/ui/raccoon_peek.svg")
}
const SPOTS = {"rope":Vector2(425,478),"compass":Vector2(842,487),
    "brooch":Vector2(523,513),"exit":Vector2(1073,480)}
const HUB := Vector2(666,165)
const COVER: Array[Rect2] = [Rect2(0,521,1152,127)]
const SAIL_SPEED := 0.56
const FALL := 0.55
const ABSENCE := 6.2
var guard := Lookout.new()
var handling := preload("res://scripts/interaction_controller.gd").new()
var feet := Vector2(90,521)
var target := 90.0
var facing := 1
var action := ""
var held: StringName
var progress := {}
var phase := 0.0
var armed := false
var fall := 0.0
var away := 0.0
var caught := 0.0
var cue_time := 0.0
var done := false
var leaving := false
@onready var actor = $Assassin
@onready var results = $Results

func _ready() -> void:
    $Backdrop.scale = Vector2(1152,648)/$Backdrop.texture.get_size()
    results.chapter = Chapter
    guard.x = 791
    guard.eye_offset = Vector2(0,-218)
    guard.vision_range = 324
    guard.field_of_view = 43
    guard.awareness.detection_threshold = 0.88
    $VisionCone.position = Vector2(guard.x,guard.FLOOR_Y)
    handling.contact.connect(contact)
    $Raccoon.found.connect(raccoon_found)
    actor.present(feet,&"idle",1)
    update_watch(0)

func raccoon_found(id: StringName) -> void:
    progress[id] = true
    tell("A ringed tail slips through the fence.")

func tell(words: String) -> void:
    $Cue.text = "  "+words+"  "
    $Cue.show()
    cue_time = 3

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        tap(make_canvas_position_local(event.position))

func tap(point: Vector2) -> void:
    if leaving: return
    if done:
        var button: StringName = results.action_at(point)
        leaving = button != &""
        match button:
            &"comic": Adventure.reader(get_tree(),Chapter,results.save_path)
            &"replay": get_tree().reload_current_scene()
            &"chapters": get_tree().change_scene_to_file(Adventure.MENU)
        return
    if caught > 0 or handling.recipe: return
    point = $InteractionIndicator.resolve_tap(point)
    if $Raccoon.try_tap(to_global(point)): return
    if not progress.has("spill") and fall == 0 and point.distance_to(brooch_position()) <= 22:
        tell("A wheat pin holds the flour sack shut.")
        return
    for id in SPOTS:
        if progress.has(id) or id == "brooch" and not progress.has("spill"): continue
        var hotspot: Vector2 = SPOTS[id]
        if id == "compass": hotspot.y = sling_height()-7
        if point.distance_to(hotspot) <= 32:
            action = id
            target = SPOTS[id].x - 25
            return
    if absf(point.y-feet.y) < 57:
        action = ""
        target = clampf(point.x,45,1105)

func arrive() -> void:
    var id := action
    action = ""
    match id:
        "rope":
            if fall == 0 and away == 0:
                armed = true
                tell("The line catches. The next sail takes its weight.")
        "compass","brooch":
            if id == "compass" and not progress.has("spill"):
                tell("The compass hangs beyond reach in the flour sling.")
                return
            var item := Item.new()
            item.id = id
            item.interaction_position = feet
            handling.request(Sequences.recipe_for(item))
            facing = 1
        "exit":
            if progress.has("compass"): finish()
            else: tell("A brass compass hangs from the sling by the door.")

func contact(id: StringName, cue: StringName) -> void:
    match cue:
        &"hand_contact":
            held = id
            $Assassin/Handling.take(ICONS[id],Vector2.ZERO,Vector2(0.72,0.72),0.5)
        &"item_stored": $Assassin/Handling.conceal_in_pouch()
        &"inventory_committed":
            progress[id] = true
            $Assassin/Handling.stow()
            tell("The needle pulls east." if id == &"compass" else "The sack’s wheat pin, dusted with flour.")

func finish() -> void:
    done = true
    actor.hide()
    $Cue.hide()
    $VisionCone.hide()
    $Raccoon.cancel_reaction()
    var loot: Array[Event] = []
    for id in Chapter.achievement_ids():
        if progress.has(id):
            var entry := Event.new()
            entry.id = id
            entry.icon = ICONS[id]
            loot.append(entry)
    results.present(progress,loot)

func tick_mill(dt: float) -> void:
    var old_phase := phase
    phase = fmod(phase + SAIL_SPEED*dt,TAU)
    if armed and (phase < old_phase or floori(phase/(PI/2)) != floori(old_phase/(PI/2))):
        armed = false
        fall = FALL
    if fall > 0:
        fall = maxf(0,fall-dt)
        if fall == 0:
            progress.spill = true
            away = ABSENCE
            tell("Flour everywhere! The lookout ducks inside.")
    else: away = maxf(0,away-dt)

func update_watch(dt: float) -> void:
    guard.gaze = PI/2 + sin(phase*2)*0.78
    if away > 0:
        guard.update_sight_meter(false,dt)
    elif guard.watch(feet,dt,COVER):
        caught = 0.9
        actor.present(feet,&"captured",facing)
        action = ""
        handling.clear()
        $Assassin/Handling.clear()
        held = &""
        tell("A whistle from the loft! Back to the fence.")
    $VisionCone.present(guard,COVER,away == 0 and not done)

func _process(dt: float) -> void:
    if done: return
    tick_mill(dt)
    cue_time -= dt
    if cue_time <= 0: $Cue.hide()
    queue_redraw()
    if caught > 0:
        caught = maxf(0,caught-dt)
        if caught == 0:
            feet = Vector2(165,521)
            target = feet.x
            facing = 1
            guard.state = guard.PATROL
            guard.visible_seconds = 0
            actor.present(feet,&"idle",1)
            update_watch(0)
        return
    if handling.recipe:
        handling.advance(dt,feet,actor.sprite_frames)
        if handling.beat:
            actor.present_sample(feet,handling.beat.animation,1,handling.sample_frame)
            $Assassin/Handling.present_cel(handling.beat.animation,handling.sample_frame,1)
        else:
            held = &""
            $Assassin/Handling.clear()
    elif feet.x != target:
        var before := feet.x
        feet.x = move_toward(feet.x,target,225*dt)
        facing = 1 if feet.x > before else -1
        actor.present_gait(feet,&"walk",facing,feet.x-before)
    elif action != "": arrive()
    else: actor.present_rest(feet,facing,dt)
    if not done: update_watch(dt)

func sling_height() -> float:
    if progress.has("spill"): return 491.0
    if fall > 0: return lerpf(419,491,smoothstep(0,FALL,FALL-fall))
    return 419.0

func sack_drop() -> float:
    if fall > 0:
        return pow(1-fall/FALL,2)
    return smoothstep(0,0.8,away)

func brooch_position() -> Vector2:
    if progress.has("spill"):
        return SPOTS.brooch
    var fastening := Vector2(495,369+113*sack_drop())
    # On the first drop the pin slips out of the neck and falls beside the sack.
    var slip := smoothstep(0.0,0.23,0.23-fall) if fall > 0 else 0.0
    return fastening.lerp(SPOTS.brooch,slip) - Vector2(0,9*sin(PI*slip))

func _draw() -> void:
    var oak := Color("665244")
    var flax := Color("c8b68f")
    for i in 4:
        draw_set_transform(HUB,phase+i*PI/2)
        draw_colored_polygon(PackedVector2Array([Vector2(24,-3),Vector2(25,-30),Vector2(127,-42),Vector2(161,-41),Vector2(164,-4)]),flax)
        for rib in range(30,162,22):
            draw_line(Vector2(rib,-3),Vector2(rib-2,-30-rib*0.065),Color("99876b"),3,true)
        draw_line(Vector2.ZERO,Vector2(169,-2),oak,7,true)
    draw_set_transform(Vector2.ZERO)
    draw_circle(HUB,13,oak)
    draw_circle(HUB,6,flax)
    draw_texture(HOIST,Vector2(397,317))
    draw_line(Vector2(424,345),SPOTS.rope-Vector2(0,8),flax,2,true)
    draw_arc(SPOTS.rope,8,0,TAU,24,Color("574535"),4,true)
    draw_arc(SPOTS.rope,8,PI,TAU,16,flax,2,true)
    var drop := sack_drop()
    var sack_base := Vector2(491,lerpf(412,521,drop))
    var sack_size := Vector2(48+4*drop,57-5*drop)
    if progress.has("spill"):
        # Broken dry-brush marks let the existing soil show through the flour.
        for i in 37:
            var grain := Vector2(sin(i*17.3)*cos(i*1.8)*32, cos(i*8.7)*3)
            var start := Vector2(495,519) + grain
            draw_line(start,start+Vector2(2+i%5,-0.5),Color(0.82,0.73,0.56,0.35),1.3,true)
    var knot := sack_base-Vector2(0,sack_size.y*0.77)
    draw_line(Vector2(491,345),knot,Color("614d38"),3,true)
    draw_line(Vector2(491,345),knot,flax,1,true)
    draw_texture_rect(SACK,Rect2(sack_base-Vector2(sack_size.x/2,sack_size.y),sack_size),false)
    if not progress.has("brooch") and held != &"brooch":
        draw_texture_rect(ICONS.brooch,Rect2(brooch_position()-Vector2(11,11),Vector2(22,22)),false)
    var desk_y := sling_height()
    draw_line(Vector2(840,340),Vector2(840,desk_y-8),flax,2,true)
    draw_line(Vector2(818,desk_y+12),Vector2(865,desk_y+12),oak,7,true)
    if not progress.has("compass") and held != &"compass":
        draw_texture_rect(ICONS.compass,Rect2(826,desk_y-25,33,36),false)
    draw_texture_rect(EXIT,Rect2(1034,450,78,78),false)
    draw_rect(Rect2(770,276,45,48),Color("514237"))
    if away <= 0:
        draw_set_transform(Vector2(792,323),0,Vector2(-1 if guard.gaze > PI/2 else 1,1))
        draw_texture_rect(BANDIT,Rect2(-22,-49,44,50),false)
        draw_set_transform(Vector2.ZERO)
        if not done:
            preload("res://scripts/gaoler_vision.gd").draw_meter(self,guard,Vector2(792,374))
    draw_line(Vector2(767,325),Vector2(819,325),oak,5,true)

func offer_interactions() -> void:
    if done or caught > 0 or handling.recipe: return
    var pin = $InteractionIndicator
    pin.context(feet,action)
    for id in SPOTS:
        if progress.has(id): continue
        var kind := &"pickup"
        var spot: Vector2 = SPOTS[id]
        match id:
            "rope":
                if armed or fall > 0 or away > 0: continue
                kind = &"operate"
            "compass":
                spot.y = sling_height()-7
                if not progress.has("spill"): kind = &"inspect"
            "brooch":
                if not progress.has("spill"): continue
            "exit": kind = &"exit" if progress.has("compass") else &"inspect"
        pin.offer(id,kind,Vector2(spot.x-25,feet.y),spot)
