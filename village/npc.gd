extends Node2D

const PERSON := preload("res://village/person_art.gd")
const ON_SCREEN := preload("res://effects/on_screen.gd")
const NAMES := {
	"baker": [["Mi","Be","Te","Ha","No","Li","Su","Pe"], ["na","ni","la","ka","mi","ra","lee","va"]],
	"scribe": [["Re","Jo","Fi","El","Wa","Ca","As","Ru"], ["rin","len","men","vin","ley","sen","dis","rie"]],
	"fisher": [["Ta","Sh","Or","Yi","Vi","Ku","Sa","Ke"], ["ko","an","no","ar","wa","ren","il","ai"]],
	"merchant": [["P","Kh","V","H","Z","R","N","T"], ["ina","ona","iri","uka","uri","eya","ima","isa"]],
	"smith": [["Br","Gr","Kr","Tr","Dr","Pr","Fr","Ar"], ["am","en","ic","or","in","an","un","os"]],
	"guide": [["L","Th","B","S","Y","M","F","D"], ["inn","ora","ilo","aya","avi","umi","eri","ela"]]
}
const INK := Color("#28283c")
const DARK := Color("#503743")
const WOOD := Color("#956049")
const BARK := Color("#67413f")
const EDGE := Color("#ce905e")
const GOLD := Color("#e6ac58")
const LIT := Color("#fff1ac")
const STONE := Color("#526073")
const SILVER := Color("#a5c1bb")
const MINT := Color("#74d5bc")
const WHITE_SMITH := Color("#d3e2d6")

var delivery := ""
var role := "guide"
var display_name := "Pip"
var sector_name := ""
var location_id := 0
var variant := 0
var frame := 0
var _time := 0.0
var quest_mark := "":
	set(value):
		quest_mark = value
		queue_redraw()

static func name_for(job: String, seed_value: int) -> String:
	var parts: Array = NAMES[job]
	var index := posmod(seed_value, 64)
	return parts[0][index % 8] + parts[1][index / 8]

func configure(job: String, place: String, seed_value: int) -> void:
	role = job
	sector_name = place
	location_id = seed_value
	# Each role has enough distinct names for the entire island.
	var index := posmod(seed_value, 64)
	display_name = name_for(role, seed_value)
	var offset := 1 if role == "merchant" else 2 if role == "smith" else 0
	variant = (index + offset) % 8
	_time = float(posmod(seed_value + offset * 11, 89)) * 0.1
	queue_redraw()

func _ready() -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20 if role in ["baker", "scribe", "fisher"] else 48, 14)
	var footprint := CollisionShape2D.new()
	footprint.position = Vector2(0, -12)
	footprint.shape = shape
	wall.add_child(footprint)
	add_child(wall)

func _process(delta: float) -> void:
	_time += delta
	var next := int(_time * 8.0)
	if next != frame:
		frame = next
		if ON_SCREEN.near_view(self):
			queue_redraw()

func _draw() -> void:
	if role in ["merchant", "smith", "guide"]:
		_r(-26,-10,52,13,Color("#1a293a69"))
		_r(-22,3,44,3,Color("#1a293a56"))
	match role:
		"merchant": _market()
		"smith": _forge()
		"guide": _trail_post()
	_r(-11,6,22,4,Color("#16243a8c"))
	PERSON.draw_person(self, role, variant, frame % 33 == 1, -1 if frame % 20 < 7 else 0)
	if not quest_mark.is_empty():
		_draw_mark()

func _draw_mark() -> void:
	var y := (-49 if role == "smith" else -41 if role in ["baker", "scribe"] else -61) + (1 if frame % 14 < 6 else 0)
	var tint := MINT if quest_mark == "?" else SILVER if quest_mark == "." else Color("#ffda79")
	_r(-7,y+2,14,10,INK)
	_r(-5,y,10,14,INK)
	_r(-2,y+14,4,2,INK)
	_r(-6,y+3,12,8,tint)
	_r(-4,y+1,8,12,tint)
	_r(-1,y+13,2,2,tint)
	if quest_mark == ".":
		for x in [-5,-1,3]:
			_r(x,y+6,2,2,INK)
	else:
		if quest_mark == "?":
			_r(-3,y+3,6,2,INK)
			_r(1,y+5,2,2,INK)
			_r(-1,y+6,2,2,INK)
		else:
			_r(-1,y+3,2,5,INK)
		_r(-1,y+9,2,2,INK)

func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _beam(x: int, y: int, h: int) -> void:
	_r(x,y,5,h,INK)
	_r(x+1,y+1,3,h-2,WOOD)
	_r(x+1,y+1,1,h-3,EDGE)
	_r(x,y+h-6,5,3,DARK)
	_r(x+1,y+h-6,3,1,GOLD)

func _crate(x: int, y: int) -> void:
	_r(x,y,15,12,INK)
	_r(x+1,y+1,13,10,BARK)
	_r(x+2,y+2,11,8,WOOD)
	for i in range(4):
		_r(x+2+i*3,y+8-i*2,3,2,EDGE)
	_r(x+1,y+1,13,1,EDGE)
	_r(x+1,y+9,13,1,EDGE)

func _lantern(x: int, y: int) -> void:
	_r(x+3,y,1,4,INK)
	_r(x+1,y+3,5,10,INK)
	_r(x,y+5,7,6,INK)
	_r(x+1,y+5,5,6,GOLD)
	_r(x+2,y+6,3,4,LIT if frame % 5 else Color("#ffcd62"))
	_r(x+2,y+4,3,1,EDGE)
	_r(x+2,y+11,3,1,EDGE)

func _market() -> void:
	for x in [-24,19]:
		_beam(x,-39,36)
	_r(-21,-32,42,18,DARK)
	_r(-20,-28,40,12,BARK)
	_r(-26,-16,52,14,INK)
	_r(-25,-15,50,12,WOOD)
	_r(-25,-13,50,2,BARK)
	_r(-25,-15,50,1,EDGE)
	for x in [-22,-17,-12,12,17,22]:
		_r(x,-10,1,7,BARK)
	# Striped awning and scalloped fringe.
	_r(-29,-38,58,8,INK)
	for i in range(5):
		_r(-24-i,-46+i*2,48+i*2,3,INK)
		_r(-22-i,-45+i*2,44+i*2,2,Color("#d0525f"))
	for i in range(7):
		var x := -28 + i * 8
		var red := i % 2 == 0
		_r(x,-37,8,7,Color("#a63d54") if red else Color("#e2ae74"))
		_r(x+1,-30,6,2,INK)
		_r(x+1,-31,6,2,Color("#c3495a") if red else Color("#ffda99"))
		for j in range(4):
			_r(x+3-i+j*(i-3)/4,-45+2*j,7,2,Color("#e4696b") if red else Color("#fbe0ad"))
		_r(x,-37,8,1,Color("#ff9d82") if red else Color("#fff2c4"))
	_r(-22,-46,44,2,INK)
	_r(-22,-44,44,1,GOLD)
	_lantern(-30,-30)
	_crate(13,-8)
	for i in range(3):
		_r(14+4*i,-11,4,4,Color("#932e49"))
		_r(14+4*i,-12,3,3,Color("#ed6956"))
		_r(15+4*i,-13,1,2,MINT)
	# Phials on the counter.
	for i in range(2):
		var x := -23+i*7
		_r(x,-21,6,6,INK)
		_r(x+1,-20,4,4,Color("#b481d5") if i == 0 else MINT)
		_r(x+1,-24,4,4,INK)
		_r(x+2,-23,2,3,Color("#c0e0d0"))
		_r(x+1,-24,4,1,GOLD)
		_r(x+1,-20,1,2,LIT)
	_r(13,-23,6,7,INK)
	_r(14,-22,4,5,GOLD)
	_r(15,-22,2,3,LIT)

func _forge() -> void:
	# Soot-dark chimney and a vaulted kiln.
	_r(-24,-49,14,37,INK)
	_r(-23,-48,12,35,STONE)
	for j in range(4):
		_r(-23,-45+j*5,12,1,INK)
		_r(-21+(j%2)*7,-48+j*5,1,3,INK)
	_r(-26,-49,18,4,INK)
	_r(-25,-48,16,2,SILVER)
	for i in range(3):
		var t := (frame+i*3)%10
		_r(-18+i*2+t/3,-49-t/2,4,2,Color("#94a9a889"))
	_r(-30,-27,34,24,INK)
	_r(-27,-32,28,8,INK)
	_r(-23,-35,20,5,INK)
	_r(-29,-24,31,18,STONE)
	_r(-26,-30,25,7,STONE)
	_r(-22,-33,17,4,STONE)
	_r(-21,-33,13,2,SILVER)
	_r(-28,-26,27,1,SILVER)
	_r(-25,-21,19,12,INK)
	_r(-22,-24,13,5,INK)
	_r(-24,-17,17,8,Color("#ac3740"))
	for i in range(5):
		var l := (frame*3+i*5)%8
		_r(-23+i*3,-14-l,3,5+l,Color("#e95739"))
		_r(-23+i*3,-11-l/2,3,2+l/2,Color("#ffd058"))
	_r(-29,-10,31,2,INK)
	_r(-28,-10,28,1,EDGE)
	# Hanging hammer, steel blade and a workbench.
	_beam(14,-36,27)
	_beam(24,-36,27)
	_r(9,-37,22,5,INK)
	_r(10,-36,20,2,EDGE)
	_r(12,-32,3,13,WOOD)
	_r(9,-31,9,5,INK)
	_r(10,-30,7,3,SILVER)
	_r(22,-33,2,5,EDGE)
	_r(19,-29,8,2,GOLD)
	_r(21,-27,4,12,INK)
	_r(22,-27,2,11,SILVER)
	_r(22,-26,1,10,LIT)
	_crate(12,-9)
	_r(10,-15,21,5,INK)
	_r(13,-12,13,5,INK)
	_r(11,-14,19,2,SILVER)
	_r(14,-12,11,4,STONE)
	_r(15,-13,8,1,WHITE_SMITH)

func _trail_post() -> void:
	_beam(-23,-45,42)
	_beam(13,-42,39)
	_r(-26,-41,47,26,INK)
	_r(-25,-40,45,24,BARK)
	_r(-24,-38,43,20,WOOD)
	_r(-28,-43,51,5,INK)
	_r(-27,-42,49,2,EDGE)
	# Pinned route sketch with a branching river.
	_r(-21,-37,30,17,Color("#e3bc81"))
	_r(-19,-36,26,15,Color("#ffe1a3"))
	for j in range(8):
		_r(-14+(j%5),-36+2*j,2,2,Color("#578f90"))
		_r(-7+j*2,-24-j,2,1,BARK)
	_r(3,-34,2,6,Color("#c45549"))
	_r(1,-32,6,2,Color("#c45549"))
	for x in [-21,7]:
		_r(x,-37,2,2,INK)
	_r(11,-36,6,9,Color("#d18756"))
	_r(12,-35,4,4,GOLD)
	_r(-31,-22,18,7,INK)
	_r(-30,-21,16,5,WOOD)
	_r(-29,-19,10,1,LIT)
	_r(-29,-20,3,3,LIT)
	_r(-27,-21,2,5,LIT)
	_r(18,-42,5,4,WOOD)
	_r(22,-42,7,2,DARK)
	_lantern(22,-40)
	_r(12,-9,16,10,INK)
	_r(13,-8,14,7,Color("#63945e"))
	_r(15,-9,10,4,Color("#96b96b"))
	for j in range(3):
		_r(14+j*4,-11+(j%2)*2,3,3,GOLD)
		_r(15+j*4,-12+(j%2)*2,1,2,LIT)
