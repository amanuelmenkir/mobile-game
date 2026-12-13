extends SceneTree
const CAMP = preload("res://scenes/goblin_camp.tscn")
const DT := 1.0 / 60
var camp
var failures := 0
var frames := {}
var output := OS.get_environment("COOK_REVIEW")

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
    else:
        print("PASS ", label)

func capture(label: String) -> void:
    if output.is_empty():
        return
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    var center: Vector2 = camp.get_global_transform_with_canvas() * Vector2(camp.guard.x,521)
    var crop := img.get_region(Rect2i(Vector2i(center)-Vector2i(60,115),Vector2i(120,126)))
    check(crop.save_png(output.path_join(label+".png")) == OK, label)

func run() -> void:
    root.size = Vector2i(1152,648)
    camp = CAMP.instantiate()
    root.add_child(camp)
    camp.set_process(false)
    var g = camp.guard
    var v = camp.cook
    var max_slip := 0.0
    var pivot_seen := false
    var patrol_speed_ok := false
    var contacts := [0,0]
    for tick in 340:
        var before: Vector2 = Vector2(g.x,0) + v.sole(0)
        var planted: bool = v.phase < 0.5
        camp._process(DT)
        if not output.is_empty() and tick % 4 == 0 and tick < 216:
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().get_region(Rect2i(720,399,269,143)).save_png(output.path_join("patrol_%03d.png" % tick))
        var foot := Vector2(g.x,0) + Vector2(v.sole(0))
        if planted and v.phase < 0.5 and v.movement > 0.99:
            max_slip = maxf(max_slip, before.distance_to(foot))
            contacts[int(g.direction > 0)] += 1
        pivot_seen = pivot_seen or absf(v.turn) < 0.55
        patrol_speed_ok = patrol_speed_ok or is_equal_approx(g.lane_speed,g.awareness.patrol_speed)
        if absf(v.turn) > 0.99 and v.movement > 0.99 and is_equal_approx(g.lane_speed,g.awareness.patrol_speed):
            var key := "%s_%d" % ["right" if g.direction == 1 else "left", floori(v.phase*8)]
            if not frames.has(key):
                frames[key] = true
                await capture(key)
        elif absf(v.turn) < 0.2 and not frames.has("pivot"):
            frames["pivot"] = true
            await capture("pivot")
    check(contacts.min() > 20 and max_slip < 0.01,"planted sole holds its world position on both patrol legs")
    check(frames.size() >= 16 and pivot_seen and patrol_speed_ok,"eight gait phases per direction and a pivot at patrol speed")
    g.distract(g.x-65)
    var investigated := false
    for tick in 130:
        camp._process(DT)
        if v.mode == &"investigate" and not investigated:
            investigated = true
            await capture("investigate")
    check(investigated and v.mode == &"listen" and is_zero_approx(v.movement),"investigation walks into a settled listening pose")
    camp.reset_patrol()
    camp.feet.y = 521
    g = camp.guard
    camp.feet.x = g.x - 140
    camp.target = camp.feet.x
    var states := {}
    for tick in 280:
        camp._process(DT)
        if not states.has(v.mode):
            states[v.mode] = true
        if v.mode in [&"suspicious",&"alert",&"chase",&"catch"] and not frames.has(v.mode) and (v.mode != &"catch" or v.reach >= 0.99):
            frames[v.mode] = true
            await capture(str(v.mode))
        if camp.caught > 0 and v.reach == 1:
            break
    check(states.has(&"suspicious") and states.has(&"alert") and states.has(&"chase") and states.has(&"catch"),"actual sight, pursuit and contact drive the four reaction poses")
    check(is_equal_approx(v.last_x,g.x) and camp.caught > 0,"catch stays at the guard contact anchor")
    quit(1 if failures else 0)


