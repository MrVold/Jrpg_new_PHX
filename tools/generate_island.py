"""Generate original terrain, map thumbnails and landmarks for the island."""
from pathlib import Path
import math
import random
import sys
from generate_art import Canvas, OUT, ROOT

W, H, CELL = 1600, 1040, 2
CX, CY = W // CELL, H // CELL

# Routes meet at the same four points so neighboring sectors connect.
def routes(mid, horizontal, vertical):
    return [[(0,520), *horizontal[0], mid, *horizontal[1], (W,520)],
            [(800,0), *vertical[0], mid, *vertical[1], (800,H)]]

layouts = {
    "meadow": dict(name="Moonveil Meadow", mid=(800,550),
        routes=routes((800,550), ([(250,480),(520,500)],[(1100,580),(1350,490)]),
                      ([(760,180),(850,360)],[(740,740),(810,900)])),
        lakes=[(300,790,150,90),(1270,235,105,72)], river=[], width=0, landmark="arch"),
    "amber": dict(name="Amberwood", mid=(760,480),
        routes=routes((760,480), ([(200,580),(480,440)],[(1040,610),(1350,560)]),
                      ([(900,210)],[(650,740),(730,900)])),
        lakes=[(1240,210,165,85)], river=[(220,0),(350,250),(420,600),(300,850),(340,H)], width=34, landmark="tower"),
    "mist": dict(name="Mistwater Fen", mid=(840,490),
        routes=routes((840,490), ([(230,420),(570,390)],[(1160,450),(1400,600)]),
                      ([(700,190)],[(690,730),(850,900)])),
        lakes=[(1170,790,215,135),(300,240,150,110)], river=[(1380,0),(1260,260),(1350,520),(1500,800),(1440,H)], width=30, landmark="crystal"),
    "stone": dict(name="Greywatch Wilds", mid=(770,620),
        routes=routes((770,620), ([(240,600),(500,660)],[(1080,490),(1380,450)]),
                      ([(930,230),(830,420)],[(900,820)])),
        lakes=[(280,210,135,90),(1260,850,120,75)], river=[], width=0, landmark="ruin"),
    "sun": dict(name="Sunscar Plateau", mid=(900,550),
        routes=routes((900,550), ([(290,650),(560,590)],[(1180,380),(1390,450)]),
                      ([(980,190)],[(1010,800)])),
        lakes=[(270,240,160,105)], river=[(1240,0),(1110,220),(1160,500),(1300,760),(1240,H)], width=25, landmark="spire"),
    "frost": dict(name="Frostglass Basin", mid=(740,540),
        routes=routes((740,540), ([(250,460),(490,570)],[(1050,670),(1370,590)]),
                      ([(650,200)],[(640,790),(720,920)])),
        lakes=[(1170,210,190,115),(300,820,135,90)], river=[], width=0, landmark="crystal"),
    "briar": dict(name="Briarwood Reach", mid=(850,510),
        routes=routes((850,510), ([(250,400),(530,420)],[(1160,570),(1410,520)]),
                      ([(950,180),(890,340)],[(740,740)])),
        lakes=[(330,790,150,100)], river=[(270,0),(380,280),(480,540),(590,790),(540,H)], width=35, landmark="grove"),
    "tide": dict(name="Tidehollow Coast", mid=(790,580),
        routes=routes((790,580), ([(250,650),(540,610)],[(1090,440),(1380,400)]),
                      ([(860,200)],[(900,800)])),
        lakes=[(1190,810,190,120),(280,220,155,100)], river=[(1340,0),(1260,240),(1340,520),(1470,H)], width=36, landmark="tower"),
}

layouts.update({
    "grove": dict(name="Silverleaf Grove", mid=(690, 570),
        routes=routes((690,570), ([(170,590),(380,710)],[(920,650),(1220,390),(1440,440)]),
                      ([(650,180),(550,370)],[(830,770),(760,920)]))
            + [[(380,710),(470,870),(830,770)],[(920,650),(1060,800),(1220,390)]],
        lakes=[(1060,270,170,95),(220,310,95,130)], river=[], width=0, landmark="grove"),
    "dunes": dict(name="Amber Dunes", mid=(960,490),
        routes=routes((960,490), ([(240,470),(520,330),(770,380)],[(1160,610),(1390,610)]),
                      ([(1030,210)],[(940,730),(690,900)]))
            + [[(520,330),(430,540),(690,680),(940,730)]],
        lakes=[(310,770,165,80),(1340,220,110,65)], river=[], width=0, landmark="spire"),
    "shale": dict(name="Shale Escarpment", mid=(720, 470),
        routes=routes((720,470), ([(190,570),(440,510)],[(1010,350),(1270,400),(1430,590)]),
                      ([(880,200)],[(620,700),(700,860)]))
            + [[(440,510),(390,730),(620,700)],[(1010,350),(1090,180),(880,200)]],
        lakes=[(240,230,110,80)], river=[(1190,0),(1100,230),(1210,500),(1130,760),(1260,1040)],
        width=24, landmark="ruin"),
    "lagoon": dict(name="Coral Lagoon", mid=(850,610),
        routes=routes((850,610), ([(250,650),(510,560)],[(1090,690),(1380,560)]),
                      ([(760,200),(910,390)],[(730,820)]))
            + [[(510,560),(450,350),(760,200)],[(1090,690),(1120,880),(730,820)]],
        lakes=[(1210,220,215,120),(260,850,145,100),(340,200,105,70)],
        river=[(1500,0),(1430,250),(1470,520),(1510,790),(1440,1040)], width=32, landmark="crystal"),
})

# Enlarge the playable geography while keeping pixel art at its native scale.
SCALE = 1.6
def scaled(point):
    return tuple(round(v * SCALE) for v in point)
for layout in layouts.values():
    layout["mid"] = scaled(layout["mid"])
    layout["routes"] = [[scaled(p) for p in route] for route in layout["routes"]]
    layout["lakes"] = [scaled(lake) for lake in layout["lakes"]]
    layout["river"] = [scaled(p) for p in layout["river"]]
    layout["width"] = round(layout["width"] * SCALE)
W, H = round(W * SCALE), round(H * SCALE)
CX, CY = W // CELL, H // CELL

# Ground, vegetation, trail, water, shore.
palettes = {
    "meadow": ("477d59","538961","386d50","bd986d","af895f","28747e","59a0a0","83a47b","e7b961"),
    "amber": ("825b39","9e7148","684630","c4976b","ae8057","356775","78aaa5","a38861","f1c565"),
    "mist": ("426c70","508084","35585f","8b9e91","788c83","355f80","71a4b3","7d9d90","b0d7c8"),
    "stone": ("636e59","78846a","505c49","a69482","938375","386a75","72a4a4","8a9980","c8ba86"),
    "sun": ("a57548","bc8955","855638","d3a66d","ba8754","416e75","81a9a0","bd975e","f0c66c"),
    "frost": ("718b98","8fa7af","536f82","a9b5b4","8d9da2","406c90","8dbbd0","9bb5b3","d4e5e3"),
    "briar": ("42654a","567952","304e3c","aa8b64","937650","305e67","6c9992","728d64","d78ca7"),
    "tide": ("557d72","69968a","3a605a","b4a080","9a896f","286578","69a7ad","86a597","e6bc76"),
}
palettes.update({
    "grove": ("39735a","528e68","285543","b4a16f","98865d","316a70","79ad9b","829d70","d8e5a0"),
    "dunes": ("b28a52","c59d62","987343","d5b279","b89561","416f77","89aaa0","c1a06d","efc36e"),
    "shale": ("586573","6c7985","414f5d","a29687","897c70","386577","77a1ac","79868a","c3ae88"),
    "lagoon": ("59867a","70a18e","406b64","c2a787","a48e76","277585","78b9b8","97ad94","f0ad9a"),
})

def field(paths, radius):
    values = [radius * radius] * (CX * CY)
    for path in paths:
        for (ax,ay),(bx,by) in zip(path,path[1:]):
            dx,dy=bx-ax,by-ay
            denom=dx*dx+dy*dy
            for gy in range(max(0,int((min(ay,by)-radius)/CELL)),min(CY,int((max(ay,by)+radius)/CELL)+1)):
                y=gy*CELL
                for gx in range(max(0,int((min(ax,bx)-radius)/CELL)),min(CX,int((max(ax,bx)+radius)/CELL)+1)):
                    x=gx*CELL
                    t=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/denom))
                    d=(x-ax-t*dx)**2+(y-ay-t*dy)**2
                    i=gy*CX+gx
                    if d<values[i]: values[i]=d
    return values

def mix(a,b,t):
    a,b=bytes.fromhex(a),bytes.fromhex(b)
    return bytes(int(a[i]*(1-t)+b[i]*t) for i in range(3)) + b"\xff"

def build(name, layout):
    rng=random.Random(920+list(layouts).index(name))
    base,high,dark,trail,trail_dark,water,foam,sand,flower=palettes[name]
    ground=[mix(base,high,i/7) for i in range(8)]
    paths=[mix(trail_dark,trail,i/3) for i in range(4)]
    waters=[mix(water,foam,i/4) for i in range(5)]
    shore=bytes.fromhex(sand)+b"\xff"
    road=field(layout["routes"],45)
    river=field([layout["river"]],layout["width"]+12) if layout["river"] else None
    canvas=Canvas(W,H)
    for gy in range(CY):
        y=gy*CELL
        row=bytearray()
        for gx in range(CX):
            x=gx*CELL
            n=math.sin(x*.021+y*.013)+math.cos(y*.029-x*.009)+rng.uniform(-.45,.45)
            i=gy*CX+gx
            d=road[i]
            lake=min((((x-a)/rx)**2+((y-b)/ry)**2 for a,b,rx,ry in layout["lakes"]),default=99)
            ripple=1+.09*math.sin(x*.045)+.06*math.cos(y*.055)
            wet=lake<ripple
            bank=lake<ripple*1.17
            if river:
                wet=wet or river[i]<layout["width"]**2
                bank=bank or river[i]<(layout["width"]+7)**2
            if d<22**2 and (wet or bank):
                # Timber decking keeps the trail traversable across water.
                c=bytes.fromhex("685441" if d>17**2 or (x+y)%14<3 else "b18b5d")+b"\xff"
            elif wet:
                c=waters[max(0,min(4,int(n+1.6)))]
            elif bank:
                c=shore
            elif d<(30+3*math.sin(x*.11)+2*math.cos(y*.13))**2:
                c=paths[max(0,min(3,int(n+1.7)))]
            else:
                c=ground[max(0,min(7,int(3.5+n*1.5)))]
            row.extend(c+c)
        start=y*W*4
        canvas.p[start:start+W*4]=row
        canvas.p[start+W*4:start+W*8]=row
    for _ in range(72000):
        x,y=rng.randrange(3,W-4),rng.randrange(3,H-4)
        i=(y//CELL)*CX+x//CELL
        if road[i]<28**2: continue
        p=min((((x-a)/rx)**2+((y-b)/ry)**2 for a,b,rx,ry in layout["lakes"]),default=99)
        if p<.85 or (river and river[i]<layout["width"]**2):
            if rng.random()<.13: canvas.rect(x,y,rng.randrange(4,12),1,"#"+foam)
        elif p>1.3 and (not river or river[i]>(layout["width"]+10)**2):
            if rng.random()<.16:
                canvas.rect(x,y,2,2,"#"+flower)
                canvas.rect(x+1,y+2,1,2,"#"+dark)
            else:
                canvas.rect(x,y,1,3,"#"+dark)
                canvas.rect(x+2,y-1,1,3,"#"+high)
    # Patches of wildflowers, grass tufts and exposed pebbles.
    for patch in range(420):
        cx,cy=rng.randrange(20,W-20),rng.randrange(20,H-20)
        kind=rng.randrange(4)
        for j in range(rng.randrange(5,14)):
            x,y=int(cx+rng.uniform(-15,15)),int(cy+rng.uniform(-9,9))
            if not (4<x<W-4 and 4<y<H-4): continue
            i=(y//CELL)*CX+x//CELL
            lake=min((((x-a)/rx)**2+((y-b)/ry)**2 for a,b,rx,ry in layout["lakes"]),default=99)
            if road[i]<34**2 or lake<1.3 or (river and river[i]<(layout["width"]+12)**2): continue
            if kind==0:
                canvas.rect(x,y+1,3,2,"#"+dark)
                canvas.rect(x,y-1,2,2,"#"+flower)
                canvas.rect(x+1,y-2,1,1,"#e8d9ae")
            elif kind==1:
                canvas.rect(x-1,y,4,1,"#"+dark)
                canvas.rect(x,y-2,2,2,"#"+sand)
                canvas.rect(x,y-2,1,1,"#"+high)
            else:
                canvas.rect(x,y-3,1,4,"#"+dark)
                canvas.rect(x+2,y-2,1,3,"#"+high)
                canvas.rect(x-2,y-1,1,2,"#"+dark)
    # Worn paving along selected stretches of the trails.
    for _ in range(9000):
        x,y=rng.randrange(5,W-5),rng.randrange(5,H-5)
        i=(y//CELL)*CX+x//CELL
        if 8**2<road[i]<25**2 and (x//100+y//100)%3==0:
            canvas.rect(x,y,4,2,"#"+trail_dark)
            canvas.rect(x+1,y,2,1,"#"+trail)
    # Local surface details distinguish the habitats at walking scale.
    for _ in range(500):
        x,y=rng.randrange(16,W-16),rng.randrange(16,H-16)
        i=(y//CELL)*CX+x//CELL
        lake=min((((x-a)/rx)**2+((y-b)/ry)**2 for a,b,rx,ry in layout["lakes"]),default=99)
        if road[i]<38**2 or lake<1.3 or (river and river[i]<(layout["width"]+12)**2): continue
        if name in ("sun","dunes"):
            for k in range(3):
                canvas.rect(x+k*2,y+k*2,12-k*3,1,"#"+trail_dark)
        elif name in ("stone","shale"):
            canvas.rect(x-4,y,10,2,"#"+dark)
            canvas.rect(x-2,y-2,7,2,"#"+sand)
            canvas.rect(x+3,y-3,3,1,"#"+high)
        elif name in ("tide","lagoon","mist"):
            canvas.rect(x-2,y,4,2,"#"+sand)
            canvas.rect(x,y-2,3,2,"#"+foam)
        elif name in ("grove","briar","amber"):
            canvas.rect(x-2,y,5,1,"#"+dark)
            canvas.rect(x-1,y-2,3,2,"#"+flower)
    mx,my=layout["mid"]
    canvas.ellipse(mx,my-3,57,20,"#465e56")
    canvas.ellipse(mx,my-6,54,17,"#728477")
    for y in range(my-18,my+5,4):
        for x in range(mx-48,mx+49,8):
            if ((x-mx)/50)**2+((y-my+6)/14)**2<.8:
                canvas.rect(x,y,6,2,"#89988a")
    canvas.save("island_"+name)
    # Box-filtered map image, 8x reduction.
    thumb=Canvas(W//8,H//8)
    for y in range(H//8):
        for x in range(W//8):
            rgb=[0,0,0]
            for oy in (1,3,5,7):
                for ox in (1,3,5,7):
                    i=((y*8+oy)*W+x*8+ox)*4
                    for ch in range(3): rgb[ch]+=canvas.p[i+ch]
            i=(y*thumb.w+x)*4
            thumb.p[i:i+4]=bytes([v//16 for v in rgb])+b"\xff"
    # Cartographic tree clusters and exposed rocks remain legible at map zoom.
    for cluster in range(45):
        cx,cy=rng.randrange(15,W-15),rng.randrange(15,H-15)
        for j in range(10):
            x,y=int(cx+rng.uniform(-65,65)),int(cy+rng.uniform(-45,45))
            if not (12<x<W-12 and 12<y<H-12): continue
            i=(y//CELL)*CX+x//CELL
            wet=any(((x-a)/rx)**2+((y-b)/ry)**2<1.3 for a,b,rx,ry in layout["lakes"])
            if road[i]<42**2 or wet or (river and river[i]<(layout["width"]+12)**2): continue
            tx,ty=x//8,y//8
            thumb.rect(tx-1,ty,3,2,"#"+dark)
            thumb.rect(tx-1,ty-1,3,2,"#"+high)
            thumb.rect(tx,ty-2,1,1,"#"+high)
    thumb.rect(mx//8-2,my//8-3,5,4,"#344957")
    thumb.rect(mx//8-1,my//8-3,3,2,"#e2b461")
    thumb.save("island_"+name+"_map")

for name,layout in layouts.items():
    if len(sys.argv)>1 and name not in sys.argv[1:]: continue
    print("Generating",name,flush=True)
    build(name,layout)

def vec(p):
    return "Vector%d(%s)" % (len(p),", ".join(map(str,p)))
lines=["extends RefCounted","","const LAYOUTS = {"]
for name,l in layouts.items():
    lines += ['    "%s": {'%name, '        "name": "%s",'%l["name"],
              '        "landmark": "%s",'%l["landmark"],
              '        "center": %s,'%vec(l["mid"]),
              '        "lakes": [%s],'%", ".join(map(vec,l["lakes"])),
              '        "river": [%s],'%", ".join(map(vec,l["river"])),
              '        "width": %s,'%l["width"],
              '        "routes": [%s],'%", ".join("["+", ".join(map(vec,r))+"]" for r in l["routes"]),
              "    },"]
lines.append("}")
(ROOT/"world"/"island_layouts.gd").write_text("\n".join(lines)+"\n",encoding="utf-8")
