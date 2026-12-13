extends SceneTree
## From the project root: godot --headless --script docs/art_pass_v1/rasterize.gd -- <svg directory>
func _initialize() -> void:
    var source := OS.get_cmdline_user_args()[0]
    var paper := FastNoiseLite.new()
    paper.seed = 4781
    paper.frequency = 0.38
    var pigment := FastNoiseLite.new()
    pigment.seed = 926
    pigment.frequency = 0.036
    var failed := false
    for filename in DirAccess.get_files_at(source):
        if filename.get_extension() != "svg":
            continue
        var image := Image.new()
        var err := image.load_svg_from_string(FileAccess.get_file_as_string(source.path_join(filename)))
        if err == OK:
            var recessed := filename in ["bg_masonry.svg", "arch_recesses.svg", "floor_stone.svg"]
            add_pigment(image, paper, pigment, 0.70 if recessed else 1.0)
            err = image.save_png("res://assets/environment/hollow_gaol/%s.png" % filename.get_basename())
        if err != OK:
            push_error("%s: %s" % [filename, error_string(err)])
            failed = true
    quit(1 if failed else 0)

func add_pigment(image: Image, paper: FastNoiseLite, pigment: FastNoiseLite, strength: float) -> void:
    # The source shapes carry most of the shading. This leaves a light paper tooth.
    for y in range(image.get_height()):
        for x in range(image.get_width()):
            var swatch := image.get_pixel(x, y)
            if swatch.a == 0:
                continue
            var tooth := paper.get_noise_2d(x, y) * 0.012
            var load := pigment.get_noise_2d(x * 0.62 + y * 0.20, y * 1.42) * 0.030
            var shift := (tooth + load) * strength
            image.set_pixel(x, y, Color(
                clampf(swatch.r + shift, 0.0, 1.0),
                clampf(swatch.g + shift * 0.92, 0.0, 1.0),
                clampf(swatch.b + shift * 0.79, 0.0, 1.0),
                swatch.a
            ))
