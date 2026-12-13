"""Shared trouser pigments for generated and standalone character cels."""
from pathlib import Path
import re

# Near-leg fabric and the same dye in shade. Boots have their own palette.
TROUSERS = {
    "assassin": ("50594b", "464f42"),
    "gaoler": ("746552", "665847"),
}
LEGACY_NEAR = {"61594f", "61584d", "5d574d", "766953", "746752", "766952", "746551"}
LEGACY_FAR = {"343c42", "384147", "39474b", "38454c", "3a484f"}
PAINTED_STROKE = re.compile(r'(<(?:path|polyline)\b[^<>]+?\bstroke="#)([a-f0-9]{6})(")')


def standalone_uniform(svg, actor):
    base, shade = TROUSERS[actor]
    pigments = dict.fromkeys(LEGACY_NEAR, base) | dict.fromkeys(LEGACY_FAR, shade)
    return PAINTED_STROKE.sub(lambda stroke: stroke[1] + pigments.get(stroke[2], stroke[2]) + stroke[3], svg)


if __name__ == "__main__":
    for role in TROUSERS:
        for cel in sorted((Path("assets/characters") / role).glob("chr_*.svg")):
            original = cel.read_text(encoding="utf-8")
            painted = standalone_uniform(original, role)
            if painted != original:
                cel.write_text(painted, encoding="utf-8")
