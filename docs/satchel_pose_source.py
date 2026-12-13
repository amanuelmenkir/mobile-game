"""Authored hand, torso and flap keys in the assassin's registered cel space."""
from math import cos, radians, sin
from pathlib import Path

# The last two fields are flap and carried-item rotation in degrees.
SEAL_POSES = {
    "seal_reach": [
        ((-5,-34),(9,-32),0,0,0,0,0),
        ((-2,-38),(6,-35),0,4,-2,0,0),
        ((11,-31),(-2,-32),2,10,-5,0,0),
        ((27.5,-21),(1,-31),2,12,-6,0,0),
        ((27.5,-21),(1,-31),2,12,-6,0,0),
    ],
    "seal_open": [
        ((27.5,-21),(1,-31),2,12,-6,0,0),
        ((25,-24),(-4,-39),1,10,-4,-8,-6),
        ((21,-29),(-9,-43),0,8,-3,-42,-12),
        ((14,-33),(-12,-47),-1,6,-1,-82,-15),
        ((8,-37),(-13,-48),-1,5,0,-100,-12),
        ((3,-37),(-13,-48),-1,5,0,-100,-8),
    ],
    "seal_stow": [
        ((3,-37),(-13,-48),-1,5,0,-100,-8),
        ((-1,-39),(-13,-48),-1,5,-1,-100,-5),
        ((-4,-37),(-13,-47),-1,5,-1,-100,0),
        ((-5,-31),(-13,-47),-1,5,-1,-100,0),
        ((-5,-24),(-13,-46),-1,5,-1,-100,0),
        ((-5,-20),(-13,-45),-1,5,-1,-96,0),
    ],
    "seal_close": [
        ((-5,-20),(-13,-45),-1,5,-1,-96,0),
        ((-3,-28),(-11,-43),-1,4,-1,-75,0),
        ((0,-34),(-9,-37),0,3,0,-44,0),
        ((-4,-32),(-8,-33),0,1,0,-7,0),
        ((-6,-34),(9,-32),0,0,0,0,0),
    ],
}

# Lift the portrait off its hook before the supporting hand opens the flap.
ART = {
    "artwork_reach": [
        ((-5,-34),(9,-32),0,0,0,0,0),
        ((5,-40),(3,-41),1,1,-2,0,0),
        ((19,-42),(5,-47),2,3,-3,0,0),
        ((34,-40),(7,-46),3,4,-4,0,0),
        ((34,-40),(7,-46),3,4,-4,0,0),
    ],
    "artwork_open": [
        ((32,-44),(5,-49),2,3,-3,0,2),
        ((24,-44),(-4,-42),1,3,-2,-20,-5),
        ((16,-42),(-9,-46),0,4,-1,-56,-10),
        ((10,-40),(-12,-48),-1,5,0,-86,-12),
        ((6,-38),(-13,-48),-1,5,0,-100,-10),
        SEAL_POSES["seal_stow"][0],
    ],
    "artwork_stow": SEAL_POSES["seal_stow"],
    "artwork_close": SEAL_POSES["seal_close"],
}
INSERTION = {
    "close": [1.0] * 5,
    "open": [0.0, 0.0, 0.0, 0.15, 0.36, 0.54],
    "stow": [0.54, 0.7, 0.86, 0.96, 1.0, 1.0],
}

OPENER_CLIPS = set(SEAL_POSES)
for kind in ("medium", "flat"):
    for name, frames in list(SEAL_POSES.items())[:4]:
        clip = name.replace("seal_",kind+"_",1)
        # A bottle stays upright while the off hand supports its base. Paper
        # approaches edge-on and turns flatter across the mouth of the bag.
        variant = []
        for i,(hand,off,lean,dip,sway,flap,turn) in enumerate(frames):
            if name in ("seal_open","seal_stow"):
                if kind == "medium":
                    hand = (hand[0], hand[1] - (3 if name=="seal_open" and 0<i<5 else 0))
                    off = (off[0]+2,off[1]+3) if name=="seal_open" and i<3 else off
                    turn *= .25
                else:
                    turn = -48 if name=="seal_open" and i>=3 else (-68 if name=="seal_stow" else turn)
            variant.append((hand,off,lean,dip,sway,flap,turn))
        SEAL_POSES[clip] = variant
        OPENER_CLIPS.add(clip)
SEAL_POSES.update(ART)
OPENER_CLIPS.update(ART)

# These are also used by the motion and stand-alone cel bakers.
OPENING = (-12.0, -38.0)
BACK = '<path d="M -12 0 Q -13 -4 -8 -6 Q 1 -8 11 -4 L 12 4 10 20 Q 2 24 -8 21 L -12 15 Z" fill="#493b31" stroke="#343832" stroke-width=".8"/><path d="M -11 0 Q -4 -4 10 -2 L 8 5 -10 5 Z" fill="#302d27"/>'
FRONT = '<path d="M -12 2 Q -4 4 -1 2 Q 4 1 12 2 L 10 19 Q 7 23 -4 22 L -10 20 Z" fill="#76543e" stroke="#41372f" stroke-width=".85"/><path d="M -10 5 Q -5 6 2 5 L -1 18 Q -6 19 -9 16 Z" fill="#917257"/><path d="M -8 19 Q .5 22 8 18" fill="none" stroke="#ae9070" stroke-width=".75" stroke-dasharray="1.2 1.7"/>'
FLAP = '<path d="M -12 -2 Q -4 -5 8 -3 L 13 0 9 7 Q 3 10 -7 8 L -12 5 Z" fill="#8c694c" stroke="#40372f" stroke-width=".85"/><path d="M -9 0 Q 0 -3 9 -1 L 5 2 -8 3 Z" fill="#a38362"/><path d="M -1 5 l 3 -.2 .5 3 -3 .3 z" fill="#b59b68"/>'
STRAP = '<path d="M -12 -58 L -7 -60 Q -4 -51 -12 -37 L -16 -38 Q -10 -49 -12 -58 Z" fill="#635144"/><path d="M -11 -57 Q -8 -49 -13 -39" fill="none" stroke="#93806a" stroke-width=".72"/>'

def closed_satchel(follow=0):
    pivot = f"translate({OPENING[0]} {OPENING[1]}) rotate({follow:.2f})"
    return STRAP + f'<g transform="{pivot}">{BACK}{FRONT}{FLAP}</g>'

def bake_satchel_parts():
    directory = Path("assets/characters/assassin/satchel")
    directory.mkdir(parents=True, exist_ok=True)
    for name, art in [("back", BACK), ("front", FRONT), ("flap", FLAP)]:
        (directory / f"{name}.svg").write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="32" viewBox="-14 -7 28 32">'+art+'</svg>'
        )
    tracks = {}
    for clip, poses in SEAL_POSES.items():
        frames = []
        insertion_track = INSERTION.get(clip.rsplit("_", 1)[-1], [0.0] * len(poses))
        for index, (hand, off, lean, recoil, sway, flap, angle) in enumerate(poses):
            theta = radians(sway)
            x, y = OPENING
            opening = [round(lean + x*cos(theta) - (y+42)*sin(theta),2),
                       round(recoil - 42 + x*sin(theta) + (y+42)*cos(theta),2)]
            insertion = insertion_track[index]
            support_item = clip == "artwork_reach" or (clip == "artwork_open" and index == 0)
            frames.append({"insertion": insertion, "support_item": support_item, "hand": hand, "off": off, "opening": opening, "flap": flap, "turn": angle, "sway": sway, "pouch": clip in OPENER_CLIPS})
        tracks[clip] = frames
    def vector(point):
        return f"Vector2({point[0]}, {point[1]})"
    entries = []
    for clip, frames in tracks.items():
        keys = [
            f'{{"hand": {vector(frame["hand"])}, "off_hand": {vector(frame["off"])}, "opening": {vector(frame["opening"])}, '
            f'"insertion": {frame["insertion"]}, "support_item": {str(frame["support_item"]).lower()}, '
            f'"flap": {frame["flap"]}, "turn": {frame["turn"]}, "sway": {frame["sway"]}, "pouch": {str(frame["pouch"]).lower()}}}'
            for frame in frames
        ]
        entries.append(f'"{clip}": [\n' + ",\n".join(keys) + "\n]")
    resource = ('[gd_resource type="Resource" format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/item_handling_profile.gd" id="1"]\n\n'
                '[resource]\nscript = ExtResource("1")\ntracks = {\n'
                + ",\n".join(entries) + "\n}\n")
    Path("data/items/bone_seal_handling.tres").write_text(resource)


if __name__ == "__main__":
    bake_satchel_parts()
