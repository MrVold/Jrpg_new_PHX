"""Generate the original pixel art for the Moonveil Meadow prototype."""
import math
import random
import struct
import zlib
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art"
OUT.mkdir(exist_ok=True)
R = random.Random(8172)

def color(s):
    s = s.lstrip("#")
    return bytes.fromhex(s) + (b"\xff" if len(s) == 6 else b"")

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.p = bytearray(w * h * 4)
    def rect(self, x, y, w, h, c):
        c = color(c)
        for yy in range(max(0, int(y)), min(self.h, int(y+h))):
            for xx in range(max(0, int(x)), min(self.w, int(x+w))):
                i = (yy*self.w+xx)*4
                self.p[i:i+4] = c
    def ellipse(self, x, y, rx, ry, c, step=1):
        for yy in range(-ry, ry+1, step):
            extent = int(rx * math.sqrt(max(0, 1-(yy/ry)**2)))
            self.rect(x-extent, y+yy, extent*2+1, step, c)
    def polygon(self, points, c):
        for y in range(min(p[1] for p in points), max(p[1] for p in points)+1):
            crossings = []
            for (x1,y1),(x2,y2) in zip(points, points[1:]+points[:1]):
                if min(y1,y2) <= y < max(y1,y2):
                    crossings.append(x1+(y-y1)*(x2-x1)/(y2-y1))
            crossings.sort()
            for left,right in zip(crossings[::2],crossings[1::2]):
                self.rect(math.ceil(left),y,math.floor(right)-math.ceil(left)+1,1,c)
    def save(self, name):
        def chunk(t, d):
            return struct.pack(">I", len(d))+t+d+struct.pack(">I", zlib.crc32(t+d)&0xffffffff)
        raw = b"".join(b"\0"+self.p[y*self.w*4:(y+1)*self.w*4] for y in range(self.h))
        data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w,self.h,8,6,0,0,0))
        (OUT / (name+".png")).write_bytes(data+chunk(b"IDAT", zlib.compress(raw, 9))+chunk(b"IEND", b""))

W,H = 960,640
ground = Canvas(W,H)
routes = [[(480,640),(470,520),(480,350),(500,260),(480,142),(480,0)],
          [(480,350),(610,330),(750,360),(960,310)],
          [(480,350),(350,320),(230,275),(0,310)]]
segments = [(a,b) for route in routes for a,b in zip(route,route[1:])]
def dist(x,y,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]
    t=max(0,min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy)))
    return math.hypot(x-a[0]-t*dx,y-a[1]-t*dy)
def pond(x,y):
    a=math.atan2((y-475)/65,(x-170)/105)
    return math.hypot((x-170)/105,(y-475)/65)/(1+0.07*math.sin(5*a)+0.04*math.cos(9*a))
grass=["#477d59","#4a805a","#4d845d","#50865f","#538961"]
paths=["#af895f","#b68f65","#bd986d","#c39e73"]
for y in range(0,H,2):
    for x in range(0,W,2):
        n=math.sin(x*.053+y*.027)+math.cos(y*.071-x*.019)+R.uniform(-.6,.6)
        d=min(dist(x,y,a,b) for a,b in segments)
        edge=23+4*math.sin(x*.13)+3*math.cos(y*.19)
        water=pond(x,y)
        if water < .95:
            c=["#256875","#28747e","#2e7c84","#34868b"][max(0,min(3,int(n+1.6)))]
        elif water < 1.05:
            c=R.choice(["#83a47b","#8ba77e","#759b75"])
        elif water < 1.13:
            c=R.choice(["#6b956a","#729b6d"])
        elif d < edge:
            c=paths[max(0,min(3,int(n+1.7)))]
        elif d < edge+3:
            c=R.choice(["#8b8056","#839060","#929266"])
        else:
            c=grass[max(0,min(4,int(n+2.2)))]
        ground.rect(x,y,2,2,c)
for _ in range(9500):
    x,y=R.randrange(2,W-3),R.randrange(2,H-3)
    d=min(dist(x,y,a,b) for a,b in segments)
    p=pond(x,y)
    if p < .86:
        if R.random()<.14:
            ground.rect(x,y,R.randrange(3,10),1,"#59a0a0")
    elif p>1.16 and d>30:
        if R.random()<.65:
            col=R.choice(["#386d50","#659669","#70a070","#3e7451"])
            ground.rect(x,y,1,3,col)
            ground.rect(x+2,y-1,1,3,col)
            ground.rect(x-2,y+1,1,2,col)
        elif R.random()<.45:
            col=R.choice(["#e7b961","#cf8cb2","#a4c5b2","#e4d59b"])
            ground.rect(x,y,2,2,col)
            ground.rect(x+1,y+2,1,2,"#39694c")
    elif d<19 and p>1.2 and R.random()<.25:
        ground.rect(x,y,2,1,R.choice(["#987650","#d0aa7b"]))
# A worn stone terrace beneath the gate.
ground.ellipse(480,279,49,15,"#465e56")
ground.ellipse(480,277,47,13,"#687d70")
ground.ellipse(480,275,44,11,"#809080")
for y in range(266,286,4):
    for x in range(438,523,8):
        if ((x-480)/43)**2+((y-275)/10)**2 < .83:
            ground.rect(x,y,6,2,R.choice(["#738879","#91a08b","#657b6f"]))
for x in [447,460,500,513]:
    ground.rect(x,276,2,2,"#a4c5a5")
ground.save("meadow")

for variant in range(3):
    c=Canvas(52,68)
    c.ellipse(26,62,22,4,"#264b40")
    c.polygon([(19,62),(22,54),(22,38),(30,38),(30,55),(36,62)],"#493c37")
    c.polygon([(23,59),(24,41),(28,41),(27,56),(31,61)],"#80563f")
    c.rect(24,49,1,7,"#a16c49")
    c.rect(28,52,1,6,"#654735")
    c.rect(19,61,5,1,"#654735")
    clusters=[
        [(25,20,20,17),(14,30,13,16),(37,30,13,15),(24,38,19,12),(25,12,13,10)],
        [(23,18,16,16),(12,30,11,14),(37,26,13,17),(26,38,18,12),(28,10,10,9)],
        [(26,17,18,15),(13,28,12,15),(39,32,12,13),(23,38,17,12),(19,12,12,10)]
    ][variant]
    palette=[("#204e42","#326b4d","#478454","#60965c"),
             ("#204b42","#32684e","#46805a","#599263"),
             ("#284e3e","#3b704a","#538654","#719e60")][variant]
    for x,y,rx,ry in clusters:
        c.ellipse(x,y,rx,ry,palette[0],2)
    for x,y,rx,ry in clusters:
        c.ellipse(x,y-2,rx-2,ry-3,palette[1],2)
    for x,y,rx,ry in [(15,22,9,8),(25,12,10,7),(34,22,10,9),(22,31,11,8),(38,34,8,6)]:
        c.ellipse(x,y,rx,ry,palette[2],2)
        c.ellipse(x-2,y-3,max(2,rx-4),max(2,ry-4),palette[3],2)
        c.rect(x-rx+3,y-2,3,1,palette[3])
        c.rect(x+1,y+ry-2,4,1,palette[1])
        c.rect(x+3,y+ry-1,2,1,palette[1])
    for _ in range(60):
        x,y=R.randrange(8,44),R.randrange(10,43)
        if c.p[(y*c.w+x)*4+3]:
            pixel=bytes(c.p[(y*c.w+x)*4:(y*c.w+x)*4+4])
            if pixel in [color(palette[2]),color(palette[3])]:
                c.rect(x,y,2,1,palette[3])
                c.rect(x+1,y+1,1,1,palette[2])
    c.save("tree"+str(variant))

c=Canvas(86,68)
c.ellipse(43,63,41,4,"#304d45")
stone=["#344957","#526976","#72838a","#93a19a"]
for x in [5,63]:
    c.rect(x-3,57,23,6,stone[0])
    c.rect(x-2,56,21,4,stone[2])
    for y in range(22,56,8):
        c.rect(x,y,17,8,stone[0])
        c.rect(x+1,y+1,15,6,stone[2 if y%3 else 1])
        c.rect(x+2,y+1,12,1,stone[3])
        c.rect(x+11,y+3,4,2,stone[1])
        c.rect(x+3,y+5,3,1,stone[1])
        if y%3 == 0:
            c.rect(x+8,y+2,1,3,stone[0])
            c.rect(x+7,y+4,2,1,stone[0])
    c.rect(x-2,19,21,5,stone[1])
    c.rect(x-1,19,19,1,stone[3])
    c.rect(x-4,61,25,2,stone[0])
for x,y,w,h in [(11,14,64,7),(16,8,54,8),(23,3,40,7)]:
    c.rect(x,y,w,h,stone[0])
    c.rect(x+1,y+1,w-2,h-2,stone[2])
    c.rect(x+2,y+1,w-4,2,stone[3])
    for joint in range(x+12,x+w-5,13):
        c.rect(joint,y+2,1,h-3,stone[1])
        c.rect(joint+1,y+2,2,1,stone[3])
c.rect(39,9,8,12,stone[1])
c.rect(41,10,4,7,"#76c9be")
c.rect(42,11,2,4,"#b7e5cd")
for x,y in [(19,21),(20,21),(65,21),(66,21)]:
    c.rect(x,y,3,3,stone[1])
    c.rect(x,y-1,2,1,stone[3])
for x,y in [(8,23),(15,19),(59,12),(65,16),(71,31),(6,46)]:
    c.rect(x,y,5,3,"#53845a")
    c.rect(x+2,y+2,2,5,"#43764e")
c.save("arch")

c=Canvas(24,24)
c.ellipse(12,21,11,2,"#315746")
c.rect(4,11,16,9,"#394e56")
c.rect(6,7,12,12,"#667b80")
c.rect(8,5,8,4,"#82938f")
c.rect(6,10,8,3,"#82938f")
c.rect(13,15,6,4,"#4d6267")
c.polygon([(5,13),(7,8),(13,6),(18,9),(20,14),(15,17),(7,17)],"#526976")
c.polygon([(7,11),(9,8),(14,7),(17,10),(12,12)],"#93a19a")
c.rect(11,10,3,1,"#a9b5a5")
c.rect(15,13,1,3,"#394e56")
c.rect(14,15,2,1,"#394e56")
c.rect(5,18,4,1,"#82938f")
c.save("stone")
