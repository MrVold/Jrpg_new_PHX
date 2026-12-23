extends RefCounted

const FONT := preload("res://art/pixel.fnt")
const INK := Color("#1b1a34")
const GOLD := Color("#ffd079")
const LIGHT := Color("#fff1c8")
const DANGER := Color("#ff675b")
# Two-pixel tiles. Index 0 is the outline, 1..4 are the shaded surface, 5..6 the highlights.
const KNIGHT := [
	"......0........",
	".....040.0.....",
	"....0430430....",
	"..0.0533300.0..",
	".0500222220050.",
	".0342144412430.",
	"..03212221230..",
	"...010000010...",
	"...005404500...",
	".0001003001000.",
	"044300010003440",
	"032124656421230",
	"010312343213010",
	".0430112110340.",
	".0100330330010.",
	"..00221012200..",
	"...0000.0000...",
]
const TITAN := [
	"......0...0......",
	"..0..040.040..0..",
	".040.0330530.040.",
	".053003454300350.",
	"..0344033304430..",
	"...02344444320...",
	"..0443245423440..",
	".032122343221230.",
	".020000222000020.",
	".010556000655010.",
	".002030444030200.",
	"..0123065603210..",
	".042013454310240.",
	".021203343302120.",
	".000011202110000.",
	"....0000.0000....",
]
const CLAW := [
	"..00..",
	".0430.",
	"0430.0",
	"042034",
	"032243",
	".01332",
	"..0000",
]
const QUEEN := [
	".....0.....",
	".0..050..0.",
	".050464050.",
	".034444430.",
	"..0556550..",
	"..0411140..",
	"..0060600..",
	"..0302030..",
	".041353140.",
	".030464030.",
	".002353200.",
	"..0321230..",
	".043212340.",
	".030313030.",
	".00.040.00.",
	".....0.....",
]
const WING := [
	"0000.....",
	"044300...",
	"0365430..",
	".0354430.",
	".0233210.",
	"..0012100",
	"....00310",
	"..0034210",
	".0356320.",
	".043310..",
	".0300....",
	".00......",
]

static func _sprite(n: Node2D, rows: Array, palette: Array, x: int, y: int, mirror := false) -> void:
	for row in rows:
		var col := 0
		while col < row.length():
			var key: String = row[col]
			var begin := col
			col += 1
			while col < row.length() and row[col] == key:
				col += 1
			if key == ".":
				continue
			var left: int = row.length() - col if mirror else begin
			n.draw_rect(Rect2(x + 2 * left, y, (col - begin) * 2, 2), palette[int(key)])
		y += 2

static func _warning(n, index: int, tint: Color) -> void:
	if n.ai_state == "slam":
		var fade: float = n.state_left / 0.24
		n.draw_circle(Vector2.ZERO, n.SLAM_RADIUS, Color(tint, fade * 0.4))
		n.draw_circle(Vector2.ZERO, n.SLAM_RADIUS * (1.0 - fade), Color(LIGHT, fade), false, 3.0)
	elif n.ai_state == "charge":
		for i in range(1, 7):
			var trail: Vector2 = -n.aim_dir * i * 6 + Vector2(0, sin(i * 5 + n.age * 20) * 6)
			n.draw_rect(Rect2(trail.round(), Vector2(4, 3)), Color(tint, 1.0 - i * 0.13))
	elif n.ai_state == "windup":
		var ready: float = clampf(1.0 - n.state_left / n.windup_time, 0.0, 1.0)
		var pulse := DANGER.lerp(LIGHT, ready * ready)
		match index:
			0:
				var end: Vector2 = n.aim_dir * n.CHARGE_SPEED * n.CHARGE_TIME
				n.draw_line(Vector2.ZERO, end, Color(DANGER, 0.23), 32.0)
				for side in [-1, 1]:
					var offset: Vector2 = n.aim_dir.orthogonal() * side * 16
					n.draw_line(offset, end + offset, pulse, 1.0)
					n.draw_line(end + offset * 0.5 - n.aim_dir * 9, end, pulse, 3.0)
				n.draw_line(Vector2.ZERO, end * ready, pulse, 2.0)
			1:
				n.draw_circle(Vector2.ZERO, n.SLAM_RADIUS, Color(DANGER, 0.24))
				n.draw_circle(Vector2.ZERO, n.SLAM_RADIUS, pulse, false, 2.0)
				n.draw_circle(Vector2.ZERO, n.SLAM_RADIUS * ready, pulse, false, 1.0)
			2:
				for angle in n.fan_angles:
					var direction: Vector2 = n.aim_dir.rotated(angle)
					for i in range(24, 95, 8):
						n.draw_rect(Rect2((direction * i).round(), Vector2(2, 2)), pulse if i <= 95 * ready else DANGER)

static func draw_boss(n, index: int, title: String, tint: Color) -> void:
	_warning(n, index, tint)
	n.draw_rect(Rect2(-16, 7, 32, 5), Color("#19192988"))
	var rage: bool = n.health * 2 <= n.max_health
	var palette := [INK, tint.lerp(INK, 0.76), tint.lerp(INK, 0.46), tint, tint.lerp(LIGHT, 0.48), GOLD, LIGHT]
	if n.hurt_timer > 0.0:
		for i in range(1, palette.size()):
			palette[i] = LIGHT
	var bob := roundi(sin(n.age * 6.0))
	var preparing: bool = n.ai_state == "windup"
	var y := (2 if n.ai_state == "recover" else bob)
	match index:
		0:
			_sprite(n, KNIGHT, palette, -15, y - 24)
			var direction := Vector2(0.25, -1.0).normalized()
			if preparing or n.ai_state == "charge":
				direction = n.aim_dir
			var pivot := Vector2(13 if direction.x >= 0 else -13, y + 2)
			for i in range(23):
				var mid := (pivot + direction * i).round()
				var w := 2 if i > 18 else 3
				n.draw_rect(Rect2(mid - Vector2(w,w), Vector2(w,w) * 2), INK)
			for i in range(2, 22):
				var mid := (pivot + direction * i).round()
				n.draw_rect(Rect2(mid - Vector2(1, 1), Vector2(3, 3)), GOLD if i > 16 else tint)
			n.draw_line(pivot - direction.orthogonal() * 5, pivot + direction.orthogonal() * 5, GOLD, 2.0)
		1:
			var lift := -10 if preparing else 1 if n.ai_state == "slam" else bob * 2
			_sprite(n, CLAW, palette, -24, lift - 8)
			_sprite(n, CLAW, palette, 12, lift - 8, true)
			_sprite(n, TITAN, palette, -17, y - 22)
		2:
			var flap := roundi(sin(n.age * 15.0) * 3)
			_sprite(n, WING, palette, -23, flap - 18)
			_sprite(n, WING, palette, 5, flap - 18, true)
			_sprite(n, QUEEN, palette, -11, 2 * y - 25)
	if rage or preparing:
		for i in range(6):
			var spark := Vector2(cos(i * 4.0 + n.age) * 19, 9.0 - fposmod(n.age * 34.0 + i * 7.0, 37.0))
			n.draw_rect(Rect2(spark.round(), Vector2(2, 2)), DANGER if rage else GOLD)
	var width := title.length() * 6
	var left := -width / 2
	n.draw_rect(Rect2(left - 3, -44, width + 6, 15), Color("#181933e8"))
	n.draw_string(FONT, Vector2(left, -35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LIGHT if preparing else GOLD)
	n.draw_rect(Rect2(left, -33, width, 2), Color("#5d4057"))
	n.draw_rect(Rect2(left, -33, ceili(width * float(maxi(0, n.health)) / n.max_health), 2), DANGER if rage else tint)
	if n.number_timer > 0.0:
		var rise := int((0.55 - n.number_timer) * 18)
		n.draw_string(FONT, Vector2(-4, -46 - rise), str(n.last_damage), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LIGHT)
