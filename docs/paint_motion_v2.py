"""Paint the motion-v2 atlas cels and bind them to the existing SpriteFrames IDs."""
from pathlib import Path
from math import sin, pi, cos, radians
import re
import sys
from assassin_model import head, coat_trim
from character_clarity_v3 import refine_svg
from illustrated_costumes import finish as paint_costume
from character_uniforms import TROUSERS
from satchel_pose_source import SEAL_POSES, OPENER_CLIPS, STRAP, closed_satchel

ROOT = Path("assets/characters")
WALK = [.85, .93, 1.12, 1.12, 1.05, .93] * 2
RUN = [.96, .92, 1.12, 1.07, 1.02, .91] * 2
TRAVEL = [1] * 12
WIDTH, HEIGHT, COLUMNS = 100, 110, 12
HANG_HEIGHT = 132
GUIDE_DIR = Path(sys.argv[2]) if len(sys.argv) == 3 and sys.argv[1] == "--guides" else None
WEIGHTED_ACTIONS = {
    "ledge_reach": [1.16, .94, 1.08, .82],
    "ledge_grab": [.86, 1.02, .93, 1.19],
    "pull_up": [1.08, 1.06, 1.08, .78],
    "land": [1.15, 1.02, .83],
    "bell_strike": [1.1, .9, 1.0, 1.0],
    "bell_recover": [.78, 1.04, 1.18],
    "pickup": [1.08, .92, 1.14, .86],
    "lift": [.9, 1.16, .94],
    "winch_turn": [.86, .9, 1.12, 2.04, 1.85, .93],
    "release": [1.1, 1.11, .98, .81],
    "gate_push": [.9, 1.1, 1.24, .76],
    "crouch": [.86, 1.14, 1.24, .76],
    "tuck": [.83, 1.09, 1.08],
    "emerge": [1.04, 1.12, 1.00, .84],
    "inspect_bell": [.90, 1.10, 1.42, 1.0, .58],
    "alert": [.90, 1.10, 1.06, .94],
    "attack": [1.15, .85, .8, 1.12, 1.08],
    "captured": [.54, .62, .84],
}

def normalized_centers(weights):
    previous = 0.0
    for weight in weights:
        yield (previous + weight / 2) / sum(weights)
        previous += weight

def stance(phase, stride):
    return (.25 - phase % .5) * stride

def arc(phase):
    return (1 - cos(pi * phase)) / 2

def draw(near_foot, far_foot, near_hand, far_hand, lean, recoil, sway, guard, suspended=False, layered_satchel=False, reaction="", locomotion=False, traversal=False):
    parts = []
    palette = {
        "body": "806455" if guard else "53634e",
        "lit": "af9376" if guard else "7c896b",
        "shade": "604d49" if guard else "465849",
        "sleeve": "a18a73" if guard else "7b846a",
        "ink": "3c4549",
        "skin": "c4ae8d" if guard else "beaa8a",
    }
    def path(shape, color, border="none", width=0):
        parts.append(f'<path d="{shape}" fill="#{color}" stroke="{border}" stroke-width="{width}" stroke-linejoin="round"/>')
    def line(points, color, width):
        points = " ".join(f"{x:.2f},{y:.2f}" for x,y in points)
        parts.append(f'<polyline points="{points}" fill="none" stroke="#{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
    tension = {"braced": 0.5, "tense": 1.0}.get(reaction, 0.0)
    if tension:
        recoil += 2.6 * tension
        lean += 1.8 * tension
        sway += 6.0 * tension
        near_hand = (near_hand[0] * (1 - .65*tension) + 3*tension, near_hand[1] - 5*tension)
        far_hand = (far_hand[0] * (1 - .55*tension) + 2*tension, far_hand[1] - 4*tension)
    braking = reaction == "turn_lead"
    pivoting = reaction == "turn_pivot"
    if braking or pivoting:
        lean -= 1.8 if braking else -0.8
        sway -= 4.5 if braking else 2.0
        near_hand = (near_hand[0] * .63, near_hand[1] - 2)
        far_hand = (far_hand[0] * .73, far_hand[1] - 1)
    shoulder_y = (-61 if guard else -56) - (4 if suspended else 0)
    neck_y = -65 if guard else -62
    angle = radians(sway)
    def body_joint(x, y):
        # Match the coat's painted pivot, so sleeves and trousers follow the torso.
        return (lean + x*cos(angle) - (y+42)*sin(angle),
                recoil - 42 + x*sin(angle) + (y+42)*cos(angle))
    def head_joint(x, y):
        rotation = radians(-sway*.65)
        return body_joint(1 + (x-1)*cos(rotation) - (y-neck_y)*sin(rotation),
                          neck_y + (x-1)*sin(rotation) + (y-neck_y)*cos(rotation))

    if traversal:
        bag = closed_satchel(7).removeprefix(STRAP)
        parts.append(f'<g transform="translate({lean:.2f} {recoil:.2f}) rotate({sway:.2f} 0 -42)">{bag}</g>')
    base, shade = TROUSERS["gaoler" if guard else "assassin"]
    for (x, y), side, color in [(far_foot, -4, shade), (near_foot, 5, base)]:
        hip_x, hip_y = body_joint(side, -31)
        knee_x = (x + hip_x) * .49 + ((x-hip_x)*.24 if traversal else (5 if y >= -2 else 8))
        knee_y = (hip_y + y) * .53 - (2 if y < -2 else 0)
        line([(hip_x, hip_y), (knee_x, knee_y), (x, y - 4)], color, 9 if guard else 7)
        path(f"M {x-5:.2f} {y-5:.2f} q 5 0 8 1 q 7 1 7 3 l -1 1 -14 0 z", "30393e", "#2d3234", .65)
    def arm(hand, side, color):
        x,y = hand
        sx,sy = body_joint(side, shoulder_y)
        elbow_x = (x+sx)*.5 + (-2 if side < 0 else 2)
        elbow_y = (y+sy)*.5 + (1 if suspended else 5)
        line([(sx,sy), (elbow_x,elbow_y), (x,y)], color, 8 if guard else 6)
        line([(x-1,y),(x+1.5,y-.6)], palette["skin"], 4.5)
    arm(far_hand, 8, "55534b" if guard else "475449")
    parts.append(f'<g transform="translate({lean:.2f} {recoil:.2f}) rotate({sway:.2f} 0 -42)">')
    width = 20 if guard else (12 if traversal else 14)
    h = shoulder_y
    hem_lift = 8 if traversal else (6 if suspended else (4 if reaction == "ledge_ready" else 0))
    cloth_lag = max(-2.7, min(2.7, (far_foot[0] - near_foot[0]) * .085)) if locomotion else 0.0
    hem_tail = -24-hem_lift + cloth_lag
    hem_back = -20-hem_lift - cloth_lag
    path(f"M {-width} {h} Q -7 {h-5} {width-3} {h-2} L {width+1} -30 {width+3} {hem_tail:.2f} 1 {-26-hem_lift} {-width-4} {hem_back:.2f} {-width+1} -41 Z",palette["body"],"#38443f",.9)
    path(f"M {-width+3} {h+2} Q -4 {h-3} {width-7} {h+1} L 4 -43 {-width+1} -35 Z",palette["lit"])
    path(f"M {width-6} {h+5} Q {width-1} -47 {width-2} -40 L {width+1} {-26-hem_lift} 6 {-30-hem_lift} 7 -38 Z",palette["shade"])
    path(f"M {-width+2} -35 Q -1 -39 {width} -40 L {width+1} -35 {-width-1} -30 Z","494a40")
    path(f"M {-width-2} {-25-hem_lift} Q -7 {-26-hem_lift} 2 -34 L -3 {-26-hem_lift} {-width-2} {-22-hem_lift} Z",palette["lit"])
    if not guard:
        parts.append(coat_trim(hem_lift))
        parts.append(STRAP if layered_satchel or traversal else closed_satchel(-1.45 * cloth_lag))
    # The collar overlaps the coat and the hood. The head can nod about that
    # joint, but inherits all of the torso translation.
    collar = "766556" if guard else "58634f"
    path(f"M -7 {neck_y-7} Q 1 {neck_y-9} 8 {neck_y-5} L 10 {h+7} 0 {h+10} -9 {h+5} Z", collar)
    path(f"M -6 {neck_y-1} Q 1 {neck_y+3} 8 {neck_y} L 7 {h+4} -4 {h+5} Z", palette["lit"])
    nod = {"glance_front": -6, "glance_back": 5, "turn_lead": 4, "turn_pivot": -4,
           "idle_listen": -5, "idle_blink": 1}.get(reaction, 4*tension)
    head_width = {"glance_back": -.84, "turn_lead": -.66, "turn_pivot": .9}.get(reaction, 1)
    turn = f" translate(1 0) scale({head_width} 1) translate(-1 0)" if head_width != 1 else ""
    parts.append(f'<g transform="rotate({-sway*.65 + nod:.2f} 1 {neck_y}){turn}">')
    if guard:
        path("M -10 -83 L 13 -84 20 -74 15 -67 4 -65 -5 -70 Z",palette["skin"])
        path("M -21 -79 L -20 -89 -9 -98 12 -96 22 -84 23 -78 8 -74 -5 -70 -19 -73 Z","46565e","#343d41",.85)
        path("M -18 -86 Q -11 -93 -7 -95 L 10 -93 17 -86 0 -89 Z","718087")
        path("M 10 -74 l 4 -1 -1 3 -3 1 z","e4d5af")
    else:
        parts.append(head(open_eye=reaction != "idle_blink"))
    parts.append("</g>")
    parts.append("</g>")
    arm(near_hand, -6, palette["sleeve"])
    if guard:
        x,y=near_hand
        line([(x,y),(x+12,y+17),(x+9,y+21)],"51493f",2.5)
        path(f"M {x+5:.2f} {y+16:.2f} l 9 -1 2 10 -10 1 z","a48b60","#665a46",.8)
    landmarks = {
        "head": head_joint(1, -83 if guard else -78),
        "neck": body_joint(1, neck_y),
        "shoulders": body_joint(-7, shoulder_y),
        "hips": body_joint(1, -31),
        "near boot": near_foot,
        "far boot": far_foot,
    }
    return "\n".join(parts), landmarks

def gait_pose(phase, stride, run):
    half = phase % .5 * 2
    support = (stance(phase,stride), 0)
    swing = ((arc(half)-.5) * stride * .5, -(sin(pi*half)**1.35)*(20 if run else 13))
    feet = (support,swing) if phase < .5 else (swing,support)
    if stride == 88:
        # Hands trail the stride on contact and cross the coat during passing.
        counter = sin(2*pi*(phase-.08))
        arms = ((4 + 11*counter, -34 - 1.6*counter*counter),
                (2 - 9*counter, -33 - 1.3*counter*counter))
    else:
        arms = tuple((-.60*x+4,-34-abs(x)*.13) for x,y in feet)
    # Weight drops just after contact and recovers through the passing pose.
    wave = cos((phase - (.058 if stride == 88 else 0)) * 4*pi)
    return (*feet,*arms, (6 if run else 2) + 1.8*sin(pi*phase*2),
            1.3-wave*(2.6 if run else 1.9),
            (3.3 if stride == 88 else 4) * sin(2*pi*phase - (.18 if stride == 88 else 0)))

def settle_pose(phase, stride, run, second):
    seed = gait_pose(phase,stride,run)
    planted, lifted = (0,1) if phase < .5 else (1,0)
    feet = list(seed[:2])
    x,y = feet[lifted]
    feet[lifted] = (x*.28 + (-3 if lifted else 3), -5 if not second else 0)
    if second:
        feet[planted] = (feet[planted][0]*.43 + (2 if planted == 0 else -2), -3)
    factor = .28 if second else .62
    near_hand, far_hand = seed[2:4]
    return (*feet,(near_hand[0]*factor,-34),(far_hand[0]*factor,-33),seed[4]*factor,seed[5]*factor,seed[6]*factor)

# Hands guide a single line. Boots trail together without taking alternating steps.
def chain_slide_pose(phase):
    sway = sin(2*pi*phase)
    reach = sin(pi*phase)**2
    return ((12 + 2*sway, -5 + reach), (23 + 2*sway, -7 + 2*reach),
            (1, -57 - 4*reach), (4, -41 + 2*sway),
            4 + 2*sway, 4 + 1.5*reach, -4 + 3*sway)

CHAIN_GRAB = [
    ((7,0),(-6,0),(-5,-32),(7,-33),0,0,0),
    ((7,0),(-6,0),(4,-28),(7,-29),2,4,3),
    ((9,-3),(-10,-4),(9,-27),(6,-30),4,8,5),
    ((13,-4),(23,-6),(5,-44),(7,-34),5,7,2),
    ((12,-5),(23,-7),(1,-49),(4,-36),4,4,-3),
    chain_slide_pose(0),
]
CHAIN_RELEASE = [
    chain_slide_pose(1),
    ((12,-5),(23,-7),(1,-56),(7,-36),4,4,-4),
    ((11,-4),(22,-5),(2,-51),(10,-29),3,5,-2),
    ((9,-1),(17,-4),(6,-42),(11,-27),2,7,2),
    ((8,0),(-5,0),(0,-33),(10,-28),1,10,1),
    ((7,0),(-6,0),(-3,-33),(8,-32),.5,4,0),
    ((7,0),(-6,0),(-5,-32),(7,-33),0,0,0),
]

# Full-body transition keys in the same registered space as the gait.
# Hands and boots move independently of the pelvis, so crouching never
# collapses the trouser shapes beneath the coat.
TRAVERSAL_TRANSITIONS = {
    "pull_up": (13, [
        ((7,17),(-10,10),(8,-68),(-10,-68),0,15,0),
        ((14,12),(-11,6),(12,-56),(-11,-58),2,11,3),
        ((18,6),(-11,0),(15,-36),(-9,-42),4,7,5),
        ((17,1),(-10,0),(14,-15),(-7,-24),3,6,4),
    ]),
    "land": (16, [
        ((17,1),(-10,0),(14,-15),(-7,-24),3,6,4),
        ((12,0),(-9,0),(4,-27),(-7,-29),1,4,2),
        ((7,0),(-6,0),(-5,-32),(7,-33),0,0,0),
    ]),
}

# A planted split stance gives way to a supported drop. In the grab,
# hand height rises in local space as the anchor lowers beneath the lip.
LEDGE_REACH = [
    ((7,0),(-6,0),(-5,-32),(7,-33),0,0,0),
    ((8,0),(-7,0),(2,-29),(9,-31),1,3,2),
    ((9,0),(-8,0),(10,-21),(11,-25),3,7,5),
    ((16,0),(-8,0),(16,-6),(10,-18),4,7,6),
]
LEDGE_GRAB = [
    ((15,4),(-8,3),(15,3),(10,-16),4,9,6),
    ((10,6),(-9,4),(12,-12),(7,-25),3,14,5),
    ((9,12),(-10,7),(10,-38),(-3,-37),2,15,3),
    ((7,17),(-10,10),(8,-64),(-10,-64),0,15,0),
]

def hang_pose(phase):
    half = phase % .5 * 2
    fixed = stance(phase,30)
    reach_x = -12 + 24*arc(half)
    reaching = (reach_x,-64-6*sin(pi*half))
    fixed_hand = (fixed,-68)
    hands = (fixed_hand,reaching) if phase < .5 else (reaching,fixed_hand)
    body = 3*sin(2*pi*phase)
    trailing = sin(2*pi*(phase-.10))
    # Boots hang below the coat and satchel, with one knee softly bent.
    return ((7 - 2.8*trailing, 17 - 2.5*sin(pi*phase)),
            (-10 - 2.0*trailing, 10 - 1.5*trailing),
            *hands,body,15+.9*cos(4*pi*phase),body*.7)

def write_guides(actor, cels, animations):
    GUIDE_DIR.mkdir(parents=True, exist_ok=True)
    colors = {"head": "#f7d17c", "neck": "#fa915d", "shoulders": "#65e1d8",
              "hips": "#8fe380", "near boot": "#ed9dca", "far boot": "#d7a5f4"}
    for clip in ("walk", "ledge_reach", "ledge_grab", "hang_idle", "hang_traverse", "chase"):
        if clip not in animations:
            continue
        for index, identifier in enumerate(animations[clip][0]):
            art, landmarks = cels[identifier]
            marks = [f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.0" fill="{colors[name]}" stroke="#21292f" stroke-width=".7"/>'
                     for name, (x,y) in landmarks.items() if name in colors]
            height = HANG_HEIGHT if clip in ("ledge_grab", "hang_idle", "hang_traverse") else HEIGHT
            svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="100" height="{height}" viewBox="-50 -104 100 {height}">' 
            (GUIDE_DIR / f"{actor}_{clip}_{index:02d}.svg").write_text(refine_svg(svg + art + "\n".join(marks) + "</svg>", actor))

def bake_actor(actor):
    directory = ROOT / actor
    guard = actor == "gaoler"
    walk_distance = 64 if guard else 88
    cels = []
    animations = {}
    def add(name, poses, weights, fps=12, loop=True, suspended=False, layered_satchel=False, reaction="", locomotion=False, traversal=False):
        start = len(cels)
        cels.extend(draw(*pose, guard, suspended, layered_satchel, reaction, locomotion, traversal) for pose in poses)
        animations[name] = (list(range(start,len(cels))), weights, fps, loop)
    def alias(name, source):
        animations[name] = animations[source]
    add("walk", [gait_pose(p,walk_distance,False) for p in normalized_centers(WALK)], WALK, locomotion=not guard)
    add("settle", [settle_pose(p,walk_distance,False,i) for p in normalized_centers(WALK) for i in [False,True]], [1]*24, 12, False, locomotion=not guard)
    if guard:
        alias("return_to_patrol","walk")
        add("chase", [gait_pose(p,104,True) for p in normalized_centers(RUN)], RUN, 16)
        alias("investigate","chase")
        add("settle_run", [settle_pose(p,104,True,i) for p in normalized_centers(RUN) for i in [False,True]], [1]*24, 12, False)
    else:
        alias("walk_start","walk")
        alias("walk_stop","walk")
        add("chain_grab", CHAIN_GRAB, [1, 1, .9, 1, 1.1, 1], 24, False, traversal=True)
        add("chain_slide", [chain_slide_pose(i/9) for i in range(10)], [1]*10, 20, False, True, traversal=True)
        add("chain_release", CHAIN_RELEASE, [1, 1, .9, .9, 1.2, 1, 1], 26, False, traversal=True)
        add("ledge_reach", LEDGE_REACH, WEIGHTED_ACTIONS["ledge_reach"], 14, False, reaction="ledge_ready")
        add("ledge_grab", LEDGE_GRAB, WEIGHTED_ACTIONS["ledge_grab"], 14, False, True)
        add("hang_traverse", [hang_pose(p) for p in normalized_centers(TRAVEL)], TRAVEL, suspended=True)
        grip = ((8,-68),(-10,-68))
        add("hang_idle", [((7,17),(-10,10),*grip,0,15,0),
                          ((8,16),(-11,9),*grip,0,15.7,.8)], [1,1], 16, False, True)
        for clip, (speed, poses) in TRAVERSAL_TRANSITIONS.items():
            add(clip, poses, WEIGHTED_ACTIONS[clip], speed, False, traversal=True)
        for clip, frames in SEAL_POSES.items():
            poses = [((7,0),(-6,0),hand,far,lean,recoil,sway)
                     for hand,far,lean,recoil,sway,_,_ in frames]
            holds = [1.0] * len(frames)
            holds[-1] = .72
            add(clip, poses, holds, 24, False, layered_satchel=clip in OPENER_CLIPS)
        # Each reaction shares the exact neutral gait phases and boot contacts.
        gait = [gait_pose(phase, walk_distance, False) for phase in normalized_centers(WALK)]
        stopping = [settle_pose(phase, walk_distance, False, second)
                    for phase in normalized_centers(WALK) for second in (False, True)]
        idle = ((7,0),(-6,0),(-5,-32),(7,-33),0,0,0)
        add("walk_turn_lead", gait, WALK, reaction="turn_lead", locomotion=True)
        add("walk_turn_pivot", gait, WALK, reaction="turn_pivot", locomotion=True)
        idle_breath = [idle, (*idle[:2], (-5,-33),(7,-34),0,-.65,.6),
                       (*idle[:2], (-4,-33),(7,-34),.4,-1.15,1.1),
                       (*idle[:2], (-4,-32),(8,-33),.45,-.4,.5), idle]
        add("idle", idle_breath, [7, 3, 4, 4, 3], fps=5, locomotion=True)
        add("idle_listen", [idle_breath[1], idle_breath[2], idle_breath[3]], [2, 3, 2],
            fps=8, loop=False, reaction="idle_listen")
        add("idle_blink", [idle_breath[1]], [1], fps=10, loop=False, reaction="idle_blink")
        for reaction in ("glance_front", "glance_back", "braced", "tense"):
            add(f"walk_{reaction}", gait, WALK, reaction=reaction, locomotion=True)
            add(f"settle_{reaction}", stopping, [1]*24, loop=False, reaction=reaction, locomotion=True)
            add(f"idle_{reaction}", [idle], [1], reaction=reaction)
    extended = {index for clip in ("ledge_grab", "hang_idle", "hang_traverse", "pull_up")
                if clip in animations for index in animations[clip][0]}
    row_count = (len(cels)+COLUMNS-1)//COLUMNS
    tall_rows = {index//COLUMNS for index in extended}
    row_offsets = []
    atlas_height = 0
    for row in range(row_count):
        row_offsets.append(atlas_height)
        atlas_height += HANG_HEIGHT if row in tall_rows else HEIGHT
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH*COLUMNS}" height="{atlas_height}" viewBox="0 0 {WIDTH*COLUMNS} {atlas_height}">']
    for index, (art, _) in enumerate(cels):
        x, y = index%COLUMNS*WIDTH, row_offsets[index//COLUMNS]
        svg.append(f'<g transform="translate({x+50} {y+104})">\n{art}\n</g>')
    svg.append("</svg>")
    if GUIDE_DIR:
        write_guides(actor, cels, animations)
        return
    (directory / "motion_v2.svg").write_text(paint_costume(refine_svg("\n".join(svg)+"\n", actor), actor))


    resource = directory / "sprite_frames.tres"
    header, body = resource.read_text().split("[resource]")
    for retired in ("artwork_tuck", "artwork_hold", "back_tuck", "back_hold", "chain_climb",
                    "ladder_entry", "climb", "top_out", "descend_entry", "descend_mount", "ladder_exit"):
        pattern = r'\{"frames": \[\n(?:(?!\], "loop").)*\], "loop": (?:true|false), "name": &"'+retired+r'", "speed": [\d.]+\},?\n'
        body = re.sub(pattern, "", body, flags=re.S)
    for clip, (indices, weights, fps, loop) in animations.items():
        cells = ",\n".join(f'{{"duration": {float(w)}, "texture": SubResource("motion_{i}")}}' for i,w in zip(indices, weights))
        entry = f'{{"frames": [\n{cells}\n], "loop": {str(loop).lower()}, "name": &"{clip}", "speed": {float(fps)}}}'
        pattern = r'\{"frames": \[\n(?:(?!\], "loop").)*\], "loop": (?:true|false), "name": &"'+clip+r'", "speed": [\d.]+\}'
        body, count = re.subn(pattern, lambda _: entry, body, flags=re.S)
        if not count:
            body = body.rstrip().removesuffix("]").rstrip().removesuffix(",") + ",\n" + entry + "\n]\n"
    for clip, weights in WEIGHTED_ACTIONS.items():
        pattern = r'\{"frames": \[\n(?:(?!\], "loop").)*\], "loop": (?:true|false), "name": &"'+clip+r'", "speed": [\d.]+\}'
        def retime(match):
            assert match[0].count('"duration":') == len(weights), (actor, clip)
            remaining = iter(weights)
            return re.sub(r'"duration": [\d.]+',lambda _: f'"duration": {float(next(remaining))}',match[0])
        body = re.sub(pattern,retime,body,flags=re.S)
    header = "\n".join(line for line in header.splitlines()
                       if line.startswith("[gd_resource") or
                       (line.startswith("[ext_resource") and
                        f'ExtResource("{line.split(chr(34))[-2]}")' in body))
    header += f'\n[ext_resource type="Texture2D" path="res://{directory.as_posix()}/motion_v2.svg" id="motion_atlas"]\n'
    for index in range(len(cels)):
        x, y = index%COLUMNS*WIDTH, row_offsets[index//COLUMNS]
        height = HANG_HEIGHT if index in extended else HEIGHT
        header += f'\n[sub_resource type="AtlasTexture" id="motion_{index}"]\natlas = ExtResource("motion_atlas")\nregion = Rect2({x}, {y}, {WIDTH}, {height})\nfilter_clip = true\n'
    resource.write_text(header + "\n[resource]" + body)


for role in ("assassin","gaoler"):
    bake_actor(role)




