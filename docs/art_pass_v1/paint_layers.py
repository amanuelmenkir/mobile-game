"""Paint original Hollow Gaol layers as SVG masters for offline Godot rasterization."""
import math
import random
import sys
from pathlib import Path

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(4781)
files = []

class Painting:
    def __init__(self):
        self.marks = []

    def path(self, d, fill, stroke="none", width=1):
        self.marks.append(f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"/>')

    def poly(self, points, fill):
        self.path("M " + " L ".join(f"{x:.1f},{y:.1f}" for x, y in points) + " Z", fill)

    def line(self, points, stroke, width=1):
        self.path("M " + " L ".join(f"{x:.1f},{y:.1f}" for x, y in points), "none", stroke, width)

    def ellipse(self, x, y, rx, ry, fill, stroke="none", width=1):
        self.marks.append(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>')

    def save(self, name, box=(0, 0, 1152, 648)):
        x, y, w, h = box
        content = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}">\n' + "\n".join(self.marks) + "\n</svg>"
        (OUT / (name + ".svg")).write_text(content, encoding="utf-8")
        files.append((name, x, y))

def color(rgb, amount=0):
    return "#" + "".join(f"{round(max(0,min(255,c+amount))):02x}" for c in rgb)

def mix(rgb, target, strength):
    return tuple(a + (b-a) * strength for a, b in zip(rgb, target))


def stone(p, x, y, w, h, rgb, relief=1):
    # Three broken paint planes, with seams in the darker mortar underneath.
    if w < 9:
        return
    t = [rng.uniform(0.01, 0.13) for _ in range(4)]
    p.poly([(x+1,y+h*.20),(x+w*.17,y+h*t[0]),(x+w*.61,y+h*t[1]),
            (x+w*.92,y+h*t[2]),(x+w-1,y+h*.34),(x+w-2,y+h*.82),
            (x+w*.72,y+h*.96),(x+w*.26,y+h*.90),(x+2,y+h*.97)],
           color(mix(rgb,(38,46,53),.19)))
    p.poly([(x+2,y+h*.20),(x+w*.18,y+h*t[0]),(x+w*.60,y+h*t[1]),
            (x+w*.91,y+h*t[2]),(x+w-3,y+h*.37),(x+w*.92,y+h*.68),
            (x+w*.68,y+h*.83),(x+w*.36,y+h*.71),(x+w*.10,y+h*.87),
            (x+2,y+h*.72)], color(rgb))
    if w >= 24:
        stop = rng.uniform(.52,.91)
        p.poly([(x+w*.08,y+h*.22),(x+w*.19,y+h*(t[0]+.07)),
                (x+w*.58,y+h*(t[1]+.10)),(x+w*stop,y+h*.20),
                (x+w*(stop-.11),y+h*.32),(x+w*.38,y+h*.29),
                (x+w*.21,y+h*.45)],color(mix(rgb,(150,133,103),.16*relief)))
    if w > 53 and rng.random() < .24:
        xx = x+w*rng.uniform(.31,.71)
        p.line([(xx,y+h*.08),(xx-3,y+h*.24),(xx+3,y+h*.40)],
               color(mix(rgb,(37,44,52),.34)),.85)


def wood(p, x, y, w, h, rgb=(106,82,62)):
    if w <= 5:
        return
    p.poly([(x,y+h*.24),(x+w*.37,y+h*.06),(x+w-2,y+h*.16),(x+w,y+h*.72),
            (x+w*.58,y+h*.98),(x+1,y+h*.91)],color(mix(rgb,(42,45,50),.35)))
    p.poly([(x+2,y+h*.19),(x+w*.37,y+h*.10),(x+w-3,y+h*.22),
            (x+w-4,y+h*.61),(x+w*.57,y+h*.68),(x+2,y+h*.77)],color(rgb))
    p.poly([(x+3,y+h*.22),(x+w*.34,y+h*.13),(x+w*.81,y+h*.19),
            (x+w*.66,y+h*.32),(x+w*.29,y+h*.31),(x+3,y+h*.46)],
           color(mix(rgb,(182,153,108),.41)))
    if w > 28:
        split = rng.uniform(.31,.54)
        p.path(f"M {x+w*.17},{y+h*.69} Q {x+w*split},{y+h*.50} {x+w*.83},{y+h*.58}",
               "none", color(mix(rgb,(55,48,47),.40)),.85)


def rivet(p,x,y):
    p.ellipse(x,y,2.6,2.4,"#373239")
    p.ellipse(x-.6,y-.7,.9,.8,"#b19871")

def iron_link(p,x,y,rx,ry):
    p.ellipse(x,y,rx,ry,"none","#41494e",3.6)
    p.path(f"M {x-rx},{y} Q {x-rx},{y-ry} {x},{y-ry} Q {x+rx*.75},{y-ry} {x+rx},{y-1}","none","#aa997c",1.15)

def lit_stone(x,y):
    # A cooler passage gives the warm, usable objects room to stand forward.
    lamps = [(315,330,180,138,.95),(676,186,147,136,.93),(924,416,165,132,1)]
    amber = sum(math.exp(-(((x-x0)/sx)**2+((y-y0)/sy)**2))*power
                for x0,y0,sx,sy,power in lamps)
    cold = sum(math.exp(-(((x-x0)/210)**2+((y-y0)/145)**2))
               for x0,y0 in [(141,188),(777,186)])
    n = rng.uniform(-4.2,4.2)
    under_gallery = 5*math.exp(-((y-351)/30)**2) if 520 < x < 1085 else 0
    return 59+28*amber-3*cold+n-under_gallery, 66+15*amber+3*cold+n-under_gallery, 72+1*amber+5*cold+n-under_gallery


p = Painting()
p.path("M 0,0 H 1152 V 648 H 0 Z","#333c44")
# A few broad courses set off the masonry around individual openings.
for row, (y, height) in enumerate([(-12,89),(77,61),(138,70),(208,53),(261,73),
                                   (334,59),(393,71),(464,58),(522,75)]):
    x = -[61,29,101,54,19,88,38,118,64][row]
    while x < 1152:
        w = rng.randrange(94,197)
        dy = rng.randrange(-3,4)
        rgb = mix(lit_stone(x+w/2,y+height/2), (48,57,65), .37)
        stone(p,x,y+dy,w-2,height-2,rgb,.65)
        x += w
# Quiet vertical pigment washes break the horizontal rhythm behind the actors.
p.path("M 207,91 L 270,92 261,167 267,254 248,348 251,426 224,491 212,471 220,374 209,291 Z","#3d484b")
p.path("M 910,91 L 945,90 929,170 932,235 910,281 904,244 Z","#434949")
# Broad, infrequent wash marks follow damp runs in the masonry.
for x,y,shape in [(82,362,1),(227,222,-1),(425,115,1),(638,337,-1),(1111,216,1),(962,441,-1)]:
    p.path(f"M {x},{y} q {10*shape},18 {7*shape},39 l {8*shape},23 {-11*shape},-8 {-7*shape},-22 z",
           "#535b4f")
    p.path(f"M {x+5*shape},{y+16} q {6*shape},17 {5*shape},37 l {-4*shape},-6 z", "#646658")
p.save("bg_masonry")

p = Painting()
for index, (x,spring,rise,radius,bottom) in enumerate([(119,225,115,82,349),(352,209,91,75,342),(604,213,101,67,302),(805,207,109,85,324),(1056,213,92,60,317)]):
    left, right = x-radius, x+radius
    opening = (f"M {left},{bottom} L {left-2},{spring+14} {left+1},{spring}"
               f" Q {left+5},{spring-rise*.73} {x-4},{spring-rise}"
               f" Q {right-12},{spring-rise*.74} {right},{spring}"
               f" L {right-2},{bottom-2} {x+17},{bottom+2} Z")
    p.path(opening,"#35424b","#38424a",5)
    # Two broad planes describe thickness and a cooler recessed back wall.
    p.path(f"M {left},{bottom-2} L {left+1},{spring+5} Q {left+4},{spring-rise*.62} {x-4},{spring-rise+3}"
           f" Q {left+13},{spring-rise*.48} {left+17},{spring+5} L {left+14},{bottom-2} Z","#2c373e")
    p.path(f"M {right-2},{bottom-4} L {right},{spring} Q {right-11},{spring-rise*.69} {x-4},{spring-rise+2}"
           f" Q {right-23},{spring-rise*.54} {right-21},{spring+6} L {right-17},{bottom-7} Z","#43525a")
    for offset in (39,75,112):
        yy = spring+offset
        if yy < bottom-8:
            p.path(f"M {left+17},{yy} Q {x},{yy-4} {right-20},{yy-1}", "none", "#303d44", 1.4)
    for jamb in (left-12,right+2):
        for yy in range(spring-1,bottom-6,25):
            stone(p,jamb,yy,12,25,lit_stone(jamb,yy),.65)
    count = [7, 8, 6, 9, 7][index]
    for i in range(count):
        a, b = math.pi+i*math.pi/count+.021, math.pi+(i+1)*math.pi/count-.029
        outer = radius + rng.uniform(14,22)
        points = [(x+math.cos(t)*rx,spring+math.sin(t)*ry)
                  for t,rx,ry in [(a,radius-1,rise),(a,outer,rise+17),
                                  (b,outer+1,rise+14),(b,radius-1,rise)]]
        rgb = lit_stone(points[1][0],points[1][1])
        p.poly(points,color(mix(rgb,(141,128,104),.20)))
        p.poly([points[0],points[3],
                (points[3][0]*.64+points[2][0]*.36,points[3][1]*.64+points[2][1]*.36),
                (points[0][0]*.68+points[1][0]*.32,points[0][1]*.68+points[1][1]*.32)],
               color(mix(rgb,(47,53,60),.18)))
    p.path(f"M {left-2},{bottom-1} Q {x-13},{bottom+1} {right+2},{bottom-3}", "none", "#647075", 1.8)
    if x in (119,352,805):
        p.path(f"M {x-24},{spring+32} v-55 Q {x-23},{spring-55} {x+2},{spring-71}"
               f" Q {x+24},{spring-52} {x+25},{spring-31} v63 Z","#566e7a","#303d45",3)
        p.path(f"M {x-19},{spring+28} L {x-16},{spring-26} {x+1},{spring-55} {x+11},{spring+27} Z","#627887")
        for off in (-13,1,14):
            p.line([(x+off,spring-45),(x+off-2,spring+30)],"#384751",3)
        p.line([(x-22,spring),(x+23,spring-4)],"#384751",3)
# An offset springer and blank niche distinguish the central bay.
p.path("M 681,224 L 688,217 700,220 700,227 688,230 Z","#796e56")
p.path("M 598,254 L 611,251 621,255 623,278 597,279 Z","#29363e","#46545a",2)
p.path("M 595,279 L 625,277 623,282 598,283 Z","#53605f")
# Repaired ceiling and a small set of custody marks.
p.path("M 0,69 H 1152 V 86 L 1029,89 948,84 801,96 709,89 498,96 312,82 191,92 0,84 Z","#333c41")
for x in (237,454,936):
    p.poly([(x-12,75),(x+11,75),(x+6,110),(x-1,132),(x-11,129)],"#564d45")
    p.poly([(x-8,77),(x-3,78),(x-4,108),(x-9,129)],"#6a5c4d")
for x,y in [(405,444),(409,458)]:
    for i in range(4):
        p.line([(x+i*4,y),(x+i*4-2,y+11)],"#8c8273",.85)
    p.line([(x-3,y+8),(x+14,y+3)],"#9b8d75",.8)
p.save("arch_recesses")

p = Painting()
p.path("M 0,522 L 145,519 321,522 475,520 617,522 781,519 999,521 1152,520 V 648 H 0 Z","#343937")
for row,(y,h) in enumerate([(521,15),(537,22),(561,32),(595,42),(638,24)]):
    x = -rng.randrange(40)
    while x < 1152:
        w = rng.randrange(57,121) if row==0 else rng.randrange(104,192)
        rgb = (125,113,91) if row==0 else (72-row*4,77-row*3,78-row*3)
        stone(p,x,y+rng.uniform(-2,2),w,h,tuple(c+rng.uniform(-4,4) for c in rgb),.7)
        x += w+2
for x,y,w in [(128,541,67),(358,559,113),(674,546,97),(924,536,113),(802,608,64)]:
    p.poly([(x-7,y+3),(x+w*.27,y-3),(x+w*.9,y),(x+w,y+4),(x+w*.65,y+8),(x+13,y+6)],"#49595a")
    for fraction in (.08,.44,.71):
        xx = x+w*fraction
        p.path(f"M {xx},{y+2} q 11,-1 22,0 l -5,1 -15,1 z","#697777")
p.save("floor_stone",(0,516,1152,132))

p = Painting()
for left,right in [(520,843),(905,1085)]:
    p.poly([(left,304),(right,304),(right-4,315),(right,329),(left+4,334),(left,323)],"#332d2c")
    x = left
    for length in ([72,48,92,58,53] if left < 600 else [49,77,54]):
        wood(p,x,305,min(length-1,right-x),15)
        rivet(p,x+5,312)
        rivet(p,x+min(length-7,right-x-4),313)
        x += length
    wood(p,left+1,321,right-left-3,10,(72,56,46))
    for x in range(left+62,right-10,105):
        p.poly([(x-28,331),(x+9,331),(x+12,392),(x-3,388),(x-1,345)],"#4b3e34")
        p.line([(x-20,333),(x+1,344),(x+3,379)],"#756048",2)
    for x in range(left+87,right-15,95):
        if 700 <= x <= 771 or 944 <= x <= 1000:
            continue
        p.path(f"M {x-4},303 L {x-3},273 {x+2},270 {x+6},274 {x+4},305 Z","#72604b","#483d32",1)
p.save("upper_walkway",(516,267,573,130))

p = Painting()
for x in (544,578):
    p.path(f"M {x-4},309 L {x+5},309 {x+5},502 {x+3},521 {x-5},521 Z","#594539","#3e3531",2)
    p.line([(x-2,312),(x-1,445),(x-2,519)],"#9a7b56",2)
for i,y in enumerate(range(322,511,23)):
    wood(p,544,y,35,7,(107+i*2,81+i,57))
    for x in (546,575):
        rivet(p,x,y+3)
p.save("ladder",(535,304,52,222))

p = Painting()
p.poly([(830,309),(843,306),(866,324),(851,320),(850,328),(835,322)],"#71543a")
p.poly([(904,307),(921,306),(916,322),(903,319),(894,324)],"#866746")
p.path("M 831,310 Q 861,315 870,319 Q 887,324 913,310","none","#3b3431",6)
p.path("M 831,308 Q 865,316 874,320 Q 890,319 913,309","none","#b6a17b",2)
for x,y in [(839,310),(849,313),(863,316),(874,320),(888,317),(901,311)]:
    p.line([(x-1,y-2),(x+2,y+2)],"#c2ab81",1.35)
p.save("ledge",(827,302,98,31))

p = Painting()
wood(p,293,345,65,10)
p.path("M 343,353 L 346,379 341,380 324,353 Z","#6a543f")
p.path("M 319,352 Q 316,388 319,444","none","#4a3930",4)
p.path("M 318,354 Q 315,396 318,444","none","#b39a71",1.4)
p.save("bell_rig",(288,341,75,109))
p=Painting()
p.ellipse(319,448,6,7,"none","#ae9163",2.5)
p.path("M 313,450 Q 301,453 304,470 L 295,483 Q 319,491 343,482 L 334,471 Q 334,453 327,450 Z","#9e7c50","#3e3430",2)
p.path("M 312,455 Q 307,462 308,471 L 302,479 Q 312,481 322,478 L 324,455 Z","#ba9662")
p.path("M 324,455 l -5,12 5,4 -6,11","none","#594435",1.5)
p.path("M 297,482 Q 319,485 341,481","none","#c2a06b",1.7)
p.ellipse(319,487,5,4,"#725a42","#382f2e",1)
p.save("bell",(293,438,53,55))

def doorway(p,x,y,w,h):
    d = f"M {x},{y+h} V {y+34} Q {x+3},{y+3} {x+w*.48},{y} Q {x+w-5},{y+3} {x+w},{y+34} V {y+h} Z"
    p.path(d,"#222a2c","#302f2c",15)
    p.path(d,"#252d30","#7d715a",8)
    for yy in range(y+41,y+h,16):
        for xx in [x,x+w]:
            p.line([(xx-4,yy),(xx+4,yy-2)],"#4d463b",1.4)
    p.path(f"M {x+5},{y+h-2} L {x+5},{y+37} Q {x+9},{y+7} {x+w/2},{y+5}","none","#585343",1.8)

p=Painting()
doorway(p,449,439,71,80)
p.save("hide_recess",(439,428,92,94))
for closed in (False,True):
    p=Painting()
    end=504 if closed else 470
    p.path(f"M 452,447 Q 475,433 510,448 L {end},476 {end-5},504 {end-14},499 {end-23},511 450,496 Z","#62504c","#3b3336",2)
    p.path(f"M 453,447 Q 474,437 506,448 Q 478,451 {end-5},486 L {end-8},497 Z","#79615a")
    p.path(f"M 453,451 Q 465,446 {end-13},489","none","#9a7e6d",1.6)
    p.save("hide_closed" if closed else "hide_open",(446,436,67,80))

p=Painting()
stone(p,714,258,48,45,(106,101,83),1)
p.path("M 720,298 V 276 Q 722,265 738,263 Q 753,265 758,276 V 298 Z","#383939","#87806b",2)
p.line([(719,298),(759,298)],"#b3a387",2)
p.save("seal_niche",(711,255,55,51))
p=Painting()
p.path("M 727,280 Q 731,270 738,273 L 745,274 749,281 745,289 736,293 727,287 Z","#d4c39a","#716451",1)
p.path("M 738,276 L 743,280 740,287 733,287 731,282 Z","#aa9774")
p.path("M 735,278 L 740,279 742,282 738,285 734,284 Z","#726a59")
p.save("seal",(724,268,29,28))

p=Painting()
wood(p,940,258,58,19,(77,63,51))
p.ellipse(968,266,22,21,"#363632","#302f30",3)
p.ellipse(968,266,19,18,"#605747","#b49a6b",2)
p.ellipse(968,266,7,6,"#393835","#bb9e74",2)
p.save("winch",(937,241,65,49))
p=Painting()
p.line([(968,266),(991,248)],"#453937",7)
p.line([(968,265),(991,247)],"#a1815d",3)
p.ellipse(991,247,4,4,"#a58e6c","#534539",1)
p.save("winch_lever",(961,240,37,33))

p=Painting()
for i,y in enumerate(range(316,517,11)):
    iron_link(p,1012+(i%3-1)*.7,y,4 if i%2 else 6,6.5)
p.save("drop_chain",(1002,306,20,218))

p=Painting()
doorway(p,1048,400,79,119)
p.path("M 1054,518 V 449 Q 1067,434 1096,434 Q 1112,434 1121,444 V 518 Z","#37474a")
p.path("M 1057,518 V 464 Q 1082,452 1109,457 V 518 Z","#526063")
p.line([(1052,518),(1125,518)],"#a18e6b",2)
p.path("M 1072,414 L 1076,405 1087,403 1097,409 1098,416 1085,414 Z","#9c8967")
p.path("M 1051,473 L 1058,471 1058,477 1051,478 Z","#a58f6d")
p.save("gate_arch",(1038,389,100,134))
p=Painting()
for i,x in enumerate(range(1053,1127,14)):
    y=405+abs(2-i)*4
    p.path(f"M {x-4},{y} L {x+4},{y} {x+3},511 {x},518 {x-4},512 Z","#5c5e5c","#3b4246",1.6)
    p.line([(x-2,y+2),(x-2,511)],"#988a72",1.25)
for y in (443,486):
    p.path(f"M 1050,{y} L 1127,{y-2} V {y+6} L 1049,{y+8} Z","#706759","#394145",1)
    for x in range(1053,1127,14): rivet(p,x,y+3)
p.save("gate_bars",(1045,402,85,119))

p=Painting()
p.path("M 174,460 L 206,456 208,498 181,504 173,493 Z","#8a6c50","#3f342d",3)
p.path("M 179,464 L 201,461 203,494 182,498 Z","#4a4942","#a58b65",2)
p.path("M 181,492 Q 182,484 190,482 L 189,477 Q 183,474 188,467 Q 198,463 198,476 L 194,482 Q 200,484 201,491 Z","#a0957b")
p.line([(179,465),(179,492),(184,498)],"#b1966d",1.2)
p.save("secret",(168,452,44,56))

p=Painting()
# Three quiet custody and repair clusters, outside interaction silhouettes.
for x,y in [(64,509),(79,515),(97,511),(400,516),(417,515),(633,516),(649,515),(968,519)]:
    for _ in range(3):
        dx, dy = rng.uniform(-17,17),rng.uniform(-14,-2)
        p.line([(x-5,y),(x+dx*.5,y+dy*.85),(x+dx,y+dy)],rng.choice(["#74684b","#8f7c54","#a28b60","#635b47"]),rng.uniform(.5,1.2))
p.path("M 373,510 L 375,480 Q 390,474 403,481 L 406,509 Q 392,518 373,510 Z","#6b6251","#403b34",2)
p.ellipse(389,480,14,4,"#3e4441","#8e785d",1)
p.path("M 375,502 Q 390,505 404,500","none","#9e8461",2)
p.path("M 396,477 Q 393,457 382,467 Q 376,472 378,480","none","#82735e",1.5)
p.path("M 621,508 Q 633,503 643,508 L 640,516 625,516 Z","#8f775b","#4b443e",1.3)
p.ellipse(632,508,10,2.2,"#52483c")
for x,y in [(306,318),(678,186),(925,408)]:
    p.path(f"M {x-8},{y+14} L {x+8},{y+13} {x+4},{y+19} {x+1},{y+28} {x-3},{y+27} {x-4},{y+20} Z","#473d35","#332e2c",1)
    p.path(f"M {x-3},{y+13} L {x-2},{y+2} {x+2},{y+1} {x+3},{y+13} Z","#c6b080")
    p.line([(x-1,y+3),(x-1,y+13)],"#e2c795",1)
p.save("dressing")

p=Painting()
p.path("M 0,577 L 21,588 34,604 53,606 72,625 118,631 134,648 H 0 Z","#292f2e")
p.path("M 1152,557 L 1142,575 1137,601 1106,611 1079,641 1061,648 H 1152 Z","#2d3230")
for x,y in [(0,621),(23,623),(47,630),(1099,638),(1123,628),(1143,617)]:
    p.poly([(x-4,y),(x+9,y-13),(x+18,y-8),(x+16,y+8),(x,y+10)],"#41443a")
p.save("foreground")

p=Painting()
for i in range(8):
    iron_link(p,8+2.6*i,7+10*i,4.5,7)
p.save("foreground_chains",(0,0,35,89))
p=Painting()
p.path("M 1,1 Q 23,6 44,2 L 41,27 37,25 31,37 24,29 17,35 11,29 4,31 Z","#6b5451","#3f3639",2)
p.path("M 4,4 Q 25,12 40,5 L 34,20 28,24 21,23 Z","#88706a")
p.line([(7,6),(11,22),(10,28)],"#9c8174",1)
p.save("cloth",(0,0,46,39))

for i,(lean,height) in enumerate([(-1,12),(1,15),(2,11)]):
    p=Painting()
    p.path(f"M 8,18 Q 1,15 5,9 Q {8+lean},{18-height} {10+lean},{18-height} Q 10,9 13,13 Q 14,17 8,18 Z","#c08b51")
    p.path("M 8,17 Q 6,15 9,10 Q 13,16 10,17 Z","#e7c88b")
    p.save(f"flame_{i}",(0,0,16,20))
p=Painting()
p.path("M 0,8 Q 8,1 13,4 Q 16,5 16,9 L 21,10 17,12 8,12 3,10 Z","#4a463e")
p.path("M 4,10 Q -2,11 -7,9 Q -10,8 -13,10","none","#6a5b54",1)
p.ellipse(14,5,2,1.7,"#785f54")
p.ellipse(16,8,.5,.5,"#aa9676")
p.save("rat",(-14,0,37,14))

(OUT / "positions.tsv").write_text("\n".join(f"{name}\t{x}\t{y}" for name,x,y in files), encoding="utf-8")
