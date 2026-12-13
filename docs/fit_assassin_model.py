"""Fit the approved-for-review costume model to the authored interaction cels."""
from pathlib import Path
import re
from assassin_model import head, coat_trim
from character_clarity_v3 import refine_svg

root = Path("assets/characters/assassin")
files = re.findall(r'path="res://([^"]+\.svg)"',(root/"sprite_frames.tres").read_text())
mask = re.compile(r'(?P<face><path d="M\s+[-\d]+\s+(?P<y>[-\d]+)[^"]*" fill="#beaa8a"[^>]*>\s*)'
                  r'(?P<hood><path [^\n]+fill="#384b45"[^>]*>\s*)'
                  r'(?P<highlight><path [^\n]+fill="#647460"[^>]*>\s*)'
                  r'(?P<eye><path [^\n]+fill="#e4d5af"[^>]*>\s*)?')
updated = 0
for file in dict.fromkeys(files):
    p = Path(file)
    if p.name == "motion_v2.svg":
        continue
    source = p.read_text()
    if 'id="canonical-head"' in source:
        continue
    m = mask.search(source)
    assert m, p
    y = int(m["y"])
    shift = 56 if y == -20 else 0
    chin = head(m["eye"] is not None and not any(word in p.stem for word in ("defeated","collapse")))
    revised = f'<g id="canonical-head" transform="translate(0 {shift})">\n{chin}\n</g>\n'
    source = source[:m.start()] + revised + source[m.end():]
    # Layer the same fastener and stitched patch into the torso's own space.
    neckline = re.search(r'<path d="M ([-\d.]+) ([-\d.]+)[^"]+" fill="#53634e"[^\n]*',source)
    assert neckline, p
    start, top = map(float,neckline.groups())
    center = start + 13.0
    lower = top + 57
    at = source.index('<g id="collar-registration">',neckline.end())
    source = source[:at]+f'<g id="canonical-coat" transform="translate({center:.1f} {lower:.1f})">\n{coat_trim()}\n</g>\n'+source[at:]
    p.write_text(refine_svg(source, "assassin", p.stem))
    updated += 1
print(f"Fitted the canonical hood and costume details to {updated} authored cels")
