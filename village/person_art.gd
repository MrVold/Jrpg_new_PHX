extends RefCounted

# Shared portrait and world sprite. Feet are at y = 8.
const INK := Color("#29253c")
const DARK := Color("#493453")
const GOLD := Color("#e8ab57")
const LIGHT := Color("#fff0b0")
const WHITE := Color("#e1eed9")
const HUES := {
	"baker": [Color("#8d5435"), Color("#e39c51"), Color("#ffe4ac")],
	"scribe": [Color("#544679"), Color("#8b77c6"), Color("#e3c9f3")],
	"fisher": [Color("#2b5462"), Color("#4c93ac"), Color("#a0e3de")],
	"merchant": [Color("#8e3c56"), Color("#d95f69"), Color("#ffa886")],
	"smith": [Color("#36405d"), Color("#637993"), Color("#afcfd1")],
	"guide": [Color("#22565b"), Color("#408d7d"), Color("#8dddac")]
}
const SKIN := [Color("#ecac83"), Color("#b96e55"), Color("#f1bf90"), Color("#cc875d")]
const HAIR := [Color("#593451"), Color("#382c42"), Color("#934e45"), Color("#69403f")]

static func r(n: CanvasItem, x: int, y: int, w: int, h: int, c: Color) -> void:
	n.draw_rect(Rect2(x, y, w, h), c)

static func draw_person(n: CanvasItem, role: String, variant: int, blink: bool, bob: int) -> void:
	var hues: Array = HUES[role]
	var shade: Color = hues[0]
	var cloth: Color = hues[1]
	var trim: Color = hues[2]
	var skin: Color = SKIN[variant % 4]
	var hair: Color = HAIR[variant % 4]
	var shine := hair.lightened(0.28)
	var y := bob
	# Split boots, coat and gold edging.
	for x in [-6, 1]:
		r(n,x,3,5,6,INK)
		r(n,x+1,6,3,2,Color("#91604d"))
	r(n,-8,-9+y,16,15-y,INK)
	r(n,-7,-8+y,14,13-y,shade)
	r(n,-6,-5+y,10,9-y,cloth)
	r(n,-9,-6+y,18,8,INK)
	r(n,-8,-6+y,16,7,cloth)
	r(n,-8,-5+y,3,4,trim)
	r(n,5,-5+y,3,4,shade)
	r(n,-6,1+y,12,2,DARK)
	r(n,-1,1+y,3,2,GOLD)
	if role == "merchant":
		r(n,-5,-5+y,10,5,Color("#f3d9b0"))
		r(n,-4,-1+y,8,1,GOLD)
		r(n,-6,4,12,1,trim)
		r(n,-1,-5+y,2,5,shade)
	elif role == "smith":
		r(n,-6,-6+y,12,11,Color("#633c3c"))
		r(n,-5,-6+y,10,10,Color("#a15b46"))
		r(n,-5,-4+y,2,2,GOLD)
		r(n,3,-4+y,2,2,GOLD)
		r(n,-3,0+y,6,3,Color("#754039"))
		r(n,-2,0+y,4,1,Color("#d28153"))
	else:
		for i in range(6):
			r(n,4-i*2,-6+y+i,3,2,Color("#71433f"))
			r(n,4-i*2,-6+y+i,2,1,GOLD)
		r(n,-8,-1+y,6,5,DARK)
		r(n,-7,-1+y,4,4,Color("#a86e47"))
		r(n,-6,0+y,2,1,LIGHT)
	r(n,-9,0+y,3,3,INK)
	r(n,6,0+y,3,3,INK)
	r(n,-8,-1+y,2,3,skin)
	r(n,6,-1+y,2,3,skin)
	# Hair and face.
	r(n,-7,-18+y,14,12,INK)
	r(n,-8,-16+y,16,8,INK)
	r(n,-7,-16+y,14,8,hair)
	r(n,-5,-16+y,10,9,skin)
	r(n,-4,-14+y,8,6,skin.lightened(0.13))
	r(n,-6,-16+y,4,2,hair)
	r(n,-6,-15+y,2,3,hair)
	r(n,-7,-14+y,1,4,shine)
	r(n,4,-16+y,2,5,hair)
	r(n,-4,-12+y,2,1 if blink else 3,INK)
	r(n,2,-12+y,2,1 if blink else 3,INK)
	r(n,-1,-8+y,2,1,Color("#9c4a4b"))
	r(n,-6,-7+y,12,2,shade)
	r(n,-5,-7+y,9,1,trim)
	r(n,-1,-6+y,3,2,GOLD)
	r(n,0,-6+y,1,1,LIGHT)
	if role == "merchant":
		# High bun, coral headwrap, gold hoops.
		r(n,-6,-22+y,11,6,INK)
		r(n,-4,-24+y,7,3,INK)
		r(n,-4,-23+y,6,5,hair)
		r(n,-3,-23+y,3,2,shine)
		r(n,-8,-19+y,16,4,INK)
		r(n,-6,-20+y,12,4,shade)
		r(n,-7,-18+y,14,3,cloth)
		r(n,-6,-17+y,8,1,trim)
		r(n,-7,-15+y,14,1,GOLD)
		r(n,2,-18+y,3,4,GOLD)
		r(n,3,-17+y,1,2,LIGHT)
		for x in [-8,6]:
			r(n,x,-10+y,2,3,GOLD)
			r(n,x,-10+y,1,1,LIGHT)
	elif role == "smith":
		# Braided beard and raised brass goggles.
		r(n,-6,-20+y,11,4,INK)
		r(n,-4,-22+y,4,3,INK)
		r(n,-5,-19+y,10,3,hair)
		r(n,-3,-21+y,3,3,shine)
		r(n,-8,-17+y,16,3,Color("#844936"))
		for x in [-6,1]:
			r(n,x,-18+y,5,5,INK)
			r(n,x,-17+y,5,3,GOLD)
			r(n,x+1,-17+y,3,3,shade)
			r(n,x+1,-17+y,2,1,Color("#b2e8de"))
		r(n,-5,-9+y,10,4,hair)
		r(n,-3,-6+y,6,3,hair)
		r(n,-1,-9+y,2,1,skin)
		r(n,-4,-8+y,2,2,shine)
		r(n,-2,-5+y,4,1,shine)
		r(n,-2,-3+y,4,1,GOLD)
	else:
		# Field cap and a pale gull feather.
		r(n,-8,-19+y,15,4,INK)
		r(n,-5,-22+y,10,4,INK)
		r(n,-7,-19+y,12,3,cloth)
		r(n,-4,-21+y,8,3,cloth)
		r(n,-4,-21+y,6,1,trim)
		r(n,-7,-17+y,13,2,shade)
		r(n,-10,-15+y,20,2,INK)
		r(n,-9,-16+y,18,2,cloth)
		r(n,-8,-16+y,10,1,trim)
		r(n,4,-19+y,2,4,GOLD)
		r(n,5,-21+y,3,3,WHITE)
		r(n,6,-23+y,3,3,WHITE)
		r(n,8,-24+y,2,2,LIGHT)
		r(n,-8,-10+y,3,6,hair)
		r(n,-8,-8+y,3,1,GOLD)
		r(n,-8,-5+y,2,2,shine)
