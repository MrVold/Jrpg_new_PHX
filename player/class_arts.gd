extends RefCounted

enum Role { DUELIST, GUARD, BULWARK, SLAYER, ARCHER, RANGER, ARBALIST }
const ACTIONS := ["RIPOSTE", "SHIELD RUSH", "BASTION", "EARTHSPLITTER", "FEATHERSTEP", "POWDER MINE", "SIEGE BOLT"]
const DESCRIPTIONS := [
	"Parry for 0.6s. A blocked hit triggers a sweeping counter.",
	"Rush forward behind your shield and bash enemies in your path.",
	"Brace for 2s. Absorb hits for free and reflect damage nearby.",
	"Charge for 0.7s to slam every foe around you.",
	"Leap back with brief immunity and loose a fan of arrows.",
	"Plant a mine. Nearby enemies trigger a blast within 8s.",
	"Fire a powerful bolt that can pierce four foes.",
]
const COOLDOWNS := [4.5, 5.0, 9.0, 6.0, 6.0, 7.0, 6.5]
const PATHS := [
	["RIPOSTE", "FENCING"], ["VANGUARD", "BUCKLER"], ["CITADEL", "IRON WILL"],
	["QUAKE", "FURY"], ["SKIRMISH", "MARKSMAN"], ["DEMOLITION", "GUNNER"], ["SIEGE", "HUNTER"]
]
const NAMES := [
	["READ INTENT","REPRISAL","SECOND WIND","FOOTWORK","LUNGE","FINISHER"],
	["MOMENTUM","RAM","RALLY","QUICK GUARD","REBOUND","LIGHT SHIELD"],
	["DEEP ROOTS","SPIKES","SANCTUARY","MARCH","REINFORCED","RETRIBUTION"],
	["SHORT FUSE","FISSURE","CATACLYSM","BLOOD RUSH","REND","LAST STAND"],
	["FLEET","RAIN","SAFE LANDING","LONG SHOT","BROADHEAD","EAGLE EYE"],
	["TRIPWIRE","SHRAPNEL","CHAIN BLAST","QUICK DRAW","TWIN FANG","SCAVENGER"],
	["BALLISTA","BREACH","IMPALE","HEAVY FLETCH","CRANK","EXECUTION"],
]
const DETAILS := [
	["Increase the parry window to 0.9s.", "Deal 3 extra damage on a successful counter.", "Heal 1 HP after a successful parry.",
	"Gain 14 movement speed.", "Gain 9 pixels of sword reach.", "Every third sword swing deals 3 extra damage."],
	["Rush 30 pixels farther.", "Rush deals 2 extra damage.", "Recover 2 guard when you rush.",
	"Recover guard faster while resting.", "Block a hit to cut 1s from the rush cooldown.", "Walk at 80 percent speed while guarding."],
	["Extend Bastion by 1 second.", "Reflect 2 more damage per absorbed hit.", "Heal 2 HP when you activate Bastion.",
	"Gain 12 movement speed.", "Guard regenerates even while blocking.", "A normal block deals 2 damage to nearby enemies."],
	["Reduce slam charge time to 0.4s.", "Expand the slam radius from 68 to 94 pixels.", "Deal 4 extra slam damage.",
	"Each kill cuts 1s from the slam cooldown.", "Normal sweeps reach 12 pixels farther.", "At half HP or less your sword deals 3 extra damage."],
	["Leap back 24 pixels farther.", "Fire five arrows instead of three on a leap.", "Leap immunity lasts 0.9s.",
	"Arrows travel 70 pixels farther.", "Arrows pass through one extra enemy.", "Deal 2 extra damage after 120 pixels of flight."],
	["Increase mine trigger and blast distances by 20 pixels.", "Add 3 damage to the explosion.", "A triggered mine explodes again after 0.5s.",
	"Cut the delay between paired shots in half.", "The second shot of each pair deals 1 more damage.", "Each kill cuts 1.5s from the mine cooldown."],
	["Siege Bolt travels 120 pixels farther.", "Pierce up to seven foes with Siege Bolt.", "Deal 5 extra Siege Bolt damage.",
	"Bolts travel 120 pixels per second faster.", "Reload your crossbow 15 percent faster.", "Each target pierced increases bolt damage by 2."],
]


var active := 0.0
var origin := Vector2.ZERO
var flash := 0.0
var radius := 0.0
var flash_pos := Vector2.ZERO
var triggered := false
var swings := 0

func cast(hero) -> void:
	var m: Array = hero.progression.mastery
	hero.art_left = COOLDOWNS[hero.class_id]
	hero.attack_started.emit()
	hero.attack_left = 0.0
	hero.repeat_left = 0.0
	hero.blocking = false
	match hero.class_id:
		Role.DUELIST:
			active = 0.9 if m[0] else 0.6
		Role.GUARD:
			active = 0.25 if m[0] else 0.18
			hero.dash_hits.clear()
			if m[2]:
				hero.guard = minf(hero.shield.get("guard", 0), hero.guard + 2.0)
		Role.BULWARK:
			active = 3.0 if m[0] else 2.0
			if m[2]:
				hero.heal(2)
		Role.SLAYER:
			active = 0.4 if m[0] else 0.7
		Role.ARCHER:
			hero.invulnerable_left = maxf(hero.invulnerable_left, 0.9 if m[2] else 0.46)
			hero._fire(true, false, true)
			active = 0.24 if m[0] else 0.18
		Role.RANGER:
			active = 8.0
			origin = hero.global_position
			triggered = false
		Role.ARBALIST:
			hero._fire(false, false, true)
	hero.queue_redraw()

func _burst(hero, center: Vector2, reach: float, damage: int) -> void:
	flash_pos = center
	radius = reach
	flash = 0.28
	hero._hit_enemies(reach, damage, false, false, center)

func intercept(hero, amount: int) -> bool:
	if active <= 0.0 or amount <= 0:
		return false
	var m: Array = hero.progression.mastery
	match hero.class_id:
		Role.DUELIST:
			active = 0.0
			hero.invulnerable_left = 0.5
			_burst(hero, hero.global_position, 72.0, hero.attack_bonus + (8 if m[1] else 5))
			if m[2]:
				hero.heal(1)
		Role.BULWARK:
			hero.invulnerable_left = 0.35
			_burst(hero, hero.global_position, 60.0, amount + (4 if m[1] else 2))
		Role.GUARD:
			return true
		_:
			return false
	return true

func _mine(hero, delta: float, m: Array) -> void:
	var wider := 20.0 if m[0] else 0.0
	if not triggered:
		for enemy in hero.get_tree().get_nodes_in_group("enemies"):
			if not enemy.is_queued_for_deletion() and origin.distance_to(enemy.global_position) <= 36.0 + wider:
				triggered = true
				_burst(hero, origin, 66.0 + wider, hero.attack_bonus + (10 if m[1] else 7))
				active = 0.5 if m[2] else 0.0
				return
	active = maxf(0.0, active - delta)
	if triggered and active <= 0.0:
		_burst(hero, origin, 66.0 + wider, hero.attack_bonus + (10 if m[1] else 7))

func tick(hero, delta: float) -> bool:
	flash = maxf(0.0, flash - delta)
	if active <= 0.0:
		return false
	var m: Array = hero.progression.mastery
	if hero.class_id == Role.RANGER:
		_mine(hero, delta, m)
		return false
	var dt := minf(delta, active)
	active = maxf(0.0, active - delta)
	match hero.class_id:
		Role.GUARD:
			hero.move_and_collide(hero.facing * 430.0 * dt)
			hero._hit_enemies(25, hero.attack_bonus + (5 if m[1] else 3), false, true)
		Role.ARCHER:
			hero.move_and_collide(-hero.facing * 400.0 * dt)
		Role.SLAYER:
			if active <= 0.0:
				_burst(hero, hero.global_position, 94.0 if m[1] else 68.0, hero.attack_bonus + (10 if m[2] else 6))
		Role.BULWARK:
			hero.blocking = true
		_:
			return false
	hero.velocity = Vector2.ZERO
	hero.moving = false
	hero.queue_redraw()
	return true

func draw(hero) -> void:
	if active > 0.0:
		var teal := Color("#a5ffde")
		var gold := Color("#ffcd74")
		match hero.class_id:
			Role.DUELIST, Role.BULWARK:
				hero.draw_arc(Vector2(0, -5), 20, 0, TAU, 20, teal, 2)
			Role.GUARD, Role.ARCHER:
				var tail: Vector2 = hero.facing * (24 if hero.class_id == Role.ARCHER else -24)
				for i in [-1, 1]:
					var start: Vector2 = hero.facing.orthogonal() * i * 7
					hero.draw_line(start, start + tail, teal, 2)
			Role.SLAYER:
				hero.draw_arc(Vector2.ZERO, 94 if hero.progression.mastery[1] else 68, 0, TAU, 32, gold, 1)
			Role.RANGER:
				var spot: Vector2 = origin - hero.global_position
				hero.draw_rect(Rect2(spot - Vector2(6, 4), Vector2(12, 8)), Color("#211935"))
				hero.draw_circle(spot, 3, gold)
				hero.draw_arc(spot, 56 if hero.progression.mastery[0] else 36, 0, TAU, 24, gold, 1)
	if flash > 0.0:
		hero.draw_arc(flash_pos - hero.global_position, radius * (1.0 - flash / 0.30), 0, TAU, 32, Color("#ffdba8"), 3)
