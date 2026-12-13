"""Register the painted collars on the existing referenced, non-atlas cels."""
from pathlib import Path
import re
import sys

GUIDES = Path(sys.argv[2]) if len(sys.argv) == 3 and sys.argv[1] == "--guides" else None
FACE = re.compile(r'<path d="M\s+(-?\d+)\s+(-?\d+)[^"]*" fill="#(?:beaa8a|c4ab89)"[^>]*>')
GUIDED = {
    "chr_assassin_idle": "assassin_idle",
    "chr_assassin_hide": "assassin_hide",
    "chr_assassin_interaction_pull_up": "assassin_pull_up",
    "chr_gaoler_idle": "gaoler_idle",
}
CANVAS = 'width="100" height="110" viewBox="-50 -104 100 110"'

def add_collar(svg, guard):
    assert CANVAS in svg, "A legacy cel changed its pivot/canvas"
    matches = list(FACE.finditer(svg))
    assert len(matches) == 1, "Expected a single painted face"
    if 'id="collar-registration"' in svg:
        return svg
    face = matches[0]
    y = int(face[2]) + (82 if guard else 76)
    # A short cloth collar extends behind the jaw and well into the coat.
    if guard:
        colors = ("736153", "9a8169")
        points = f"M -6 {y-72} Q 3 {y-73} 9 {y-69} L 11 {y-57} 0 {y-53} -10 {y-58} Z"
        light = f"M -4 {y-67} Q 4 {y-62} 8 {y-66} L 7 {y-59} -4 {y-59} Z"
    else:
        colors = ("56624e", "738065")
        points = f"M -6 {y-67} Q 1 {y-69} 9 {y-65} L 10 {y-55} 0 {y-51} -9 {y-55} Z"
        light = f"M -5 {y-62} Q 2 {y-58} 8 {y-62} L 7 {y-55} -5 {y-55} Z"
    art = (f'<g id="collar-registration">\n<path d="{points}" fill="#{colors[0]}"/>\n'
           f'<path d="{light}" fill="#{colors[1]}"/>\n</g>\n')
    return svg[:face.start()] + art + svg[face.start():]

def marker(x, y, color):
    return f'<circle cx="{x}" cy="{y}" r="2" fill="#{color}" stroke="#21292f" stroke-width=".7"/>'

def add_guides(svg, guard):
    face = FACE.search(svg)
    offset = int(face[2]) + (82 if guard else 76)
    close = svg.index("</g>", face.end())
    body = [(1,-83 if guard else -78,"f7d17c"),(1,-65 if guard else -62,"fa915d"),
            (-7,-61 if guard else -57,"65e1d8"),(1,-31,"8fe380")]
    art = "\n".join(marker(x,y+offset,color) for x,y,color in body)
    boots = re.findall(r'<path d="M\s+(-?\d+)\s+(-?\d+)[^"]*" fill="#(?:2c3339|393735|34353a)"', svg)
    feet = "\n".join(marker(int(x)+5,int(y)+6,("d7a5f4","ed9dca")[index]) for index,(x,y) in enumerate(boots[:2]))
    return svg[:close] + art + svg[close:].replace("</svg>",feet+"</svg>")

def process_role(role):
    directory = Path("assets/characters") / role
    manifest = (directory / "sprite_frames.tres").read_text()
    count = 0
    for locator in dict.fromkeys(re.findall(r'path="res://([^"]+\.svg)"', manifest)):
        path = Path(locator)
        if path.name == "motion_v2.svg":
            continue
        svg = add_collar(path.read_text(), role == "gaoler")
        if GUIDES:
            for prefix, label in GUIDED.items():
                if path.stem.startswith(prefix+"_"):
                    output = GUIDES / f"{label}_{path.stem[-2:]}.svg"
                    output.write_text(add_guides(svg, role == "gaoler"))
                    break
        else:
            path.write_text(svg)
        count += 1
    print(f"{role}: reviewed {count} referenced stand-alone cels")

if GUIDES:
    GUIDES.mkdir(parents=True, exist_ok=True)
for role in ("assassin", "gaoler"):
    process_role(role)
