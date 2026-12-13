extends SceneTree
const Level = preload("res://scenes/level_01.tscn")
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, scenario: String) -> void:
    if condition:
        print("PASS ", scenario)
    else:
        failures += 1
        push_error(scenario)

func frames_registered(actor) -> bool:
    for clip in actor.sprite_frames.get_animation_names():
        for frame in range(actor.sprite_frames.get_frame_count(clip)):
            var texture: Texture2D = actor.sprite_frames.get_frame_texture(clip, frame)
            var height := 132 if clip in [&"ledge_grab", &"hang_idle", &"hang_traverse", &"pull_up"] else 110
            if texture.get_size() != Vector2(100, height):
                return false
    return actor.sprite.offset == Vector2(0, -49) and actor.sprite.scale == Vector2.ONE

func run() -> void:
    var level = Level.instantiate()
    root.add_child(level)
    level.set_process(false)
    var assassin = level.assassin_visual
    var gaoler = level.gaoler_visual
    check(frames_registered(assassin), "standing cels keep their registration and hanging cels have room below the grip")
    check(frames_registered(gaoler), "every gaoler clip retains its 100x110 cel and original foot pivot")

    var tall_cels_valid := true
    for clip in [&"hang_idle", &"hang_traverse"]:
        for frame in assassin.sprite_frames.get_frame_count(clip):
            var texture: Texture2D = assassin.sprite_frames.get_frame_texture(clip, frame)
            var image := texture.get_image()
            var bottom := image.get_used_rect().end.y
            tall_cels_valid = tall_cels_valid and bottom > 116 and bottom < 132
    check(tall_cels_valid, "every suspended cel paints below the old atlas edge and leaves transparent padding")
    var trousers_visible := true
    for clip in [&"ledge_reach", &"ledge_grab", &"hang_idle", &"hang_traverse", &"pull_up", &"land",
            &"chain_grab", &"chain_slide", &"chain_release"]:
        for frame in assassin.sprite_frames.get_frame_count(clip):
            var texture: Texture2D = assassin.sprite_frames.get_frame_texture(clip, frame)
            var image := texture.get_image()
            var near_pixels := 0
            var far_pixels := 0
            for y in range(65, image.get_height()):
                for x in range(30, 70):
                    var pigment := image.get_pixel(x, y)
                    near_pixels += int(pigment.is_equal_approx(Color("50594b")))
                    far_pixels += int(pigment.is_equal_approx(Color("464f42")))
            var visible := near_pixels >= 18 and far_pixels >= 18
            if not visible:
                print("Trouser pigment coverage in ", clip, ":", frame, " = ", near_pixels, "/", far_pixels)
            trousers_visible = trousers_visible and visible
    check(trousers_visible, "both trouser legs are present and exposed in every traversal cel")
    check(level.world_art.z_index < assassin.z_index, "platform artwork renders behind the full assassin silhouette")
    var tint_only := true
    for track_clip in assassin.pose.get_animation_list():
        var track_animation: Animation = assassin.pose.get_animation(track_clip)
        for track in track_animation.get_track_count():
            tint_only = tint_only and track_animation.track_get_path(track) == NodePath("ContactOffset/AnimatedSprite2D:modulate")
    check(tint_only, "AnimationPlayer only owns tint, never frames, visibility, or traversal transforms")
    var anchor := Vector2(869, 380)
    var correction := Vector2(1.25, 0)
    for facing in [1, -1]:
        for frame in range(12):
            assassin.present_sample(anchor, &"hang_traverse", facing, frame, correction)
        check(not assassin.sprite.is_playing() and assassin.sprite.frame == 11, "traversal frame selection is exclusively sampled")
        check(assassin.position == anchor and assassin.contact_offset.position == correction and assassin.sprite.position == Vector2.ZERO and assassin.sprite.offset.y == -38.0, "sampled hang uses exactly one contact offset in facing %d" % facing)
    assassin.present_sample(Vector2(900, 346), &"pull_up", 1, 2)
    check(assassin.contact_offset.position == Vector2.ZERO and assassin.sprite.position == Vector2.ZERO and assassin.sprite.offset.y == -38.0, "pull-up clears the previous contact offset")
    assassin.present(Vector2(484, 521), &"hide", 1)
    await process_frame
    check(assassin.position == Vector2(484, 521) and assassin.sprite.position == Vector2.ZERO and assassin.sprite.modulate.a < 1, "hide applies tint without moving the sprite pivot")
    assassin.present(Vector2(484, 521), &"idle", 1)
    await process_frame
    check(assassin.sprite.modulate == Color.WHITE and assassin.sprite.position == Vector2.ZERO, "return to standing clears tint without moving the pivot")
    quit(1 if failures else 0)

