from pathlib import Path
import re
from satchel_pose_source import closed_satchel

actor = Path("assets/characters/assassin")
manifest = (actor/"sprite_frames.tres").read_text()
for name in dict.fromkeys(re.findall(r'path="res://([^"]+\.svg)"',manifest)):
    path = Path(name)
    if path.name == "motion_v2.svg":
        continue
    source = path.read_text()
    if 'id="painted-satchel"' in source:
        continue
    # The fitted coat trim already lives in the appropriate translated (and,
    # for falling cels, rotated) torso group.
    marker = re.search(r'<g id="canonical-coat"[^>]*>.*?</g>',source,re.S)
    if not marker:
        raise ValueError(f"Missing torso registration in {path}")
    revised = marker[0].removesuffix("</g>") + '<g id="painted-satchel">'+closed_satchel()+'</g></g>'
    path.write_text(source[:marker.start()]+revised+source[marker.end():])
