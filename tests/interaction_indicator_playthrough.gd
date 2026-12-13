extends SceneTree

const Scene = preload("res://scenes/level_01.tscn")
const Target = preload("res://scripts/interaction_prompt_target.gd")
const Rule = preload("res://scripts/interaction_prompt.gd")
var failures := 0
var level
var pin

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> void:
    if ok: print("PASS ",description)
    else:
        failures += 1
        push_error(description)

func stand(x: float, floor_id: int) -> void:
    level.interaction.clear()
    level.player.land(Vector2(x,level.Player.FLOOR_Y[floor_id]),floor_id)
    pin._process(0.18)

func expect(id: StringName, kind: StringName) -> void:
    pin._process(0.18)
    check(pin.visible and pin.current == id and pin.kind == kind,"available %s uses %s" % [id,kind])

func press(at: Vector2, touch: bool) -> void:
    var event: InputEvent = InputEventScreenTouch.new() if touch else InputEventMouseButton.new()
    if not touch: event.button_index = MOUSE_BUTTON_LEFT
    event.position = level.get_global_transform_with_canvas()*at
    for down in [true,false]:
        event.pressed = down
        root.push_input(event,true)

func run() -> void:
    change_scene_to_packed(Scene)
    await scene_changed
    level = current_scene
    level.set_process(false)
    pin = level.get_node("InteractionIndicator")
    level.tutorial.dismiss()
    stand(484,0)
    expect(&"hide",&"hide")
    press(Vector2(570,490),true)
    expect(&"ladder_up",&"up")
    press(Vector2(320,478),false)
    expect(&"bell",&"operate")
    stand(560,0)
    expect(&"ladder_up",&"up")
    var directory := OS.get_environment("FOLKLORE_CAPTURE_PROMPTS")
    if not directory.is_empty():
        level.update_visuals(0)
        await RenderingServer.frame_post_draw
        check(root.get_texture().get_image().save_png(directory.path_join("ladder.png")) == OK,"render ladder prompt")
    press(pin.bubble,true)
    check(level.interaction.recipe != null and level.interaction.recipe.id == &"ladder_up","bubble touch dispatches real climb")
    stand(560,1)
    expect(&"ladder_down",&"down")
    stand(719,1)
    expect(&"seal",&"pickup")
    var item = level.collectibles.definition(&"seal")
    level.collectibles.inventory[item.id] = item
    pin._process(0)
    check(not pin.visible,"collected item loses prompt")
    stand(962,1)
    expect(&"winch",&"operate")
    stand(1011,1)
    expect(&"drop",&"down")
    press(pin.bubble,false)
    check(level.interaction.recipe.id == &"drop","chain bubble dispatches chain descent")
    stand(1060,0)
    expect(&"gate",&"inspect")
    level.portcullis_open = true
    expect(&"gate",&"exit")
    level.tutorial.settings_open = true
    pin._process(0)
    check(not pin.visible,"settings suppress world prompts")
    level.tutorial.settings_open = false
    stand(166,0)
    check(not pin.visible,"undiscovered selection-only secret stays quiet")
    press(level.collectibles.definition(&"secret").hit_area.get_center(),true)
    expect(&"secret",&"pickup")
    stand(484,0)
    var marker := Target.new()
    marker.position = Vector2(500,480)
    marker.prompt = Rule.new()
    marker.prompt.target_id = &"visitor"
    marker.prompt.priority = 10
    marker.prompt.radius = 80
    marker.prompt.action = 2
    level.add_child(marker)
    expect(&"visitor",&"inspect")
    marker.available = false
    expect(&"hide",&"hide")
    quit(1 if failures else 0)
