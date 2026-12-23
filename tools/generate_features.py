"""Generate small biome-specific pixel scenery."""
from generate_art import Canvas

def base():
    c=Canvas(38,42)
    c.ellipse(19,38,16,3,"#304d45")
    return c

c=base()
for x,y,w,h in [(4,22,17,15),(15,12,17,25),(25,25,10,12)]:
    c.polygon([(x,y+h-3),(x+1,y+5),(x+w//2,y),(x+w-2,y+4),(x+w,y+h-2),(x+w-4,y+h)],"#394e56")
    c.polygon([(x+2,y+h-5),(x+3,y+6),(x+w//2,y+2),(x+w-3,y+5),(x+w-4,y+h-4)],"#667b80")
    c.polygon([(x+3,y+6),(x+w//2,y+2),(x+w-4,y+5),(x+w//2,y+9)],"#93a19a")
    c.rect(x+w//2,y+10,1,4,"#394e56")
    c.rect(x+w//2-2,y+13,3,1,"#394e56")
c.save("feature_boulder")

c=base()
for x,y,h in [(7,22,15),(16,11,26),(25,18,19)]:
    c.rect(x,y+4,7,h-4,"#38586b")
    c.rect(x+1,y+3,5,h-5,"#65a5b4")
    c.rect(x+2,y,3,5,"#b2e0d1")
    c.rect(x+2,y+5,1,h-8,"#9ed6d0")
    c.polygon([(x,y+5),(x+3,y-1),(x+6,y+5),(x+4,y+8)],"#b2e0d1")
    c.rect(x+5,y+9,1,h-13,"#477c91")
c.save("feature_crystal")

c=Canvas(38,42)
for x,y in [(5,29),(12,23),(20,28),(27,19),(31,30)]:
    c.rect(x,y,2,39-y,"#42735b")
    c.rect(x-1,y+4,2,4,"#86a26d")
    c.rect(x,y-5,2,6,"#c6a575")
    c.rect(x-1,y-4,1,3,"#e0c591")
    c.polygon([(x,y+10),(x-4,y+5),(x-2,y+10),(x+1,y+13)],"#86a26d")
c.save("feature_reeds")

c=base()
for x,y in [(7,26),(19,18),(26,29)]:
    c.rect(x+2,y+4,4,36-y,"#d4c2a0")
    c.rect(x-2,y,12,5,"#793f59")
    c.rect(x,y-3,8,4,"#b76183")
    c.rect(x+1,y-2,3,2,"#e3a8b7")
    c.rect(x-1,y+3,10,1,"#e3a8b7")
    c.rect(x+5,y-1,2,1,"#f0c4bd")
    c.rect(x+3,y+6,1,3,"#a58e78")
c.save("feature_mushroom")

c=base()
for y,w in [(31,24),(24,19),(18,14),(12,9),(8,5)]:
    c.rect(19-w//2,y,w,6,"#394e56")
    c.rect(20-w//2,y,w-3,4,"#72838a")
    c.rect(21-w//2,y,w-5,1,"#a0aaa0")
    c.rect(19+w//4,y+3,2,1,"#526976")
c.save("feature_cairn")

c=base()
for y in range(13,36,6):
    c.rect(11,y,16,6,"#344957")
    c.rect(12,y,14,4,"#72838a")
    c.rect(13,y,11,1,"#a0aaa0")
c.rect(8,10,22,5,"#526976")
c.rect(10,9,18,3,"#a0aaa0")
c.rect(13,17,3,8,"#53845a")
c.rect(12,21,2,5,"#43764e")
c.rect(22,16,2,3,"#526976")
c.rect(21,19,1,4,"#344957")
c.rect(15,10,2,2,"#72838a")
c.save("feature_column")
