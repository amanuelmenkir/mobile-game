extends Node2D
const Layout = preload("res://scripts/bridge_layout.gd")
const FOLDER := "res://assets/tollbridge/"
const KEEPER_LEG = preload("res://assets/tollbridge/keeper_leg.png")
const KEEPER = preload("res://assets/tollbridge/keeper.png")
const SKIFF = preload("res://assets/tollbridge/skiff.svg")
const WARY = preload("res://assets/tollbridge/keeper_wary.png")
const SHOCK = preload("res://assets/tollbridge/keeper_shock.png")
const CHASE = preload("res://assets/tollbridge/keeper_chase.png")
const LOST = preload("res://assets/tollbridge/keeper_lost.png")
const States = preload("res://scripts/bridge_patroller.gd").State
var net_lift := 0.0
var startle := 0.0
var search := 0.0
var pitch := 0.0
var expression: Texture2D = KEEPER

func reset_expression() -> void:
    startle = 0
    search = 0
    pitch = 0
    expression = KEEPER

func update_expression(previous: int, state: int, dt: float, caught: bool) -> void:
    var hostile := state in [States.ALERT,States.BLOCKING]
    var was_hostile := previous in [States.ALERT,States.BLOCKING]
    startle = maxf(startle-dt,0)
    search = maxf(search-dt,0)
    if hostile and not was_hostile:
        startle = 0.30
    elif (was_hostile or previous == States.SUSPICIOUS) and state in [States.PATROL,States.INVESTIGATING,States.IDLE]:
        search = 1.0
    var target_pitch := 0.0
    if caught:
        expression = CHASE
        target_pitch = 0.10
    elif hostile:
        expression = SHOCK if startle > 0 else CHASE
        target_pitch = -0.13*sin(PI*startle/0.34) if startle > 0 else 0.105
    elif state == States.SUSPICIOUS:
        expression = WARY
        target_pitch = 0.065
    elif search > 0:
        expression = LOST
        target_pitch = sin(search*TAU)*0.08
    elif state == States.INVESTIGATING:
        expression = WARY
        target_pitch = 0.04
    else:
        expression = KEEPER
    pitch = move_toward(pitch,target_pitch,dt*1.7)

const PURSE = preload("res://assets/story/purse.svg")
var textures := {}
@onready var level = get_parent()

func _ready() -> void:
    for id in Layout.OBJECTS:
        textures[id] = PURSE if id == "purse" else load(FOLDER+id+".svg")

var barrel_roll := 0.0
var board_turn := 0.0

func advance_covers(dt: float, flags: Dictionary) -> void:
    barrel_roll = move_toward(barrel_roll,float(flags.has("barrel_open")),dt / 0.48)
    board_turn = move_toward(board_turn,float(flags.has("board_open")),dt / 0.36)

func draw_workshop(flags: Dictionary) -> void:
    # The spare stays on its peg until hand contact, in either inspection order.
    var peg: Vector2 = Layout.OBJECTS.pin
    draw_line(peg-Vector2(0,14),peg+Vector2(0,21),Color("644e38"),7,true)
    if not flags.has("pin") and level.held != "pin":
        draw_texture_rect(textures.pin,Rect2(peg-Vector2(22,22),Vector2(44,44)),false)
    draw_circle(peg,2.6,Color("493c32"))
    var roll := smoothstep(0,1,barrel_roll)
    var barrel: Vector2 = Layout.OBJECTS.barrel + Vector2(59*roll,5*roll-4*sin(PI*roll))
    draw_set_transform(barrel,PI/2*roll)
    draw_texture_rect(textures.barrel,Rect2(-35,-35,70,70),false)
    draw_set_transform(Vector2.ZERO)

    var hatch: Vector2 = Layout.OBJECTS.board
    draw_rect(Rect2(hatch-Vector2(21,13),Vector2(42,27)),Color("473828"))
    if not flags.has("cache") and level.held != "cache":
        draw_texture_rect(textures.cache,Rect2(hatch-Vector2(22,22),Vector2(44,44)),false)
    var hinge := hatch+Vector2(22,-10)
    draw_set_transform(hinge,1.38*smoothstep(0,1,board_turn))
    draw_rect(Rect2(-46,-5,49,31),Color("73553e"))
    draw_texture_rect(textures.board,Rect2(-55,-23,67,67),false)
    draw_polyline(PackedVector2Array([Vector2(-32,10),Vector2(-27,5),Vector2(-22,10),Vector2(-16,4)]),Color("e2c895"),2)
    draw_circle(Vector2.ZERO,2.5,Color("3e3933"))
    draw_set_transform(Vector2.ZERO)

func _draw() -> void:
    var flags: Dictionary = level.progress
    var elapsed: float = level.clock
    var weight_drop: float = 46 * clampf(level.knock,0,1)
    var rope := Color("756043")
    draw_polyline(PackedVector2Array([Vector2(784,483),Vector2(784,351),Vector2(841,351),Vector2(841,400+weight_drop)]),rope,3,true)
    for anchor in [Vector2(784,351), Vector2(841,351)]:
        draw_line(anchor-Vector2(0,10),anchor,Color("594e3e"),5,true)
        draw_circle(anchor,6,Color("454942"),true,-1,true)
        draw_circle(anchor,3,Color("baa173"),true,-1,true)
    draw_set_transform(Vector2(841,401+weight_drop))
    draw_colored_polygon(PackedVector2Array([Vector2(-8,-3),Vector2(8,-4),Vector2(16,27),Vector2(-14,29)]),Color("675f51"))
    draw_set_transform(Vector2.ZERO)
    draw_line(Vector2(935,492),Vector2(935,375),rope,2,true)
    draw_line(Vector2(935,375),Vector2(1062,375),rope,2,true)
    var knot_y := lerpf(474,399,smoothstep(0,1,net_lift))
    draw_line(Vector2(1062,375),Vector2(1062,knot_y+2),rope,2,true)
    draw_texture_rect(textures.net,Rect2(1030,knot_y,64,50),false)
    draw_texture_rect(SKIFF,Rect2(947,489,70,33),false)
    var plank_angle: float = lerpf(-1.18,0,level.plank)
    draw_set_transform(Vector2(2180,308),plank_angle)
    draw_rect(Rect2(0,-5,122,13),Color("7c6147"))
    draw_line(Vector2(0,-4),Vector2(120,-4),Color("dfbf8e"),2.5,true)
    draw_circle(Vector2(3,1),5,Color("434742"))
    draw_circle(Vector2(3,1),2,Color("bb9a64"))
    for x in range(13,120,18):
        draw_line(Vector2(x,-4),Vector2(x+1,6),Color("b8a180"),2)
    draw_set_transform(Vector2.ZERO)
    draw_workshop(flags)
    # The rack stays behind when the purse comes off its hook.
    var hook: Vector2 = Layout.OBJECTS.purse - Vector2(0,16)
    draw_line(hook-Vector2(0,15),hook,Color("544739"),3,true)
    draw_arc(hook,5,0,PI,10,Color("463e32"),3,true)
    for id in Layout.OBJECTS:
        if id in ["barrel","pin","board","cache"]: continue
        if not Layout.available(id,flags) or level.held == id or id == "net":
            continue
        var at: Vector2 = Layout.OBJECTS[id]
        var size := Vector2(67,67)
        var angle := 0.0
        if id in Layout.TREASURES or id in ["pin","purse"]:
            size = Vector2(45,45)
        if id == "drum":
            angle = level.knock*4
        draw_set_transform(at,angle)
        draw_texture_rect(textures[id],Rect2(-size/2,size),false)
        if id == "drum":
            if flags.has("repaired"):
                draw_texture_rect(textures.pin,Rect2(-22,-22,44,44),false)
            else:
                draw_circle(Vector2.ZERO,7,Color("322d2a"))
    draw_set_transform(Vector2.ZERO)
    var guard = level.guard
    var striding: bool = absf(level.guard_speed)>1
    var rock := sin(elapsed*9)*0.027 if striding else sin(elapsed*2)*0.009
    if level.caught > 0: rock += sin(level.caught*9)*0.09
    draw_set_transform(Vector2(guard.x,Layout.DECK),rock,Vector2(guard.facing,1))
    var stride := sin(level.guard_phase) * 14.0 if striding else 0.0
    var body := Transform2D(rock, Vector2(guard.facing,1), 0.0, Vector2(guard.x,Layout.DECK))
    for side in [-1,1]:
        var hip := Vector2(-5 + side*15,-51)
        var lift := maxf(0,side*cos(level.guard_phase))*5 if striding else 0.0
        var sole := Vector2(-5 + side*(19 + stride), -lift)
        # Keep the boot sole level while the hips shift over each planted foot.
        var leg := Transform2D(Vector2.RIGHT,(sole-hip)/51.0,hip)
        draw_set_transform_matrix(body * leg)
        var light := Color(0.79,0.77,0.74) if side == -1 else Color.WHITE
        draw_texture_rect(KEEPER_LEG,Rect2(-20,0,47,51),false,light)
    # Rotate around the apron hem to keep the torso seated on the moving hips.
    draw_set_transform_matrix(body * Transform2D(pitch,Vector2(0,-38)))
    draw_texture_rect(expression,Rect2(-51,-98,100,98),false)
    if expression == KEEPER and fmod(elapsed,3.8) < 0.11:
        draw_line(Vector2(14,-82),Vector2(19,-81),Color("8c784d"),1.9,true)
    draw_set_transform(Vector2.ZERO)
    var mood: String = ["","","?","♪","!","!"][guard.state]
    if mood != "":
        draw_circle(Vector2(guard.x,135),13,Color("564c3d"))
        draw_string(ThemeDB.fallback_font,Vector2(guard.x-10,142),mood,HORIZONTAL_ALIGNMENT_CENTER,20,18,Color("f6dfaa"))
