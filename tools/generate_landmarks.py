"""Draw original pixel landmarks for the island."""
from generate_art import Canvas

ink, shade, mid, light = "#344957", "#526976", "#72838a", "#a0aaa0"
gold, glow = "#c8a46d", "#8ad4c5"

def base():
    c=Canvas(80,84)
    c.ellipse(40,78,37,5,"#304d45")
    c.rect(6,72,68,6,ink)
    c.rect(9,69,62,6,mid)
    c.rect(12,69,56,2,light)
    return c

c=base()
for y in range(24,70,8):
    w=32 if y<40 else 38
    c.rect(40-w//2,y,w,8,ink)
    c.rect(41-w//2,y+1,w-2,6,mid if y%3 else shade)
    c.rect(42-w//2,y+1,w-5,1,light)
c.rect(35,51,10,19,ink)
c.rect(37,53,6,16,"#263b43")
c.rect(19,19,42,7,ink)
c.rect(20,19,40,4,light)
c.rect(25,13,30,7,shade)
c.rect(30,8,20,6,mid)
c.rect(36,2,8,8,gold)
c.rect(37,3,5,4,glow)
for x in [25,49]:
    c.rect(x,29,6,12,ink)
    c.rect(x+2,30,2,8,glow)
c.save("landmark_tower")

c=base()
for x,y,w,h in [(12,44,15,28),(51,37,16,35),(29,18,24,54)]:
    c.rect(x,y+5,w,h-5,"#38586b")
    c.rect(x+2,y+4,w-4,h-6,"#65a5b4")
    c.rect(x+4,y,w-8,8,"#9ed6d0")
    c.rect(x+5,y+7,3,h-10,"#86c7c7")
    c.rect(x+w-4,y+9,3,h-9,"#477c98")
c.rect(37,13,8,9,"#b2e0d1")
c.save("landmark_crystal")

c=base()
for x,y,h in [(12,30,40),(30,14,56),(52,36,34)]:
    c.rect(x,y,15,h,ink)
    for yy in range(y+1,y+h-2,7):
        c.rect(x+1,yy,13,5,mid)
        c.rect(x+2,yy,11,1,light)
    c.rect(x-2,y-3,19,5,shade)
c.rect(15,26,28,5,ink)
c.rect(17,26,24,2,light)
for x,y in [(15,38),(33,20),(53,44),(23,63)]:
    c.rect(x,y,5,3,"#53845a")
    c.rect(x+2,y+2,2,5,"#43764e")
c.save("landmark_ruin")

c=base()
for y,w in [(55,37),(43,30),(32,23),(22,16),(12,10)]:
    c.rect(40-w//2,y,w,15,ink)
    c.rect(41-w//2,y+1,w-3,12,mid)
    c.rect(42-w//2,y+1,w-5,2,light)
c.rect(36,6,8,8,gold)
c.rect(38,7,4,4,glow)
c.save("landmark_spire")

c=base()
for x,y in [(16,52),(54,49),(35,40)]:
    c.rect(x,y,8,20,"#493c37")
    c.rect(x+2,y,3,19,"#80563f")
    c.ellipse(x+4,y-8,15,15,"#204e42")
    c.ellipse(x+2,y-10,13,12,"#478454",2)
    c.ellipse(x-2,y-15,7,6,"#60965c",2)
c.save("landmark_grove")
