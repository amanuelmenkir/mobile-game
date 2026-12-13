extends SceneTree

const Level = preload("res://scenes/level_01.tscn")
const Guard = preload("res://scripts/guard.gd")
const STEP := 1.0 / 60.0

var failures := 0
var level
var player_sprite: AnimatedSprite2D

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, scenario: String) -> void:
    if ok:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func tap(x: float, y: float) -> void:
    var event := InputEventScreenTouch.new()
    event.position = Vector2(x, y)
    event.pressed = true
    root.push_input(event, true)

func step(frames: int = 1) -> void:
    for frame in range(frames):
        level._process(STEP)

func place(x: float, floor_id := 0) -> void:
    level.player.land(Vector2(x, 521 if floor_id == 0 else 304), floor_id)

func settle() -> void:
    for frame in range(240):
        if not level.interaction.recipe and not level.has_queued_move:
            return
        step()

func until_committed() -> void:
    for frame in range(240):
        if level.interaction.committed:
            return
        step()

func run() -> void:
    root.size = Vector2i(1152, 648)
    level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    player_sprite = level.assassin_visual.sprite

    tap(405, 550)
    step()
    check(player_sprite.animation == &"walk_start", "touch movement leads with an authored first step")
    step(20)
    check(player_sprite.animation == &"walk", "walk start blends into the continuous stride")
    for frame in range(150):
        if player_sprite.animation == &"walk_stop":
            break
        step()
    check(player_sprite.animation == &"walk_stop", "arrival uses braking cels")
    step(15)
    check(level.player.x == 405.0 and player_sprite.animation == &"idle", "walking stops exactly at its destination")

    place(315)
    tap(318, 478)
    step(3)
    check(player_sprite.animation == &"bell_strike" and not level.bell_used and level.world_art.bell_motion == null, "bell and puzzle wait for the character's strike")
    tap(405, 550)
    step(25)
    check(not level.bell_used and not level.interaction.recipe and level.player.x > 315.0, "touch retarget safely cancels before contact")
    place(315)
    tap(318, 478)
    until_committed()
    check(level.player.x == 315.0 and player_sprite.frame == 2 and level.guard.state == Guard.INVESTIGATE, "bell commits exactly on the registered contact cel")
    check(level.world_art.bell_motion != null and level.world_art.bell_motion.is_running(), "bell starts swinging at contact")
    tap(405, 550)
    step()
    check(level.player.x == 315.0 and level.interaction.committed, "post-contact tap leaves the action intact")
    settle()
    check(level.bell_used and level.player.target_x == 405.0, "queued movement resumes after follow-through")
    tap(485, 480)
    for frame in range(240):
        step()
        if level.gaoler_visual.sprite.animation == &"inspect_bell":
            break
    check(level.gaoler_visual.sprite.animation == &"inspect_bell" and level.guard.x == 320.0, "gaoler inspects the actual bell station")

    level.restart()
    place(484)
    tap(485, 480)
    step(3)
    check(player_sprite.animation == &"crouch" and not level.player.hidden, "the assassin stays exposed until the curtain contact")
    until_committed()
    check(level.player.hidden and level.world_art.curtain_motion.is_running(), "cover and curtain motion start together")
    settle()
    check(player_sprite.animation == &"hide", "tuck transitions to concealed idle")
    tap(405, 550)
    step()
    check(player_sprite.animation == &"emerge" and level.player.hidden, "leaving cover starts with an emerge pose")
    settle()
    check(not level.player.hidden and level.player.target_x == 405.0, "emerge commits exposure and resumes the buffered walk")

    level.restart()
    place(560)
    tap(563, 350)
    var phases := {}
    var max_delta := 0.0
    var previous: Vector2 = level.player.position()
    for frame in 230:
        step()
        var motion = level.interaction.ladder_motion
        if motion:
            var phase: int = 0 if motion.cursor < motion.MOUNT else (1 if motion.cursor < motion.DURATION - motion.TOP_OUT else 2)
            phases[phase] = true
        var next: Vector2 = level.player.position()
        max_delta = maxf(max_delta, next.distance_to(previous))
        previous = next
        if not level.interaction.recipe:
            break
    check(phases.size() == 3 and max_delta < 7.0, "shared ladder mount, rung travel and top-out are continuous")
    check(level.player.position() == Vector2(560, 304) and level.player.floor_id == 1, "top-out lands feet on the original upper anchor")
    tap(563, 350)
    step()
    check(level.interaction.ladder_motion and level.interaction.ladder_motion.rail_slide, "descending grips the rails")
    settle()
    check(level.player.position() == Vector2(560, 521), "descent mounts and settles exactly at the lower floor")

    place(824, 1)
    tap(846, 271)
    var states := {}
    max_delta = 0.0
    previous = level.player.position()
    for frame in range(160):
        step()
        states[player_sprite.animation] = true
        var next: Vector2 = level.player.position()
        max_delta = maxf(max_delta, next.distance_to(previous))
        previous = next
        if player_sprite.animation == &"hang_traverse":
            check_ledge_anchor(next)
        if not level.interaction.recipe:
            break
    check(states.has(&"ledge_reach") and states.has(&"ledge_grab") and states.has(&"hang_idle") and states.has(&"hang_traverse") and states.has(&"pull_up") and states.has(&"land"), "gap route uses reach, grab, traverse, pull-up and landing")
    check(max_delta < 8.0 and level.player.position() == Vector2(926, 304), "ledge route is interpolated and lands at the original anchor")

    place(737, 1)
    tap(738, 264)
    step(3)
    check(not level.objective_item and level.world_art.seal.visible, "seal stays in its niche before pickup contact")
    until_committed()
    check(not level.objective_item and level.item_handling.carrying(), "pickup contact carries the seal without committing inventory")
    settle()
    check(level.objective_item and not level.item_handling.carrying(), "seal is committed once it reaches the satchel")
    place(962, 1)
    tap(970, 259)
    step(3)
    check(not level.portcullis_open and player_sprite.animation == &"winch_turn", "winch holds the gate closed through anticipation")
    until_committed()
    check(level.portcullis_open and player_sprite.frame == 3 and level.world_art.gate_motion.is_running() and level.world_art.gate_bars.visible, "winch commit starts the lever and mechanical lift")
    await create_timer(0.2).timeout
    check(level.world_art.gate_bars.region_enabled and level.world_art.lever.rotation_degrees > 0.0, "portcullis progresses visibly before the open pose")
    await create_timer(0.4).timeout
    check(not level.world_art.gate_bars.visible and level.world_art.gate_raised.visible, "portcullis settles in its raised position")
    settle()
    place(1011, 1)
    tap(1014, 415)
    var descent_cels: Array[StringName] = []
    var previous_drop: Vector2 = level.player.position()
    var max_drop := 0.0
    var continuous := true
    var gripped := false
    var elapsed := 0.0
    while level.interaction.recipe and elapsed < 2.0:
        step()
        elapsed += STEP
        var current_drop: Vector2 = level.player.position()
        continuous = continuous and current_drop.y >= previous_drop.y and current_drop.x == 1011.0
        max_drop = maxf(max_drop, previous_drop.distance_to(current_drop))
        previous_drop = current_drop
        if not level.interaction.beat:
            continue
        var clip := player_sprite.animation
        if descent_cels.is_empty() or descent_cels[-1] != clip:
            descent_cels.append(clip)
        if not gripped and level.interaction.committed:
            gripped = true
            check(clip == &"chain_grab" and player_sprite.frame == 4 and level.world_art.descent_motion.is_running(),
                "the chain sways at the authored grab contact")
    check(gripped and descent_cels == [&"chain_grab", &"chain_slide", &"chain_release"],
        "chain mounts, slides and releases through three dedicated clips")
    check(continuous and max_drop < 8.0 and elapsed < 1.06,
        "the descent eases downward without a snap or ladder-length hold")
    check(level.player.floor_id == 0 and level.player.position() == Vector2(1011, 521),
        "chain descent keeps the authored lower anchor")
    tap(946, 552)
    step(14)
    check(level.player.x < 1011.0 and not player_sprite.animation.begins_with("chain"), "the landing returns tap-to-move control")
    level.restart()
    check(not level.objective_item and not level.portcullis_open and not level.interaction.recipe, "reset clears animation and puzzle state")

    quit(1 if failures else 0)

func check_ledge_anchor(anchor: Vector2) -> void:
    if not is_equal_approx(anchor.y, 380.0):
        check(false, "traverse keeps hands at the ledge height")
