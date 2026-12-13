"""Rebuild transparent bridge architecture and individual painted prop silhouettes."""
from pathlib import Path
import random
import xml.etree.ElementTree as ET
D = Path(__file__).parent
rng = random.Random(915)
def path(d,c): return f'<path d="{d}" fill="{c}"/>'
def line(d,c,w): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def circle(x,y,r,c): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def group(x,y,k,s): return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'
def save(name,w,h,s,box=None):
    (D/(name+'.svg')).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{box or f"0 0 {w} {h}"}">{s}</svg>')
wood, iron, brass, cream = '#89694c','#454e4b','#c29e63','#e2c895'
arch='M0 304H2180V540H2016'
for i in range(7): arch+='v-64q-5-127-110-132-108 4-115 132v64h-55'
arch+='H0Z'
s='<defs><clipPath id="piers">'+path(arch,'white')+'</clipPath></defs>'+path(arch,'#545855')+'<g clip-path="url(#piers)">'
# Long courses of limestone sit in a narrow value band under the sunlit coping.
for row in range(9):
    x=-47 if row%2 else -9
    y=309+row*29
    while x<2180:
        width=rng.randint(55,101)
        s+=path(f'M{x} {y}q{width//2} -2 {width-3} 0l1 22-5 4-{width-9} 1-2-6z',
                rng.choice(['#72736a','#78776c','#6e716a','#76776d']))
        x+=width
s+='</g>'
banks='M0 304h335q-1 37-26 50l-28 10-22 28-97 18-55 38L0 462zM2300 304h340v251l-76-18-57-52-73-23-51-79-61-31z'
s+=path(banks,'#545e50')
s+=path('M0 315l327-2q-1 12-18 22l-94 9-57 21-89 9L0 392zM2303 315l337-4v55l-90-14-78 9-91-23-54-4z','#747957')
s+=path('M2321 342l72 17 62 52 83 20 66 32-92-14-78-24-50-49zM2482 462l87 20 71 47v14l-67-36z','#676c56')
# Break the working surface only at the movable span.
for start,end in [(0,2180),(2300,2640)]:
    s+=path(f'M{start} 303h{end-start}v17h-{end-start}z','#514d41')
    x=start
    while x<end:
        w=min(rng.randint(49,83),end-x)
        s+=path(f'M{x} 304l{w} -1-2 10-5 2-{max(w-7,1)} 1z',rng.choice(['#bca780','#b29f7d','#bfab87']))
        s+=line(f'M{x+1} 304h{max(w-4,1)}','#dcc8a2',2)
        x+=w
# A single timber stringer gives the service walk a continuous underside.
s+=path('M405 522l1198-1-3 19-1195 1z','#574939')
for x in range(405,1580,48):
    s+=path(f'M{x} 521l46-1 2 9-48 2z','#a88359')+line(f'M{x+1} 521l43-1','#d6b88a',2)
    if x%144==117:
        s+=path(f'M{x} 537l12-1-3 68-8 4zM{x+8} 565l31-27 8-1-38 37z','#645746')
hut=path('M-81 0l3-104 11-6 2 110zm148 0-3-108 12 1 3 107z','#554638')+path('M-101-100l33-53 96-14 64 49-3 17-87 3z','#694c40')+path('M-102-101l33-57 97-13-26 66z','#866450')+line('M-96-101l95-3 93-13','#c4a583',4)+path('M-61-2v-31l125 2-1 29z','#735e49')+line('M-65-33l129 1','#b69a72',6)
s+=group(1510,304,1,hut)+group(205,304,.69,hut)
# Carved arch rings follow the opening below each pier. Individual stones
# catch a narrow rim of daylight, with darker wash along the spring line.
import math
for east in range(2016,316,-280):
    center=east-112
    for j in range(15):
        a=math.pi*j/15+.008
        b=math.pi*(j+1)/15-.008
        pts=[(center+int(math.cos(t)*rx),473-int(math.sin(t)*ry)) for t,rx,ry in [(a,114,129),(b,114,129),(b,127,144),(a,127,144)]]
        s+=path('M'+'L'.join(f'{x} {y}' for x,y in pts)+'Z',rng.choice(['#918d79','#858576','#92907d','#898877']))
        x,y=pts[0];xx,yy=pts[1]
        s+=line(f'M{x} {y}L{xx} {yy}','#a19b85',1)
for x in range(363,2130,152):
    if min(abs(x-v) for v in [475,1370,1510])<69:continue
    s+=path(f'M{x} 304l-2-43 10-2 3 45z','#73634f')
    s+=path(f'M{x-4} 264l2-7 12-2 3 7z','#b7a582')
    if x+152<2160 and min(abs(x+152-v) for v in [475,1370,1510])>=69:
        s+=line(f'M{x+6} 272q80 16 148 0','#847354',2.5)
# Incised shale and weathering beneath the sills and along the planking.
for j in range(70):
    x=rng.randrange(0,2165);y=rng.randrange(316,333)
    s+=line(f'M{x} {y}l{rng.randrange(3,17)} -1',rng.choice(['#998870','#756a57','#a59678']),.9)
for x in range(412,1564,48):
    s+=circle(x,526,1.7,'#4c4236')
for x,y,k in [(1510,304,1),(205,304,.69)]:
    trim=''
    for row in range(3):
        for i in range(6):
            tx=-59+19*i-row*6;ty=-150+row*16-i*1.6
            trim+=path(f'M{tx} {ty}l17-2 -8 14-17 2z',rng.choice(['#845d49','#98725b','#785749']))
    trim+=line('M-71-96l27 28m110-32-23 26M-45-15l17-2m28 3 32-2','#b09873',3)
    s+=group(x,y,k,trim)
# A raised clue sign and small brackets keep the interactive pieces attached to their surroundings.
for x,y in [(343,270),(1168,482),(2100,273),(784,481),(935,492)]:
    bottom=304 if y<304 else 521
    s+=path(f'M{x-4} {bottom}l-2 {y-bottom-4} 9-2 2 {bottom-y+6}z','#716048')
for x in [599,2390,1508]:
    y=521 if x==1508 else 304
    s+=path(f'M{x-16} {y}l4-12 16-3 8 10 6 4z','#857d62')
for i in range(36):
    x=rng.randint(16,270);y=rng.randint(325,357)
    s+=line(f'M{x} {y}l{rng.randint(4,21)} -2','#798263',1.6)
# Projecting maintenance landings sit on the near face, over the open arches.
# Rail and rung coordinates match the playable contacts on both routes.
for x in (475,1370):
    landing=path('M-39 3l13 1 14 23-7 2zM39 3l-12 1-14 23 7 2z','#574633')
    landing+=path('M-44 -2l88-1-2 8-85 1z','#846647')
    landing+=line('M-41-1l80-1','#bea078',2)
    for side in (-1,1):
        rail=side*18
        landing+=path(f'M{rail-4} -8l7-1 1 222-7 3z','#514131')
        landing+=line(f'M{rail-1} -6v215','#a17e52',2)
        landing+=path(f'M{rail-5} 3h10v7h-10z','#48453a')
        landing+=circle(rail,6,1.6,'#c5ae86')
    for step in range(9):
        y=21+23*step
        landing+=line(f'M-18 {y+1}h36','#6a5138',6)
        landing+=line(f'M-17 {y}h34','#d6b48a',3.5)
    landing+=path('M-28 217l56-1 3 6-60 1z','#776046')
    s+=group(x,304,1,landing)
save('structure',2640,648,s)
s=''
# Uneven banks of sedge frame the water, with breathing room between clumps.
for base in range(-18,2640,74):
    n=rng.randint(3,10)
    for i in range(n):
        x=base+rng.randrange(39)
        h=rng.randrange(11,42)
        s+=path(f'M{x} 648q-3 -{h//2}-8 -{h} 10 {h//2} 12 {h-3}l6 -{h//2} -3 {h//2+4}z',
                rng.choice(['#394b43','#49594b','#59654f']))
save('reeds',2640,648,s)
tree=ET.parse(D.parent/'story/tollbridge.svg')
troll=next(e for e in tree.getroot() if e.get('transform','').startswith('translate(625'))
troll.attrib.clear()
# Boots are articulated below this hem in the sentry renderer.
troll[0].set('d','M-32-39q-23-25-10-48l16-10 2-27 14-10 18 2 5 10 24 7-8 12-12 2 20 16 9 39-16 8-8-20-4 19-31 4z')

ET.register_namespace('','http://www.w3.org/2000/svg')
save('keeper',128,154,ET.tostring(troll,encoding='unicode')+line('M-12-116l13-3','#454b3d',2)+path('M-19-49l37-6 1 7-36 6z',iron)+circle(5,-50,4,brass),'-64 -146 128 154')
board=path('M-29-7l54-5 6 14-57 9z',wood)+line('M-21 1l38-5','#c7a97b',2)
wheel=circle(0,0,25,iron)+circle(0,0,20,wood)+line('M-14-14l28 28m-32-13 36-2m-19-17 1 36',cream,3)+circle(0,0,6,iron)
wheel+=circle(0,0,11,'#66523c')+circle(0,0,8,'#c59858')+circle(0,0,5,iron)
wheel+=line('M10-12l8-8',brass,5)+circle(19,-21,4,'#d1b181')
pin=path('M-18-4l5-3-1-8 7 1 4-6 6 5 7-3 2 8 7 2-3 8 3 6-8 2-2 8-7-3-6 5-4-6-8 1 1-8-6-3z',brass)+circle(0,0,7,iron)
bird=path('M-24 4l14-5 8-12 9-3 7 5 11 3-10 4Q9 19-9 13z','#698780')+path('M-6 5l12-9-4 10-12 5z',cream)+circle(10,-9,2,iron)
icons=dict(board=board,drum=wheel,pin=pin,button=pin,whistle=bird,cache=path('M-13 12q7-6 5-16 6-16 17-3l5 17 6 4-38 3z',brass)+circle(2,17,4,iron),
    barrel=path('M-20-26q18-8 39 0 7 27-1 51-19 7-39-1-5-28 1-50z',wood)+line('M-20-15q18 5 40-1m-40 29q21 7 41 0',iron,5)+line('M-9-24q-4 26 0 48m12-46 1 47',cream,2),
    cup=path('M-15-11l26-1-2 23-20 1z',brass)+line('M12-9q22-3 6 16l-8-1',brass,4),
    coin=circle(0,0,14,brass)+circle(0,0,10,'#927249')+line('M-5 2l4-6 7 3',cream,2),
    net=line('M-23 19q-9-21 3-42 20-9 38 1 14 20 6 41z','#8e7959',4)+line('M-21-14l34 33m-38-17 21 20m-29-39 43 38m-40-2 32-34m-16 35 24-25',cream,2),
    cleat=line('M-23-7l45 2m-30 0 1 16 15 1-1-16',wood,9)+line('M-12-6q13 13 25-1',cream,4),
    clue=board+line('M-11 0l5-5 5 4 7-7',cream,2),
    cover=path('M-33 30l1-65 64 3 1 62z',wood)+line('M-26 22l50-46m-49-3 50 49','#b99a74',6),
    lock=line('M-9 0v-10q0-17 17-9 4 3 3 10v9',iron,5)+path('M-15-3l29-1 1 23-4 3-25-2z','#594b38')+path('M-12-2l24-1-1 19-22 1z',brass)+line('M-10 0l18-1','#ead0a0',2)+circle(0,6,3,iron)+path('M-1 7h2l1 5h-4z',iron),
    exit=path('M-4 31l1-61 7-1 1 62zM-21-26l45-3 11 8-10 9-46-1z',wood)+line('M-11-19l31-1',cream,2))
for name,shape in icons.items(): save(name,80,80,shape,'-40 -40 80 80')
