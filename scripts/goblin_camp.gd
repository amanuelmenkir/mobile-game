extends Node2D

const Adventure = preload("res://scripts/adventure.gd")
const Chapter = preload("res://data/chapters/goblin_camp.tres")
const Guard = preload("res://scripts/guard.gd")
const Ladder = preload("res://scripts/ladder_contact_motion.gd")
const Event = preload("res://scripts/discovery_event.gd")
const Item = preload("res://scripts/collectible_definition.gd")
const Sequences = preload("res://scripts/collectible_sequences.gd")
var cook := preload("res://scripts/camp_cook_visual.gd").new()
const NEST_WEAVE = preload("res://assets/goblin_camp/nest_weave.svg")
const HIVE = preload("res://assets/goblin_camp/hive.svg")
const EXIT = preload("res://assets/tollbridge/exit.svg")
const ICONS = {
    "honey":preload("res://assets/goblin_camp/honey.svg"),
    "fragment":preload("res://assets/story/fragment.svg"),
    "whistle":preload("res://assets/goblin_camp/willow_whistle.svg"),
    "raccoon":preload("res://assets/ui/raccoon_peek.svg")
}
const SPOTS = {"honey":Vector2(151,497),"dish":Vector2(433,499),"hive":Vector2(490,266),
    "nest":Vector2(364,281),"whistle":Vector2(364,281),"fragment":Vector2(905,498),"exit":Vector2(1078,479)}
const RUNGS = [254,697]
const SUPPLY_CRATE := Rect2(962,438,51,83)
const Awareness = preload("res://scripts/guard_awareness.gd")
@export var awareness: Awareness = preload("res://data/enemies/camp_awareness.tres")
@export_range(25,500) var sight_distance := 225.0
@export_range(15,160) var viewing_angle := 58.0
# Solid silhouettes in level coordinates. Rope ladders and distant tents admit sight.
@export var sight_blockers: Array[Rect2] = [Rect2(0,521,1152,127),
    Rect2(238,305,460,10), SUPPLY_CRATE, Rect2(876,507,46,5), Rect2(125,507,46,5)]

var guard := Guard.new()
var handling := preload("res://scripts/interaction_controller.gd").new()
var lower_destination := INF
var ladder: Ladder
var feet := Vector2(81,521)
var target := 81.0
var facing := 1
var up := false
var action := ""
var held := ""
var progress := {}
var nest_open := 0.0
var caught := 0.0
var elapsed := 0.0
var bees := 0.0
var cue_time := 0.0
var done := false
var leaving := false
@onready var actor = $Assassin
@onready var results = $Results

func reset_patrol() -> void:
    guard = Guard.new()
    guard.left = 786
    guard.right = 922
    guard.awareness = awareness
    guard.vision_range = sight_distance
    guard.field_of_view = viewing_angle
    guard.eye_offset = Vector2(13,-65)
    guard.capture_distance = 32
    guard.contact.vertical_tolerance = 30
    guard.chase_speed = 159
    guard.x = 850
    guard.direction = -1
    cook.reset(guard)
    update_cone()

func update_cone() -> void:
    $VisionCone.position = Vector2(guard.x, Guard.FLOOR_Y)
    $VisionCone.present(guard, sight_blockers, not done and caught == 0)

func _ready() -> void:
    reset_patrol()
    $Backdrop.scale = Vector2(1152,648)/$Backdrop.texture.get_size()
    results.chapter = Chapter
    handling.contact.connect(contact)
    $Raccoon.found.connect(func(id): progress[id] = true; tell("A masked face vanishes into the bracken."))
    actor.present(feet,&"idle",1)

func tell(value: String) -> void:
    $Cue.text = "  "+value+"  "
    $Cue.show()
    cue_time = 3.4

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        tap(make_canvas_position_local(event.position))

func tap(p: Vector2) -> void:
    if leaving: return
    if done:
        var button: StringName = results.action_at(p)
        leaving = button != &""
        match button:
            &"comic": Adventure.reader(get_tree(),Chapter,results.save_path)
            &"replay": get_tree().reload_current_scene()
            &"chapters": get_tree().change_scene_to_file(Adventure.MENU)
        return
    if ladder or handling.recipe or caught > 0 or action == "leave": return
    lower_destination = INF
    p = $InteractionIndicator.resolve_tap(p)
    if $Raccoon.try_tap(to_global(p)): return
    for x in RUNGS:
        if absf(p.x-x) <= 26 and p.y >= 298 and p.y <= 528:
            target = x
            action = "ladder"
            return
    for id in SPOTS:
        if p.distance_to(SPOTS[id]) > 30 or (id in ICONS and progress.has(id)): continue
        if id == "nest" and progress.has("opened") or id == "whistle" and not progress.has("opened"): continue
        if up != (id in ["nest","whistle","hive"]):
            tell("That is on the other side of the branches.")
            return
        action = id
        target = SPOTS[id].x - 27
        return
    if up and p.x >= 45 and p.x <= 1100 and absf(p.y-521)<32:
        lower_destination = p.x
        target = Ladder.closest_route(RUNGS,feet.x,p.x)
        action = "ladder"
        return
    if absf(p.y-feet.y)<52:
        target = clampf(p.x,246,705) if up else clampf(p.x,45,1100)
        action = ""

func arrive() -> void:
    var id := action
    action = ""
    match id:
        "ladder":
            ladder = Ladder.new()
            ladder.center_x = feet.x
            ladder.landing_x = feet.x
            ladder.begin(-1 if up else 1)
        "dish":
            if progress.has("honey"):
                progress.bait = true
                tell("Warm honey. One bee has already noticed.")
            else: tell("An empty saucer. Bees nose around its sticky rim.")
        "hive":
            if progress.has("bait") and guard.distract(433):
                progress.flushed = true
                bees = 12
                tell("The cook goes after the bees and leaves the map unguarded.")
            else: tell("The bees circle once, then settle back in.")
        "nest":
            progress.opened = true
            tell("A sliver of carved willow peeks through the twigs.")
        "fragment","honey","whistle":
            if id == "fragment" and not progress.has("flushed"):
                tell("The cook guards a torn map on the table.")
                return
            var item := Item.new()
            item.id = id
            item.interaction_position = feet
            handling.request(Sequences.recipe_for(item))
            facing = 1
        "exit":
            if progress.has("fragment"):
                target = 1100
                action = "leave"
            else: tell("A torn scrap lies on the cook’s table.")
        "leave":
            done = true
            $Cue.hide()
            $Raccoon.cancel_reaction()
            actor.hide()
            var loot: Array[Event] = []
            for key in Chapter.achievement_ids():
                if progress.has(key):
                    var entry := Event.new()
                    entry.id = key
                    entry.icon = ICONS[key]
                    loot.append(entry)
            results.present(progress,loot)

func contact(id: StringName, cue: StringName) -> void:
    match cue:
        &"hand_contact":
            held = id
            $Assassin/Handling.take(ICONS[id],Vector2.ZERO,Vector2(0.65,0.65),0.5)
        &"item_stored": $Assassin/Handling.conceal_in_pouch()
        &"inventory_committed":
            progress[id] = true
            $Assassin/Handling.stow()
            tell({"honey":"A pot of wild honey.","whistle":"A willow whistle. Still in tune.","fragment":"Two pieces. The edges fit."}[id])

func _process(dt: float) -> void:
    if done: return
    elapsed += dt
    nest_open = move_toward(nest_open,float(progress.has("opened")),dt*3.5)
    cue_time -= dt
    bees = maxf(0,bees-dt)
    if cue_time <= 0: $Cue.hide()
    queue_redraw()
    if caught > 0:
        cook.advance(guard, dt)
        caught = maxf(0,caught-dt)
        if caught == 0:
            feet = Vector2(182,521)
            up = false
            target = feet.x
            facing = 1
            reset_patrol()
            actor.present(feet,&"idle",facing)
        return
    var previous_x := feet.x
    if ladder:
        ladder.advance(dt)
        feet = ladder.root
        actor.present_ladder(ladder)
        if not ladder.playing:
            ladder = null
            up = not up
            target = lower_destination if not up and is_finite(lower_destination) else feet.x
            lower_destination = INF
    elif handling.recipe:
        handling.advance(dt,feet,actor.sprite_frames)
        if handling.beat:
            actor.present_sample(feet,handling.beat.animation,1,handling.sample_frame)
            $Assassin/Handling.present_cel(handling.beat.animation,handling.sample_frame,1)
        else:
            $Assassin/Handling.clear()
            held = ""
    elif feet.x != target:
        var before := feet.x
        feet.x = move_toward(feet.x,target,225*dt)
        var dx := feet.x-before
        facing = 1 if dx > 0 else -1
        actor.present_gait(feet,&"walk",facing,dx)
    elif action != "" and (action != "whistle" or nest_open >= 1.0): arrive()
    else: actor.present_rest(feet,facing,dt)

    if not done and guard.update(dt, feet, false, true, sight_blockers, previous_x):
        feet = guard.contact_anchor
        lower_destination = INF
        caught = 0.85
        ladder = null
        handling.clear()
        held = ""
        action = ""
        $Assassin/Handling.clear()
        actor.present(feet,&"captured",facing)
        tell("The cook puts the lid back on the trouble.")
    cook.advance(guard, dt)
    update_cone()

func _draw() -> void:
    var bark := Color("665340")
    var straw := Color("bea176")
    draw_colored_polygon(PackedVector2Array([Vector2(217,306),Vector2(454,301),Vector2(720,305),Vector2(697,316),Vector2(451,314),Vector2(238,321)]),bark)
    for x in range(247,710,34):
        draw_line(Vector2(x,306),Vector2(x+20,305),straw,2,true)
    for x in RUNGS:
        draw_line(Vector2(x-17,303),Vector2(x-18,522),bark,6,true)
        draw_line(Vector2(x+16,303),Vector2(x+18,522),bark,6,true)
        for i in 9:
            draw_line(Vector2(x-17,325+i*23),Vector2(x+17,325+i*23),straw,4,true)
    draw_line(Vector2(490,291),Vector2(490,306),bark,4)
    draw_texture_rect(HIVE,Rect2(465,242,50,54),false)
    draw_line(Vector2(335,297),Vector2(388,297),bark,9,true)
    # The whistle is already in the nest. Inspection moves only its cover.
    if not progress.has("whistle") and held != &"whistle":
        draw_texture_rect(ICONS.whistle,Rect2(347,264,34,34),false)
    var spread := smoothstep(0,1,nest_open)
    for side in [-1,1]:
        var rim: Vector2 = SPOTS.nest + Vector2(side*(2+15*spread),-8+6*spread)
        draw_set_transform(rim,side*spread*0.16,Vector2(side,1))
        draw_texture(NEST_WEAVE,Vector2(-4,-2))
    draw_set_transform(Vector2.ZERO)
    draw_set_transform(Vector2(433,510),0,Vector2(1,0.32))
    draw_circle(Vector2.ZERO,28,bark)
    draw_circle(Vector2(0,-5),22,Color("d8ac59") if progress.has("bait") else straw)
    draw_set_transform(Vector2.ZERO)
    for x in [144,895]:
        draw_line(Vector2(x-19,509),Vector2(x+27,509),bark,5)
        draw_line(Vector2(x-14,509),Vector2(x-16,521),bark,4)
        draw_line(Vector2(x+23,509),Vector2(x+24,521),bark,4)
    for id in ["honey","fragment"]:
        if progress.has(id) or held == id: continue
        draw_texture_rect(ICONS[id],Rect2(SPOTS[id]-Vector2(17,17),Vector2(34,34)),false)
    draw_texture_rect(EXIT,Rect2(1040,448,80,80),false)
    draw_rect(SUPPLY_CRATE, Color("76604a"))
    for slat in 5:
        var y := SUPPLY_CRATE.position.y + slat*16
        draw_line(Vector2(963,y+2),Vector2(1012,y),bark,2,true)
    draw_line(Vector2(966,516),Vector2(1009,442),straw,5,true)
    var bee_center := Vector2(488,259)
    if bees > 0: bee_center = bee_center.lerp(Vector2(433,484),smoothstep(0,2,12-bees))
    for i in 7:
        var at := bee_center+Vector2(cos(elapsed*3+i)*34,sin(elapsed*4+i*2)*13)
        draw_circle(at,2.5,Color("493b2d"))
        draw_circle(at+Vector2(1,-2),1.6,Color("edce86"))
    cook.draw(self, guard)
    if not done and caught == 0:
        preload("res://scripts/gaoler_vision.gd").draw_meter(self, guard, Vector2(guard.x, Guard.FLOOR_Y))


func offer_interactions() -> void:
    if done or caught > 0 or ladder or handling.recipe or action == "leave": return
    var pin = $InteractionIndicator
    pin.context(feet,"ladder_%d" % int(target) if action == "ladder" else action)
    for x in RUNGS:
        var base := Vector2(x,feet.y)
        pin.offer("ladder_%d" % x,"down" if up else "up",base,Vector2(x,310 if up else 500))
    for id in SPOTS:
        if up != (id in ["nest","whistle","hive"]) or progress.has(id): continue
        var kind := &"pickup"
        match id:
            "nest":
                if progress.has("opened"): continue
                kind = &"inspect"
            "whistle":
                if nest_open < 1.0: continue
            "hive": kind = &"operate" if progress.has("bait") and guard.state not in [guard.ALERT,guard.CHASE,guard.CAPTURE] else &"inspect"
            "dish":
                if progress.has("bait"): continue
                kind = &"operate" if progress.has("honey") else &"inspect"
            "fragment":
                if not progress.has("flushed"): kind = &"inspect"
            "exit": kind = &"exit" if progress.has("fragment") else &"inspect"
        var spot: Vector2 = SPOTS[id]
        pin.offer(id,kind,Vector2(spot.x-27,feet.y),spot)
