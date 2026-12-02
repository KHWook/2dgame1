## The equipment (src/sim/gear.gd, Config.GEAR) held to what it says. rules(): a scene for every item that shows its
## upside and its downside doing what its words say and its special waking at +3 (and not before), the chests drawn
## the same from the same run and the region's item in a first clear's, endless wearing nothing (R1, run by
## tools/rules_test.gd). store(): what is owned, worn and raised in src/meta.gd, saved and read back, an older file and
## odd values (run by tools/records_test.gd). screens(): the equipment screen, the chests and the camp's button to the
## equipment, their keys and taps, sizes, overlaps and words that fit (run by tools/touch_test.gd).
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Gear := preload("res://src/sim/gear.gd")
const Meta := preload("res://src/meta.gd")
const Painter := preload("res://src/art/painter.gd")
const Motion := preload("res://src/art/motion.gd")
const GearScreen := preload("res://src/gear_screen.gd")
const ChestScreen := preload("res://src/chest_screen.gd")
const Camp := preload("res://src/camp.gd")
const Ui := preload("res://src/ui.gd")
const Records := preload("res://src/records.gd")
const Touch := preload("res://src/touch.gd")

const DARK := Vector2(110.0, 0.0) # from the torch: well outside its light
const LIT := Vector2(30.0, 0.0)
const NEVER := 1.0e9
const HEART: int = Config.HEART # hp in what was a heart
const SWING := 12 # steps: enough for any keeper's blow to land
const WALK := 30 # steps of walking measured
const FILE := "user://gear_test_meta.json"


## A journey's night (the forest unless region says) already under way: who wearing gear ({ item -> level }), at
## from the torch facing right, nothing else coming.
static func _world(who: String, gear := {}, region := "forest", at := DARK):
	var w = World.new(1, who, region, { "gear": { who: gear } } if not gear.is_empty() else {})
	w.offer = []
	w.phase = "night"
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.bosses_due = []
	w.surges_due = []
	w.walls = [] # the gear on open ground, the torch where it always stood: the region's layout is tools/terrain_test.gd's
	w.looks = []
	w.bogs = []
	w.torch = Config.TORCH.pos
	w.player.pos = Config.TORCH.pos + at
	w.player.face = Vector2.RIGHT
	return w


static func _add(w, kind: String, from_player: Vector2):
	var e = Enemy.new(kind, w.player.pos + from_player)
	w.enemies.append(e)
	return e


static func _play(w, steps: int, press := "", hold := "") -> Array:
	var told := []
	for i in steps:
		var f := InputFrame.new()
		if hold != "":
			f.held[hold] = true
		if i == 0 and press != "":
			f.pressed[press] = true
		w.step(f)
		for ev in w.events:
			told.append(ev.kind)
	return told


## A blow begun by hand, facing as it is (no turn toward the nearest), the keeper not to be hurt.
static func _blow(w, steps := SWING) -> Array:
	w.player.attack_t = 0.0
	w.player.struck = []
	w.player.invuln = NEVER
	return _play(w, steps)


## How far the keeper walks right in WALK steps.
static func _walked(w) -> float:
	var from: Vector2 = w.player.pos
	_play(w, WALK, "", "right")
	return w.player.pos.x - from.x


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("gear: %s: got %s, want %s" % [what, got, want])


static func _near(out: Array, what: String, got: float, want: float, slack := 0.01) -> void:
	if absf(got - want) > slack * maxf(1.0, absf(want)):
		out.append("gear: %s: got %s, want %s" % [what, got, want])


static func rules() -> Array:
	var out := []
	out.append_array(_worn())
	out.append_array(_spear())
	out.append_array(_rapier())
	out.append_array(_heavy_axe())
	out.append_array(_hatchet())
	out.append_array(_long_staff())
	out.append_array(_cinder_rod())
	out.append_array(_bog_boots())
	out.append_array(_wind_cloak())
	out.append_array(_iron_mail())
	out.append_array(_shadow_cloak())
	out.append_array(_carrier_vest())
	out.append_array(_hungry_ring())
	out.append_array(_fang_necklace())
	out.append_array(_feather())
	out.append_array(_glass_charm())
	out.append_array(_shares())
	out.append_array(_chests())
	out.append_array(_looks())
	return out


## Gear is worn on a journey only: an endless run with gear in its levels is the run without it, step for step, and
## keeps none in its meta (so its record holds none). Of what a run is handed, who wears only what fits it, the first
## of each slot, its level held within 0 and the most; a starter and another keeper's weapon do nothing.
static func _worn() -> Array:
	var out := []
	var given := { "gear": { "knight": { "spear": 3, "hatchet": 2, "rapier": 1, "knight_sword": 0, "bog_boots": 99, "wind_cloak": 1 } } }
	var endless = World.new(7, "knight", "", given)
	var plain = World.new(7, "knight", "")
	_expect(out, "endless keeps no gear in its meta", endless.meta.has("gear"), false)
	_expect(out, "endless wears no gear", endless.stats == plain.stats, true)
	var Bot := load("res://src/bot.gd")
	var a = Bot.new(1)
	var b = Bot.new(1)
	for i in 600:
		endless.step(a.frame(endless))
		plain.step(b.frame(plain))
	_expect(out, "an endless run with gear plays as the one without", [endless.player.pos, endless.score, endless.rng.state()], [plain.player.pos, plain.score, plain.rng.state()])
	_expect(out, "what the knight wears of what it is handed", Gear.worn(given, "knight"), { "spear": 3, "bog_boots": 5 })
	_expect(out, "the woodcutter wears none of the knight's", Gear.worn(given, "woodcutter"), {})
	var odd := { "gear": { "knight": { "spear": "x", 3: 1, "nothing": 1 }, "mage": [] } }
	_expect(out, "odd values are worn as nothing", [Gear.worn(odd, "knight"), Gear.worn(odd, "mage")], [{}, {}])
	var Main := load("res://src/main.gd")
	var saved := { "knight": { "spear": 2 } }
	_expect(out, "what a run wears: the bot's, a person's, a flag's", [Main.run_gear(true, "", saved), Main.run_gear(false, "", saved), Main.run_gear(true, "rapier:1", saved).knight], [{}, saved, { "rapier": 1 }])
	_expect(out, "a flag's gear goes on everyone it fits", Gear.from_flag("spear:3,bog_boots,heavy_axe:9"), { "knight": { "spear": 3, "bog_boots": 0 }, "woodcutter": { "bog_boots": 0, "heavy_axe": 5 }, "mage": { "bog_boots": 0 } })
	return out


## The spear reaches value further and sweeps a narrower fan (arc); at +3 a blow near its tip does one more.
static func _spear() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.spear
	var base = _world("knight")
	for n in [0, 5]:
		var w = _world("knight", { "spear": n })
		_near(out, "the spear +%d's reach" % n, w.reach(), base.reach() + Gear.value("spear", n))
		_near(out, "the spear's arc", w.arc(), row.arc)
	var side := Vector2.from_angle(deg_to_rad(75.0)) * 20.0 # in the sword's fan, out of the spear's
	var far := Vector2(base.reach() + Config.ENEMY_TYPES.slime.radius + 5.0, 0.0) # past the sword, in the spear's reach
	for spear in [false, true]:
		var w = _world("knight", { "spear": 0 } if spear else {})
		var bat = _add(w, "bat", side)
		var slime = _add(w, "slime", far)
		_blow(w)
		_expect(out, "a bat at 75 degrees is struck %s the spear" % ("with" if spear else "without"), bat.dead, not spear)
		_expect(out, "a slime past the sword's reach is struck %s the spear" % ("with" if spear else "without"), slime.hp < Config.ENEMY_TYPES.slime.hp, spear)
	for n in [2, 3]:
		var w = _world("knight", { "spear": n })
		var tip = _add(w, "slime", Vector2(w.reach() - 2.0, 0.0))
		var close = _add(w, "slime", Vector2(0.0, -14.0).rotated(0.3))
		_blow(w)
		_expect(out, "the spear +%d's tip: a slime there takes" % n, Config.ENEMY_TYPES.slime.hp - tip.hp, (2 if n >= 3 else 1) * HEART)
		_expect(out, "the spear +%d: a slime close by takes" % n, Config.ENEMY_TYPES.slime.hp - close.hp, HEART)
	# On the combo's thrust (Config.COMBO's turn 0): no narrower than thrust_arc_most, and its tip thrust_tip longer,
	# so a slime just short of the sweep's tip is at the thrust's.
	var tips := []
	var arcs := []
	for blow in [0, 1]:
		var w = _world("knight", { "spear": 3 })
		w.player.blow = blow
		w.player.attack_t = 0.0
		arcs.append(w.arc())
		var e = _add(w, "slime", Vector2(w.reach() - row.tip - Config.COMBO.thrust_tip / 2.0, 0.0))
		tips.append(Gear.blow_more(w, w.player, e))
	_expect(out, "the spear's thrust is no narrower than the combo lets it be; its cut is the spear's own", arcs, [row.arc, Config.COMBO.thrust_arc_most])
	_expect(out, "the spear's tip reaches further back on a thrust", tips, [0, row.tip_damage])
	return out


## The rapier swings value times as often, reaches 3 less and knocks back less; at +3 a kill makes the next swing cut
## one deeper.
static func _rapier() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.rapier
	var base = _world("knight")
	var w = _world("knight", { "rapier": 1 })
	_near(out, "the rapier's swing time", w.stat("attack_time"), base.stat("attack_time") * Gear.value("rapier", 1))
	_near(out, "the rapier's reach", w.reach(), base.reach() + row.reach)
	var knocks := []
	for one in [base, w]:
		var e = _add(one, "big_slime", Vector2(14.0, 0.0))
		one.player.attack_t = 0.0
		one.player.invuln = NEVER
		while e.hp == e.full_hp: # the step the blow lands, before the knock fades
			_play(one, 1)
		knocks.append(e.knock.length())
	_near(out, "the rapier's knockback against the sword's", knocks[1] / knocks[0], row.push)
	for n in [2, 3]:
		var r = _world("knight", { "rapier": n })
		r.player.invuln = NEVER
		_add(r, "bat", Vector2(12.0, 0.0))
		_play(r, 30, "attack")
		var slime = _add(r, "slime", Vector2(14.0, 0.0))
		_play(r, SWING, "attack")
		_expect(out, "the rapier +%d: after a kill the next swing takes from a slime" % n, Config.ENEMY_TYPES.slime.hp - slime.hp, (2 if n >= 3 else 1) * HEART)
	return out


## The heavy axe chops one deeper on a wider round, slower; at +3 its chop sends a quake that hurts what is round it.
static func _heavy_axe() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.heavy_axe
	var base = _world("woodcutter")
	var w = _world("woodcutter", { "heavy_axe": 4 })
	_expect(out, "the heavy axe's damage: half again the woodcutter's own", w.stats.damage, roundi(Config.CHARACTERS.woodcutter.stats.damage * 1.5))
	_near(out, "the heavy axe's round", w.chop_radius(), base.chop_radius() + Gear.value("heavy_axe", 4))
	_near(out, "the heavy axe's chop time", w.stat("attack_time"), base.stat("attack_time") * row.slow)
	for n in [2, 3]:
		var h = _world("woodcutter", { "heavy_axe": n })
		var centre: Vector2 = h.chop_centre(h.player.pos, h.player.face)
		var off: float = h.chop_radius() + Config.ENEMY_TYPES.slime.radius + 4.0 # outside the round, inside the quake
		var e = _add(h, "slime", centre - h.player.pos + Vector2(0.0, off))
		var told := _blow(h, 16)
		_expect(out, "the heavy axe +%d: a slime just past its round takes" % n, Config.ENEMY_TYPES.slime.hp - e.hp, row.quake.damage if n >= 3 else 0)
		_expect(out, "the heavy axe +%d: the quake shows" % n, told.has("wave"), n >= 3)
	return out


## The hatchet chops value times as often on a round 5 smaller; at +3 every fourth chop goes all the way round.
static func _hatchet() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.hatchet
	var base = _world("woodcutter")
	var w = _world("woodcutter", { "hatchet": 0 })
	_near(out, "the hatchet's chop time", w.stat("attack_time"), base.stat("attack_time") * Gear.value("hatchet", 0))
	_near(out, "the hatchet's round", w.chop_radius(), base.chop_radius() + row.radius)
	for n in [2, 3]:
		var h = _world("woodcutter", { "hatchet": n })
		var spins := []
		for i in 4:
			_play(h, 1, "attack")
			spins.append(h.player.spin)
			_play(h, 40)
		_expect(out, "the hatchet +%d: which of four chops go round" % n, spins, [false, false, false, n >= 3])
	return out


## The long staff's embers fly value further and no longer go through an enemy in the light; at +3 one goes through
## an enemy wherever it is.
static func _long_staff() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.long_staff
	var base = _world("mage")
	var w = _world("mage", { "long_staff": 2 })
	_near(out, "the long staff's range", w.bolt_range(), base.bolt_range() + Gear.value("long_staff", 2))
	_expect(out, "the long staff's pierce in the light", [base.stats.bolt.lit_pierce > 0, w.stats.bolt.lit_pierce], [true, row.lit_pierce])
	for n in [2, 3]:
		var s = _world("mage", { "long_staff": n })
		s.player.invuln = NEVER
		var bats := [_add(s, "bat", Vector2(30.0, 0.0)), _add(s, "bat", Vector2(52.0, 0.0)), _add(s, "bat", Vector2(74.0, 0.0))]
		_play(s, 40, "attack")
		_expect(out, "the long staff +%d: bats an ember burns in the dark" % n, bats.filter(func(b): return b.dead).size(), 2 if n >= 3 else 1)
	return out


## The cinder rod's embers burst value wider and fly 25 less; at +3 an enemy an ember kills bursts once more.
static func _cinder_rod() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.cinder_rod
	var base = _world("mage")
	var w = _world("mage", { "cinder_rod": 1 })
	_near(out, "the cinder rod's burst", w.stats.bolt.splash, base.stats.bolt.splash + Gear.value("cinder_rod", 1))
	_near(out, "the cinder rod's range", w.bolt_range(), base.bolt_range() + row.range)
	for n in [2, 3]:
		var c = _world("mage", { "cinder_rod": n })
		c.player.invuln = NEVER
		_add(c, "bat", Vector2(30.0, 0.0))
		var slime = _add(c, "slime", Vector2(30.0, 14.0))
		var told := _play(c, 30, "attack")
		_expect(out, "the cinder rod +%d: a slime beside the bat it kills takes" % n, Config.ENEMY_TYPES.slime.hp - slime.hp, (2 if n >= 3 else 1) * HEART)
		_expect(out, "the cinder rod +%d: bursts shown" % n, told.count("burst"), 2 if n >= 3 else 1)
	return out


## The bog boots walk through mud as on dry ground, value faster; a keeper carries one log less (one who carries one
## walks with it 15% slower); at +3 poison does not slow them.
static func _bog_boots() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.bog_boots
	var ground = _world("knight", {}, "swamp")
	ground.bogs = []
	var dry := _walked(ground)
	var walks := []
	for boots in [false, true]:
		var w = _world("knight", { "bog_boots": 0 } if boots else {}, "swamp")
		w.bogs = [{ "pos": w.player.pos, "radius": 80.0 }]
		walks.append(_walked(w))
	_near(out, "without the boots, mud slows", walks[0], dry * Config.REGIONS.swamp.bog.slow, 0.03)
	_near(out, "with the boots, mud does not slow (and they walk faster)", walks[1], dry * Gear.value("bog_boots", 0), 0.03)
	var wb = _world("woodcutter")
	var wbb = _world("woodcutter", { "bog_boots": 0 })
	_expect(out, "the boots: the woodcutter (one log, as the knight) still carries", wbb.carry(), wb.carry())
	_near(out, "the boots: the woodcutter walks slower with its log", wbb.stats.carry_speed, wb.stats.carry_speed * Gear.value("bog_boots", 0) * row.carry_slow)
	var kb = _world("knight")
	var k = _world("knight", { "bog_boots": 0 })
	_expect(out, "the boots: the knight still carries", k.carry(), kb.carry())
	_near(out, "the boots: the knight walks with its log", k.stats.carry_speed, kb.stats.carry_speed * Gear.value("bog_boots", 0) * row.carry_slow)
	for n in [2, 3]:
		var p = _world("knight", { "bog_boots": n }, "swamp")
		p.bogs = []
		var clean := _walked(p)
		p.player.poison_t = NEVER
		_near(out, "the boots +%d: poisoned, they walk" % n, _walked(p), clean * (1.0 if n >= 3 else Config.POISON.slow), 0.03)
	return out


## The wind cloak walks value faster with a heart's worth of hp less; at +3, while a hit keeps it unhurt it walks hurt_haste faster.
static func _wind_cloak() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.wind_cloak
	var base = _world("knight")
	var w = _world("knight", { "wind_cloak": 1 })
	_near(out, "the wind cloak's walk", _walked(w), _walked(base) * Gear.value("wind_cloak", 1), 0.03)
	_expect(out, "the wind cloak's hearts", w.max_hp(), base.max_hp() + Gear.hp_share(base.max_hp(), row.hp_share))
	for n in [2, 3]:
		var c = _world("knight", { "wind_cloak": n })
		var calm := _walked(c)
		c.player.invuln = NEVER
		_near(out, "the wind cloak +%d: walking just after a hit" % n, _walked(c), calm * (row.hurt_haste if n >= 3 else 1.0), 0.03)
	return out


## The iron mail adds a heart's worth of hp and keeps a hit off value longer, walking slower; at +3 a hit neither knocks it back nor
## stops it.
static func _iron_mail() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.iron_mail
	var base = _world("knight")
	var w = _world("knight", { "iron_mail": 2 })
	_expect(out, "the iron mail's hearts", w.max_hp(), base.max_hp() + Gear.hp_share(base.max_hp(), row.hp_share))
	_near(out, "the iron mail's time unhurt after a hit", w.keeper_invuln(), base.keeper_invuln() * Gear.value("iron_mail", 2))
	_near(out, "the iron mail's walk", _walked(w), _walked(base) * row.slow, 0.03)
	for n in [2, 3]:
		var m = _world("knight", { "iron_mail": n })
		m.player.hurt(m.player.pos + Vector2(10.0, 0.0))
		_expect(out, "the iron mail +%d: knocked back and stopped by a hit" % n, [m.player.vel != Vector2.ZERO, m.player.hurt_t > 0.0], [n < 3, n < 3])
		_expect(out, "the iron mail +%d: the hit still costs a heart" % n, m.player.hp, m.max_hp() - HEART)
	return out


## The shadow cloak walks value faster out of the light and 10% slower in it; at +3 out of the light a log carried
## does not slow it.
static func _shadow_cloak() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.shadow_cloak
	for at in [DARK, LIT]:
		var base := _walked(_world("knight", {}, "forest", at))
		var mine := _walked(_world("knight", { "shadow_cloak": 0 }, "forest", at))
		_near(out, "the shadow cloak %s the light" % ("out of" if at == DARK else "in"), mine, base * (Gear.value("shadow_cloak", 0) if at == DARK else row.lit), 0.03)
	for n in [2, 3]:
		var c = _world("knight", { "shadow_cloak": n })
		var empty := _walked(c)
		c.player.held = 1
		c.player.carrying = true
		c.player.pos = Config.TORCH.pos + DARK
		_near(out, "the shadow cloak +%d: carrying in the dark" % n, _walked(c), empty * (1.0 if n >= 3 else c.stats.carry_speed / c.stats.speed), 0.03)
	return out


## The carrier vest walks with logs value faster and 8% slower with empty hands; at +3 each log it brings burns 3
## longer.
static func _carrier_vest() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.carrier_vest
	var base = _world("knight")
	var w = _world("knight", { "carrier_vest": 2 })
	_expect(out, "the carrier vest's logs", w.carry(), base.carry())
	_near(out, "the carrier vest's walk with logs", w.stats.carry_speed, base.stats.carry_speed * Gear.value("carrier_vest", 2))
	_near(out, "the carrier vest's walk with empty hands", _walked(w), _walked(base) * row.slow, 0.03)
	var gains := []
	for n in [2, 3]:
		var v = _world("knight", { "carrier_vest": n }, "forest", Vector2(4.0, 0.0))
		v.fuel = 10.0
		v.player.held = 1
		v.player.carrying = true
		_play(v, 1)
		gains.append(v.fuel)
	_near(out, "the carrier vest +3 against +2: a log's fuel", gains[1] - gains[0], row.log_bonus, 0.05)
	return out


## The hungry ring lights value wider and burns 15% faster; at +3 the torch fires at what is in its light.
static func _hungry_ring() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.hungry_ring
	var base = _world("knight")
	var w = _world("knight", { "hungry_ring": 3 })
	_near(out, "the hungry ring's light", w.light_radius(), base.light_radius() * Gear.value("hungry_ring", 3))
	_near(out, "the hungry ring's burn", w.burn_rate(), base.burn_rate() * row.burn)
	for n in [2, 3]:
		var r = _world("knight", { "hungry_ring": n })
		var e = Enemy.new("big_slime", Config.TORCH.pos + Vector2(0.0, 40.0))
		r.enemies.append(e)
		var told := _play(r, roundi((row.spark_every + 0.5) * 60.0))
		_expect(out, "the hungry ring +%d: the torch fires" % n, told.has("shot"), n >= 3)
	return out


## The fang necklace heals a heart's worth every value kills, at most most a night (again from the next dawn), and no
## berry grows; at +3 a boss's fall heals in full.
static func _fang_necklace() -> Array:
	var out := []
	var need: int = Gear.value("fang_necklace", 0)
	var most: int = Config.GEAR.fang_necklace.most
	var w = _world("knight", { "fang_necklace": 0 })
	w.player.hp = HEART
	var healed := []
	for i in need * (most + 1):
		var e = _add(w, "bat", Vector2(40.0, 0.0))
		w.events = []
		w._damage(e, HEART, w.player.pos, true)
		healed.append(w.events.any(func(ev): return ev.kind == "healed"))
	var at := []
	for i in healed.size():
		if healed[i]:
			at.append(i + 1)
	_expect(out, "the fang necklace: the kills that heal, of %d" % healed.size(), at, range(1, most + 1).map(func(k): return k * need))
	_expect(out, "the fang necklace: hp after the kills", w.player.hp, HEART + most * roundi(w.max_hp() * Config.GEAR.fang_necklace.heal_share))
	w._dawn()
	w.player.hp = HEART
	for i in need:
		w._damage(_add(w, "bat", Vector2(40.0, 0.0)), HEART, w.player.pos, true)
	_expect(out, "the fang necklace: it heals again the next night", w.player.hp, 2 * HEART)
	for fang in [false, true]:
		var b = _world("knight", { "fang_necklace": 0 } if fang else {})
		b.next_berry = 0.0
		_play(b, 2)
		_expect(out, "a berry grows %s the fang necklace" % ("with" if fang else "without"), b.berries.size(), 0 if fang else 1)
	for n in [2, 3]:
		var f = _world("knight", { "fang_necklace": n })
		f.player.hp = HEART
		var boss = _add(f, "slime_king", Vector2(60.0, 0.0))
		boss.hp = 1
		f._damage(boss, 1, f.player.pos, true)
		_expect(out, "the fang necklace +%d: hp after a boss falls" % n, f.player.hp, f.max_hp() if n >= 3 else HEART)
	return out


## The feather dashes every value seconds without the dash upgrade, and a hit keeps it unhurt 20% shorter; at +3 a
## dash's end throws back what is round it.
static func _feather() -> Array:
	var out := []
	var row: Dictionary = Config.GEAR.feather
	var base = _world("knight")
	var w = _world("knight", { "feather": 1 })
	_expect(out, "the feather's dash", [base.dash_every(), w.dash_every()], [0.0, Gear.value("feather", 1)])
	_play(w, 1, "dash")
	_expect(out, "the feather: Shift dashes", w.player.dash_t > 0.0, true)
	_near(out, "the feather's time unhurt after a hit", w.keeper_invuln(), base.keeper_invuln() * row.invuln)
	w.picks = ["dash"]
	_expect(out, "the dash upgrade and the feather: the sooner", w.dash_every(), minf(w.mod("dash_every", 0.0), Gear.value("feather", 1)))
	for n in [2, 3]:
		var f = _world("knight", { "feather": n })
		f.player.invuln = NEVER
		var end: float = f.stats.dash_speed * f.stats.dash_time
		var e = _add(f, "big_slime", Vector2(end + 14.0, 0.0))
		var told := _play(f, 12, "dash")
		_expect(out, "the feather +%d: a dash's end throws back" % n, [told.has("wave"), e.knock.length() > 0.0], [n >= 3, n >= 3])
	return out


## The gear's numbers are shares of each keeper's own (docs/DECISIONS.md), so one item is the same trade for every
## keeper: the glass charm's "피해 +35%" is a third more of its own blow (the knight's 20 -> 27, the woodcutter's
## 30 -> 41, the mage's ember 20 -> 27), the heavy axe's "피해 +50%" half again the woodcutter's (30 -> 45), "최대 체력
## ±20%" a heart's worth on each (whole hearts, at least one), "받는 피해 +50%" a hit that costs 30, and the fang
## necklace heals a fifth of the most hp the keeper has then (the camp's vigor too), a whole hp.
static func _shares() -> Array:
	var out := []
	var blows := { "knight": 27, "woodcutter": 41, "mage": 27 }
	for who in Config.CHARACTERS:
		var base = _world(who)
		var g = _world(who, { "glass_charm": 0 })
		var blow: int = g.stats.bolt.damage if g.stats.attack == "shoot" else g.stats.damage
		_expect(out, "the glass charm: the %s's blow is a third more than its own" % who, blow, blows[who])
		_expect(out, "the glass charm: a hit costs the %s 30" % who, g.stats.hurt_hp + g.stats.hurt_more, 30)
		for item in [["wind_cloak", -HEART], ["iron_mail", HEART]]:
			var c = _world(who, { item[0]: 0 })
			_expect(out, "the %s on the %s: a heart's worth of hp" % [item[0], who], c.max_hp() - base.max_hp(), item[1])
	_expect(out, "the heavy axe on the woodcutter: half again his blow", _world("woodcutter", { "heavy_axe": 0 }).stats.damage, 45)
	_expect(out, "a share of hp is whole hearts, at least one", [Gear.hp_share(60, -0.2), Gear.hp_share(80, 0.2), Gear.hp_share(100, -0.2), Gear.hp_share(200, 0.2)], [-HEART, HEART, -HEART, 2 * HEART])
	for vigor in [0, 2]:
		var levels := { "gear": { "knight": { "fang_necklace": 0 } } }
		if vigor > 0:
			levels.vigor = vigor
		var f = World.new(1, "knight", "forest", levels)
		_expect(out, "the fang necklace heals a fifth of %d hp" % f.max_hp(), Gear.fang_heal(f), [20, 28][vigor / 2])
	return out


## The glass charm cuts one deeper, value faster, and a hit costs two hearts' worth; at +3 a hit that would fell it is
## stood once a night, again from the next dawn.
static func _glass_charm() -> Array:
	var out := []
	for who in Config.CHARACTERS:
		var base = _world(who)
		var w = _world(who, { "glass_charm": 1 })
		if base.stats.attack == "shoot":
			_expect(out, "the glass charm: the %s's ember" % who, w.stats.bolt.damage, roundi(base.stats.bolt.damage * (1.0 + Config.GEAR.glass_charm.damage_share)))
		else:
			_expect(out, "the glass charm: the %s's blow" % who, w.stats.damage, roundi(base.stats.damage * (1.0 + Config.GEAR.glass_charm.damage_share)))
		_near(out, "the glass charm: the %s's attack time" % who, w.stat("attack_time"), base.stat("attack_time") * Gear.value("glass_charm", 1))
		w.player.hurt(w.player.pos + Vector2.RIGHT)
		_expect(out, "the glass charm: the %s's hp after a hit" % who, w.player.hp, w.max_hp() - roundi(1.5 * HEART))
	for n in [2, 3]:
		var g = _world("knight", { "glass_charm": n })
		g.player.hp = HEART
		var first: bool = g.player.hurt(g.player.pos + Vector2.RIGHT)
		_expect(out, "the glass charm +%d: a felling hit" % n, [first, g.player.dead], [n < 3, n < 3])
		if n >= 3:
			g.player.invuln = 0.0
			g.player.hurt(g.player.pos + Vector2.RIGHT)
			_expect(out, "the glass charm +3: the second felling hit of the night", g.player.dead, true)
			var d = _world("knight", { "glass_charm": n })
			d.player.hp = HEART
			d.player.hurt(d.player.pos + Vector2.RIGHT)
			d._dawn()
			d.player.invuln = 0.0
			d.player.hp = HEART
			d.player.hurt(d.player.pos + Vector2.RIGHT)
			_expect(out, "the glass charm +3: stood again after dawn", d.player.dead, false)
	return out


## The chests: the same run's offers are the same every time; three different items each, all its keeper's to wear,
## none a starter; a region's first clear puts its own item (and every region has exactly one) in the clear's first
## chest; a higher mastery draws rarer items; one offer per boss killed, the last the clear's; none in endless; and
## drawing them takes nothing from the run's rng.
static func _chests() -> Array:
	var out := []
	for who in Config.CHARACTERS:
		for seed_value in [1, 2, 77]:
			var a := Gear.offer(seed_value, "swamp", who, 1, 0, false, false)
			_expect(out, "a chest offer drawn twice", a, Gear.offer(seed_value, "swamp", who, 1, 0, false, false))
			var items: Array = a.items
			_expect(out, "a chest offer's size", items.size(), Config.GEAR_CHESTS.size)
			_expect(out, "a chest offer's items all differ", items.filter(func(id): return items.count(id) == 1).size(), items.size())
			_expect(out, "a chest offer holds what %s wears and no starter" % who, items.all(func(id): return Gear.fits(id, who) and not Gear.starter(id)), true)
	var differ := false
	for seed_value in range(2, 20):
		differ = differ or Gear.offer(seed_value, "forest", "knight", 0, 0, false, false).items != Gear.offer(1, "forest", "knight", 0, 0, false, false).items
	_expect(out, "other seeds draw other chests", differ, true)
	for region in Config.REGIONS:
		var own: Array = Config.GEAR.keys().filter(func(id): return Config.GEAR[id].get("region", "") == region)
		_expect(out, "items that are the %s's own" % region, own.size(), 1)
		for who in Config.CHARACTERS:
			var first := Gear.offer(9, region, who, 0, 1, true, true)
			_expect(out, "a first clear of the %s (%s): its first chest" % [region, who], first.items[0] if not own.is_empty() else "", own[0] if not own.is_empty() else "")
	var mean := []
	for m in [0, Config.MASTERY.most]:
		var total := 0.0
		for seed_value in 200:
			for id in Gear.offer(seed_value, "forest", "knight", m, 0, false, false).items:
				total += Config.GEAR[id].rarity
		mean.append(total / 600.0)
	_expect(out, "a higher mastery draws rarer chests (mean rarity %s)" % [mean], mean[1] > mean[0] + 0.2, true)
	var w = World.new(5, "woodcutter", "forest", {}, 1)
	w.bosses_killed = 2
	w.phase = "clear"
	var state: int = w.rng.state()
	var got := Gear.chests(w, true)
	_expect(out, "the chests take nothing from the run's rng", w.rng.state(), state)
	_expect(out, "a cleared forest's chests: how many, which is the clear's, which is first", got.map(func(o): return [o.clear, o.first]), [[false, false], [true, true]])
	_expect(out, "the clear's chest holds the forest's own item", got[1].items[0], Config.GEAR.keys().filter(func(id): return Config.GEAR[id].get("region", "") == "forest")[0])
	_expect(out, "a cleared forest's chests again", Gear.chests(w, true), got)
	_expect(out, "a second clear's chests: none is first", Gear.chests(w, false).map(func(o): return o.first), [false, false])
	w.phase = "dead"
	w.bosses_killed = 1
	_expect(out, "a fall after one boss: one chest, not the clear's", Gear.chests(w, true).map(func(o): return o.clear), [false])
	w.bosses_killed = 0
	_expect(out, "a fall before any boss: no chests", Gear.chests(w, true), [])
	var e = World.new(5, "knight")
	e.bosses_killed = 3
	e.phase = "dead"
	_expect(out, "endless: no chests", Gear.chests(e, true), [])
	return out


## The weapon drawn is the weapon worn: the gear's look, or the character's own; a staff stands up at rest and points
## along the facing as it casts, and draws no swing.
static func _looks() -> Array:
	var out := []
	var p = Painter.new(1)
	for pair in [["knight", {}, "sword"], ["knight", { "spear": 0 }, "spear"], ["knight", { "rapier": 0 }, "rapier"],
			["woodcutter", { "heavy_axe": 0 }, "heavy_axe"], ["woodcutter", { "hatchet": 0 }, "hatchet"],
			["mage", {}, ""], ["mage", { "long_staff": 0 }, "long_staff"], ["mage", { "cinder_rod": 0 }, "cinder_rod"]]:
		var w = _world(pair[0], pair[1])
		_expect(out, "the %s wearing %s draws" % [pair[0], pair[1].keys()], Painter._weapon(w), pair[2])
		# the body carries the blow (src/art/motion.gd), whatever is held: back before it, into it as it lands, and the
		# hand holding the weapon goes with the body
		w.player.face = Vector2.RIGHT
		var lunges := []
		var hands := []
		for i in roundi(w.stat("attack_time") / Config.STEP) + 1:
			_play(w, 1, "attack" if i == 0 else "")
			var at: Vector2 = Motion.keeper(p, w).at
			var t: float = w.player.attack_t
			var since: float = (t - w.stat("attack_hit_at")) / Config.STEP
			if t >= 0.0 and since >= -0.001 and since < 0.999:
				lunges.append(at.x)
				if Painter._staff(w) or Painter._weapon(w) != "":
					hands.append(p._lean(w) == at)
		_expect(out, "the %s wearing %s lunges into the blow, the weapon's hand with it" % [pair[0], pair[1].keys()], [lunges.size() == 1 and lunges[0] >= 1.0, hands.all(func(x): return x)], [true, true])
	var m = _world("mage", { "long_staff": 0 })
	var rest: Array = p._blade(m)
	_expect(out, "a staff at rest stands up", sin(rest[1]) < -0.9, true)
	m.player.face = Vector2.DOWN
	m.player.attack_t = m.stat("attack_time") * 0.25
	var cast: Array = p._blade(m)
	_near(out, "a staff casting points along the facing", Vector2.from_angle(cast[1]).dot(Vector2.DOWN), 1.0, 0.05)
	_expect(out, "a staff draws no swing", p.slash_lines(m).is_empty() and p.smear(m).is_empty(), true)
	return out


static func _fresh():
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(FILE + ".part")
	return Meta.new(FILE)


## The store: a fresh profile owns the starters only and wears them; an item found is owned at +0, found again it
## is a spare copy; it is worn only by one it fits, in its own slot; raising takes its shards and copies and refuses
## without them or past the most; what is worn goes to the run at its level; all of it is read back as saved; a file
## from before the gear loads with none; odd values in a file are dropped; a run that ended leaves its chests, a
## first clear's with the region's item, and taking one adds it.
static func store() -> Array:
	var out := []
	var m = _fresh()
	_expect(out, "a fresh profile owns", [m.owns("knight_sword"), m.owns("spear"), m.wearing("knight", "weapon"), m.wearing("knight", "clothes")], [true, false, "knight_sword", ""])
	_expect(out, "wearing what is not owned", m.equip("knight", "spear"), false)
	m.add_gear("spear")
	_expect(out, "an item found", [m.owns("spear"), m.gear_level("spear"), m.copies("spear")], [true, 0, 0])
	m.add_gear("spear")
	_expect(out, "an item found again", m.copies("spear"), 1)
	_expect(out, "the woodcutter wears the knight's spear", m.equip("woodcutter", "spear"), false)
	_expect(out, "the knight wears the spear", [m.equip("knight", "spear"), m.wearing("knight", "weapon")], [true, "spear"])
	m.add_gear("bog_boots")
	m.equip("mage", "bog_boots")
	_expect(out, "the mage wears the boots", m.wearing("mage", "clothes"), "bog_boots")
	m.shards = 0
	_expect(out, "raising with no shards", [m.raise("spear"), m.gear_level("spear")], [false, 0])
	m.shards = 1000
	var cost: Dictionary = m.raise_cost("spear")
	_expect(out, "raising the spear", [m.raise("spear"), m.gear_level("spear"), m.shards, m.copies("spear")], [true, 1, 1000 - cost.shards, 1 - cost.copies])
	_expect(out, "raising with no copies left", m.raise("spear"), false)
	for i in 20:
		m.add_gear("spear")
	m.shards = Meta.MOST_SHARDS
	while m.raise("spear"):
		pass
	_expect(out, "the spear raised as far as it goes", [m.gear_level("spear"), m.raise_cost("spear")], [Config.GEAR_RAISE.most, {}])
	_expect(out, "a starter is not raised", m.raise_cost("knight_sword"), {})
	_expect(out, "what the run wears", m.run_gear(), { "knight": { "spear": Config.GEAR_RAISE.most }, "mage": { "bog_boots": 0 } })
	m.equip("knight", "knight_sword")
	_expect(out, "back to the starting weapon", [m.wearing("knight", "weapon"), m.run_gear().has("knight")], ["knight_sword", false])
	m.equip("knight", "spear")
	m.unequip("mage", "clothes")
	_expect(out, "the boots taken off", m.wearing("mage", "clothes"), "")
	m.equip("mage", "bog_boots")
	var back = Meta.new(FILE)
	_expect(out, "the gear read back", [back.gear, back.worn], [m.gear, m.worn])
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"shards\": 40, \"levels\": {\"vigor\": 1}, \"chars\": {}}")
	f.close()
	var old = Meta.new(FILE)
	_expect(out, "a file from before the gear", [old.shards, old.levels, old.gear, old.worn, old.wearing("knight", "weapon")], [40, { "vigor": 1 }, {}, {}, "knight_sword"])
	f = FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"gear\": {\"spear\": {\"level\": 99, \"copies\": -1}, \"hatchet\": 3, \"knight_sword\": {\"level\": 2}, \"nothing\": {}}, \"worn\": {\"knight\": {\"weapon\": \"hatchet\", \"clothes\": \"spear\"}, \"woodcutter\": {\"weapon\": \"spear\"}, \"mage\": 4}}")
	f.close()
	var odd = Meta.new(FILE)
	_expect(out, "odd gear in a file", [odd.gear, odd.worn], [{ "spear": { "level": 0, "copies": 0 } }, {}])
	var c = _fresh()
	c.saves = true
	var w = World.new(3, "knight", "swamp")
	w.bosses_killed = 2
	w.night = Config.REGIONS.swamp.nights
	w.phase = "clear"
	c.add_run(w)
	_expect(out, "a first clear of the swamp leaves", [c.last_chests.size(), c.last_chests[-1].first, c.last_chests[-1].items[0]], [2, true, "bog_boots"])
	var first: String = c.last_chests[0].items[1]
	c.take_chest(first)
	_expect(out, "a chest taken", [c.owns(first), c.last_chests.size()], [true, 1])
	var waiting = Meta.new(FILE) # closed before choosing: the chest still waiting is read back
	_expect(out, "a chest not chosen is saved and read back", [waiting.last_chests.size(), waiting.last_chests[0].items, waiting.last_chests[0].region], [1, c.last_chests[0].items, "swamp"])
	c.add_run(w)
	_expect(out, "a second clear's chests come after the one still waiting, and are not first", [c.last_chests.size(), c.last_chests[0].first, c.last_chests.slice(1).any(func(o): return o.first)], [3, true, false])
	for left in c.last_chests.duplicate():
		c.take_chest(left.items[0])
	_expect(out, "every chest taken: none read back", Meta.new(FILE).last_chests, [])
	for odd_chests in ["[{\"items\": [\"knight_sword\"], \"clear\": true, \"first\": false, \"region\": \"swamp\"}]", "[{\"items\": [\"spear\"], \"clear\": 1, \"first\": false, \"region\": \"swamp\"}]",
			"[{\"items\": [\"spear\"], \"clear\": true, \"first\": false, \"region\": \"moon\"}]", "{\"items\": [\"spear\"]}", "[{\"items\": [\"spear\", \"spear\"], \"clear\": true, \"first\": false, \"region\": \"swamp\"}]"]:
		f = FileAccess.open(FILE, FileAccess.WRITE)
		f.store_string("{\"version\": 1, \"shards\": 7, \"chests\": %s}" % odd_chests)
		f.close()
		var odd_store = Meta.new(FILE)
		_expect(out, "odd chests in a file are none, the rest read (%s)" % odd_chests, [odd_store.last_chests, odd_store.shards], [[], 7])
	f = FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"shards\": 7, \"chests\": [{\"items\": [\"spear\", \"hatchet\"], \"clear\": true, \"first\": true, \"region\": \"forest\"}]}")
	f.close()
	_expect(out, "a sound chest in a file is read", Meta.new(FILE).last_chests, [{ "items": ["spear", "hatchet"], "clear": true, "first": true, "region": "forest" }])
	_expect(out, "a waiting chest stays out of the online save", Meta.new(FILE).to_data().has("chests"), false)
	var file := "user://gear_test_records.json"
	DirAccess.remove_absolute(file)
	var recs = Records.new(file)
	var run = World.new(4, "woodcutter", "ruins", { "vigor": 1, "gear": { "woodcutter": { "heavy_axe": 3, "iron_mail": 1 } } })
	recs.add(recs._run(run, 4, "2026-11-30 10:00:00"))
	var read = Records.new(file)
	_expect(out, "a journey's record keeps the gear worn", read.runs[0].get("meta", {}), { "vigor": 1, "gear": { "woodcutter": { "heavy_axe": 3, "iron_mail": 1 } } })
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(FILE)
	return out


static func _tap(screen, at: Vector2):
	screen.press(at)
	return screen.release(at)


## The equipment screen, the chests and the camp's button: deaf for WAIT after they open; tabs at once, a row or a
## chest shown by a first tap and taken by a second; the keys walk every zone and act; every spot is on the screen,
## thumb-sized and apart; and every row, the panel and every chest hold their words at every level.
static func screens() -> Array:
	var out := []
	var g = GearScreen.new()
	g.show("knight", "knight_sword")
	_expect(out, "the equipment screen before its wait", [_tap(g, GearScreen.BACK.get_center()), g.key(KEY_ESCAPE), g.open], ["", "", true])
	g.frame(GearScreen.WAIT)
	_expect(out, "a first tap on a row", [_tap(g, GearScreen.row_rect(1).get_center()), g.row], ["", 1])
	_expect(out, "a second tap on a row", _tap(g, GearScreen.row_rect(1).get_center()), GearScreen.WEAR + "knight/spear")
	_expect(out, "a first tap on the raise button", _tap(g, GearScreen.RAISE.get_center()), "")
	_expect(out, "a second tap on the raise button", _tap(g, GearScreen.RAISE.get_center()), GearScreen.RAISE_ACT + "spear")
	_tap(g, GearScreen.slot_rect(1).get_center())
	_expect(out, "a tap on the clothes tab", [g.slot_id(), g.row, g.item()], ["clothes", 0, ""])
	_tap(g, GearScreen.row_rect(0).get_center())
	_expect(out, "taking the clothes off", _tap(g, GearScreen.row_rect(0).get_center()), GearScreen.WEAR + "knight/-clothes")
	_tap(g, GearScreen.who_rect(2).get_center())
	_expect(out, "a tap on the mage's tab", [g.who_id(), g.slot_id()], ["mage", "clothes"])
	g.press(GearScreen.row_rect(1).get_center())
	_expect(out, "a press let go elsewhere", g.release(GearScreen.row_rect(2).get_center()), "")
	var k = GearScreen.new()
	k.show("knight")
	k.frame(GearScreen.WAIT)
	k.key(KEY_UP)
	k.key(KEY_UP)
	_expect(out, "↑ ↑ from the first row", k.zone, "who")
	k.key(KEY_RIGHT)
	_expect(out, "→ on the character tabs", k.who_id(), "woodcutter")
	k.key(KEY_DOWN)
	k.key(KEY_RIGHT)
	k.key(KEY_RIGHT)
	k.key(KEY_RIGHT)
	_expect(out, "→ on the slot tabs stops at the last", k.slot_id(), "trinket")
	k.key(KEY_DOWN)
	k.key(KEY_DOWN)
	_expect(out, "Enter on the trinkets' second row", k.key(KEY_ENTER), GearScreen.WEAR + "woodcutter/" + GearScreen.rows_of("woodcutter", "trinket")[1])
	k.key(KEY_RIGHT)
	_expect(out, "→ then Enter raises", k.key(KEY_ENTER), GearScreen.RAISE_ACT + GearScreen.rows_of("woodcutter", "trinket")[1])
	k.key(KEY_LEFT)
	for i in 8:
		k.key(KEY_DOWN)
	_expect(out, "↓ to the back button and Enter", [k.zone, k.key(KEY_ENTER), k.open], ["back", GearScreen.LEAVE, false])
	var view := Rect2(Vector2.ZERO, Touch.VIEW)
	var spots := { "back": GearScreen.BACK, "raise": GearScreen.RAISE }
	for i in GearScreen.characters().size():
		spots["who %d" % i] = GearScreen.who_rect(i)
	for i in GearScreen.slots().size():
		spots["slot %d" % i] = GearScreen.slot_rect(i)
	var most := 0
	for who in GearScreen.characters():
		for s in GearScreen.slots():
			most = maxi(most, GearScreen.rows_of(who, s).size())
	_expect(out, "the most rows a slot has fit the screen's rows", most, GearScreen.ROWS_MOST)
	for i in most:
		spots["row %d" % i] = GearScreen.row_rect(i)
	out.append_array(_spots("the equipment screen", spots, GearScreen.PAD, view))
	for name in spots:
		if name.begins_with("row") and spots[name].intersects(GearScreen.PANEL):
			out.append("gear: the equipment screen's %s lies under the panel" % name)
	var c = ChestScreen.new()
	c.show(Gear.offer(1, "forest", "knight", 0, 0, false, false), 1, 2)
	_expect(out, "the chests before their wait", [_tap(c, ChestScreen.rect(0).get_center()), c.key(KEY_ENTER)], ["", ""])
	c.frame(ChestScreen.WAIT)
	_expect(out, "a first tap on a chest", [_tap(c, ChestScreen.rect(2).get_center()), c.focus], ["", 2])
	_expect(out, "a second tap on a chest", [_tap(c, ChestScreen.rect(2).get_center()), c.open], [ChestScreen.TAKEN + c.items()[2], false])
	c.show(c.offer, 2, 2)
	c.frame(ChestScreen.WAIT)
	c.key(KEY_RIGHT)
	_expect(out, "→ and Enter take the second chest", c.key(KEY_ENTER), ChestScreen.TAKEN + c.items()[1])
	c.show(c.offer, 2, 2)
	c.frame(ChestScreen.WAIT)
	_expect(out, "the take button takes the chest in focus", _tap(c, ChestScreen.TAKE.get_center()), ChestScreen.TAKEN + c.items()[0])
	var chest_spots := { "take": ChestScreen.TAKE }
	for i in Config.GEAR_CHESTS.size:
		chest_spots["chest %d" % i] = ChestScreen.rect(i)
	out.append_array(_spots("the chests", chest_spots, ChestScreen.PAD, view))
	var camp = Camp.new()
	camp.show()
	camp.frame(Camp.WAIT)
	_expect(out, "a tap on the camp's equipment button", _tap(camp, Camp.GEAR.get_center()), Camp.TO_GEAR)
	for i in Camp.tabs().size():
		camp.key(KEY_RIGHT)
	_expect(out, "→ past the camp's last tab stays on the tabs: the equipment is not one of them", [camp.on_gear, camp.tab], [false, Camp.tabs().size() - 1])
	for i in camp.items().size() + 1:
		camp.key(KEY_DOWN)
	camp.key(KEY_RIGHT)
	_expect(out, "→ from the camp's back button, then Enter", [camp.on_gear, camp.key(KEY_ENTER)], [true, Camp.TO_GEAR])
	camp.key(KEY_LEFT)
	_expect(out, "← off the equipment button, back to the back button", [camp.on_gear, camp.focus, camp.key(KEY_ENTER)], [false, camp.items().size(), Camp.LEAVE])
	var camp_spots := { "gear": Camp.GEAR, "back": Camp.BACK, "up": Camp.PAGE_UP, "down": Camp.PAGE_DOWN }
	for i in Camp.tabs().size():
		camp_spots["tab %d" % i] = Camp.tab_rect(i)
	for i in Camp.PER_PAGE:
		camp_spots["row %d" % i] = Camp.row_rect(i)
	out.append_array(_spots("the camp", camp_spots, Camp.PAD, view))
	out.append_array(_words())
	return out


## Every spot on the view, thumb-sized (24 by 22 at least) and apart from every other, as each answers (pad).
static func _spots(where: String, spots: Dictionary, pad: float, view: Rect2) -> Array:
	var out := []
	var names: Array = spots.keys()
	for i in names.size():
		var r: Rect2 = spots[names[i]]
		if not view.encloses(r.grow(pad)) or r.size.x < 24.0 or r.size.y < 22.0:
			out.append("gear: %s's %s is off the screen or too small for a thumb: %s" % [where, names[i], r])
		for j in range(i + 1, names.size()):
			if r.grow(pad).intersects(spots[names[j]].grow(pad)):
				out.append("gear: %s's %s and %s overlap" % [where, names[i], names[j]])
	return out


## The real view's words in their boxes: every row of every slot of every character, at every level and not owned,
## worn or not; the panel for each; the raise button; every item in a chest, new or a copy.
static func _words() -> Array:
	var out := []
	var records = Records.new("user://gear_test_records.json")
	records.saves = false
	var store = _fresh()
	store.saves = false
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var w = World.new(1, "knight", "forest")
	ui.setup(Painter.new(1), records, Node2D.new(), 0, w)
	ui.meta = store
	var v = ui.gear_view
	ui.gearing = true
	for n in [-1, 0, 3, Config.GEAR_RAISE.most]:
		store.gear = {}
		store.worn = {}
		if n >= 0:
			for id in Config.GEAR:
				if not Gear.starter(id):
					store.gear[id] = { "level": n, "copies": 9 }
		for who in GearScreen.characters():
			for s in GearScreen.slots():
				var ids: Array = GearScreen.rows_of(who, s)
				for i in ids.size():
					if ids[i] != "" and store.owns(ids[i]):
						store.equip(who, ids[i])
					ui.gear.show(who)
					ui.gear.slot = GearScreen.slots().find(s)
					ui.gear.row = i
					ui.frame(w, 0.1)
					for r in ui.gear.rows().size():
						var need: Vector2 = v.rows[r].frame.get_combined_minimum_size()
						if need.x > GearScreen.ROW.x or need.y > GearScreen.ROW.y:
							out.append("gear: the row of %s (%s, level %d) needs %s of %s" % [ids[r], who, n, need, GearScreen.ROW])
					var panel: Vector2 = v.panel.get_combined_minimum_size()
					if panel.y > GearScreen.RAISE.position.y - GearScreen.PANEL.position.y or panel.x > GearScreen.PANEL.size.x:
						out.append("gear: the panel for %s (level %d) needs %s, above the raise button in %s" % [ids[i], n, panel, GearScreen.PANEL])
					var button: Vector2 = v.raise_button.get_combined_minimum_size()
					if button.x > GearScreen.RAISE.size.x or button.y > GearScreen.RAISE.size.y:
						out.append("gear: the raise button for %s (level %d) needs %s of %s" % [ids[i], n, button, GearScreen.RAISE.size])
	ui.gearing = false
	ui.chesting = true
	ui.chest_region = "swamp"
	var items: Array = Config.GEAR.keys().filter(func(id): return not Gear.starter(id))
	for owned in [false, true]:
		store.gear = {}
		if owned:
			for id in items:
				store.gear[id] = { "level": 0, "copies": 0 }
		for i in range(0, items.size(), 3):
			ui.chests.show({ "items": items.slice(i, i + 3), "clear": true, "first": true }, 1, 2)
			ui.frame(w, 0.1)
			for j in ui.chests.items().size():
				var need: Vector2 = v.chest_cards[j].frame.get_combined_minimum_size()
				if need.x > ChestScreen.CARD.x or need.y > ChestScreen.CARD.y:
					out.append("gear: the chest of %s needs %s of %s" % [ui.chests.items()[j], need, ChestScreen.CARD])
			var sub: float = v.chest_sub.get_combined_minimum_size().x
			if sub > Touch.VIEW.x:
				out.append("gear: the chests' line under the title needs %s" % sub)
	ui.free()
	DirAccess.remove_absolute(FILE)
	return out
