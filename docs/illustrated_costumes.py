"""Finish registered animation drawings with reusable painted costume pieces.

Run from the project root after motion, item handling and satchel generation.
The input already contains posing, attachment transforms and expression cels.
Only the costume shapes inside those transforms are replaced.
"""
from functools import lru_cache
from pathlib import Path
import base64
import math
import re

PARTS = Path(__file__).with_name("costume_parts")
STAMP = "<!-- illustrated-costumes-v1 -->"
NUM = r"[-+]?(?:\d*\.\d+|\d+)"
PATH = re.compile(r'<path d="([^"]+)" fill="#([a-f0-9]{6})"[^>]*/>')
LIMB = re.compile(r'<(?:polyline points|path d)="([^"]+)" fill="none" stroke="#([0-9a-f]{6})" stroke-width="([\d.]+)"[^>]*/>')

REGISTRATION = {
    "assassin_head": (-21,-92,42,37), "gaoler_head": (-21,-99,46,35),
    "assassin_coat": (0,0,32,43), "gaoler_coat": (0,0,44,46),
}

def part(name):
    return f'<use xlink:href="#paint-{name}"/>'

@lru_cache()
def definition(name):
    x,y,w,h = REGISTRATION[name]
    png = base64.b64encode((PARTS/(name+".png")).read_bytes()).decode("ascii")
    return (f'<image id="paint-{name}" x="{x}" y="{y}" width="{w}" height="{h}" '
            f'xlink:href="data:image/png;base64,{png}"/>')

def envelope(path):
    """Bounds of the coat outline including its Bezier control polygon."""
    tokens = re.findall(r"[MLQCZmlqcz]|"+NUM, path)
    points = []
    i = 0
    x = y = 0
    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
        if cmd.upper() == "Z":
            break
        count = {"Q": 4, "C": 6}.get(cmd.upper(), 2)
        segment = [float(v) for v in tokens[i:i+count]]
        i += count
        for a,b in zip(segment[::2],segment[1::2]):
            points.append((a+x,b+y) if cmd.islower() else (a,b))
        x,y = points[-1]
    xs,ys = zip(*points)
    return min(xs),min(ys),max(xs)-min(xs),max(ys)-min(ys)

# Axes in the sleeve masters run from (3,6) to (19,6). The hand is
# registered at its grip, (4,4), so changing the cuff never moves a contact.
SLEEVE = Path(__file__).resolve().parents[1] / "assets/characters/assassin/sleeve"
ARM_COLORS = {"475449", "4b514b", "484c49", "788a67"}

@lru_cache()
def sleeve_definition(name):
    svg = (SLEEVE / (name + ".svg")).read_text(encoding="utf-8-sig")
    paths = svg.split(">", 1)[1].split("</svg>")[0]
    return f'<g id="sleeve-{name}">{paths}</g>'

def articulated_arm(match):
    path, color, width = match.groups()
    coords = list(map(float, re.findall(NUM, path)))
    if color == "c3a47e" and len(coords) == 4 and float(width) >= 4:
        return ""  # Hand is now drawn at the end of its own sleeve.
    if color not in ARM_COLORS or len(coords) != 6:
        return paint_limb(match)
    joints = list(zip(coords[::2], coords[1::2]))
    layers = []
    for name, (x,y), (u,v) in zip(("upper","lower"), joints, joints[1:]):
        angle = math.degrees(math.atan2(v-y,u-x))
        length = math.hypot(u-x,v-y)
        transform = f"translate({x} {y}) rotate({angle:.3f}) scale({length/16:.5f} 1) translate(-3 -6)"
        layers.append(f'<use xlink:href="#sleeve-{name}" transform="{transform}"/>')
    layers.append(f'<use xlink:href="#sleeve-hand" transform="translate({u} {v}) rotate({angle:.3f}) translate(-4 -4)"/>')
    return "".join(layers)

def paint_limb(match):
    path,color,width = match.groups()
    width = float(width)
    # Discard the straight tube rim. The paint silhouette supplies its own edge.
    if color == "343c3a":
        return ""
    if color not in {"50594b","464f42","746552","665847","788a67","69795b","484c49","55534b","ac9076","a98d72","c6a37e","c3a47e","d0ad87"}:
        return match[0]
    coords = list(map(float,re.findall(NUM,path)))
    if len(coords) == 4 and width >= 3:
        x,y,a,b = coords
        if ' l ' in path: a,b = x+a,y+b
        # Keep the fingertips at the registered point, adding a thumb on the palm side.
        return match[0] + f'<path d="M{x:.2f} {y:.2f}q-2-2.7-.7-3.3 1-.5 2.2 1.9l1 2z" fill="#{color}"/>'
    if len(coords) != 6 or width < 5:
        return match[0]
    pts = list(zip(coords[::2], coords[1::2]))
    def normal(a,b):
        dx,dy = b[0]-a[0],b[1]-a[1]
        n = max(.001,math.hypot(dx,dy))
        return -dy/n,dx/n
    axes = [normal(pts[0],pts[1]), normal(pts[0],pts[2]), normal(pts[1],pts[2])]
    def side(i,half):
        a,b = pts[i]; nx,ny = axes[i]
        return f"{a+nx*width*half:.2f},{b+ny*width*half:.2f}"
    hull = f"M{side(0,.48)} Q{side(1,.85)} {side(1,.63)} T{side(2,.37)} Q{side(2,0)} {side(2,-.38)} Q{side(1,-.32)} {side(1,-.52)} T{side(0,-.48)} Z"
    # Use a continuous inner stroke at extreme bends to preserve elbow/knee coverage.
    spine = f'M{side(0,0)} L{side(1,0)} {side(2,0)}'
    return (f'<path d="{spine}" fill="none" stroke="#{color}" stroke-width="{width*.81:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
            f'<path d="{hull}" fill="#{color}"/>'
            f'<path d="M{side(1,.44)} Q{side(1,.08)} {side(1,-.12)}" fill="none" stroke="#c3b59d" opacity=".48" stroke-width=".8"/>')

def finish(svg, role):
    if STAMP in svg:
        return svg
    helmet_local = False
    def costume(m):
        nonlocal helmet_local
        path,color = m.groups()
        if role == 'assassin' and color == '859677':
            return ""  # Old flat shoulder and chest planes covered the painted cloth.
        if color in {"50654c","866557"}:
            x,y,w,h = envelope(path)
            cw,ch = (32,43) if role == "assassin" else (44,46)
            return f'<g transform="translate({x:.2f} {y:.2f}) scale({w/cw:.4f} {h/ch:.4f})">{part(role+"_coat")}</g>'
        if role == "gaoler" and color == "d0ad87":
            helmet_local = path.startswith("M -8 -19")
        if color == "32463d":
            return part("assassin_head")
        if color == "465b65":
            return f'<g transform="translate(0 {63 if helmet_local else 0})">{part("gaoler_head")}</g>'
        if color in {"c9ac87","9a7960","ad896c","8f9c7e","718268","3d5040","a18168","654c45","614b46","b69676","e4d5af","dfd4b4"}: return ""
        if role == "gaoler" and color == "d0ad87": return ""
        if color in {"849373","bc9e7d","81939a","667e61","819277","8f8869","776447","baa171"}:
            # These old paint planes were integrated into the replacement shapes.
            if color == "bc9e7d" and not path.startswith(("M -17 -59","M -22 -25")): return m[0]
            return ""
        if color == "8c694c":
            return '<path d="M-12-2Q-6-6 3-4q7 0 10 4l-2 5q-2 5-8 5l-9-1q-4 0-6-4z" fill="#86664f" stroke="#493c31" stroke-width=".9"/><path d="M-10 1q6-4 13-3m-9 8q4 2 7 1" fill="none" stroke="#bd9d76" stroke-width=".85"/>'
        if color in {"39434a","39474d","464137","354047","37444a"} and path.startswith("M "):
            x,y = map(float,re.findall(NUM,path)[:2])
            return f'<g transform="translate({x} {y})"><path d="M0 0q3-1 6 .5l2 1.6q6-.6 7 2.1.3 2-4 2.5l-10 .3q-2-1-1-7z" fill="#{color}"/><path d="M7 2q3-.8 5 .1" fill="none" stroke="#968b74" stroke-width=".7"/></g>'
        return m[0]
    # Substitute limbs first; the original authored paths identify the paint role.
    svg = LIMB.sub(articulated_arm if role == "assassin" else paint_limb,svg)
    svg = PATH.sub(costume,svg)
    if 'xlink:href="#paint-' in svg:
        svg = re.sub(r'<path d="M 11.7 -73.7h1"[^>]*/>', "", svg)
        svg = svg.replace('<path d="M 9 -73 q 2 1 4 .2"', '<path d="M 9 -74 q 2 2 4 .3"')
        # The original metal rim would otherwise cross the new helmet and eye.
        svg = re.sub(r'<g transform="translate\(0 (?:63|0)\)">\s*<path d="M -17 -78.*?</g>', "", svg, flags=re.S)
        svg = svg.replace("<svg ", '<svg xmlns:xlink="http://www.w3.org/1999/xlink" ',1)
        names = sorted(set(re.findall(r'xlink:href="#paint-([^"]+)',svg)))
        end = svg.index(">")+1
        drawings = "".join(definition(n) for n in names)
        if 'xlink:href="#sleeve-' in svg:
            drawings += "".join(sleeve_definition(n) for n in ("upper","lower","hand"))
        svg = svg[:end]+"<defs>"+drawings+"</defs>"+svg[end:]
    return svg.replace("</svg>",STAMP+"\n</svg>")

def registered_sources(role):
    directory = Path("assets/characters")/role
    manifest = (directory/"sprite_frames.tres").read_text()
    files = set(map(Path,re.findall(r'path="res://([^"]+\.svg)"',manifest)))
    if role == "assassin":
        files.add(directory/"ladder_study_torso.svg")
        files.update((directory/"satchel").glob("*.svg"))
    return sorted(files)

if __name__ == "__main__":
    for actor in ("assassin","gaoler"):
        for cel in registered_sources(actor):
            source = cel.read_text(encoding="utf-8")
            result = finish(source,actor)
            if result != source: cel.write_text(result,encoding="utf-8")
