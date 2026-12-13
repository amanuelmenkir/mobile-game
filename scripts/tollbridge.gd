extends Node2D

const Layout = preload("res://scripts/bridge_layout.gd")
const Chapter = preload("res://data/chapters/tollbridge.tres")
const Adventure = preload("res://scripts/adventure.gd")
const Event = preload("res://scripts/discovery_event.gd")
const Item = preload("res://scripts/collectible_definition.gd")
const Sequences = preload("res://scripts/collectible_sequences.gd")
const Guard = preload("res://scripts/bridge_patroller.gd")
const Ladder = preload("res://scripts/ladder_contact_motion.gd")
const Mechanism = preload("res://scripts/repairable_mechanism.gd")
var winch := Mechanism.new("pin","socket","repaired","jarred")
var handling := preload("res://scripts/interaction_controller.gd").new()
var checkpoint := preload("res://scripts/traversal_checkpoint.gd").new()
var optional := preload("res://scripts/optional_objectives.gd").new(Layout.GROUPS)
var guard := Guard.new()
const NET_APPROACH_X := 1108.0  # Stand clear of the animal's path west to the skiff.
var lower_destination := INF
var ladder: Ladder
var progress := {}
var feet := Vector2(115,Layout.DECK)
var track := 0
var target := 115.0
var facing := 1
var action := ""
var held := ""
var concealed := false
var done := false
var departing := false
var caught := 0.0
var catches := 0
var clock := 0.0
var knock := 0.0
var plank := 0.0
var guard_phase := 0.0
var guard_speed := 0.0
var notice_time := 0.0
@onready var actor = $Assassin
@onready var results = $Paper/Results
@onready var props = $Props
@onready var message = $Paper/Message

func _ready() -> void:
    $Landscape.scale = Vector2(Layout.WIDTH,648) / $Landscape.texture.get_size()
    handling.contact.connect(item_event)
    results.chapter = Chapter
    $Raccoon.found.connect(func(_id): discover("raccoon"))
    checkpoint.remember(feet,progress)
    actor.present(feet,&"idle",1)
    update_camera()

func tell(value: String) -> void:
    notice_time = 3.4
    message.text = "  "+value+"  "
    message.show()

func discover(id: String) -> void:
    progress[id] = true
    var stamp := optional.discover(id)
    $Paper/Stamps.present(optional.earned)
    if stamp != "":
        tell("★  "+{"collection":"The bridge curios, together again.","rescue":"One wet raccoon, safely ashore.","stash":"The ferryman’s silver bell."}[stamp])
    else:
        var descriptions := {
            "button":"A coat button with a thread still caught in it.",
            "cup":"The cooper’s cup, chipped at the rim.",
            "whistle":"A bird call carved for the riverbank.",
            "coin":"An old toll penny lodged in the path."
        }
        tell("%s   %d / 4" % [descriptions[id],optional.count("collection")])
    remember()

func remember() -> void:
    var at := Vector2(1970,Layout.DECK) if feet.x > 1850 and track == 0 else Vector2(650,Layout.PASSAGE)
    checkpoint.remember(at,progress)

func update_camera() -> void:
    $Camera.position = Vector2(clampf(feet.x,576,Layout.WIDTH-576),324)
    $Camera.force_update_scroll()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if done:
            result_input(results.make_canvas_position_local(event.position))
        else:
            tap(make_canvas_position_local(event.position))

func result_input(point: Vector2) -> void:
    if departing: return
    var choice: StringName = results.action_at(point)
    departing = choice != &""
    match choice:
        &"replay": get_tree().reload_current_scene()
        &"chapters": get_tree().change_scene_to_file(Adventure.MENU)
        &"comic": Adventure.reader(get_tree(),Chapter,results.save_path)

func tap(point: Vector2) -> void:
    if ladder or handling.recipe or caught > 0 or done or action == "leave": return
    lower_destination = INF
    point = $InteractionIndicator.resolve_tap(point)
    if concealed:
        concealed = false
        actor.present(feet,&"idle",facing)
    if track == 1 and progress.has("untied") and not progress.has("raccoon") and $Raccoon.hit_area.has_point($Raccoon.to_local(to_global(point))):
        go(NET_APPROACH_X,"net")
        return
    for x in Layout.LADDERS:
        if absf(point.x-x)<29 and point.y >= Layout.DECK-20 and point.y <= Layout.PASSAGE+14:
            go(x,"ladder")
            return
    for id in Layout.OBJECTS:
        if not Layout.available(id,progress) or point.distance_to(Layout.OBJECTS[id]) > 32: continue
        if int(id in Layout.BELOW) != track:
            tell("Those timbers are on the other level.")
            return
        go(NET_APPROACH_X if id == "net" else approach_x(id),id)
        return
    if track == 0 and Layout.RANGES[1].x <= point.x and point.x <= Layout.RANGES[1].y and absf(point.y-Layout.PASSAGE)<32:
        lower_destination = point.x
        go(Ladder.closest_route(Layout.LADDERS,feet.x,point.x),"ladder")
        return
    if absf(point.y-feet.y) < 64:
        go(point.x,"")

func approach_x(id: String) -> float:
    if id in ["barrel","board"]:
        return Layout.OBJECTS[id].x - 38
    return Layout.OBJECTS[id].x - (27 if pickup(id) else 12)

func pickup(id: String) -> bool:
    return id in Layout.TREASURES or id in ["pin","purse"]

func go(x: float, intent: String) -> void:
    target = clampf(x,Layout.RANGES[track].x,Layout.RANGES[track].y)
    action = intent
    if track == 0 and not progress.has("opened") and target >= 2180:
        target = 2150
        action = "gap"

func interact() -> void:
    var id := action
    action = ""
    if id == "purse" and not progress.has("jarred"):
        tell("The purse hook is wedged in the toll rack.")
        return
    if id == "pin" and not progress.has("socket"):
        tell("A spare brass cog. What does it turn?")
        return
    if pickup(id):
        var item := Item.new()
        item.id = id
        item.interaction_position = feet
        handling.request(Sequences.recipe_for(item))
        facing = 1
        return
    match id:
        "ladder":
            ladder = Ladder.new()
            ladder.center_x = feet.x
            ladder.landing_x = feet.x
            ladder.begin(-1 if track == 0 else 1)
        "barrel":
            progress.barrel_open = true
            if progress.has("socket"):
                tell("Behind the barrel, a cog with the very same teeth.")
            else:
                tell("A spare cog hangs behind the barrel. Where does it fit?")
        "clue":
            progress.mark = true
            tell("Three wave cuts. The ferryman marked his own timber.")
        "board":
            if progress.has("mark"):
                progress.board_open = true
                tell("The marked board swings aside on a nail.")
            else: tell("Three small cuts interrupt the grain.")
        "drum":
            match winch.use(progress):
                Mechanism.Outcome.ACTIVATED:
                    guard.investigate(841)
                    knock = 1.8
                    tell("CLONK. A very expensive-sounding noise.")
                Mechanism.Outcome.REPAIRED:
                    tell("The brass cog seats neatly. The drum can turn again.")
                Mechanism.Outcome.MISSING_PART:
                    if progress.has("barrel_open"):
                        tell("Those teeth match the cog on the cooper’s peg.")
                    else:
                        tell("A cog is missing. The cooper keeps spares by the barrels.")
        "net":
            facing = -1
            actor.present_rest(feet,facing,0.0)
            if progress.has("untied"):
                $Raccoon.try_tap($Raccoon.to_global(Vector2(0,-20)))
            else:
                progress.snare = true
                tell("Two small paws tug against the net. Its rope runs west.")
        "cleat":
            if progress.has("snare"):
                progress.untied = true
                tell("The net lifts. A damp little nose peeks out.")
            else: tell("A taut line leads under the next arch.")
        "cover":
            concealed = true
            actor.present(feet,&"hide",facing)
            tell("Behind the packing case, even a green hood disappears.")
        "lock":
            if progress.has("purse"):
                progress.opened = true
                tell("The purse key fits. The landing plank lowers.")
            else: tell("A brass lock holds the landing plank upright.")
        "gap": tell("The landing plank is still raised.")
        "exit": go(2570,"leave")
        "leave": finish()
    if id in ["drum","barrel","board","cleat","net","clue","lock"]:
        remember()

func finish() -> void:
    done = true
    actor.hide()
    message.hide()
    $Paper/Stamps.hide()
    var loot: Array[Event] = []
    for group in Layout.GROUPS:
        if optional.earned.has(group):
            var event := Event.new()
            event.id = group
            event.icon = {"collection":props.textures.cup,"rescue":preload("res://assets/ui/raccoon_peek.svg"),"stash":props.textures.cache}[group]
            loot.append(event)
    results.present(optional.earned,loot)

func item_event(id: StringName, cue: StringName) -> void:
    match cue:
        &"hand_contact":
            held = id
            $Assassin/Handling.take(props.textures[id],Vector2.ZERO,Vector2(0.5,0.5),0.55)
        &"item_stored": $Assassin/Handling.conceal_in_pouch()
        &"inventory_committed":
            $Assassin/Handling.stow()
            if id in Layout.TREASURES: discover(id)
            else:
                progress[id] = true
                if id == &"purse":
                    progress.fragment = true
                    tell("Inside the toll purse: a landing key and a torn map.")
                else: tell("A brass cog, just the size of the empty socket.")
                remember()

func capture_thief() -> void:
    lower_destination = INF
    catches += 1
    caught = 1.15
    action = ""
    handling.clear()
    $Assassin/Handling.clear()
    held = ""
    ladder = null
    $Raccoon.cancel_reaction()
    actor.present(feet,&"captured",facing)
    tell("The toll for sneaking? Back you go.")

func recover(dt: float) -> void:
    caught = maxf(0,caught-dt)
    actor.position.y = feet.y-sin((1.15-caught)*PI/1.15)*17
    actor.rotation = sin((1.15-caught)*9)*0.15
    if caught == 0:
        feet = checkpoint.restore(progress)
        track = int(feet.y == Layout.PASSAGE)
        target = feet.x
        actor.rotation = 0
        actor.present(feet,&"idle",1)
        guard = Guard.new()
        props.reset_expression()
        update_camera()

func _process(dt: float) -> void:
    if done: return
    clock += dt
    notice_time -= dt
    if notice_time <= 0: message.hide()
    knock = move_toward(knock,0,dt)
    plank = move_toward(plank,float(progress.has("opened")),dt*1.6)
    props.net_lift = move_toward(props.net_lift,1.0 if progress.has("untied") else 0.0,dt*2.8)
    $Raccoon.present_snare(props.net_lift > 0.45,clock)
    props.advance_covers(dt,progress)
    props.queue_redraw()
    if caught > 0:
        recover(dt)
        return
    var old_x := guard.x
    var exposed := feet.y <= Layout.DECK+30 and not concealed
    var previous_state := guard.state
    var touched := guard.advance(dt,feet.x,exposed)
    props.update_expression(previous_state,guard.state,dt,touched)
    if touched:
        capture_thief()
        return
    guard_phase = fmod(guard_phase+absf(guard.x-old_x)*TAU/85,TAU)
    guard_speed = (guard.x-old_x)/maxf(dt,0.001)
    if ladder:
        ladder.advance(dt)
        feet = ladder.root
        actor.present_ladder(ladder)
        if not ladder.playing:
            ladder = null
            track = 1-track
            target = lower_destination if track == 1 and is_finite(lower_destination) else feet.x
            lower_destination = INF
    elif handling.recipe:
        handling.advance(dt,feet,actor.sprite_frames)
        if handling.beat:
            actor.present_sample(feet,handling.beat.animation,1,handling.sample_frame)
            $Assassin/Handling.present_cel(handling.beat.animation,handling.sample_frame,1)
        else:
            held = ""
            $Assassin/Handling.clear()
    elif feet.x != target:
        if track == 0 and feet.x >= 2179 and feet.x < 2300 and target > feet.x and plank < 0.98:
            return
        var previous := feet.x
        feet.x = move_toward(feet.x,target,225*dt)
        var displacement := feet.x - previous
        facing = 1 if displacement > 0 else -1
        actor.present_gait(feet,&"walk",facing,displacement)
    elif action != "" and reveal_ready(action):
        interact()
    elif not concealed:
        actor.present_rest(feet,facing,dt)
    update_camera()

const BRIDGE_ACTIONS = {"barrel":"inspect","clue":"inspect","board":"inspect","net":"inspect",
    "cleat":"operate","drum":"operate","cover":"hide","lock":"operate","exit":"exit"}

# A second tap may queue a reach while the covering prop is still moving.
func reveal_ready(id: String) -> bool:
    match id:
        "pin": return props.barrel_roll >= 1.0
        "cache": return props.board_turn >= 1.0
        "net": return not progress.has("untied") or props.net_lift >= 1.0
    return true

func offer_interactions() -> void:
    if done or caught > 0 or ladder or handling.recipe or action == "leave": return
    var pin = $InteractionIndicator
    var selection := "ladder_%d" % int(target) if action == "ladder" else action
    pin.context(feet,selection)
    for x in Layout.LADDERS:
        var base := Vector2(x,feet.y)
        pin.offer("ladder_%d" % x,"down" if track == 0 else "up",base,base-Vector2(0,12))
    for id in Layout.OBJECTS:
        if int(id in Layout.BELOW) != track or not Layout.available(id,progress): continue
        if not reveal_ready(id): continue
        var spot: Vector2 = Layout.OBJECTS[id]
        if spot.x >= 2180 and not progress.has("opened"): continue
        var kind: StringName = BRIDGE_ACTIONS.get(id,"pickup")
        match id:
            "pin":
                if not progress.has("socket"): kind = &"inspect"
            "board":
                if progress.has("mark"): kind = &"operate"
            "clue":
                if progress.has("mark"): continue
            "net":
                if progress.has("untied"): kind = &"operate"
            "cover":
                if concealed: continue
            "cleat":
                if progress.has("untied"): continue
                if not progress.has("snare"): kind = &"inspect"
            "drum":
                if not progress.has("pin") and not progress.has("repaired"): kind = &"inspect"
            "lock":
                if progress.has("opened"): continue
                if not progress.has("purse"): kind = &"inspect"
            "purse":
                if not progress.has("jarred"): kind = &"inspect"
        pin.offer(id,kind,Vector2(approach_x(id),feet.y),spot)
