"""Paint-role refinements for the original assassin and gaoler source cels."""
from pathlib import Path
import re
from character_uniforms import TROUSERS, standalone_uniform

MARKER = "<!-- character-clarity-v3 -->"
ASSASSIN = {
    "53634e": "50654c", "798268": "849373", "7c896b": "859677",
    "465647": "3d5040", "465849": "3d5040", "64735b": "718268",
    "687360": "6b7d65", "879078": "8f9c7e", "7b846a": "788a67",
    "3a4b43": "32463d", "647158": "667e61", "75806a": "819277",
    "303a37": "293630", "37423f": "2f3d36", "38443f": "303d37",
    "bba181": "c9ac87", "937d68": "9a7960",
    "b7a184": "c3a47e", "b9a183": "c3a47e", "beaa8a": "c3a47e",
    "343c42": "39474b", "384147": "38454c", "61594f": "766953",
    "61584d": "746752", "5d574d": "746752", "30393e": "39434a",
    "2c3339": "354047", "393735": "464137", "34353a": "414541",
}
GAOLER = {
    "806455": "866557", "a48a6e": "b69676", "af9376": "bc9e7d",
    "604d49": "614b46", "6b5149": "654c45", "947963": "a18168",
    "a18a73": "ac9076", "9f866d": "a98d72", "514741": "4b413c",
    "46565e": "465b65", "718087": "81939a", "343d41": "303c43",
    "c4ab89": "d0ad87", "c4ae8d": "d0ad87", "b7a184": "c6a37e",
    "a48e75": "bda084", "736153": "776051", "766556": "796457",
    "30393e": "39474d", "343c42": "3a484f", "384147": "3a484f",
    "61594f": "766952", "5d574d": "746551", "2c3339": "37444a",
}
ASSASSIN_FACE = re.compile(r'(<path d="M 4 -67[^"]*" fill="#937d68"[^>]*>)')
GAOLER_FACE = re.compile(r'(<path d="M\s+[-\d.]+\s+(?P<y>-82|-83|-19)[^"]*" fill="#(?:c4ab89|c4ae8d)"[^>]*>)')
GAOLER_HELMET = re.compile(r'(<path d="M\s+[-\d.]+\s+(?P<y>-79|-76|-13)[^"]*" fill="#46565e"[^>]*>)')
LIMB = re.compile(r'<(?:path|polyline) [^>]+stroke-linecap="round"[^>]*/>')

def limb_rims(svg, role):
    # Thin local ink beneath the near-limb brush mark, not an outline of the sprite.
    near = {"7b846a", "5d574d", "61584d", "61594f"} if role == "assassin" else {
        "a18a73", "9f866d", "5d574d", "61594f",
    }
    near.add(TROUSERS[role][0])
    def add(match):
        line = match[0]
        stroke = re.search(r'stroke="#([0-9a-f]{6})"', line)
        width = re.search(r'stroke-width="([\d.]+)"', line)
        if not stroke or not width or stroke[1] not in near:
            return line
        under = line.replace(stroke[0], 'stroke="#343c3a"')
        under = under.replace(width[0], f'stroke-width="{float(width[1])+.82:.2f}"')
        return under + "\n" + line
    return LIMB.sub(add, svg)

def refine_svg(svg, role, name=""):
    svg = standalone_uniform(svg, role)
    if MARKER in svg:
        return svg
    guide = 'fill="#f7d17c"' in svg
    if '<svg ' not in svg:
        raise ValueError("Expected a complete SVG document")
    svg = limb_rims(svg, role)
    if role == "assassin":
        def face(match):
            return match[0] + """
<path d="M 10 -69 q 3 .5 5 -1 l -2.7 1.8 -1.5 -.2 z" fill="#ad896c"/>
<path d="M 10.4 -66.7 q 1.8 .5 3.6 -.2" fill="none" stroke="#755747" stroke-width=".72" stroke-linecap="round"/>
"""
        svg = ASSASSIN_FACE.sub(face, svg)
        colors = ASSASSIN
    else:
        def face(match):
            # Garment and armor retain separate warm and cool planes. Attack and
            # alert cels get a tighter brow in the same facial registration.
            down = 63 if match["y"] == "-19" else 0
            brow = "M 9 -74 l 5.8 -1.8" if any(x in name for x in ("attack", "alert")) else "M 9 -74 q 2.6 -1.5 5.1 -1"
            return match[0] + f"""
<g transform="translate(0 {down})">
<path d="M 7 -69 q 5 .9 10 -2 l -2 3 -7 1.5 z" fill="#ae886c"/>
<path d="M 8.8 -66.5 q 2.8 .9 5 -.5" fill="none" stroke="#775b4c" stroke-width=".75"/>
<path d="{brow}" fill="none" stroke="#594c40" stroke-width=".9" stroke-linecap="round"/>
</g>"""
        def helmet(match):
            down = 63 if match["y"] == "-13" else 0
            return match[0] + f"""
<g transform="translate(0 {down})">
<path d="M -17 -78 Q -6 -75 5 -77 L 18 -81 20 -79 Q 7 -73 -5 -73 L -17 -75 Z" fill="#34464e"/>
<path d="M -16 -80 Q -6 -77 4 -79 L 15 -82" fill="none" stroke="#788b8d" stroke-width=".8" stroke-linecap="round"/>
</g>"""
        svg = GAOLER_FACE.sub(face, svg)
        svg = GAOLER_HELMET.sub(helmet, svg)
        colors = GAOLER
    svg = re.sub(r'#[a-f0-9]{6}\b', lambda match: "#" + colors.get(match[0][1:], match[0][1:]), svg)
    # Mark non-guide source files for repeatable in-place refresh.
    return svg if guide else svg.replace("</svg>", MARKER + "\n</svg>")

def refine_registered_cels():
    for role in ("assassin", "gaoler"):
        directory = Path("assets/characters") / role
        manifest = (directory / "sprite_frames.tres").read_text()
        for filename in dict.fromkeys(re.findall(r'path="res://([^"]+\.svg)"', manifest)):
            cel = Path(filename)
            if cel.name == "motion_v2.svg":
                continue
            painted = cel.read_text()
            revised = refine_svg(painted, role, cel.stem)
            if revised != painted:
                cel.write_text(revised)

if __name__ == "__main__":
    refine_registered_cels()
