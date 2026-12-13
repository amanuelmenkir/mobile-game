extends SceneTree

const Frames = preload("res://assets/characters/assassin/sprite_frames.tres")
const CEL := Vector2i(100, 110)
var output: String

func atlas_cel(texture: Texture2D) -> Image:
    if texture is AtlasTexture:
        return texture.atlas.get_image().get_region(Rect2i(texture.region))
    return texture.get_image()

func image_tag(frame: Image, label: String) -> String:
    var data := Marshalls.raw_to_base64(frame.save_png_to_buffer())
    return '<figure><img alt="%s" src="data:image/png;base64,%s"><figcaption>%s</figcaption></figure>' % [label, data, label]

func shell_page(title: String, body: String) -> String:
    return """<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>%s</title>
<style>body{background:#252d2e;color:#e6dbc1;font:17px Georgia,serif;margin:3vw} h1,h2{font-weight:normal} section{margin-bottom:32px} .strip{display:flex;flex-wrap:wrap;gap:7px} figure{margin:0;text-align:center} img{display:block;width:100px;height:110px;background:linear-gradient(#394447 94.5%%,#82775d 94.5%%,#82775d 95.3%%,#394447 95.3%%);border:1px solid #77725c} figcaption{padding-top:3px} .model img{width:200px;height:220px}</style>
<h1>%s</h1>%s</html>""" % [title,title,body]

func write_page(name: String, contents: String) -> void:
    var file := FileAccess.open(output.path_join(name), FileAccess.WRITE)
    file.store_string(contents)

func _initialize() -> void:
    output = OS.get_cmdline_user_args()[0]
    var model := '<p>Original SVG model candidate · facing right · ground origin (50, 104)</p><div class="strip model">'
    var choices := [[&"idle",0,"Neutral standing"],[&"walk",0,"Walking contact"],[&"climb",0,"Rung contact"],[&"hang_idle",0,"Fixed-grip hanging"]]
    var canvas := Image.create_empty(400,110,false,Image.FORMAT_RGBA8)
    canvas.fill(Color("#394447"))
    for index in range(choices.size()):
        var pose: Array = choices[index]
        var frame := atlas_cel(Frames.get_frame_texture(pose[0],pose[1]))
        canvas.blend_rect(frame, Rect2i(Vector2i.ZERO,CEL),Vector2i(index*100,0))
        model += image_tag(frame,pose[2])
    canvas.resize(800,220,Image.INTERPOLATE_NEAREST)
    canvas.save_png(output.path_join("assassin-model.png"))
    write_page("assassin-model.html", shell_page("Assassin model",model+"</div><p>Moss bonnet, ochre catch, layered collar, weathered stitched coat, charcoal leggings, blunt boots.</p>"))

    var qc := '<p>The baseline crosses y=104 on each cel. The caption gives the frame index and the hold in seconds.</p>'
    var counted := 0
    for clip in Frames.get_animation_names():
        qc += '<section><h2>%s</h2><div class="strip">' % clip
        for frame_index in range(Frames.get_frame_count(clip)):
            var frame := atlas_cel(Frames.get_frame_texture(clip,frame_index))
            if frame.get_size() != CEL or frame.get_used_rect().size == Vector2i.ZERO:
                push_error("Blank or unregistered cel %s %d" % [clip,frame_index])
                quit(1)
                return
            var seconds := Frames.get_frame_duration(clip,frame_index) / Frames.get_animation_speed(clip)
            qc += image_tag(frame,"%02d · %.3fs" % [frame_index + 1,seconds])
            counted += 1
        qc += "</div></section>"
    write_page("assassin-frame-review.html",shell_page("Assassin frame review",qc))
    print("QC exported and verified ",counted," frame entries in ",Frames.get_animation_names().size()," clips")
    quit()

