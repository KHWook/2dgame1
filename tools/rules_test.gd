## Small scenes that hold each rule to what it says (R1): set a world up by hand, play a few steps, look at what
## came of it. The replay proves the game is the same as it was; these prove a rule does what it claims.
## Add a scene here when you add an enemy kind, an upgrade or a pickup.
extends RefCounted

const GearTest := preload("res://tools/gear_test.gd")
const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Ui := preload("res://src/ui.gd")
const Painter := preload("res://src/art/painter.gd")
const Coach := preload("res://src/coach.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Looks := preload("res://src/art/looks.gd")
const Bot := preload("res://src/bot.gd")
const Effects := preload("res://src/art/effects.gd")
const Juice := preload("res://src/art/juice.gd")
const Motion := preload("res://src/art/motion.gd")
const Pixels := preload("res://src/art/pixels.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Replay := preload("res://tools/replay_test.gd")
const Balance := preload("res://tools/balance.gd")
const Meta := preload("res://src/meta.gd")
const Main := preload("res://src/main.gd")
const Boss := preload("res://src/sim/boss.gd")
const Realm := preload("res://src/sim/realm.gd")
const Foes := preload("res://src/sim/foes.gd")
const Climb := preload("res://src/sim/climb.gd")
const TerrainTest := preload("res://tools/terrain_test.gd")
const BossPainter := preload("res://src/art/boss_painter.gd")
const ArtTest := preload("res://tools/art_test.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Numbers := preload("res://src/art/numbers.gd")
const Story := preload("res://src/story.gd")
const Guide := preload("res://src/guide.gd")

const SWING := 12 # steps: long enough for a swing to land (PLAYER.attack_hit_at); SWING + 10 for one to end (attack_time)
const LIT := Vector2(30.0, 0.0) # from the torch: well inside its light
const DARK := Vector2(110.0, 0.0) # from the torch: well outside its light
const NEAR := Vector2(16.0, 0.0) # from the player: in front, within the sword's reach, not touching
const NEVER := 1.0e9 # a time that does not come: keeps the night from adding things of its own to a scene
const HEART: int = Config.HEART # hp in what was a heart: the hp, blows and heals below are counted in it


## Every failure as a message; empty when all scenes hold.
static func run() -> Array:
	var out := []
	out.append_array(_swing_area())
	out.append_array(_sword_combo())
	out.append_array(_splash())
	out.append_array(_shade())
	out.append_array(_big_slime())
	out.append_array(_thief())
	out.append_array(_berry())
	out.append_array(_upgrades())
	out.append_array(_levels())
	out.append_array(_new_upgrades())
	out.append_array(_rebalanced())
	out.append_array(_dark())
	out.append_array(_bosses())
	out.append_array(_patterns())
	out.append_array(_boss_nights())
	out.append_array(_hops())
	out.append_array(_split())
	out.append_array(_harden())
	out.append_array(_charger())
	out.append_array(_logs())
	out.append_array(_nights())
	out.append_array(_company())
	out.append_array(_omens())
	out.append_array(_omen_rolls())
	out.append_array(_surges())
	out.append_array(_surge_totals())
	out.append_array(_setup())
	out.append_array(_coaching())
	out.append_array(_crowds())
	out.append_array(_late_nights())
	out.append_array(_tier_stats())
	out.append_array(_tier_nights())
	out.append_array(_tier_looks())
	out.append_array(_characters())
	out.append_array(_woodcutter())
	out.append_array(_stack())
	out.append_array(_mage())
	out.append_array(_bolt_edges())
	out.append_array(_character_upgrades())
	out.append_array(_keeper_words())
	out.append_array(_story())
	out.append_array(_swift())
	out.append_array(_auto_attack())
	out.append_array(_seeds())
	out.append_array(_ground_map())
	out.append_array(_build())
	out.append_array(_fillers())
	out.append_array(_rerolls())
	out.append_array(_slot_tiles())
	out.append_array(_pause())
	out.append_array(_only())
	out.append_array(_needs())
	out.append_array(_own_rows())
	out.append_array(_combined_rows())
	out.append_array(_moth())
	out.append_array(_spitter())
	out.append_array(_moth_packs())
	out.append_array(_drummer())
	out.append_array(_chief())
	out.append_array(_boss_order())
	out.append_array(_early_tiers())
	out.append_array(_fair())
	out.append_array(_coming_arrow())
	out.append_array(_journey())
	out.append_array(_journey_bosses())
	out.append_array(_region_endless())
	out.append_array(_bog())
	out.append_array(_poison())
	out.append_array(_fog())
	out.append_array(_camp())
	out.append_array(_shards())
	out.append_array(_endless_clean())
	out.append_array(_mastery())
	out.append_array(_char_camp())
	out.append_array(_camp_more())
	out.append_array(_char_camp_more())
	out.append_array(_rubble())
	out.append_array(TerrainTest.run())
	out.append_array(_archer())
	out.append_array(_shieldman())
	out.append_array(_gargoyle())
	out.append_array(_leech())
	out.append_array(_lord_marks())
	out.append_array(_lord_fight())
	out.append_array(_lantern())
	out.append_array(_finale_offers())
	out.append_array(_finale_stand_ins())
	out.append_array(_hit_stop())
	out.append_array(_hit_stop_budget())
	out.append_array(_big_shakes())
	out.append_array(_still_view())
	out.append_array(_keeper_motion())
	out.append_array(_fx_waves())
	out.append_array(_combo())
	out.append_array(_deaths())
	out.append_array(_new_sounds())
	out.append_array(_hp_scale())
	out.append_array(_hp_numbers())
	out.append_array(_hp_bars())
	out.append_array(_hp_cap())
	out.append_array(GearTest.rules()) # the equipment's scenes, in a file of their own
	out.append_array(ArtTest.run()) # how telegraphs and tiers are drawn, in a file of their own
	return out


## A night already under way with these upgrades taken, the player standing at at from the torch, facing right, and
## nothing else on the field.
static func _night(at: Vector2, upgrades: Array = [], who := "knight"):
	var w = World.new(1, who)
	w.picks = upgrades.duplicate()
	w.offer = []
	w.phase = "night"
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.player.pos = Config.TORCH.pos + at
	w.player.face = Vector2.RIGHT
	return w


static func _add(w, kind: String, from_player: Vector2):
	var e = Enemy.new(kind, w.player.pos + from_player)
	w.enemies.append(e)
	return e


## Plays steps, pressing press on the first one and holding hold throughout. Returns the kind of every event the
## world told on the way.
## A press of attack here is always the combo's first blow (Config.COMBO): the scenes that press through it are about
## other rules, and count on a plain swing every time; _sword_combo shows the combo itself.
static func _play(w, steps: int, press: String = "", hold: String = "") -> Array:
	var told := []
	if press == "attack":
		_first_blow(w)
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


## Swings the combo's blow (Config.COMBO's blows index) facing right at a planted big slime at from_player, the
## swing begun as a press would begin it but without turning to the slime. Returns [the hp it took, whether the
## keeper took a hit]. w is a knight's night (its upgrades and stats as the scene wants them).
static func _strike_with(w, blow: int, from_player: Vector2) -> Array:
	w.player.invuln = NEVER
	var e = _planted(w, "big_slime", from_player)
	e.hp = 99 * HEART
	w.player.face = Vector2.RIGHT
	w.player.blow = blow
	w.player.attack_t = 0.0
	w.player.struck = []
	_play(w, roundi(w.stat("attack_time") / Config.STEP) + 2)
	return [99 * HEART - e.hp, w.player.hp < w.stats.hp]


## Makes the next swing the combo's first blow, as if the last had ended long ago.
static func _first_blow(w) -> void:
	w.player.link_t = 0.0


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])


## What looks struck is struck (World.in_swing): a big body whose middle is past the edge of the arc but whose side
## is in it, and anything pressed against the keeper, behind too; not a body just past the reach, nor one behind
## that is not touching. The blow keeps landing while the trail shows (PLAYER.attack_hit_at to attack_hit_until), on
## what comes into it then, once per enemy per swing, and not on the halves of the slime it broke. Every line of the
## trail the painter draws lies inside what the swing hits.
static func _swing_area() -> Array:
	var out := []
	var hp: int = Config.ENEMY_TYPES.big_slime.hp
	var half: float = acos(Config.PLAYER.arc)
	var w = _night(DARK)
	var edge = _add(w, "big_slime", Vector2.from_angle(half + 0.35) * 20.0) # its middle 20 degrees past the edge
	var behind = _add(w, "bat", Vector2(-9.0, 2.0)) # pressed against the keeper's back
	var far = _add(w, "big_slime", Vector2(Config.PLAYER.reach + Config.ENEMY_TYPES.big_slime.radius + 2.5, 0.0).rotated(-0.3)) # walks 2 px nearer by the blow
	var back = _add(w, "slime", Vector2(-18.0, 0.0)) # behind, close, not touching
	var aim_off = _add(w, "slime", Vector2(0.0, 60.0)) # far below: the swing does not turn to it
	w.player.face = Vector2.RIGHT
	w.player.attack_t = 0.0 # a swing just begun, facing right (pressing attack would turn it to the nearest)
	w.player.struck = []
	w.player.invuln = NEVER # the bat at its back would hurt it and knock it about
	_play(w, SWING)
	_expect(out, "a big slime whose side is in the arc is struck", edge.hp, hp - HEART)
	_expect(out, "a bat pressed against the keeper's back is struck", behind.dead, true)
	_expect(out, "a big slime just past the reach is not struck", far.hp, hp)
	_expect(out, "a slime behind, not touching, is not struck", back.hp, Config.ENEMY_TYPES.slime.hp)
	_expect(out, "an enemy far away is not struck", aim_off.hp, Config.ENEMY_TYPES.slime.hp)
	# Into the swing while the trail shows: struck once. Past attack_hit_until: not.
	var into := roundi(Config.PLAYER.attack_hit_at / Config.STEP) + 2
	var late := roundi(Config.PLAYER.attack_hit_until / Config.STEP) + 1
	for at in [into, late]:
		w = _night(DARK)
		var later = Enemy.new("big_slime", w.player.pos + Vector2(0.0, 80.0))
		w.player.face = Vector2.RIGHT
		w.player.attack_t = 0.0 # mid-swing from here, facing right, nothing to aim at
		w.player.struck = []
		for i in at:
			_play(w, 1)
		w.enemies.append(later)
		later.pos = w.player.pos + NEAR
		_play(w, SWING)
		_expect(out, "a big slime that comes into the swing %d steps in: hit" % at, later.hp, hp - (HEART if at == into else 0))
	w = _night(DARK)
	var front = _add(w, "slime", NEAR)
	var biter = _add(w, "bat", Vector2(-9.0, 0.0)) # hurts the keeper the step the swing begins
	_play(w, SWING, "attack")
	_expect(out, "hurt as the swing begins, the keeper still lands it", [w.player.hp, front.hp], [Config.PLAYER.hp - HEART, Config.ENEMY_TYPES.slime.hp - HEART])
	w = _night(DARK)
	var twice = _add(w, "big_slime", NEAR + Vector2(6.0, 0.0)) # not touching, so it does not hurt the keeper
	_play(w, SWING * 2, "attack")
	_expect(out, "a swing hits an enemy once however long it stays in it", twice.hp, hp - HEART)
	w = _night(LIT, ["fire_blade", "fire_blade"]) # 3 hearts' worth a blow: one blow breaks a big slime of as much, its halves land in the arc
	var big = _add(w, "big_slime", NEAR + Vector2(6.0, 0.0))
	big.hp = 3 * HEART
	_play(w, 1, "attack")
	var told: Array = []
	for i in SWING:
		told.append_array(_play(w, 1))
	var halves: Array = w.enemies.filter(func(e): return e.kind == "slime")
	_expect(out, "the swing that breaks a big slime does not also cut its halves", [big.dead, halves.size(), halves.all(func(e): return e.hp == Config.ENEMY_TYPES.slime.hp)], [true, 2, true])
	# The painter's trail, step by step through swings of every kind: each line within what in_swing strikes.
	var painter = Painter.new(1)
	var drawn := 0
	var smeared := 0
	for run in [[[], "knight"], [["long_blade", "long_blade"], "knight"], [["wide_swing", "wide_swing"], "knight"], [["spin"], "knight"],
			[[], "woodcutter"], [["long_blade", "wide_swing", "wide_swing"], "woodcutter"], [["spin", "spin"], "woodcutter"],
			[["swift", "swift", "swift"], "knight"], [["swift", "swift", "swift", "wide_swing"], "woodcutter"]]:
		var ups: Array = run[0]
		w = _night(DARK, ups, run[1])
		for turn in 3: # the spin upgrade goes round on the third swing
			w.player.face = Vector2.from_angle(0.7 * turn + 0.2)
			for i in roundi(w.stat("attack_time") / Config.STEP) + 2:
				_play(w, 1, "attack" if i == 0 else "")
				for line in painter.slash_lines(w):
					drawn += 1
					for j in 9:
						var at: Vector2 = w.player.pos.round() + Vector2.from_angle(lerpf(line[1], line[2], j / 8.0)) * (line[0] + line[4] / 2.0)
						if not w.in_swing(at, 1.0):
							out.append("the trail is drawn where the swing does not hit (%s, %s at %s)" % [ups, at - w.player.pos, w.player.attack_t])
							break
				for band in painter.smear(w):
					smeared += 1
					for at in band[0]:
						if not w.in_swing(at, 1.0):
							out.append("the smear is drawn where the swing does not hit (%s, %s at %s)" % [ups, at - w.player.pos, w.player.attack_t])
							break
				if not (painter.slash_lines(w).is_empty() and painter.smear(w).is_empty()) and w.player.attack_t > w.stat("attack_hit_until"):
					out.append("the trail or the smear still shows once the blow has stopped landing (%s)" % [ups])
	_expect(out, "the painter drew a trail in the swings", drawn > 0, true)
	_expect(out, "the painter drew a smear in the swings", smeared > 0, true)
	return out


## The sword's combo (Config.COMBO): pressed again before link runs out, the knight's swings go cut, thrust, sweep
## and round again; a press late in a swing (buffer) starts the next blow the step after it ends, one earlier is not
## kept; waiting past link, or a hit, starts it over. The sweep is slower, reaches wider and further, cuts deeper and
## throws further, and steps the keeper forward, never into an enemy's body, and shakes the ground as it lands; the
## thrust reaches further straight ahead and is narrower than the cut. The axe and the embers have no combo. The
## painter's thrust points along the facing, each sweep turns its row's way, and every blow's trail lies inside what
## it strikes.
static func _sword_combo() -> Array:
	var out := []
	var C: Dictionary = Config.COMBO
	var n: int = C.blows.size()
	# pressed as each swing ends: round and round
	var w = _night(DARK)
	var seen := []
	var turns := []
	for i in n + 1:
		w.step(_pressing("attack"))
		seen.append(w.player.blow)
		turns.append(w.combo_blow().turn)
		while w.player.attack_t >= 0.0:
			w.step(InputFrame.new())
	_expect(out, "pressed as each swing ends, the blows go round the combo", seen, range(n).map(func(i): return i) + [0])
	_expect(out, "the second blow is a thrust, the others sweep the plain way", turns, [1, 0, 1, 1])
	_expect(out, "only the last blow is heavy", C.blows.map(func(b): return b.heavy), range(n).map(func(i): return i == n - 1))
	# the sweep is slower, wider, longer, deeper, heavier than the first cut
	var cut: Dictionary = C.blows[0]
	var sweep: Dictionary = C.blows[n - 1]
	_expect(out, "the sweep is slower, wider, longer, deeper and throws further than the cut",
		[sweep.time > cut.time, sweep.arc < cut.arc, sweep.reach > cut.reach, sweep.damage > cut.damage, sweep.push > cut.push], [true, true, true, true, true])
	# waiting past link starts over
	w = _night(DARK)
	w.step(_pressing("attack"))
	while w.player.attack_t >= 0.0:
		w.step(InputFrame.new())
	_play(w, roundi(C.link / Config.STEP) + 1)
	w.step(_pressing("attack"))
	_expect(out, "a press after link has run out starts the combo over", w.player.blow, 0)
	# the buffer: a press in the last buffer seconds is kept, an earlier one is not
	for late in [true, false]:
		w = _night(DARK)
		w.step(_pressing("attack"))
		var press_at: float = w.stat("attack_time") - (C.buffer * 0.5 if late else C.buffer * 2.0)
		while w.player.attack_t + Config.STEP < press_at:
			w.step(InputFrame.new())
		w.step(_pressing("attack"))
		var ended := -1
		var began := -1
		for i in 60:
			var was: float = w.player.attack_t
			w.step(InputFrame.new())
			if was >= 0.0 and w.player.attack_t < 0.0 and ended < 0:
				ended = i
			if was < 0.0 and w.player.attack_t >= 0.0:
				began = i
				break
		_expect(out, "a press %s in a swing %s" % ["late" if late else "early", "starts the next blow the step after it ends" if late else "is not kept"],
			[began, w.player.blow if began >= 0 else -1], [ended + 1, 1] if late else [-1, -1])
	# a hit starts it over
	w = _night(DARK)
	w.step(_pressing("attack"))
	while w.player.attack_t >= 0.0:
		w.step(InputFrame.new())
	w.player.hurt(w.player.pos + Vector2(-10.0, 0.0))
	w.player.hurt_t = 0.0
	w.step(_pressing("attack"))
	_expect(out, "a hit between blows starts the combo over", w.player.blow, 0)
	# the sweep: its own times, reach, arc and damage, struck on an enemy at its side that the cut misses
	var hp: int = Config.ENEMY_TYPES.big_slime.hp
	var side := Vector2.from_angle(acos(Config.PLAYER.arc) + 0.5) * 22.0 # past the cut's edge, inside the sweep's
	var got := []
	for blow in [0, n - 1]:
		w = _night(DARK)
		w.player.invuln = NEVER
		var e = _planted(w, "big_slime", side)
		w.player.face = Vector2.RIGHT
		w.player.blow = (blow + n - 1) % n
		w.player.link_t = 1.0 if blow > 0 else 0.0
		w.player.attack_t = -1.0
		w.step(InputFrame.new())
		w.player.attack_t = 0.0 # begun facing right, as a press would but without turning to the slime
		w.player.blow = blow
		w.player.struck = []
		var start: Vector2 = w.player.pos
		var times := [w.stat("attack_time"), w.reach(), w.arc()]
		_play(w, roundi(w.stat("attack_time") / Config.STEP) + 2)
		got.append([hp - e.hp, times, snappedf((w.player.pos - start).x, 0.001)])
	_expect(out, "the cut misses a slime at its side; the sweep strikes it for its damage more, and steps in", [got[0][0], got[1][0], got[1][2]],
		[0, Config.PLAYER.damage + sweep.damage, sweep.step])
	_expect(out, "the sweep's attack time, reach and arc are its row's",
		got[1][1], [Config.PLAYER.attack_time * sweep.time, Config.PLAYER.reach + sweep.reach, Config.PLAYER.arc + sweep.arc])
	# the thrust: further ahead, narrower at the side, than the cut
	var thrust: Dictionary = C.blows[1]
	var ahead := Vector2(Config.PLAYER.reach + Config.ENEMY_TYPES.slime.radius + 3.0, 0.0) # just past the cut's reach
	var aside := Vector2.from_angle(acos(Config.PLAYER.arc) - 0.15) * 16.0 # inside the cut's arc, near its edge
	var hits := []
	for blow in [0, 1]:
		for at in [ahead, aside]:
			w = _night(DARK)
			w.player.invuln = NEVER
			var e = _planted(w, "slime", at)
			w.player.face = Vector2.RIGHT
			w.player.blow = blow
			w.player.attack_t = 0.0
			w.player.struck = []
			_play(w, roundi(w.stat("attack_time") / Config.STEP) + 2)
			hits.append(e.hp < Config.ENEMY_TYPES.slime.hp)
	_expect(out, "the cut strikes beside it but not past its reach; the thrust strikes past it, not beside", hits, [false, true, true, false])
	_expect(out, "the thrust is quicker, narrower and longer than the cut", [thrust.time < cut.time, thrust.arc > cut.arc, thrust.reach > cut.reach], [true, true, true])
	# the sweep shakes the ground as it lands, the others do not
	var waves := []
	for blow in n:
		w = _night(DARK)
		w.player.face = Vector2.RIGHT
		w.player.blow = blow
		w.player.attack_t = 0.0
		w.player.struck = []
		var told := _play(w, roundi(w.stat("attack_time") / Config.STEP) + 2)
		waves.append(told.count("wave"))
	_expect(out, "only the sweep shakes the ground, once", waves, range(n).map(func(i): return 1 if C.blows[i].heavy else 0))
	# the sweep's step stops short of an enemy's body
	w = _night(DARK)
	w.player.invuln = NEVER
	var wall = _planted(w, "big_slime", Vector2(Config.PLAYER.radius + Config.ENEMY_TYPES.big_slime.radius + C.clear + 2.0, 0.0))
	w.player.face = Vector2.RIGHT
	w.player.blow = n - 1
	w.player.attack_t = 0.0
	w.player.struck = []
	_play(w, roundi(w.stat("attack_time") / Config.STEP))
	_expect(out, "the sweep's step stops short of the enemy in front", w.player.pos.distance_to(wall.pos) >= Config.PLAYER.radius + wall.T.radius + C.clear - 0.001, true)
	# the knight's combo cards. pierce_thrust: the thrust cuts deeper (level 2: reaches further), nothing else does.
	var thrust_row: Dictionary = C.blows[1]
	var P1: Dictionary = World.upgrade("pierce_thrust", 1)
	var P2: Dictionary = World.upgrade("pierce_thrust", 2)
	var far_ahead := Vector2(Config.PLAYER.reach + thrust_row.reach + P1.thrust_reach + Config.ENEMY_TYPES.big_slime.radius + thrust_row.step + 3.0, 0.0) # past level 1's thrust, after its step
	var pierced := []
	for picks in [[], ["pierce_thrust"], ["pierce_thrust", "pierce_thrust"]]:
		pierced.append([_strike_with(_night(DARK, picks), 1, NEAR)[0], _strike_with(_night(DARK, picks), 1, far_ahead)[0], _strike_with(_night(DARK, picks), 0, NEAR)[0]])
	var poke: int = Config.PLAYER.damage + thrust_row.damage
	_expect(out, "pierce thrust: the thrust reaches further and does more (level 2 further and more again), the cut as it was", pierced,
		[[poke, 0, Config.PLAYER.damage], [poke + P1.thrust_damage, 0, Config.PLAYER.damage], [poke + P2.thrust_damage, poke + P2.thrust_damage, Config.PLAYER.damage]])
	# tremor: the finisher's ground shake hurts and throws back what stands round it, out past the blade, behind too;
	# only on the finisher. Without it the shake hurts nothing.
	var T: Dictionary = Config.UPGRADES.tremor
	var shaken := []
	for picks in [[], ["tremor"], ["tremor", "tremor"]]:
		var row := []
		for blow in [2, 0]:
			w = _night(DARK, picks)
			w.player.invuln = NEVER
			var e = _planted(w, "big_slime", Vector2(-30.0, 0.0)) # behind: out of the sweep's arc, in the shake's round
			e.hp = 99 * HEART
			w.player.face = Vector2.RIGHT
			w.player.blow = blow
			w.player.attack_t = 0.0
			w.player.struck = []
			var told := _play(w, roundi(w.stat("attack_time") / Config.STEP) + 2)
			row.append([99 * HEART - e.hp, told.count("wave")])
		shaken.append(row)
	_expect(out, "tremor: the finisher's shake hurts what is round the keeper (more at level 2), the cut shakes nothing",
		shaken, [[[0, 1], [0, 0]], [[T.tremor_damage, 1], [0, 0]], [[World.upgrade("tremor", 2).tremor_damage, 1], [0, 0]]])
	# no combo for the axe or the embers
	for who in ["woodcutter", "mage"]:
		w = _night(DARK, [], who)
		var blows := []
		for i in n + 1:
			w.step(_pressing("attack"))
			blows.append([w.player.blow, w.stat("attack_time")])
			while w.player.attack_t >= 0.0:
				w.step(InputFrame.new())
		_expect(out, "the %s has no combo: every attack is the first, at its own times" % who, blows, range(n + 1).map(func(i): return [0, World.character_stats(who).attack_time]))
	# the painter: the backhand turns the other way, and each blow's trail and smear lie inside what it strikes. The
	# sweep's step leaves the keeper between pixels, and the painter draws round its rounded place: half a pixel's slack.
	var slack: float = 1.0 + sqrt(0.5)
	var painter = Painter.new(1)
	for ups in [[], ["wide_swing", "long_blade"], ["fire_blade"], ["spin", "spin", "pierce_thrust", "pierce_thrust"]]:
		w = _night(LIT if ups.has("fire_blade") else DARK, ups)
		var ways := []
		var drawn := 0
		var streaked := 0
		for i in n:
			w.player.face = Vector2.from_angle(0.6 * i + 0.3)
			w.step(_pressing("attack"))
			var arc: Array = painter._arc(w)
			ways.append(0.0 if painter._thrusting(w) else signf(arc[0] - arc[1]))
			while w.player.attack_t >= 0.0:
				if painter._thrusting(w) and w.player.attack_t >= w.stat("attack_hit_at") and absf(wrapf(painter._blade(w)[1] - w.player.face.angle(), -PI, PI)) > 0.001:
					out.append("the thrust's blade does not point along the facing as it lands (%s)" % [ups])
				if painter._thrusting(w):
					if not (painter.slash_lines(w).is_empty() and painter.smear(w).is_empty()):
						out.append("the thrust draws a sweep's flash across its arc, which reads as a cut (%s)" % [ups])
					for px in painter.thrust_streak(w):
						streaked += 1
						if not w.in_swing(px[0] + Vector2(0.5, 0.5), slack):
							out.append("the thrust's streak is drawn where it does not hit (%s, %s)" % [ups, px[0] - w.player.pos])
							break
				for line in painter.slash_lines(w):
					drawn += 1
					for j in 9:
						var at: Vector2 = w.player.pos.round() + Vector2.from_angle(lerpf(line[1], line[2], j / 8.0)) * (line[0] + line[4] / 2.0)
						if not w.in_swing(at, slack):
							out.append("blow %d's trail is drawn where it does not hit (%s, %s)" % [w.player.blow, ups, at - w.player.pos])
							break
				for band in painter.smear(w):
					for at in band[0]:
						if not w.in_swing(at, slack):
							out.append("blow %d's smear is drawn where it does not hit (%s, %s)" % [w.player.blow, ups, at - w.player.pos])
							break
				# pressed late in the blow, so the next flows on from where it left the blade
				var late: bool = w.player.attack_t >= w.stat("attack_time") - C.buffer
				w.step(_pressing("attack") if late and i < n - 1 else InputFrame.new())
		_expect(out, "the painter thrusts the thrust and turns each sweep its row's way (%s)" % [ups], ways, C.blows.map(func(b): return float(b.turn)))
		_expect(out, "the painter drew the blows' trails (%s)" % [ups], drawn > 0, true)
		_expect(out, "the painter drew the thrust's streak (%s)" % [ups], streaked > 0, true)
	return out


## A still enemy of kind at from_player, that does not walk.
static func _planted(w, kind: String, from_player: Vector2):
	var e = _add(w, kind, from_player)
	e.T = e.T.duplicate()
	e.T.speed = 0.0
	return e


## The mage's ember bursts where it stops (bolt.splash): splash_damage on every other enemy whose body comes within
## splash of the middle of the one it stopped in (a slime a pixel inside the edge burns, one a pixel outside does
## not), told as a "burst" with that radius; not on the enemies it goes through in the light, only the last; each
## ember of a fan bursts on its own; the embers' light is only to see by (the rules' light stays the torch's).
static func _splash() -> Array:
	var out := []
	var B: Dictionary = World.character_stats("mage").bolt
	var r: float = Config.ENEMY_TYPES.slime.radius
	for inside in [true, false]:
		var w = _night(DARK, [], "mage")
		var target = _planted(w, "big_slime", Vector2(40.0, 0.0))
		var side = _planted(w, "slime", Vector2(40.0, B.splash + r + (-0.5 if inside else 0.5)))
		var far = _planted(w, "slime", Vector2(40.0, -(B.splash + r + 20.0)))
		var told := []
		for i in 30:
			told.append_array(_play(w, 1, "attack" if i == 0 else ""))
			for ev in w.events:
				if ev.kind == "burst":
					_expect(out, "a burst is told with its radius, at the enemy it stopped in", [ev.radius, ev.pos], [B.splash, target.pos])
		_expect(out, "the ember burns its target (%s)" % ("inside" if inside else "outside"), target.hp, Config.ENEMY_TYPES.big_slime.hp - B.damage)
		_expect(out, "the burst burns a slime a pixel %s its edge %s" % ["inside" if inside else "outside", "" if inside else "not at all"], side.hp, Config.ENEMY_TYPES.slime.hp - (B.splash_damage if inside else 0))
		_expect(out, "the burst leaves a slime far off alone, and is told once", [far.hp, told.count("burst")], [Config.ENEMY_TYPES.slime.hp, 1])
		_expect(out, "in_splash says the same (%s)" % ("inside" if inside else "outside"), World.in_splash(Vector2.ZERO, B.splash, Vector2(0.0, B.splash + r + (-0.5 if inside else 0.5)), r), inside)
	# In the light the ember goes through one and bursts on the next, not on the one it went through.
	var w = _night(Vector2(-50.0, 0.0), [], "mage")
	var through = _planted(w, "big_slime", Vector2(25.0, 0.0))
	var stop = _planted(w, "big_slime", Vector2(63.0, 0.0))
	var by_through = _planted(w, "slime", Vector2(25.0, -(B.splash + r - 1.0)))
	var by_stop = _planted(w, "slime", Vector2(63.0, B.splash + r - 1.0))
	var told := _play(w, 30, "attack")
	_expect(out, "in the light the ember bursts once, on the enemy it stops in", [told.count("burst"), by_through.hp, by_stop.hp], [1, Config.ENEMY_TYPES.slime.hp, Config.ENEMY_TYPES.slime.hp - B.splash_damage])
	_expect(out, "...after going through the first", [through.hp < through.full_hp, stop.hp < stop.full_hp], [true, true])
	# A fan of three: each ember bursts where it stops.
	w = _night(DARK, ["spin"], "mage")
	w.player.swings = 2
	for turn in [-B.spread, 0.0, B.spread]:
		_planted(w, "big_slime", Vector2.from_angle(turn) * 60.0)
	told = _play(w, 40, "attack")
	_expect(out, "each ember of a fan bursts on its own", told.count("burst"), 3)
	# The embers light the dark only to see by.
	w = _night(DARK, [], "mage")
	_play(w, 10, "attack")
	var painter = Painter.new(1)
	var lights: Array = painter.ember_lights(w)
	_expect(out, "an ember in flight carries a light, and the rules' dark stays dark", [lights.size(), lights[0][0] if lights.size() > 0 else null, w.in_light(w.bolts[0].pos) if w.bolts.size() > 0 else true], [1, w.bolts[0].pos if w.bolts.size() > 0 else Vector2.ZERO, false])
	return out


static func _shade() -> Array:
	var out := []
	var w = _night(DARK)
	var shade = _add(w, "shade", NEAR)
	var told := _play(w, SWING, "attack")
	_expect(out, "a shade struck in the dark keeps its hp", shade.hp, Config.ENEMY_TYPES.shade.hp)
	_expect(out, "a blow through a shade in the dark is told as passed", told.has("passed"), true)
	w = _night(LIT)
	shade = _add(w, "shade", NEAR)
	told = _play(w, SWING, "attack")
	_expect(out, "a shade struck in the light loses hp", shade.hp, Config.ENEMY_TYPES.shade.hp - HEART)
	_expect(out, "a blow on a shade in the light is told as a hit", told.has("hit"), true)
	return out


static func _big_slime() -> Array:
	var out := []
	var w = _night(DARK)
	var big = _add(w, "big_slime", Vector2(20.0, 0.0))
	big.hp = 1
	_play(w, SWING, "attack")
	_expect(out, "a big slime that dies leaves two slimes", w.enemies.map(func(e): return e.kind), ["slime", "slime"])
	_expect(out, "killing a big slime scores one kill", w.score, Config.SCORE.kill)
	w = _night(DARK)
	var at_torch = Enemy.new("big_slime", Config.TORCH.pos + Vector2(20.0, 0.0))
	w.enemies.append(at_torch)
	var before: float = w.fuel
	_play(w, 1)
	var burn: float = (Config.NIGHTS[0].burn + Config.TORCH.smother * Config.ENEMY_TYPES.big_slime.smother) * Config.STEP
	_expect(out, "a big slime at the torch smothers as two slimes", is_equal_approx(before - w.fuel, burn), true)
	return out


static func _thief() -> Array:
	var out := []
	var w = _night(DARK)
	var log_at: Vector2 = Config.TORCH.pos + Vector2(-100.0, 0.0)
	w.logs.append(log_at)
	var thief = Enemy.new("thief", log_at + Vector2(0.0, 20.0))
	w.enemies.append(thief)
	_play(w, 60)
	_expect(out, "a thief picks up the log it reaches", [thief.carrying, w.logs.size()], [true, 0])
	_play(w, 600)
	_expect(out, "a thief that leaves the field with a log is gone", w.enemies.size(), 0)
	_expect(out, "a thief that got away is not a kill", w.score, 0)
	w = _night(DARK)
	thief = _add(w, "thief", NEAR)
	thief.carrying = true
	_play(w, SWING, "attack")
	_expect(out, "a thief killed with a log drops it", [w.enemies.size(), w.logs.size()], [0, 1])
	w = _night(DARK)
	w.player.take_log(w.carry())
	thief = _add(w, "thief", Vector2(8.0, 0.0))
	_play(w, 1)
	_expect(out, "a thief snatches the log the player carries", [w.player.carrying, thief.carrying], [false, true])
	_expect(out, "touching a thief does not hurt", w.player.hp, Config.PLAYER.hp)
	return out


static func _berry() -> Array:
	var out := []
	var w = _night(DARK)
	w.player.hp = 3 * HEART
	w.berries.append(w.player.pos)
	var told := _play(w, 1)
	_expect(out, "a hurt player eats the berry and heals", [w.player.hp, w.berries.size()], [3 * HEART + Config.BERRY.heal, 0])
	_expect(out, "eating a berry is told as healed", told.has("healed"), true)
	w = _night(DARK)
	w.berries.append(w.player.pos)
	_play(w, 1)
	_expect(out, "at full health the berry stays", w.berries.size(), 1)
	return out


static func _upgrades() -> Array:
	var out := []
	var w = World.new(1)
	w.offer = ["sturdy"]
	_play(w, 1, "pick_1")
	_expect(out, "sturdy raises max hp and heals by as much", [w.max_hp(), w.player.hp], [Config.PLAYER.hp + HEART, Config.PLAYER.hp + HEART])
	w = _night(DARK, ["thorns"])
	w.next_thorn = NEVER # only the blow back, not the prickling (that has its own scene)
	var slime = _add(w, "slime", Vector2(8.0, 0.0))
	_play(w, 1)
	_expect(out, "with thorns the enemy that hurts you is hurt too", [w.player.hp, slime.hp], [Config.PLAYER.hp - HEART, Config.ENEMY_TYPES.slime.hp - HEART])
	for wide in [false, true]:
		w = _night(DARK, ["wide_swing"] if wide else [])
		_add(w, "slime", NEAR)
		var beside = _add(w, "slime", Vector2(-4.0, -18.0)) # a little behind the side: its body is clear of the usual arc
		_play(w, SWING, "attack")
		_expect(out, "a swing reaches an enemy at its side only with wide swing (%s)" % wide, beside.hp, Config.ENEMY_TYPES.slime.hp - (HEART if wide else 0))
	for at in [LIT, DARK]:
		w = _night(at, ["fire_blade"])
		slime = _add(w, "slime", NEAR)
		_play(w, SWING, "attack")
		_expect(out, "the fire blade adds a heart's worth of damage only in the light (%s)" % ("lit" if at == LIT else "dark"), slime.hp, Config.ENEMY_TYPES.slime.hp - (2 * HEART if at == LIT else HEART))
	return out


static func _levels() -> Array:
	var out := []
	var w = _night(DARK, ["ember_ring"])
	_expect(out, "an upgrade starts at level 1", [w.level("ember_ring"), w.mod("ember_radius", 0.0)], [1, Config.UPGRADES.ember_ring.ember_radius])
	w.picks.append("ember_ring")
	_expect(out, "taken again it is level 2, with its level-2 numbers", [w.level("ember_ring"), w.mod("ember_radius", 0.0)], [2, Config.UPGRADES.ember_ring.levels[0].ember_radius])
	w = World.new(1)
	w.picks = ["quick_hands", "ember_ring", "ember_ring", "ember_ring"]
	for i in 50:
		w._offer()
		_expect(out, "a maxed upgrade or one without levels is not offered again", w.offer.has("quick_hands") or w.offer.has("ember_ring"), false)
	w = World.new(1)
	w.picks = ["slow_burn"]
	var seen := false
	for i in 100:
		w._offer()
		seen = seen or w.offer.has("slow_burn")
	_expect(out, "an upgrade with a next level can be offered again", seen, true)
	w = World.new(1)
	w.picks = ["sturdy"]
	w.player.hp = 3 * HEART
	w.offer = ["sturdy"]
	_play(w, 1, "pick_1")
	_expect(out, "sturdy at level 2 adds one more heart's worth of max hp and heals by it", [w.max_hp(), w.player.hp], [Config.PLAYER.hp + 2 * HEART, 4 * HEART])
	return out


static func _new_upgrades() -> Array:
	var out := []
	# dash
	for has in [false, true]:
		var w = _night(DARK, ["dash"] if has else [])
		var from: Vector2 = w.player.pos
		_play(w, 1, "dash", "right")
		_play(w, 9, "", "right")
		var walked: float = Config.PLAYER.speed * Config.STEP * 10.0
		_expect(out, "the dash key dashes only with the dash upgrade (%s)" % has, w.player.pos.x - from.x > walked + 10.0, has)
	var w = _night(DARK, ["dash"])
	_play(w, 1, "dash", "right")
	_add(w, "slime", Vector2(4.0, 0.0))
	_play(w, 1)
	_expect(out, "nothing hurts you while you dash", w.player.hp, Config.PLAYER.hp)
	_play(w, int(Config.PLAYER.dash_time / Config.STEP) + 2)
	_play(w, 1, "dash", "left")
	_expect(out, "the dash has to wait before it comes again", w.player.dash_t > 0.0, false)
	# the woodcutter throws a log instead (Config.THROW): only one he holds, it hurts the first enemy and falls there,
	# goes straight on the fire, or falls at the end of its range; the thorn dash adds to it
	var R: Dictionary = Config.THROW
	var quick = _night(DARK, ["dash"], "woodcutter")
	_expect(out, "the woodcutter throws from the first; his dash card throws sooner",
		[_night(DARK, [], "woodcutter").dash_every(), quick.dash_every(), World.upgrade_row("dash", "woodcutter").name], [World.character_stats("woodcutter").dash_every, World.upgrade("dash", 1, "woodcutter").dash_every, "빠른 던지기"])
	_expect(out, "the knight has no dash without the card", _night(DARK).dash_every(), 0.0)
	w = _night(DARK, [], "woodcutter")
	_play(w, 1, "dash", "right")
	_expect(out, "holding nothing, the throw does nothing and waits for nothing", [w.thrown.size(), w.player.dash_wait, w.player.dash_t], [0, 0.0, 0.0])
	w.player.take_log(w.carry())
	var stood: Vector2 = w.player.pos
	var threw := _play(w, 1, "dash", "right")
	_expect(out, "the dash key throws the log he holds", [w.player.held, w.player.carrying, w.thrown.size(), threw.has("threw"), w.player.dash_t], [0, false, 1, true, 0.0])
	_play(w, roundi(R.range / R.speed / Config.STEP) + 2)
	_expect(out, "a throw that hits nothing falls at the end of its range", [w.thrown.size(), w.logs.size(), snappedf(w.logs[0].x - stood.x, 0.5) >= R.range - 1.0], [0, 1, true])
	for thorny in [false, true]:
		var h = _night(DARK, ["dash", "thorns"] + (["bramble"] if thorny else []), "woodcutter")
		h.next_thorn = NEVER
		h.player.take_log(h.carry())
		var near = _still(_add(h, "big_slime", Vector2(40.0, 0.0)))
		var far = _still(_add(h, "big_slime", Vector2(70.0, 0.0)))
		_play(h, 1, "dash", "right")
		_play(h, roundi(R.range / R.speed / Config.STEP) + 2)
		var dmg: int = R.damage + (World.upgrade("bramble", 1, "woodcutter").dash_damage if thorny else 0)
		_expect(out, "a thrown log %s hurts the first enemy %d and falls there, the one behind not" % ["with thorny logs" if thorny else "", dmg],
			[near.full_hp - near.hp, far.hp, h.logs.size(), h.logs.size() > 0 and h.logs[0].x < far.pos.x], [dmg, far.full_hp, 1, true])
	var f = _night(Vector2(-60.0, 0.0), ["dash"], "woodcutter")
	f.fuel = 10.0
	f.player.take_log(f.carry())
	var score: int = f.score
	var fed := []
	_play(f, 1, "dash", "right")
	for i in roundi(R.range / R.speed / Config.STEP) + 2:
		fed.append_array(_play(f, 1))
	var C: Dictionary = World.character_stats("woodcutter")
	_expect(out, "a log thrown at the torch goes straight on the fire: its fuel (less a moment's burning), score, told, and nothing falls",
		[f.fuel - 10.0 > Config.TORCH.log_fuel + C.log_bonus - 2.0, f.score - score, fed.count("fed"), f.logs.size(), f.thrown.size()], [true, Config.SCORE.log, 1, 0, 0])
	_expect(out, "the woodcutter walks slower than the knight", World.character_stats("woodcutter").speed < Config.PLAYER.speed, true)
	# the mage blinks: at once blink pixels on, unhurt a moment, and it has to wait as a dash does
	var M: Dictionary = World.character_stats("mage")
	w = _night(DARK, ["dash"], "mage")
	stood = w.player.pos
	var blinked := _play(w, 1, "dash", "right")
	_expect(out, "the mage's dash key blinks: blink pixels on in one step, told, no run", [snappedf(w.player.pos.x - stood.x, 0.01), blinked.has("blink"), w.player.dash_t],
		[snappedf(M.blink + M.speed * Config.STEP, 0.01), true, 0.0])
	_add(w, "slime", Vector2(4.0, 0.0))
	_play(w, 1)
	_expect(out, "nothing hurts the mage just after a blink", w.player.hp, M.hp)
	stood = w.player.pos
	_play(w, 1, "dash", "left")
	_expect(out, "the blink has to wait before it comes again", w.player.pos.x > stood.x - M.blink * 0.5, true)
	w = _night(DARK, ["dash"], "mage")
	w.player.pos = Vector2(w.field.end.x - 10.0, w.player.pos.y)
	_play(w, 1, "dash", "right")
	_expect(out, "a blink never leaves the field", w.field.has_point(w.player.pos) or w.player.pos.x == w.field.end.x, true)
	_expect(out, "the mage's dash card reads as the blink", World.upgrade_row("dash", "mage").name, "순간이동")
	# spin, as the woodcutter has it: every few chops go all the way round
	var every: int = World.upgrade("spin", 1, "woodcutter").spin_every
	w = _night(DARK, ["spin"], "woodcutter")
	var ahead = _add(w, "slime", NEAR) # nearer, so the swing aims at it
	var behind = _add(w, "slime", -NEAR * 1.25)
	for e in [ahead, behind]:
		e.hp = 99
		e.T = e.T.duplicate()
		e.T.speed = 0.0
		e.T.heavy = 0.0
	for i in every:
		_play(w, roundi(w.stat("attack_time") / Config.STEP) + 4, "attack")
		_expect(out, "the woodcutter's spin: only every %dth chop goes all the way round (chop %d)" % [every, i + 1], behind.hp < 99, i + 1 == every)
	# spin, as the knight has it: the combo's finisher goes all the way round and cuts deeper; at level 2 it reaches
	# further. Without it the finisher misses what stands right behind the keeper.
	var back := Vector2(-16.0, 0.0)
	var past := Vector2(-(Config.PLAYER.reach + Config.COMBO.blows[2].reach + Config.ENEMY_TYPES.big_slime.radius - Config.COMBO.blows[2].step + 2.0), 0.0) # past its reach behind, after it steps forward
	var spun := []
	for picks in [[], ["spin"], ["spin", "spin"]]:
		spun.append([_strike_with(_night(DARK, picks), 2, back)[0], _strike_with(_night(DARK, picks), 2, past)[0], _strike_with(_night(DARK, picks), 0, back)[0]])
	var fin: int = Config.PLAYER.damage + Config.COMBO.blows[2].damage
	_expect(out, "the knight's spin: the finisher goes round for 10 more (and further at level 2); the first cut is as it was",
		spun, [[0, 0, 0], [fin + 10, 0, 0], [fin + 10, fin + 10, 0]])
	# spark
	for at in [LIT, DARK]:
		w = _night(Vector2(0.0, 60.0), ["spark"])
		var e = Enemy.new("big_slime", Config.TORCH.pos + at)
		e.T = e.T.duplicate()
		e.T.speed = 0.0
		w.enemies.append(e)
		var told := _play(w, 60)
		_expect(out, "the torch shoots a spark only at an enemy in its light (%s)" % ("lit" if at == LIT else "dark"), [told.has("shot"), e.hp < e.T.hp], [at == LIT, at == LIT])
	# vampire
	w = _night(DARK, ["vampire"])
	w.player.hp = 3 * HEART
	var healed := false
	for i in Config.UPGRADES.vampire.vamp_kills:
		_expect(out, "the vampire blade heals only on its %dth kill" % Config.UPGRADES.vampire.vamp_kills, w.player.hp, 3 * HEART)
		var bat = _add(w, "bat", NEAR)
		bat.T = bat.T.duplicate()
		bat.T.speed = 0.0
		healed = _play(w, SWING + 10, "attack").has("healed")
	_expect(out, "the vampire blade heals after enough sword kills, and says so", [w.player.hp, healed], [4 * HEART, true])
	# the kills it wants grow with the night: vamp_kills up to night vamp_from, vamp_grow times as many each night
	# after it; no rest
	var V: Dictionary = Config.UPGRADES.vampire
	_expect(out, "the vampire blade wants vamp_kills on the first night", w.vamp_need(), V.vamp_kills)
	w.night = V.vamp_from
	_expect(out, "and up to night vamp_from", w.vamp_need(), V.vamp_kills)
	w.night = 10
	var need: int = roundi(V.vamp_kills * pow(V.vamp_grow, 10 - V.vamp_from))
	_expect(out, "and vamp_grow times as many on each night after (night 10)", [w.vamp_need(), need > V.vamp_kills * 3], [need, true])
	w.night = 9
	_expect(out, "one night less wants fewer", w.vamp_need() < need, true)
	w.night = 10
	w.player.hp = 3 * HEART
	w.blade_kills = 0
	w.time = 0.0 # each run of kills below fits in one night
	w.fuel = 1.0e6 # and the torch outlasts them all
	for i in need:
		_expect(out, "on night 10 it heals only on its %dth kill" % need, w.player.hp, 3 * HEART)
		var bat = _add(w, "bat", NEAR)
		bat.T = bat.T.duplicate()
		bat.T.speed = 0.0
		_play(w, SWING + 10, "attack")
	_expect(out, "on night 10 it heals after %d sword kills" % need, w.player.hp, 4 * HEART)
	w.time = 0.0
	for i in need: # straight after a heal: kills count at once, there is no rest
		var bat = _add(w, "bat", NEAR)
		bat.T = bat.T.duplicate()
		bat.T.speed = 0.0
		_play(w, SWING + 10, "attack")
	_expect(out, "right after a heal the next kills count at once (no rest)", w.player.hp, 5 * HEART)
	w.player.hp = w.max_hp()
	w.blade_kills = 0
	w.time = 0.0
	for i in need + 3:
		var bat = _add(w, "bat", NEAR)
		bat.T = bat.T.duplicate()
		bat.T.speed = 0.0
		_play(w, SWING + 10, "attack")
	_expect(out, "kills at full health are kept for one heal, no more", w.blade_kills, need)
	w.night = 1
	w.picks = ["vampire", "vampire"]
	var second: int = World.upgrade("vampire", 2).vamp_kills
	_expect(out, "at level 2 it wants fewer kills, growing by the same share", [w.vamp_need(), second < V.vamp_kills], [second, true])
	w.night = 10
	_expect(out, "(level 2, night 10)", w.vamp_need(), roundi(second * pow(V.vamp_grow, 10 - V.vamp_from)))
	w.night = 1
	w.picks = []
	_expect(out, "without the blade it wants nothing", w.vamp_need(), 0)
	# big torch
	w = _night(DARK, ["big_torch"])
	w.fuel = Config.TORCH.max_fuel
	w.player.take_log(w.carry())
	w.player.pos = Config.TORCH.pos
	_play(w, 1)
	_expect(out, "a big torch takes fuel past the usual full tank", w.fuel > Config.TORCH.max_fuel, true)
	return out


## An enemy that stays where it is put.
static func _still(e):
	e.T = e.T.duplicate()
	e.T.speed = 0.0
	e.T.heavy = 0.0
	return e


## What the upgrade rebalance asks of the ember ring, bright fire, thorn cloak and big torch.
static func _rebalanced() -> Array:
	var out := []
	var er: Dictionary = Config.UPGRADES.ember_ring
	# ember ring: scorches down to a heart's worth (ember_damage), never kills, once every ember_every
	var w = _night(Vector2(0.0, 60.0), ["ember_ring"])
	var big = _still(Enemy.new("big_slime", Config.TORCH.pos + Vector2(20.0, 0.0)))
	var slime = _still(Enemy.new("slime", Config.TORCH.pos + Vector2(-20.0, 0.0)))
	w.enemies.append_array([big, slime])
	w.fuel = 1.0e6 # the big slime smothers the torch the whole time; keep it lit
	_play(w, 1)
	_expect(out, "the ember ring scorches what is beside the torch", [big.hp, slime.hp], [Config.ENEMY_TYPES.big_slime.hp - HEART, HEART])
	_play(w, int(er.ember_every / Config.STEP) - 2)
	_expect(out, "the ember ring waits ember_every before it scorches again", big.hp, Config.ENEMY_TYPES.big_slime.hp - HEART)
	_play(w, int(10.0 / Config.STEP))
	_expect(out, "the ember ring never kills: the last point is left to you", [big.hp, slime.hp, big.dead or slime.dead, w.score, w.phase], [HEART, HEART, false, 0, "night"])
	# ember ring: smotherers at the torch smother less
	for has in [false, true]:
		w = _night(DARK, ["ember_ring"] if has else [])
		w.next_ember = NEVER
		w.enemies.append(Enemy.new("slime", Config.TORCH.pos + Vector2(19.0, 0.0)))
		var before: float = w.fuel
		_play(w, 1)
		var want: float = (Config.NIGHTS[0].burn + Config.TORCH.smother * (er.smother_mult if has else 1.0)) * Config.STEP
		_expect(out, "a slime at the torch smothers less with the ember ring (%s)" % has, is_equal_approx(before - w.fuel, want), true)
	# bright fire: faster on foot in the light, the usual speed outside it
	for at in [LIT, DARK]:
		for has in [false, true]:
			w = _night(at, ["bright"] if has else [])
			var from: Vector2 = w.player.pos
			_play(w, 10, "", "up")
			var want: float = Config.PLAYER.speed * Config.STEP * 10.0 * (Config.UPGRADES.bright.lit_speed_mult if has and at == LIT else 1.0)
			_expect(out, "bright fire speeds you up only in the light (%s, %s)" % ["lit" if at == LIT else "dark", has], is_equal_approx(from.y - w.player.pos.y, want), true)
	# thorn cloak: an enemy pressed up against you, not touching, is pricked every thorn_every
	var th: Dictionary = Config.UPGRADES.thorns
	for has in [false, true]:
		w = _night(DARK, ["thorns"] if has else [])
		var gap: float = Config.ENEMY_TYPES.slime.radius + Config.PLAYER.radius + th.thorn_reach * 0.5
		slime = _still(_add(w, "slime", Vector2(gap, 0.0)))
		slime.hp = 99 * HEART
		_play(w, 1)
		_expect(out, "the thorn cloak pricks an enemy close by without being hit (%s)" % has, [slime.hp, w.player.hp], [(98 if has else 99) * HEART, Config.PLAYER.hp])
		_play(w, int(th.thorn_every / Config.STEP) - 2)
		_expect(out, "the thorn cloak waits thorn_every before it pricks again (%s)" % has, slime.hp, (98 if has else 99) * HEART)
		_play(w, 3)
		_expect(out, "the thorn cloak pricks again after thorn_every (%s)" % has, slime.hp, (97 if has else 99) * HEART)
	w = _night(DARK, ["thorns"])
	slime = _still(_add(w, "slime", Vector2(Config.ENEMY_TYPES.slime.radius + Config.PLAYER.radius + th.thorn_reach + 2.0, 0.0)))
	_play(w, 1)
	_expect(out, "the thorn cloak does not reach an enemy farther off", slime.hp, Config.ENEMY_TYPES.slime.hp)
	# big torch: dawn tops it up in proportion to the tank
	for picks in [[], ["big_torch"], ["big_torch", "big_torch"]]:
		w = _night(DARK, picks)
		w.fuel = 1.0
		w.time = Config.NIGHT.length - Config.STEP * 0.5
		_play(w, 1)
		var want: float = Config.TORCH.start_fuel * w.max_fuel() / Config.TORCH.max_fuel
		_expect(out, "dawn tops the torch up to its share of the tank (big torch level %d)" % picks.size(), [is_equal_approx(w.fuel, want), w.fuel > Config.TORCH.start_fuel], [true, not picks.is_empty()])
	return out


## The dark is where bats hunt: out of the torch's light they fly faster, in it they keep their speed (and the warm
## glow still slows them there). A kind without dark_speed_mult, a slime, is the same speed in both.
static func _dark() -> Array:
	var out := []
	var steps := 10
	for kind in ["bat", "slime"]:
		var T: Dictionary = Config.ENEMY_TYPES[kind]
		for at in [LIT, DARK]:
			for glow in [false, true]:
				var w = _night(at, ["warm_glow"] if glow else [])
				# a bat starts beside the player, a slime where the player stands (and walks off to the torch)
				var e = _add(w, kind, Vector2(20.0, 0.0) if kind == "bat" else Vector2.ZERO)
				w.player.pos += Vector2(0.0, 40.0) if kind == "slime" else Vector2.ZERO
				var from: Vector2 = e.pos
				var lit: bool = at == LIT
				_expect(out, "the %s starts %s the light" % [kind, "in" if lit else "out of"], w.in_light(from), lit)
				_play(w, steps)
				var mult: float = (Config.UPGRADES.warm_glow.glow_slow if glow else 1.0) if lit else T.get("dark_speed_mult", 1.0)
				_expect(out, "a %s's speed %s the light (warm glow %s)" % [kind, "in" if lit else "out of", glow], snappedf(from.distance_to(e.pos), 0.001), snappedf(T.speed * mult * Config.STEP * steps, 0.001))
	_expect(out, "bats are faster in the dark", Config.ENEMY_TYPES.bat.get("dark_speed_mult", 1.0) > 1.0, true)
	return out


static func _bosses() -> Array:
	var out := []
	var every: int = Config.BOSS.every
	for night in [every - 1, every, every * 2]:
		var w = _night(DARK)
		w.night = night
		w._plan_night()
		w.time = Config.NIGHT.length * Config.BOSS.at - Config.STEP * 0.5
		var told := _play(w, 1)
		var bosses: Array = w.enemies.filter(func(e): return e.T.get("boss", false)).map(func(e): return e.kind)
		var want: Array = [] if night % every != 0 else [w.boss_order[(night / every - 1) % w.boss_order.size()]]
		_expect(out, "night %d brings its boss partway through, and says so" % night, [bosses, told.has("boss")], [want, not want.is_empty()])
	var w = _night(DARK)
	var king = _add(w, "slime_king", Vector2(60.0, 0.0))
	_play(w, int(Config.ENEMY_TYPES.slime_king.summon.every / Config.STEP) + 1)
	_expect(out, "a boss calls its kind every so often", w.enemies.filter(func(e): return e.kind == "slime").size(), Config.ENEMY_TYPES.slime_king.summon.count)
	w = _night(DARK)
	king = _add(w, "slime_king", Vector2(22.0, 0.0))
	king.T = king.T.duplicate()
	king.T.speed = 0.0
	_play(w, SWING + 10, "attack") # the whole swing, so the next press starts another
	_expect(out, "a heavy boss is barely knocked back", king.knock.length() < Config.ENEMY.knock * 0.5, true)
	king.hp = 1
	w.score = 0
	_play(w, SWING + 20, "attack")
	_expect(out, "the slime king breaks into two big slimes and scores its own worth", [w.enemies.filter(func(e): return e.kind == "big_slime").size(), w.score], [2, Config.ENEMY_TYPES.slime_king.score])
	return out


## Boss patterns, each warned before it strikes. The slime king marks where you stand, crouches, flies, and hurts you
## on landing only if you stayed in the shock; it does not leap at you from far off. The shade lord circles outside the
## light, where blows pass through it, rushes the torch after warning, can be cut there, and goes back out. And a
## boss's coming is told BOSS.warn seconds ahead, from the edge where it then comes.
static func _patterns() -> Array:
	var out := []
	var K: Dictionary = Config.ENEMY_TYPES.slime_king
	var L: Dictionary = K.leap
	var airborne := int(round((L.warn + L.air) / Config.STEP))
	for flee in [false, true]:
		var w = _night(DARK + Vector2(0.0, 40.0))
		w.fuel = 1.0e6
		var king = _add(w, "slime_king", Vector2(-L.range * 0.6, 0.0))
		king.move_t = 0.0
		var mark: Vector2 = w.player.pos
		var told := _play(w, 1)
		_expect(out, "the slime king marks where you stand and says so (flee %s)" % flee, [king.move, king.move_to, told.has("warn")], ["warn", mark, true])
		var took_off: Vector2 = king.pos
		_play(w, airborne - 2, "", "up" if flee else "")
		_expect(out, "the slime king is still up and has hurt no one just before it lands (flee %s)" % flee, [king.move, w.player.hp], ["air", Config.PLAYER.hp])
		_expect(out, "the slime king does not touch you while in the air (flee %s)" % flee, king.touches(w.player), false)
		told = _play(w, 3, "", "up" if flee else "")
		_expect(out, "the slime king lands on the mark and says so (flee %s)" % flee, [king.move, king.pos, told.has("landed"), king.pos != took_off], ["", mark, true, true])
		_expect(out, "the landing hurts you only if you stayed in the shock (flee %s)" % flee, w.player.hp, Config.PLAYER.hp - (0 if flee else HEART))
		_expect(out, "fleeing gets you out of the shock in time", (not flee) or w.player.pos.distance_to(mark) > L.shock + Config.PLAYER.radius, true)
		told = _play(w, int(L.every / Config.STEP) - 5)
		_expect(out, "the slime king waits leap.every before it leaps again (flee %s)" % flee, told.has("warn"), false)
	var w = _night(DARK + Vector2(0.0, 40.0))
	var king = _add(w, "slime_king", Vector2(-(L.range + 20.0), 0.0))
	king.move_t = 0.0
	_play(w, 10)
	_expect(out, "the slime king does not leap at you from out of range", king.move, "")
	# guarding the torch: the king's mark is pushed out so it never lands on the torch
	var keep: float = Config.TORCH.reach + K.radius + L.torch_gap
	for guard in [Vector2(0.0, 10.0), Vector2.ZERO]:
		w = _night(guard)
		w.fuel = 1.0e6
		king = _add(w, "slime_king", Vector2(-80.0, 0.0) - guard)
		king.move_t = 0.0
		_play(w, 1)
		_expect(out, "a king leaping at a player by the torch marks a spot torch_gap past smothering (guard %s)" % guard, snappedf(king.move_to.distance_to(Config.TORCH.pos), 0.01), snappedf(keep, 0.01))
		_play(w, airborne + 2)
		_expect(out, "the king lands off the torch, not smothering it (guard %s)" % guard, [king.move, king.at_torch], ["", false])
	w = _night(Vector2(0.0, keep + 30.0))
	w.fuel = 1.0e6
	king = _add(w, "slime_king", Vector2(-60.0, 0.0))
	king.move_t = 0.0
	var mark_far: Vector2 = w.player.pos
	_play(w, 1)
	_expect(out, "away from the torch the king still marks exactly where you stand", king.move_to, mark_far)
	_expect(out, "a slime king at the torch smothers less than two slimes (it cannot end the night in seconds)", K.smother < 2.0 * Config.ENEMY_TYPES.slime.get("smother", 1.0), true)
	# shade lord: circles in the dark, blows pass through it there
	var SL: Dictionary = Config.ENEMY_TYPES.shade_lord
	var R: Dictionary = SL.lunge
	w = _night(Vector2(0.0, 40.0))
	w.fuel = 50.0
	var lord = Enemy.new("shade_lord", Config.TORCH.pos + Vector2(150.0, 0.0))
	w.enemies.append(lord)
	lord.summon_t = NEVER
	lord.split_t = NEVER # this scene is about the rush; _split is about the decoys
	lord.move_t = R.every
	var lit_steps := 0
	var start_angle: float = (lord.pos - Config.TORCH.pos).angle()
	var told := []
	for i in int((R.every - 0.5) / Config.STEP):
		told += _play(w, 1)
		lit_steps += 1 if w.in_light(lord.pos) else 0
	var ring: float = w.light_radius() + R.ring + SL.radius
	_expect(out, "the shade lord keeps out of the light while it circles", [lit_steps, lord.at_torch, told.has("warn")], [0, false, false])
	_expect(out, "the shade lord circles the light at its ring", absf(lord.pos.distance_to(Config.TORCH.pos) - ring) < 3.0, true)
	_expect(out, "the shade lord goes round the torch", absf(angle_difference(start_angle, (lord.pos - Config.TORCH.pos).angle())) > 0.5, true)
	lord.hp = SL.hp
	_damage_once(w, lord)
	_expect(out, "blows pass through the shade lord while it circles in the dark", lord.hp, SL.hp)
	# it warns, stops, then rushes the torch
	var told2 := _play(w, int(0.5 / Config.STEP) + 2)
	var at_warn: Vector2 = lord.pos
	_expect(out, "the shade lord warns before it rushes, at the torch", [told2.has("warn"), lord.move, lord.move_to], [true, "warn", Config.TORCH.pos])
	_play(w, int(R.warn / Config.STEP) - 3)
	_expect(out, "the shade lord stands still while it warns", [lord.move, lord.pos.distance_to(at_warn) < 0.01], ["warn", true])
	_play(w, int(ring / R.speed / Config.STEP) + 10)
	_expect(out, "the shade lord rushes to the torch and stays there smothering it, in the light", [lord.move, lord.at_torch, w.in_light(lord.pos)], ["stay", true, true])
	_damage_once(w, lord)
	_expect(out, "at the torch the shade lord can be cut", lord.hp, SL.hp - HEART)
	_play(w, int(R.stay / Config.STEP) + int(3.0 / Config.STEP))
	_expect(out, "after staying a while the shade lord goes back out into the dark", [lord.move, lord.at_torch, w.in_light(lord.pos)], ["", false, false])
	# a boss's coming is told ahead, from the edge it comes from
	w = _night(DARK)
	w.night = Config.BOSS.every
	w._plan_night()
	w.time = Config.NIGHT.length * Config.BOSS.at - Config.BOSS.warn - Config.STEP * 0.5
	told = []
	var coming_at = null
	for i in 1:
		w.step(InputFrame.new())
		for ev in w.events:
			told.append(ev.kind)
			if ev.kind == "boss_coming":
				coming_at = ev.pos
	_expect(out, "a boss's coming is told BOSS.warn seconds ahead, before it comes", [told.has("boss_coming"), told.has("boss"), w.bosses_coming().map(func(b): return b.from) == [coming_at] and coming_at != null], [true, false, true])
	told = _play(w, int(Config.BOSS.warn / Config.STEP) - 2)
	_expect(out, "the boss does not come during its warning", told.has("boss"), false)
	told = _play(w, 3)
	var bosses: Array = w.enemies.filter(func(e): return e.T.get("boss", false))
	_expect(out, "the boss comes where its coming pointed", [told.has("boss"), bosses.size(), bosses.size() > 0 and coming_at != null and bosses[0].pos.distance_to(coming_at) < 2.0, w.bosses_due], [true, 1, true, []])
	return out


## Bosses come every BOSS.every nights, more of them later (BOSS.counts), the kinds taking turns night to night and
## mixed on a night with several. Each comes BOSS.apart after the one before, each with its own warning from its own
## edge. The first boss nights' bosses are gentler (BOSS.strength: hp and summons) and later ones stronger, but a kill
## is worth its row's score all the same. The screen stacks a bar for each boss on the field, and not for decoys.
static func _boss_nights() -> Array:
	var out := []
	var every: int = Config.BOSS.every
	var kinds: Array = ["boar_chief", "slime_king", "shade_lord"] # this run's order, as its first boss dusk might draw it
	for night in range(1, 25):
		var w = _night(DARK)
		w.night = night
		w.boss_order = kinds
		var want := 0
		if night % every == 0:
			for r in Config.BOSS.counts:
				if night >= r.from:
					want = r.count
		var got: Array = w.boss_kinds()
		_expect(out, "night %d brings %d bosses" % [night, want], got.size(), want)
		if want > 0:
			_expect(out, "night %d's first boss takes its turn in the run's order" % night, got[0], kinds[(night / every - 1) % kinds.size()])
		if want > 1:
			_expect(out, "night %d's bosses are all different kinds" % night, got.all(func(k): return got.count(k) == 1), true)
	_expect(out, "bosses come every third night, one at first, two from night 12, three from night 21", [Config.BOSS.every, Config.BOSS.counts.map(func(r): return [r.from, r.count])], [3, [[3, 1], [12, 2], [21, 3]]])
	# a night with several: each warned and coming in turn, apart
	var w = _night(DARK)
	w.night = 12
	w.player.hp = 1000
	w.fuel = 1.0e6
	w._plan_night()
	var at: float = Config.NIGHT.length * Config.BOSS.at
	w.time = at - Config.BOSS.warn - 1.0
	var seen := [] # [kind of event, enemy, night time, pos]
	for i in int((Config.BOSS.warn + Config.BOSS.apart + 2.0) / Config.STEP):
		w.step(InputFrame.new())
		for ev in w.events:
			if ev.kind in ["boss_coming", "boss"]:
				seen.append([ev.kind, ev.enemy, snappedf(w.time, 0.1), ev.pos])
	var a: Array = w.boss_kinds() + ["", ""] # (the count is checked above: past it, this scene fails, not errors)
	_expect(out, "two bosses are each warned BOSS.warn ahead and come BOSS.apart apart, in turn", seen.map(func(x): return [x[0], x[1], x[2]]),
		[["boss_coming", a[0], snappedf(at - Config.BOSS.warn, 0.1)], ["boss", a[0], snappedf(at, 0.1)],
		["boss_coming", a[1], snappedf(at + Config.BOSS.apart - Config.BOSS.warn, 0.1)], ["boss", a[1], snappedf(at + Config.BOSS.apart, 0.1)]])
	if seen.size() == 4:
		_expect(out, "each boss comes where its own warning pointed", [seen[1][3] == seen[0][3], seen[3][3] == seen[2][3]], [true, true])
	var list: Array = Painter.bosses(w)
	_expect(out, "the screen has a bar for each boss on the field", list.size(), 2)
	var b0: Rect2 = Painter.boss_bar(0)
	var b1: Rect2 = Painter.boss_bar(1)
	_expect(out, "the second boss's bar stacks over the first, their panels apart", [b1.position.y < b0.position.y, not b1.grow(2.0).intersects(b0.grow(2.0))], [true, true])
	# strength: gentle at first, stronger later; the score stays the row's
	var K: Dictionary = Config.ENEMY_TYPES.slime_king
	var S: Dictionary = Config.BOSS.strength
	var hp_on := {}
	for night in [every, every * 5]:
		w = _night(DARK)
		w.night = night
		var king = w._boss("slime_king", w.player.pos + Vector2(60.0, 0.0))
		hp_on[night] = [king.full_hp, king.hp, king.summons, king.splits]
	var gentle: float = S.first * S.opens.slime_king
	_expect(out, "the first boss night's king is gentle: hp, summons and what it breaks into multiplied by strength.first (and its opens)", hp_on[every], [Enemy.scaled_hp(K.hp, gentle), Enemy.scaled_hp(K.hp, gentle), maxi(1, roundi(K.summon.count * gentle)), maxi(1, roundi(K.split_count * gentle))])
	_expect(out, "a later boss night's king is stronger", hp_on[every * 5][0] > hp_on[every][0], true)
	w = _night(DARK)
	w.night = every * 30
	_expect(out, "boss strength stops at strength.most", w.boss_strength("slime_king"), S.most)
	for kind in Config.BOSS.kinds:
		var B: Dictionary = Config.ENEMY_TYPES[kind]
		w = _night(DARK)
		w.night = every
		var opener = w._boss(kind, w.player.pos + Vector2(60.0, 0.0))
		_expect(out, "%s opening a run is strength.first times its own opens strong: hp, summons" % kind, [opener.full_hp, opener.summons],
			[Enemy.scaled_hp(B.hp, S.first * S.opens[kind]), maxi(1, roundi(B.summon.count * S.first * S.opens[kind]))])
		w.night = every * 2
		_expect(out, "%s on the second boss night is as strong as any boss is then: opens is for the first only" % kind, snappedf(w.boss_strength(kind), 0.001), snappedf(S.first + S.grow, 0.001))
	w = _night(DARK)
	w.night = every
	var king = w._boss("slime_king", w.player.pos + Vector2(22.0, 0.0))
	w.enemies.append(king)
	king.summon_t = NEVER
	king.hp = 1
	w.score = 0
	_play(w, SWING + 20, "attack")
	_expect(out, "a gentle king still scores its row's worth, and breaks into as many as it was made to", [king.dead, w.score, w.enemies.filter(func(e): return e.kind == K.splits_into).size()], [true, K.score, maxi(1, roundi(K.split_count * S.first))])
	return out


## The slime king's run of hops: every leap.hops.each-th leap is hops.count short hops instead, each marked and warned
## before it lands (hops.warn), at most hops.reach toward where you stand then, hurting you only if you stayed in its
## smaller shock. You can flee them all; standing still, one lands on you. Then it walks and waits leap.every.
static func _hops() -> Array:
	var out := []
	var L: Dictionary = Config.ENEMY_TYPES.slime_king.leap
	var H: Dictionary = L.hops
	var one := int(round((H.warn + H.air) / Config.STEP))
	for flee in [false, true]:
		var w = _night(Vector2.ZERO)
		w.fuel = 1.0e6
		w.player.pos = Vector2(330.0, 40.0)
		var king = _add(w, "slime_king", Vector2(-80.0, 0.0))
		king.summon_t = NEVER
		king.move_t = 0.0
		king.leaps = H.each - 1
		var told := []
		var marks := []
		var lands := []
		for i in (one + 2) * H.count + 3:
			var f := InputFrame.new()
			if flee:
				f.held["down"] = true
			var from: Vector2 = king.pos
			w.step(f)
			for ev in w.events:
				told.append(ev.kind)
				if ev.kind == "warn":
					marks.append([i, ev.at, from])
				if ev.kind == "landed":
					lands.append([i, ev.pos])
		_expect(out, "the king hops hops.count times, each warned before it lands (flee %s)" % flee, [told.count("warn"), told.count("landed")], [H.count, H.count])
		var apart := true
		var near := true
		for j in mini(marks.size(), lands.size()):
			apart = apart and absi(lands[j][0] - marks[j][0] - one) <= 2 and lands[j][1] == marks[j][1]
			near = near and marks[j][1].distance_to(marks[j][2]) <= H.reach + 0.01
		_expect(out, "each hop lands on its mark hops.warn + hops.air after it was marked (flee %s)" % flee, apart, true)
		_expect(out, "each hop goes at most hops.reach (flee %s)" % flee, near, true)
		_expect(out, "standing still a hop lands on you; fleeing, none does (flee %s)" % flee, w.player.hp, Config.PLAYER.hp - (0 if flee else HEART))
		_expect(out, "after its hops the king walks again (flee %s)" % flee, [king.move, king.hops_left], ["", 0])
		told = _play(w, int(L.every / Config.STEP) - 5)
		_expect(out, "after its hops the king waits leap.every (flee %s)" % flee, told.has("warn"), false)
	# every each-th leap: the leap before is a single one, and the one after
	var w = _night(Vector2(0.0, 60.0))
	w.fuel = 1.0e6
	var king = _add(w, "slime_king", Vector2(-60.0, 0.0))
	king.summon_t = NEVER
	var runs := []
	for n in H.each + 1:
		king.move_t = 0.0
		king.pos = w.player.pos + Vector2(-60.0, 0.0)
		w.player.invuln = 1.0e6
		var told := _play(w, (one + 2) * H.count + int(L.warn / Config.STEP) + int(L.air / Config.STEP) + 4)
		runs.append(told.count("landed"))
	var want := []
	for n in H.each + 1:
		want.append(H.count if (n + 1) % H.each == 0 else 1)
	_expect(out, "every leap.hops.each-th leap is a run of hops, the others single leaps", runs, want)
	return out


## The shade lord's split: circling, it stops and flickers for split.warn (told, nothing yet), then split.count decoys
## appear round its ring. A decoy hurts no one, smothers nothing, breaks at a blow in the light for no score (in the
## dark blows pass through it as through its lord), rushes the torch together with its lord and fades there, and fades
## after split.life or when its lord dies. The bot does not fight a decoy.
static func _split() -> Array:
	var out := []
	var SL: Dictionary = Config.ENEMY_TYPES.shade_lord
	var S: Dictionary = SL.split
	var w = _night(Vector2(0.0, 40.0))
	w.fuel = 50.0
	var lord = Enemy.new("shade_lord", Config.TORCH.pos + Vector2(110.0, 0.0))
	w.enemies.append(lord)
	lord.summon_t = NEVER
	lord.move_t = 100.0
	_expect(out, "the shade lord first splits split.first after it comes", lord.split_t, S.first)
	lord.split_t = Config.STEP * 0.5
	var told := _play(w, 1)
	var at: Vector2 = lord.pos
	_expect(out, "the shade lord flickers before it splits, and says so", [lord.move, told.has("warn"), w.enemies.size()], ["split", true, 1])
	told = _play(w, int(S.warn / Config.STEP) - 2)
	_expect(out, "it stands still and has no decoys while it flickers", [lord.move, lord.pos.distance_to(at) < 0.01, w.enemies.size(), told.has("decoy")], ["split", true, 1, false])
	told = _play(w, 3)
	var decoys: Array = w.enemies.filter(func(e): return e.decoy)
	_expect(out, "then split.count decoys appear round its ring, and it walks on", [decoys.size(), told.count("decoy"), lord.move, lord.split_t > S.warn], [S.count, S.count, "", true])
	var spread := true
	for d in decoys:
		spread = spread and absf(d.pos.distance_to(Config.TORCH.pos) - lord.pos.distance_to(Config.TORCH.pos)) < 3.0 and d.pos.distance_to(lord.pos) > SL.radius * 3.0
	_expect(out, "the decoys stand on its ring, away from it", spread, true)
	_expect(out, "the decoys rush when it does", decoys.map(func(d): return d.move_t), decoys.map(func(_d): return lord.move_t))
	_expect(out, "only the real one is a boss on the screen's bars", Painter.bosses(w), [lord])
	# a decoy hurts no one and smothers nothing
	var d = decoys[0]
	d.pos = w.player.pos
	var hp: int = w.player.hp
	_play(w, 2)
	_expect(out, "a decoy on the keeper hurts no one", w.player.hp, hp)
	d.pos = Config.TORCH.pos + Vector2(Config.TORCH.reach + SL.radius - 1.0, 0.0)
	var burn_before: float = w.burn_rate()
	told = _play(w, 1)
	_expect(out, "a decoy that reaches the torch fades there, smothering nothing", [d.gone, d.at_torch, told.has("faded"), w.burn_rate() <= burn_before], [true, false, true, true])
	# a blow: in the dark it passes, in the light it breaks the decoy for no score
	var e = decoys[1]
	e.pos = Config.TORCH.pos + DARK
	_damage_once(w, e)
	_expect(out, "in the dark a blow passes through a decoy", [e.gone, e.dead], [false, false])
	e.pos = Config.TORCH.pos + LIT
	w.score = 0
	w.events = []
	_damage_once(w, e)
	_expect(out, "in the light a blow breaks a decoy, for no score and no kill", [e.gone, e.dead, w.score, w.events.map(func(ev): return ev.kind)], [true, false, 0, ["faded"]])
	# they rush the torch together; and they fade with time or with their lord
	w = _night(Vector2(0.0, 40.0))
	w.fuel = 50.0
	lord = Enemy.new("shade_lord", Config.TORCH.pos + Vector2(110.0, 0.0))
	w.enemies.append(lord)
	lord.summon_t = NEVER
	lord.move_t = 3.0
	lord.split_t = 0.0
	_play(w, int(S.warn / Config.STEP) + 3)
	decoys = w.enemies.filter(func(x): return x.decoy)
	var together := true
	for i in int(6.5 / Config.STEP):
		_play(w, 1)
		together = together and decoys.all(func(x): return x.gone or x.move == lord.move or (lord.move == "stay"))
	_expect(out, "the decoys warn and rush the torch with their lord, and fade there", [together, decoys.all(func(x): return x.gone), lord.move], [true, true, "stay"])
	w = _night(Vector2(0.0, 40.0))
	lord = Enemy.new("shade_lord", Config.TORCH.pos + Vector2(110.0, 0.0))
	w.enemies.append(lord)
	lord.summon_t = NEVER
	lord.move_t = 1000.0
	lord.split_t = 0.0
	_play(w, int(S.warn / Config.STEP) + 3)
	_play(w, int(S.life / Config.STEP) - 10)
	_expect(out, "decoys last until split.life", w.enemies.filter(func(x): return x.decoy).size(), S.count)
	_play(w, 12)
	_expect(out, "then they fade", w.enemies.filter(func(x): return x.decoy).size(), 0)
	lord.split_t = 0.0
	_play(w, int(S.warn / Config.STEP) + 3)
	lord.dead = true
	_play(w, 1)
	_expect(out, "decoys fade when their lord dies", w.enemies.filter(func(x): return x.decoy and not x.gone).size(), 0)
	# the bot does not swing at a decoy beside it
	w = _night(LIT)
	lord = Enemy.new("shade_lord", Config.TORCH.pos + Vector2(-150.0, 0.0))
	lord.summon_t = NEVER
	lord.split_t = NEVER
	lord.move_t = 1000.0
	w.enemies.append(lord)
	d = Enemy.new("shade_lord", w.player.pos + NEAR)
	d.decoy = true
	d.lord = lord
	d.life_t = 100.0
	d.move_t = 1000.0
	w.enemies.append(d)
	var swung := false
	var bot = Bot.new(1)
	for i in 30:
		var f = bot.frame(w)
		swung = swung or f.is_pressed("attack")
		w.step(f)
	_expect(out, "the bot does not swing at a decoy", swung, false)
	return out


## The keeper hardens late (Config.HARDEN): three hearts' worth more on night 10, one more on nights 12, 14 and 16, no more
## after; from night 10 dawn heals fully (and the night's new hearts come full), before it only DAWN.heal; and a hit
## keeps the next off longer night by night from night 10, up to invuln_most.
static func _harden() -> Array:
	var out := []
	var H: Dictionary = Config.HARDEN
	var w = _night(LIT)
	var hearts := []
	var shield := []
	for night in [9, 10, 11, 12, 16, 30]:
		w.night = night
		hearts.append(w.hardened_hp())
		shield.append(snappedf(w.keeper_invuln(), 0.001))
	_expect(out, "the keeper gains hearts on nights 10, 12, 14 and 16 (3, 1, 1, 1)", hearts, [0, 3 * HEART, 3 * HEART, 4 * HEART, 6 * HEART, 6 * HEART])
	_expect(out, "the keeper's shield after a hit grows from night 10, up to invuln_most", shield,
		[Config.PLAYER.invuln, snappedf(Config.PLAYER.invuln + H.invuln_grow, 0.001), snappedf(Config.PLAYER.invuln + H.invuln_grow * 2, 0.001), snappedf(Config.PLAYER.invuln + H.invuln_grow * 3, 0.001), snappedf(minf(H.invuln_most, Config.PLAYER.invuln + H.invuln_grow * 7), 0.001), H.invuln_most])
	_expect(out, "the max hp counts the hearts", w.max_hp(), Config.PLAYER.hp + 6 * HEART)
	for night in [8, 9, 11]:
		w = _night(LIT)
		w.night = night
		w.player.hp = 2 * HEART
		w.time = Config.NIGHT.length - Config.STEP * 0.5
		_play(w, 1)
		var want: int = w.max_hp() if night + 1 >= H.from else 2 * HEART + Config.DAWN.heal
		_expect(out, "the dawn after night %d heals the keeper to %d" % [night, want], [w.night, w.player.hp], [night + 1, want])
	# the longer shield holds off a hit the usual one would let through
	w = _night(LIT)
	w.night = 11
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	_play(w, 1) # dawn into night 12: tonight's shield is set
	w.offer = []
	w.phase = "night"
	w.next_spawn = NEVER
	var bat = _add(w, "bat", Vector2(4.0, 0.0))
	bat.T = bat.T.duplicate()
	bat.T.speed = 0.0
	var hp: int = w.player.hp
	_play(w, 1)
	_expect(out, "a hit on night 12 shields the keeper for keeper_invuln()", [w.player.hp, snappedf(w.player.invuln, 0.001)], [hp - HEART, snappedf(w.keeper_invuln(), 0.001)])
	bat.pos = w.player.pos + Vector2(4.0, 0.0)
	_play(w, int((Config.PLAYER.invuln + 0.05) / Config.STEP))
	bat.pos = w.player.pos + Vector2(4.0, 0.0)
	_play(w, 1)
	_expect(out, "past the usual shield, the night's longer one still holds", w.player.hp, hp - HEART)
	w = World.new(3)
	w.begin_at(12, 1)
	_expect(out, "a run begun at night 12 has its hearts full and its shield set", [w.player.hp, w.max_hp() >= Config.PLAYER.hp + 4 * HEART, w.player.invuln_for], [w.max_hp(), true, w.keeper_invuln()])
	return out


## The boar lines up on you, paws the ground for charge.warn (hurting no one), then charges straight down the line it
## showed: it hurts you if you stayed in its lane and not if you stepped aside. Blows do not stop the charge; it ends
## after charge.dist or at the field's edge, and the boar stands dazed for charge.rest before it walks again and waits
## charge.every. It does not charge from out of range or from beyond the field.
static func _charger() -> Array:
	var out := []
	var B: Dictionary = Config.ENEMY_TYPES.boar
	var C: Dictionary = B.charge
	var warn_steps := int(round(C.warn / Config.STEP))
	var run_steps := int(round(C.dist / C.speed / Config.STEP))
	for dodge in [false, true]:
		var w = _night(DARK + Vector2(-20.0, 30.0))
		w.fuel = 1.0e6
		var boar = _add(w, "boar", Vector2(-60.0, 0.0))
		boar.move_t = 0.0
		var told := _play(w, 1)
		var from: Vector2 = boar.pos
		_expect(out, "the boar lines up on you and says so (dodge %s)" % dodge, [boar.move, boar.aim.is_equal_approx(Vector2.RIGHT), told.has("warn")], ["warn", true, true])
		_play(w, warn_steps - 2, "", "up" if dodge else "")
		_expect(out, "the boar stands pawing and has hurt no one before it charges (dodge %s)" % dodge, [boar.move, boar.pos.distance_to(from) < 0.01, w.player.hp], ["warn", true, Config.PLAYER.hp])
		_play(w, 2 + int(run_steps / 2.0), "", "up" if dodge else "")
		_expect(out, "the boar charges along the line it showed (dodge %s)" % dodge, [boar.move, absf(boar.pos.y - from.y) < 0.01, boar.pos.x - from.x > C.dist * 0.4], ["charge", true, true])
		_expect(out, "the charge hurts you only if you stayed in its lane (dodge %s)" % dodge, w.player.hp, Config.PLAYER.hp - (0 if dodge else HEART))
		_play(w, run_steps - int(run_steps / 2.0) + 1)
		_expect(out, "the charge ends after charge.dist and the boar is dazed (dodge %s)" % dodge, [boar.move, absf(boar.pos.distance_to(from) - C.dist) < C.speed * Config.STEP * 1.5], ["rest", true])
		var dazed_at: Vector2 = boar.pos
		_play(w, int(C.rest / Config.STEP) - 2)
		_expect(out, "a dazed boar stands still (dodge %s)" % dodge, [boar.move, boar.pos.distance_to(dazed_at) < 0.01], ["rest", true])
		_play(w, 3)
		_expect(out, "after its daze the boar walks again (dodge %s)" % dodge, boar.move, "")
		told = _play(w, int(C.every / Config.STEP) - 5)
		_expect(out, "the boar waits charge.every before it charges again (dodge %s)" % dodge, told.has("warn"), false)
	# a blow does not stop a charge
	var w = _night(DARK + Vector2(-20.0, 30.0))
	var boar = _add(w, "boar", Vector2(-60.0, 0.0))
	boar.move_t = 0.0
	_play(w, warn_steps + 3)
	var before: Vector2 = boar.pos
	_damage_once(w, boar)
	_play(w, 1)
	_expect(out, "a blow hurts a charging boar but does not stop or turn it", [boar.hp, boar.move, (boar.pos - before).normalized().is_equal_approx(Vector2.RIGHT), boar.pos.distance_to(before) > C.speed * Config.STEP * 0.9], [B.hp - HEART, "charge", true, true])
	# it stops at the edge of the field
	w = _night(Vector2(0.0, 0.0))
	w.player.pos = Vector2(Config.FIELD.end.x - 20.0, Config.TORCH.pos.y)
	boar = _add(w, "boar", Vector2(-60.0, 0.0))
	boar.move_t = 0.0
	_play(w, warn_steps + run_steps + 2)
	_expect(out, "a charge stops at the field's edge, and the boar is dazed there", [boar.move, Config.FIELD.grow(0.01).has_point(boar.pos), boar.pos.x > Config.FIELD.end.x - 1.0], ["rest", true, true])
	# not from out of range, nor from beyond the field
	w = _night(DARK)
	boar = _add(w, "boar", Vector2(-(C.range + 20.0), 0.0))
	boar.move_t = 0.0
	_play(w, 10)
	_expect(out, "the boar does not charge from out of range", boar.move, "")
	w = _night(Vector2(0.0, 0.0))
	w.player.pos = Vector2(Config.FIELD.position.x + 30.0, Config.TORCH.pos.y)
	boar = Enemy.new("boar", Vector2(Config.FIELD.position.x - Config.ENEMY.edge, Config.TORCH.pos.y))
	w.enemies.append(boar)
	boar.move_t = 0.0
	_play(w, 1)
	_expect(out, "the boar does not charge from beyond the field", boar.move, "")
	out.append_array(_charge_band())
	out.append_array(_fx_sizes())
	return out


## The red band the painter lays under a lined-up boar is where the charge hurts: a keeper standing just inside its
## edge (Enemy.lane_half() from the line, less a pixel) is hit, one just outside it is not; the painter's band holds
## the first point and not the second; and the band ends where the charge does, at the field's edge too.
static func _charge_band() -> Array:
	var out := []
	var C: Dictionary = Config.ENEMY_TYPES.boar.charge
	var warn_steps := int(round(C.warn / Config.STEP))
	var run_steps := int(round(C.dist / C.speed / Config.STEP))
	for inside in [true, false]:
		var w = _night(DARK + Vector2(-20.0, 30.0))
		w.fuel = 1.0e6
		var boar = _add(w, "boar", Vector2(-60.0, 0.0))
		boar.move_t = 0.0
		_play(w, 1)
		var half: float = boar.lane_half()
		var spot: Vector2 = boar.pos + boar.aim * 60.0 + boar.aim.orthogonal() * (half + (-1.0 if inside else 1.0))
		w.player.pos = spot
		var drawn: bool = Geometry2D.is_point_in_polygon(spot, Painter.charge_band(boar))
		_expect(out, "the painter's band holds a point a pixel %s its edge" % ("inside" if inside else "outside"), drawn, inside)
		var end: Vector2 = boar.charge_end()
		_play(w, warn_steps + run_steps + 2)
		_expect(out, "the band ends where the charge does (%s)" % ("hit" if inside else "missed"), [boar.move, boar.pos.distance_to(end) < C.speed * Config.STEP * 1.5], ["rest", true])
		_expect(out, "the charge hurts a keeper a pixel %s the band's edge" % ("inside" if inside else "outside"), w.player.hp, Config.PLAYER.hp - (HEART if inside else 0))
	_expect(out, "the band is as wide as the charge hurts: the boar's body and the keeper's", Enemy.new("boar", Vector2.ZERO).lane_half(), Config.ENEMY_TYPES.boar.radius + Config.PLAYER.radius)
	# at the field's edge the band ends where the boar stops
	var w = _night(Vector2(0.0, 0.0))
	w.player.pos = Vector2(Config.FIELD.end.x - 20.0, Config.TORCH.pos.y + 7.0)
	var boar = _add(w, "boar", Vector2(-60.0, -7.0))
	boar.move_t = 0.0
	_play(w, 1)
	var end: Vector2 = boar.charge_end()
	w.player.pos = Vector2(Config.FIELD.end.x - 20.0, Config.FIELD.position.y + 2.0) # out of the way
	_play(w, warn_steps + run_steps + 2)
	_expect(out, "the band ends where a charge into the trees stops", [boar.move, boar.pos.distance_to(end) < C.speed * Config.STEP * 1.5, end.x <= Config.FIELD.end.x + 0.01], ["rest", true, true])
	return out


## One blow of a heart's worth (HEART) on e from beside it, by the torch's own world rules (_damage), without a swing.
static func _damage_once(w, e) -> void:
	w._damage(e, HEART, e.pos + Vector2(4.0, 0.0))


static func _logs() -> Array:
	var out := []
	var w = _night(DARK)
	w.player.take_log(w.carry())
	_play(w, 1, "attack")
	_expect(out, "the attack key puts a carried log down and swings in the same press", [w.player.carrying, w.logs.size(), w.player.attack_t >= 0.0], [false, 1, true])
	_play(w, SWING * 3)
	_expect(out, "a log just put down stays down while you stand on it", w.player.carrying, false)
	_play(w, 1, "attack")
	_expect(out, "with the log down, the attack key swings", w.player.attack_t >= 0.0, true)
	# Carrying, with an enemy in reach: one press puts the log down and the blow lands.
	var h = _night(DARK)
	h.player.take_log(h.carry())
	var slime = _add(h, "slime", NEAR)
	h.player.invuln = NEVER
	var hp: int = slime.hp
	_play(h, 1, "attack")
	_play(h, SWING)
	_expect(out, "carrying a log, one press of the attack key hits the enemy in front", [h.player.carrying, slime.hp < hp or slime.dead], [false, true])
	_play(w, 30, "", "right")
	_play(w, 30, "", "left")
	_expect(out, "walking off the log and back onto it picks it up", [w.player.carrying, w.logs.size()], [true, 0])
	return out


static func _nights() -> Array:
	var out := []
	var w = _night(DARK)
	_add(w, "slime", Vector2(40.0, 0.0))
	var thief = _add(w, "thief", Vector2(60.0, 0.0))
	thief.carrying = true
	w.player.hp = 3 * HEART
	w.fuel = 20.0
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	var told := _play(w, 1)
	_expect(out, "dawn starts the next night", [w.night, w.time], [2, 0.0])
	_expect(out, "the next night begins with the torch's offer", [w.phase, w.offer.size()], ["pick", Config.NIGHT.offer_size])
	_expect(out, "dawn clears the field, and a thief's log is left behind", [w.enemies.size(), w.logs.size()], [0, 1])
	_expect(out, "dawn heals and tops the torch up", [w.player.hp, w.fuel], [3 * HEART + Config.DAWN.heal, Config.TORCH.start_fuel])
	_expect(out, "dawn scores and is told", [w.score, told.has("dawn"), told.has("banished")], [Config.SCORE.dawn, true, true])
	for night in [1, Config.NIGHTS.size(), Config.NIGHTS.size() + 3]:
		w = _night(DARK)
		w.night = night
		var came := {}
		for i in 300:
			w.enemies = []
			w.next_spawn = 0.0
			_play(w, 1)
			for e in w.enemies:
				came[e.kind] = true
		var kinds: Array = came.keys()
		kinds.sort()
		var named: Array = Config.NIGHTS[mini(night, Config.NIGHTS.size()) - 1].who.keys()
		named.sort()
		_expect(out, "night %d brings exactly the kinds its row names" % night, kinds, named)
	w = _night(DARK)
	var first: float = w.burn()
	w.night = Config.NIGHTS.size() + 2
	_expect(out, "the torch burns faster on nights past the table", is_equal_approx(w.burn(), Config.NIGHTS[-1].burn + 2.0 * Config.LATER_NIGHTS.burn) and w.burn() > first, true)
	for night in [1, Config.NIGHTS.size() + 2]:
		w = _night(DARK)
		w.night = night
		w.next_wood = 0.0
		_play(w, 1)
		var gap: float = Config.WOOD.every * minf(1.0, Config.WOOD.pace / w.burn())
		_expect(out, "night %d: logs come every WOOD.every, more often as the fire burns past WOOD.pace" % night, snappedf(w.next_wood - w.time, 0.001), snappedf(gap, 0.001))
		_expect(out, "night %d: the logs keep up with the fire (a full night's logs hold a night's burn)" % night, Config.NIGHT.length / gap * Config.TORCH.log_fuel >= w.burn() * Config.NIGHT.length * 1.5, true)
	return out


## NIGHTS with: on a night whose row says a kind comes with others, each of that kind comes out of the dark with
## them, beside it on the same edge (a thief with the shade that guards it, a boar with bats at its side). Kinds the
## row does not name in with, and every kind on a night without it, come alone.
static func _company() -> Array:
	var out := []
	var seen := {} # night -> kinds that came with company
	for night in range(1, Config.NIGHTS.size() + 2):
		var company: Dictionary = Config.NIGHTS[mini(night, Config.NIGHTS.size()) - 1].get("with", {})
		var w = _night(DARK)
		w.night = night
		for i in 200:
			w.enemies = []
			w.next_spawn = 0.0
			_play(w, 1)
			var lead = w.enemies[0]
			var want: Array = [lead.kind] + company.get(lead.kind, [])
			var came: Array = w.enemies.map(func(e): return e.kind)
			if came != want:
				_expect(out, "night %d: a %s comes with exactly what the row says" % [night, lead.kind], came, want)
				break
			if want.size() > 1:
				seen[night] = seen.get(night, {})
				seen[night][lead.kind] = true
			for k in range(1, w.enemies.size()):
				var off: Vector2 = w.enemies[k].pos - lead.pos
				var gap: float = Config.ENEMY.with_gap * (int((k - 1) / 2) + 1)
				_expect(out, "night %d: the %s with a %s comes beside it, out of the dark" % [night, w.enemies[k].kind, lead.kind],
					[absf(off.length() - gap) < 3.0, Config.FIELD.has_point(w.enemies[k].pos)], [true, false])
			if w.enemies.size() > 2:
				_expect(out, "night %d: the company of a %s comes on both sides of it" % [night, lead.kind],
					(w.enemies[1].pos - lead.pos).dot(w.enemies[2].pos - lead.pos) < 0.0, true)
		for kind in company:
			_expect(out, "night %d: a %s came with company at least once in 200 spawns" % [night, kind], seen.get(night, {}).has(kind), true)
	_expect(out, "some night brings company (NIGHTS with)", seen.is_empty(), false)
	return out


## The keys an omen may set, and for each the number on the world it bends: what _omen_measure() reads.
const OMEN_KEYS := ["light_mult", "burn_mult", "wood_mult", "berry_mult", "gap_mult", "log_mult", "kinds"]
## What each omen's text says, written out from the Korean: per key, 1 when it says more of that number, -1 when less
## (light_mult: the light's radius; burn_mult: fuel a second; wood_mult, berry_mult, gap_mult: seconds between logs,
## berries, enemies; log_mult: fuel a log gives); under kinds, 1 for a kind it says more of come.
const OMEN_SAYS := {
	"fog": { "light_mult": -1, "kinds": { "bat": 1 } },
	"wind": { "burn_mult": 1, "wood_mult": -1 },
	"still": { "gap_mult": 1, "berry_mult": 1 },
	"harvest": { "log_mult": 1, "kinds": { "thief": 1 } },
	"dew": { "log_mult": -1, "berry_mult": -1 },
	"dark_moon": { "light_mult": -1, "kinds": { "shade": 1 } },
	"sultry": { "light_mult": 1, "kinds": { "moth": 1 } },
}
const OMEN_NIGHT := 5 # a night whose row has every kind an omen names
const OMEN_SPAWNS := 3000


## A night under way as _night() makes it, on night n under omen id ("" for none).
static func _omen_night(id: String, upgrades: Array = [], who := "knight", n := OMEN_NIGHT):
	var w = _night(DARK, upgrades, who)
	w.night = n
	w.omen = id
	return w


## The number on the world that an omen's key bends, read off the rules as they run.
static func _omen_measure(w, key: String) -> float:
	match key:
		"light_mult":
			w.fuel = 60.0
			return w.light_radius()
		"burn_mult":
			return w.burn_rate()
		"wood_mult":
			w.next_wood = 0.0
			_play(w, 1)
			return w.next_wood - w.time
		"berry_mult":
			w.next_berry = 0.0
			_play(w, 1)
			return w.next_berry - w.time
		"gap_mult":
			w.next_spawn = 0.0
			_play(w, 1)
			return w.next_spawn - w.time
		"log_mult":
			w.fuel = 10.0
			w.player.take_log(w.carry())
			w.player.pos = Config.TORCH.pos + Vector2(0.0, Config.TORCH.reach)
			var burnt: float = w.burn_rate() * Config.STEP
			_play(w, 1)
			return w.fuel - 10.0 + burnt
	return NAN


## How many of each kind lead out of the dark over OMEN_SPAWNS spawns of the night w is in, as shares of them.
static func _lead_shares(w) -> Dictionary:
	var came := {}
	for i in OMEN_SPAWNS:
		w.enemies = []
		w.time = 1.0
		w.fuel = w.max_fuel()
		w.next_spawn = 0.0
		_play(w, 1)
		came[w.enemies[0].kind] = came.get(w.enemies[0].kind, 0.0) + 1.0 / OMEN_SPAWNS
	return came


## Config.OMENS: tonight's omen bends the numbers its row names, by what the row says, and nothing else; with
## upgrades that bend the same number the two multiply. Each does what its text says (OMEN_SAYS): the light is
## narrower, the fire burns faster, logs or berries or enemies come sooner or later, a log gives more or less, more
## of a kind come. Measured on the world as its rules run, against the same night without an omen.
static func _omens() -> Array:
	var out := []
	var builds := [[[], "knight"], [["bright", "slow_burn", "woodpile", "big_logs"], "woodcutter"]]
	var plain: Dictionary = _lead_shares(_omen_night(""))
	for id in Config.OMENS:
		var row: Dictionary = Config.OMENS[id]
		var says: Dictionary = OMEN_SAYS.get(id, {})
		for key in OMEN_KEYS:
			if key == "kinds":
				continue
			for b in builds:
				var with: float = _omen_measure(_omen_night(id, b[0], b[1]), key)
				var without: float = _omen_measure(_omen_night("", b[0], b[1]), key)
				_expect(out, "omen %s: %s is multiplied by what its row says, for a %s with %d upgrades" % [id, key, b[1], b[0].size()],
					snappedf(with / without, 0.0001), snappedf(row.get(key, 1.0), 0.0001))
			if says.has(key) or row.has(key):
				_expect(out, "omen %s: its text and its row agree which way %s goes" % [id, key], signf(row.get(key, 1.0) - 1.0), float(says.get(key, 0)))
		var bent: Dictionary = _lead_shares(_omen_night(id)) if row.has("kinds") else plain
		var shares: Dictionary = Config.NIGHTS[OMEN_NIGHT - 1].who
		var total := 0.0
		for kind in shares:
			total += shares[kind] * row.get("kinds", {}).get(kind, 1.0)
		for kind in shares:
			var want: float = shares[kind] * row.get("kinds", {}).get(kind, 1.0) / total
			if absf(bent.get(kind, 0.0) - want) > 0.03:
				out.append("omen %s: over %d spawns %s is %.3f of those that come, want %.3f" % [id, OMEN_SPAWNS, kind, bent.get(kind, 0.0), want])
		for kind in says.get("kinds", {}):
			_expect(out, "omen %s: more %s come than on a night without it" % [id, kind], bent.get(kind, 0.0) > plain.get(kind, 0.0) + 0.05, true)
		_expect(out, "omen %s: its text and its row name the same kinds" % id, says.get("kinds", {}).keys(), row.get("kinds", {}).keys())
		var night = _omen_night(id)
		night._plan_night()
		_expect(out, "omen %s: the night's first berry waits as its later ones do" % id, snappedf(night.next_berry, 0.0001), snappedf(Config.BERRY.first * row.get("berry_mult", 1.0), 0.0001))
	var w = _omen_night("", ["bright"])
	w.fuel = 60.0
	var lit: float = w.light_radius()
	w.omen = "fog"
	_expect(out, "the light narrows the moment the omen changes, the fuel being the same", snappedf(w.light_radius() / lit, 0.0001), snappedf(Config.OMENS.fog.light_mult, 0.0001))
	w.omen = ""
	_expect(out, "and widens again when it is gone", w.light_radius(), lit)
	return out


## Brings w to its next dusk as a kept night does: the dawn's own step, with nothing on the field.
static func _to_dusk(w) -> void:
	if w.phase == "pick":
		w._take(w.offer[0])
	w.enemies = []
	w.next_spawn = NEVER
	w.surges_due = []
	w.bosses_due = []
	w.player.hp = w.max_hp()
	w.fuel = w.max_fuel()
	w.picks_done = Config.NIGHT.picks_at.size()
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	_play(w, 1)


## The omen is drawn at each dusk from Config.OMEN.from: none before it, and nothing drawn from the rng there (the
## first dusk leaves the rng where the offer alone leaves it); from then on every night has one, never last night's,
## never one before its own from or that names a kind the night's row lacks, and over many seeds every omen turns up.
static func _omen_rolls() -> Array:
	var out := []
	var seen := {}
	var from: int = Config.OMEN.from
	for seed_value in range(1, 41):
		var w = World.new(seed_value)
		var r = SimRng.new(seed_value)
		var pool: Array = Config.UPGRADES.keys().filter(func(id): return World.offered_on(id, 1))
		for i in Config.NIGHT.offer_size:
			pool.pop_at(r.index(pool.size()))
		_expect(out, "seed %d: the first dusk draws the offer from the rng and nothing else" % seed_value, w.rng.state(), r.state())
		var last := ""
		for night in range(1, 15):
			_expect(out, "seed %d: this is night %d" % [seed_value, night], w.night, night)
			var problem := ""
			if night < from and (w.omen != "" or not w.surges_due.is_empty() or w.surge_slow != 1.0):
				problem = "has an omen or a surge before OMEN.from"
			elif night >= from and not Config.OMENS.has(w.omen):
				problem = "has no omen"
			elif night >= from and w.omen == last:
				problem = "has last night's omen again"
			elif night >= from and not Config.OMENS[w.omen].get("kinds", {}).keys().all(func(k): return w._night_row().who.has(k)):
				problem = "has an omen about a kind its row lacks"
			elif night >= from and night < Config.OMENS[w.omen].get("from", 0):
				problem = "has an omen before that omen's own from"
			if problem != "":
				out.append("seed %d: night %d %s (%s after %s)" % [seed_value, night, problem, w.omen, last])
			seen[w.omen] = seen.get(w.omen, 0) + 1
			last = w.omen
			_to_dusk(w)
	for id in Config.OMENS:
		_expect(out, "omen %s turns up over 40 seeds of 14 nights" % id, seen.get(id, 0) >= 20, true)
	var w = World.new(3)
	_expect(out, "the first night's enemies come as its row says, further apart for nothing", [w.spawn_gap(), w.who()], [Config.NIGHTS[0].spawn[0], Config.NIGHTS[0].who])
	return out


## A world at the dusk of night n as a run of that seed reaches it, every night before it kept.
static func _dusk_at(seed_value: int, n: int):
	var w = World.new(seed_value)
	while w.night < n:
		_to_dusk(w)
	return w


## Config.SURGE: from the night from, packs come besides the trickle: as many as packs says, each of one kind that
## may come in packs and that tonight brings, one in each part of the night. Each is warned of warn seconds before,
## from an edge, and comes there: all of one kind and one tier, in a row along that edge, ENEMY.with_gap apart, out
## of sight. The screen's line names the pack.
static func _surges() -> Array:
	var out := []
	var S: Dictionary = Config.SURGE
	var L: float = Config.NIGHT.length
	var kinds_seen := {}
	var tiers_seen := {}
	var packs_seen := 0
	for seed_value in range(1, 9):
		for night in [1, 2, 3, 5, 8, 12]:
			var w = _dusk_at(seed_value, night)
			var want := 0
			for r in S.packs:
				if night >= maxi(r.from, S.from):
					want = r.count
			var planned: Array = w.surges_due.duplicate(true)
			_expect(out, "seed %d: night %d plans as many packs as SURGE.packs says" % [seed_value, night], planned.size(), want)
			if planned.size() != want:
				continue
			var part: float = L * (S.at[1] - S.at[0]) / maxi(1, want)
			for i in planned.size():
				var s: Dictionary = planned[i]
				kinds_seen[s.kind] = true
				_expect(out, "seed %d night %d: pack %d is of a kind that comes in packs and that tonight brings, of two or more, not yet placed" % [seed_value, night, i],
					[S.kinds.has(s.kind), w.who().has(s.kind), s.size >= 2, s.from], [true, true, true, null])
				_expect(out, "seed %d night %d: pack %d comes in its own part of the night" % [seed_value, night, i],
					s.at >= L * S.at[0] + part * i and s.at < L * S.at[0] + part * (i + 1), true)
			if want > 0:
				_expect(out, "seed %d night %d: the trickle comes further apart for its packs" % [seed_value, night], w.surge_slow > 1.05, true)
			w._take(w.offer[0])
			w.bosses_due = []
			w.next_spawn = NEVER
			w.next_wood = NEVER
			w.next_berry = NEVER
			var told := []
			while w.time < L - 2.0 * Config.STEP:
				if w.phase == "pick":
					w._take(w.offer[0])
				w.player.hp = w.max_hp()
				w.fuel = w.max_fuel()
				w.enemies = []
				w.step(InputFrame.new())
				for ev in w.events:
					if ev.kind in ["pack_coming", "pack"]:
						told.append([ev.kind, ev.enemy, w.time, ev.pos, ev.count, w.enemies.duplicate(), w.surges_coming().map(func(c): return c.from)])
			_expect(out, "seed %d night %d: each pack is warned of, then comes" % [seed_value, night], told.map(func(t): return t[0]).count("pack_coming") == want and told.map(func(t): return t[0]).count("pack") == want, true)
			for i in planned.size():
				var s: Dictionary = planned[i]
				var warned: Array = told.filter(func(t): return t[0] == "pack_coming" and absf(t[2] - (s.at - S.warn)) < 2.0 * Config.STEP)
				var came: Array = told.filter(func(t): return t[0] == "pack" and absf(t[2] - s.at) < 2.0 * Config.STEP)
				if warned.size() != 1 or came.size() != 1:
					out.append("seed %d night %d: pack %d (due at %.2f) is warned of SURGE.warn before and comes on time: got %s" % [seed_value, night, i, s.at, told.map(func(t): return [t[0], snappedf(t[2], 0.01)])])
					continue
				packs_seen += 1
				var edge: Vector2 = warned[0][3]
				var pack: Array = came[0][5]
				_expect(out, "seed %d night %d: pack %d's warning points where surges_coming() does, beyond the field" % [seed_value, night, i], [warned[0][6].has(edge), Config.FIELD.has_point(edge)], [true, false])
				_expect(out, "seed %d night %d: pack %d comes from the edge its warning pointed at, as many and of the kind it said" % [seed_value, night, i],
					[came[0][3], came[0][4], came[0][1], warned[0][4], warned[0][1]], [edge, s.size, s.kind, s.size, s.kind])
				if S.own.get(s.kind, {}).has("apart"): # it comes one by one (_moth_packs)
					continue
				_expect(out, "seed %d night %d: pack %d is all of its kind, as many as planned" % [seed_value, night, i], pack.map(func(e): return e.kind), _times(s.kind, s.size))
				_expect(out, "seed %d night %d: pack %d is of one tier" % [seed_value, night, i], pack.all(func(e): return e.tier == pack[0].tier), true)
				if pack.is_empty():
					continue
				tiers_seen[pack[0].tier] = true
				var along: Vector2 = w._along_edge(edge)
				var places: Array = pack.map(func(e): return snappedf((e.pos - edge).dot(along) / Config.ENEMY.with_gap, 0.001))
				places.sort()
				var row := []
				for k in pack.size():
					row.append(float(k - (pack.size() - 1) / 2))
				_expect(out, "seed %d night %d: pack %d stands in a row along its edge, with_gap apart, the warned spot in its middle" % [seed_value, night, i], places, row)
				_expect(out, "seed %d night %d: pack %d is on its edge's line, out of the field" % [seed_value, night, i],
					[pack.all(func(e): return absf((e.pos - edge).dot(along.orthogonal())) < 0.001), pack.any(func(e): return Config.FIELD.has_point(e.pos))], [true, false])
	_expect(out, "packs were seen, of more than one kind, and on a late night of more than one tier", [packs_seen >= 40, kinds_seen.size() > 1, tiers_seen.size() > 1], [true, true, true])
	_expect(out, "the line for a pack on its way", Config.SURGE.kinds.map(func(k): return Ui.coming_line(Ui.PACK % Looks.kind_name(k), Ui.PACK_COMING)),
		["슬라임 떼 몰려옴!", "박쥐 떼 몰려옴!", "그림자 떼 몰려옴!", "도둑 비버 떼 몰려옴!", "멧돼지 떼 몰려옴!", "불나방 떼 몰려옴!"])
	_expect(out, "the line for a boss on its way names each boss", Config.BOSS.kinds.map(func(k): return Ui.coming_line(Config.ENEMY_TYPES[k].name, Ui.BOSS_COMING)),
		["슬라임 왕 등장!", "그림자 군주 등장!", "멧돼지 대장 등장!"])
	return out


## How many enemies come out of the dark over the whole of the night w is at the dusk of, none of them fought, no boss.
static func _arrivals(w) -> int:
	var n := 0
	w.bosses_due = []
	w.next_wood = NEVER
	w.next_berry = NEVER
	while w.time < Config.NIGHT.length - 2.0 * Config.STEP:
		if w.phase == "pick":
			w._take(w.offer[0])
		w.player.hp = w.max_hp()
		w.fuel = w.max_fuel()
		w.enemies = []
		w.step(InputFrame.new())
		n += w.enemies.size()
	return n


## A night with surges brings about as many enemies as the same night without them, within a tenth: the packs are a
## share of the night, and the trickle comes further apart to make up for most of them (SURGE.makes_up). Counted over
## whole nights of several seeds, omens and all.
static func _surge_totals() -> Array:
	var out := []
	for night in [2, 3, 5, 7, 9, 12]:
		var with := 0
		var without := 0
		var packed := 0
		for seed_value in range(1, 17):
			var a = _dusk_at(seed_value, night)
			for s in a.surges_due:
				packed += s.size
			with += _arrivals(a)
			var b = _dusk_at(seed_value, night)
			b.surges_due = []
			b.surge_slow = 1.0
			without += _arrivals(b)
		if absf(with - without) > 0.1 * without:
			out.append("night %d: over 16 seeds %d enemies come with surges and %d without: more than a tenth apart" % [night, with, without])
		_expect(out, "night %d: its packs are a real share of it, at most SURGE.share and a little" % night, [packed > 0.1 * without, packed <= (Config.SURGE.share + 0.05) * without], [true, true])
	return out


## Not rules, but what the rules lean on: the tables agree with each other and with the project's settings.
static func _setup() -> Array:
	var out := []
	var named := {}
	var tables: Array = [Config.NIGHTS]
	for id in Config.REGIONS:
		var reg: Dictionary = Config.REGIONS[id]
		if reg.has("nights_table"):
			tables.append(reg.nights_table)
			_expect(out, "a region's own table has a row for each of its nights (%s)" % id, reg.nights_table.size(), reg.nights)
		_expect(out, "a region's last night is a boss night (%s)" % id, reg.bosses.has(reg.nights), true)
		_expect(out, "a region comes after a region (%s)" % id, reg.after == "" or Config.REGIONS.has(reg.after), true)
		_expect(out, "a region's look is one the painter has (%s)" % id, Painter.LOOKS.has(reg.get("look", "forest")), true)
		for n in reg.bosses:
			_expect(out, "a region's boss night names its kinds or a turn of the run's order (%s %d)" % [id, n], reg.bosses[n].has("kinds") != reg.bosses[n].has("turn"), true)
			for kind in reg.bosses[n].get("kinds", []):
				named[kind] = true # a region's own boss comes there
				_expect(out, "a region's boss is a boss (%s)" % kind, Config.ENEMY_TYPES.get(kind, {}).get("boss", false), true)
		for kind in reg.get("summon", {}).values():
			named[kind] = true
			_expect(out, "a region's boss calls a real enemy kind (%s)" % kind, Config.ENEMY_TYPES.has(kind), true)
	for row in tables.reduce(func(a, b): return a + b, []):
		for kind in row.who:
			named[kind] = true
			_expect(out, "NIGHTS names a real enemy kind (%s)" % kind, Config.ENEMY_TYPES.has(kind), true)
		for kind in row.get("with", {}):
			for other in [kind] + row.with[kind]:
				_expect(out, "a kind in NIGHTS with is one its row names (%s)" % other, row.who.has(other), true)
	for kind in Config.BOSS.kinds:
		_expect(out, "BOSS names a boss (%s)" % kind, Config.ENEMY_TYPES.get(kind, {}).get("boss", false), true)
		named[kind] = true
	for kind in Config.ENEMY_TYPES:
		_expect(out, "every enemy kind comes on some night or as a boss (%s)" % kind, named.has(kind), true)
		if Config.ENEMY_TYPES[kind].has("summon"):
			_expect(out, "a boss summons a real enemy kind (%s)" % kind, Config.ENEMY_TYPES.has(Config.ENEMY_TYPES[kind].summon.kind), true)
	var early := 0
	for id in Config.OMENS:
		var row: Dictionary = Config.OMENS[id]
		_expect(out, "omen %s has a name and a text" % id, [row.get("name", "") != "", row.get("text", "") != ""], [true, true])
		_expect(out, "omen %s is said in the test's OMEN_SAYS" % id, OMEN_SAYS.has(id), true)
		var effects: Array = row.keys().filter(func(k): return not k in ["name", "text", "from"])
		_expect(out, "omen %s does something" % id, effects.is_empty(), false)
		for key in effects:
			_expect(out, "omen %s sets only keys the rules read (%s)" % [id, key], OMEN_KEYS.has(key), true)
		var first: int = maxi(Config.OMEN.from, row.get("from", 0))
		for kind in row.get("kinds", {}):
			_expect(out, "omen %s names a kind that comes on some night, not a boss (%s)" % [id, kind], [named.has(kind), Config.ENEMY_TYPES.get(kind, {}).get("boss", false)], [true, false])
			_expect(out, "omen %s comes no earlier than the %s it names" % [id, kind], Config.NIGHTS[mini(first, Config.NIGHTS.size()) - 1].who.has(kind), true)
		if first == Config.OMEN.from:
			early += 1
	_expect(out, "at least two omens may come from the first omen night, so every night has one to draw that last night did not have", early >= 2, true)
	for id in Config.UPGRADES:
		for n in World.max_level(id):
			_expect(out, "no upgrade sets kinds, which the omen sets and mod() does not multiply (%s)" % id, World.upgrade(id, n + 1).has("kinds"), false)
	for kind in Config.SURGE.kinds:
		_expect(out, "SURGE names a kind that comes on some night, not a boss (%s)" % kind, [named.has(kind), Config.ENEMY_TYPES.get(kind, {}).get("boss", false)], [true, false])
	var viewport := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	_expect(out, "project.godot's viewport is Config.VIEW", viewport, Config.VIEW)
	_expect(out, "the web page's title (project.godot config/name.web) is the first screen's title", ProjectSettings.get_setting("application/config/name.web"), Ui.INTRO_TITLE)
	_expect(out, "the field lies inside the view", Rect2(Vector2.ZERO, Config.VIEW).encloses(Config.FIELD), true)
	_expect(out, "the torch and the player start on the field", [Config.FIELD.has_point(Config.TORCH.pos), Config.FIELD.has_point(Config.PLAYER.start)], [true, true])
	return out


## The first run's step guide (src/coach.gd): the first offer, moving, the nearest log, the torch, the first enemy
## that comes close, then the dawn, each line gone once it is done, the count going up; the dawn ends it for good.
## Off, never anything. Skipped, gone at once. It only reads: a world stepped with it is the world stepped without.
static func _coaching() -> Array:
	var out := []
	var w = _night(Vector2(0.0, 40.0))
	var c = Coach.new()
	w.logs = [w.player.pos + Vector2(30.0, 0.0), w.player.pos + Vector2(-60.0, 0.0)]
	_play(w, 1)
	c.step(w)
	_expect(out, "off, it shows nothing", c.now(w), {})
	c.start()
	w.phase = "pick"
	_expect(out, "an offer up: take one", [c.now(w).id, c.now(w).count, c.now(w).at], ["pick", "1/6", null])
	w.events = [{ "kind": "took", "id": "dash" }]
	c.step(w)
	_expect(out, "one taken: that line is gone", c.now(w), {})
	w.phase = "night"
	w.events = []
	c.step(w)
	_expect(out, "the night begins: move", [c.now(w).id, c.now(w).count], ["move", "2/6"])
	w.player.pos += Vector2(Coach.MOVE_FAR, 0.0)
	c.step(w)
	_expect(out, "having moved, it points at the nearest log", [c.now(w).id, c.now(w).at], ["log", w.logs[0]])
	w.player.pos = w.logs[0]
	_play(w, 1)
	c.step(w)
	_expect(out, "carrying a log, it points at the torch", [c.now(w).id, c.now(w).at, c.now(w).count], ["feed", Config.TORCH.pos, "4/6"])
	w.player.pos = Config.TORCH.pos + Vector2(0.0, Config.TORCH.reach)
	_play(w, 1)
	c.step(w)
	_expect(out, "once a log is fed, the line waits for the first enemy", [c.done.has("feed"), c.now(w)], [true, {}])
	var bat = _add(w, "bat", Vector2(Coach.NEAR - 5.0, 0.0))
	_play(w, 1)
	c.step(w)
	_expect(out, "an enemy close: cut it", [c.now(w).id, c.now(w).at], ["fight", bat.pos])
	w.player.face = Vector2.RIGHT
	w.player.pos = bat.pos - Vector2(14.0, 0.0)
	for i in SWING: # the ui steps the coach after every world step, so it sees each step's events
		_play(w, 1, "attack" if i == 0 else "")
		c.step(w)
	_expect(out, "something cut down: keep the torch until dawn", [c.now(w).id, c.now(w).count, c.finished], ["dawn", "6/6", false])
	w.events = [{ "kind": "dawn", "night": 1 }]
	w.phase = "pick"
	c.step(w)
	_expect(out, "the dawn: all done, off, and finished for the records to keep", [c.on, c.finished, c.now(w)], [false, true, {}])
	c.start()
	_expect(out, "started again (the guide's button), it is on from its first line", [c.on, c.finished, c.done], [true, false, {}])
	c.skip()
	_expect(out, "skipped: gone at once, and finished", [c.on, c.finished, c.now(w)], [false, true, {}])
	for id in Coach.STEPS:
		if not (Coach.WORDS.has(id) and Coach.HOW_KEYS.has(id) and Coach.HOW_TOUCH.has(id)):
			out.append("the step guide's %s has no line, or does not say how it is done with keys and on a phone" % id)
	var plain = World.new(5, "knight", "forest")
	var guided = World.new(5, "knight", "forest")
	var c2 = Coach.new()
	c2.start()
	var bot_a = Bot.new(1)
	var bot_b = Bot.new(1)
	for i in 1500:
		plain.step(bot_a.frame(plain))
		guided.step(bot_b.frame(guided))
		c2.step(guided)
		c2.now(guided)
	_expect(out, "a run with the step guide reading it is the same world as one without", Replay.digest(guided), Replay.digest(plain))
	return out


## What keeps a crowd of hundreds cheap answers exactly what the slow way did. World.mod() is looked up from a table
## made once per change of picks: for many random sets of picks, taken one by one and also swapped in whole, it gives
## the very value the old loop over every upgrade gives (the same float: the product is taken in the same order).
## The light's radius is kept until the fuel changes, and follows it when it does. Dropping the dead keeps the
## living in their order, and the newly born go after them.
static func _crowds() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new() # check-ok: a test's own layouts, never the world's rng
	rng.seed = 7
	var keys := {}
	for id in Config.UPGRADES:
		for n in World.max_level(id):
			for key in World.upgrade(id, n + 1):
				keys[key] = true
	var ids: Array = Config.UPGRADES.keys()
	var wrong := 0
	for trial in 40:
		var w = _night(LIT)
		for i in rng.randi_range(0, 20):
			var id: String = ids[rng.randi() % ids.size()]
			if w.level(id) < World.max_level(id):
				if trial % 2 == 0:
					w.picks.append(id) # one by one, as the offers do
				else:
					w.picks = w.picks + [id] # swapped in whole, as the scenes do
			for key in keys:
				var fast = w.mod(key, 1.0)
				var slow = _mod_the_slow_way(w, key, 1.0)
				if typeof(fast) != typeof(slow) or fast != slow:
					wrong += 1
	_expect(out, "mod() from its table equals the loop over every upgrade, for random picks", wrong, 0)
	var w = _night(LIT, ["bright"])
	w.fuel = 10.0
	var dim: float = w.light_radius()
	w.fuel = 90.0
	_expect(out, "the light's radius follows the fuel", [w.light_radius() > dim, is_equal_approx(w.light_radius(), lerpf(Config.TORCH.light_min, Config.TORCH.light_max, 0.9) * 1.3)], [true, true])
	w.picks = []
	_expect(out, "and the picks", is_equal_approx(w.light_radius(), lerpf(Config.TORCH.light_min, Config.TORCH.light_max, 0.9)), true)
	w = _night(DARK)
	var a = _add(w, "slime", Vector2(0.0, 60.0))
	var b = _add(w, "big_slime", NEAR)
	var c = _add(w, "slime", Vector2(0.0, -60.0))
	b.hp = 1
	_play(w, SWING, "attack")
	_expect(out, "a kill leaves the others in their order and its halves after them", w.enemies.map(func(e): return e.kind), ["slime", "slime", "slime", "slime"])
	_expect(out, "(the same two first)", [is_same(w.enemies[0], a), is_same(w.enemies[1], c)], [true, true])
	return out


## World.mod() as it was before the table: a loop over every upgrade, merging its levels, at every call.
static func _mod_the_slow_way(w, key: String, fallback):
	var v = fallback
	for id in Config.UPGRADES:
		var n: int = w.picks.count(id)
		if n == 0:
			continue
		var u: Dictionary = World.upgrade(id, n)
		if not u.has(key):
			continue
		v = v * u[key] if key.ends_with("_mult") or key == "glow_slow" else u[key]
	return v


## Nights past the table come closer together night by night (LATER_NIGHTS.spawn), but never closer than
## LATER_NIGHTS.min_gap, however late; a boss night's still come further apart than that.
static func _late_nights() -> Array:
	var out := []
	var w = _night(DARK)
	var gaps := []
	for night in [Config.NIGHTS.size(), Config.NIGHTS.size() + 1, Config.NIGHTS.size() + 2, Config.NIGHTS.size() + 6]:
		w.night = night
		w.time = 0.0
		gaps.append(w.spawn_gap())
	_expect(out, "each night past the table its enemies come closer together", [gaps[1] < gaps[0] or w._boss_night(), gaps[2] < gaps[1], gaps[3] < gaps[2]], [true, true, true])
	w.night = 61 # not a boss night
	w.time = Config.NIGHT.length
	_expect(out, "however late, they never come closer than min_gap", w.spawn_gap(), Config.LATER_NIGHTS.min_gap)
	w.night = 18 # the floor is a guard for the nights past twenty, not a cap on the crowds before them
	_expect(out, "up to night 18 the floor never shortens a gap", w.spawn_gap() > Config.LATER_NIGHTS.min_gap, true)
	w.night = 60
	_expect(out, "and a boss night's come further apart than that", is_equal_approx(w.spawn_gap(), Config.LATER_NIGHTS.min_gap * Config.BOSS.spawn_mult), true)
	return out


## Config.TIERS: a stronger tier is its kind's row with hp and score multiplied and rounded up, speed and smother
## multiplied, and (tier 3) less knockback; a kill of one scores its tier's worth and says which tier it was; the
## torch is smothered harder; a big slime breaks into halves of its own tier. Tier 1 is the row itself.
static func _tier_stats() -> Array:
	var out := []
	for kind in Config.ENEMY_TYPES:
		var base: Dictionary = Config.ENEMY_TYPES[kind]
		_expect(out, "%s at tier 1 is its row" % kind, Enemy.row(kind, 1) == base, true)
		if base.get("boss", false):
			continue
		var frail: bool = base.get("frail", false)
		for t in Config.TIERS.size():
			var up: Dictionary = Config.TIERS[t]
			var r: Dictionary = Enemy.row(kind, t + 2)
			_expect(out, "%s tier %d: hp, speed, smother, score" % [kind, t + 2], [r.hp, snappedf(r.speed, 0.001), snappedf(r.smother, 0.001), r.score],
				[base.hp if frail else Enemy.scaled_hp(base.hp, up.hp), snappedf(base.speed * up.speed, 0.001), snappedf(base.get("smother", 1.0) * up.smother, 0.001), ceili(base.get("score", Config.SCORE.kill) * up.score)])
		_expect(out, "%s: each tier is tougher than the one below, unless the kind is frail" % kind, base.hp <= Enemy.row(kind, 2).hp and Enemy.row(kind, 2).hp <= Enemy.row(kind, 3).hp and Enemy.row(kind, 3).hp > base.hp, not frail)
	var e = Enemy.new("slime", Vector2.ZERO, 3)
	_expect(out, "an enemy made at a tier has its tier's row and hp", [e.tier, e.hp, is_same(e.T, Enemy.row("slime", 3))], [3, Enemy.row("slime", 3).hp, true])
	# a kill scores the tier's worth and the event names the tier, so the E1 count can follow it
	var w = _night(DARK)
	var red = Enemy.new("slime", w.player.pos + NEAR, 3)
	red.hp = 1
	w.enemies.append(red)
	var before: int = w.score
	var tiers := []
	for i in SWING:
		_play(w, 1, "attack" if i == 0 else "")
		for ev in w.events:
			if ev.kind == "kill":
				tiers.append(ev.tier)
	_expect(out, "a red slime's kill scores its tier's worth and says its tier", [w.score - before, tiers], [Enemy.row("slime", 3).score, [3]])
	# smother
	for t in [1, 3]:
		w = _night(DARK)
		var s = Enemy.new("slime", Config.TORCH.pos, t)
		s.at_torch = true
		w.enemies.append(s)
		_expect(out, "a tier %d slime at the torch smothers it by its row's smother" % t, snappedf(w.burn_rate() - w.burn(), 0.001), snappedf(Config.TORCH.smother * Enemy.row("slime", t).get("smother", 1.0), 0.001))
	# knockback
	var pushed := []
	for t in [1, 3]:
		w = _night(DARK)
		var s = Enemy.new("slime", w.player.pos + NEAR, t)
		s.hp = 99
		w.enemies.append(s)
		_play(w, SWING, "attack")
		pushed.append(s.knock.length() + s.vel.length())
	_expect(out, "a red slime is knocked back less than a green one", pushed[1] < pushed[0] * 0.8, true)
	# splits
	w = _night(DARK)
	var big = Enemy.new("big_slime", w.player.pos + NEAR, 2)
	big.hp = 1
	w.enemies.append(big)
	_play(w, SWING, "attack")
	_expect(out, "an orange big slime breaks into orange slimes", w.enemies.map(func(h): return [h.kind, h.tier]), [["slime", 2], ["slime", 2]])
	return out


## Config.TIER_NIGHTS: before its first row every enemy is tier 1 and no roll is made for it (the rng moves as it
## did before tiers, so those nights are the same game); from a row on, the tiers come in its shares, those that
## come along with an enemy share its tier, the strongest grow commoner night by night, and a boss stays tier 1.
static func _tier_nights() -> Array:
	var out := []
	var first: int = Config.TIER_NIGHTS[0].from
	for night in range(1, first + 1):
		var w = _night(DARK)
		w.night = night
		var ref := RandomNumberGenerator.new() # check-ok: replays the world's own draws to count them
		ref.seed = w.seed_value
		ref.state = w.rng.state()
		w.next_spawn = 0.0
		_play(w, 1)
		var draws := 2 + (1 if night >= first else 0) # the kind, the spot on the edge, and (from the first row) the tier
		for i in draws:
			ref.randf()
		_expect(out, "night %d: a spawn draws %d numbers from the rng" % [night, draws], w.rng.state(), ref.state)
	var last_strong := -1.0
	for r in Config.TIER_NIGHTS:
		var strong: float = r.shares[-1] / r.shares.reduce(func(a, b): return a + b, 0.0)
		_expect(out, "from night %d the strongest tier is no rarer than before" % r.from, strong >= last_strong, true)
		last_strong = strong
	_expect(out, "late on, the strongest tier is the commonest", Config.TIER_NIGHTS[-1].shares.max() == Config.TIER_NIGHTS[-1].shares[-1], true)
	for night in [first - 1, first, 12, 18]:
		var w = _night(DARK)
		w.night = night
		var seen := {}
		var mixed := 0
		var spawns := 400
		for i in spawns:
			w.enemies = []
			w.next_spawn = 0.0
			_play(w, 1)
			for e in w.enemies:
				seen[e.tier] = seen.get(e.tier, 0) + 1
			if w.enemies.any(func(e): return e.tier != w.enemies[0].tier):
				mixed += 1
		var shares: Array = w.tier_shares() if not w.tier_shares().is_empty() else [1.0]
		var total: float = shares.reduce(func(a, b): return a + b, 0.0)
		var leads := 0
		for t in seen:
			leads += seen[t]
		for t in range(1, shares.size() + 1):
			var want: float = shares[t - 1] / total
			var got: float = float(seen.get(t, 0)) / leads
			_expect(out, "night %d: tier %d comes about %.0f%% of the time" % [night, t, want * 100.0], absf(got - want) < 0.07 and (want > 0.0) == (got > 0.0), true)
		_expect(out, "night %d: no tier above the table's" % night, seen.keys().all(func(t): return t <= shares.size()), true)
		_expect(out, "night %d: an enemy and those that come along with it are of one tier" % night, mixed, 0)
	var w = _night(DARK)
	w.night = 21
	w._plan_night()
	w.time = Config.NIGHT.length * Config.BOSS.at + Config.BOSS.apart * 2
	_play(w, 2)
	_expect(out, "bosses are tier 1 on a late night", w.enemies.filter(func(e): return e.T.get("boss", false)).map(func(e): return e.tier), [1, 1, 1])
	return out


## A tier is the same picture in other colours (src/art/sprites.gd TIERS): every pixel is where its frame's is and
## as see-through, the outline and the eyes keep their colour, and every other pixel takes its tier's colour. The
## first sighting of a tier has its own line, named by its colour.
static func _tier_looks() -> Array:
	var out := []
	for name in Sprites.tier_names():
		var frame: String = name.get_slice("~", 0)
		var a := Sprites.image(frame)
		var b := Sprites.image(name)
		var grid := Sprites.rows(frame)
		var wrong := 0
		var kept := 0
		var changed := 0
		for y in grid.size():
			for x in grid[y].length():
				var key: String = grid[y][x]
				if a.get_pixel(x, y).a != b.get_pixel(x, y).a:
					wrong += 1
				elif Sprites.TIER_KEEP.has(key) and not Sprites.tier_colours(name).has(key): # a tier may name white: its eyes' glint
					kept += 0 if a.get_pixel(x, y) == b.get_pixel(x, y) else 1
				elif a.get_pixel(x, y) != b.get_pixel(x, y) or key in ["e", "i", "l"]: # eyes may keep their colour
					changed += 1
				else:
					wrong += 1
		_expect(out, "%s: the same shape, outline and whites kept, every other colour swapped" % name, [a.get_size() == b.get_size(), wrong, kept, changed > 0], [true, 0, 0, true])
		_expect(out, "%s: its feet are where its frame's are" % name, Sprites.foot(name), Sprites.foot(frame))
	var lines := {}
	for kind in Looks.TIER_NAMES:
		for t in Config.TIERS.size():
			var line := Looks.hint(Looks.thing(kind, t + 2))
			_expect(out, "%s tier %d has a first-sighting line of its own" % [kind, t + 2], line != "" and not lines.has(line) and line != Looks.hint(kind), true)
			lines[line] = true
	_expect(out, "an orange slime is told as one", Looks.hint(Looks.thing("slime", 2)).begins_with("주황 슬라임: "), true)
	_expect(out, "a tier's bits are in its colours", Looks.bit_colours("slime", 3) != Looks.bit_colours("slime", 1), true)
	return out



## The characters (Config.CHARACTERS): the knight is the keeper as it always was (Config.PLAYER untouched, every
## upgrade as its row reads); each character's numbers are PLAYER with its stats over them; every one has a name, a
## description, a weakness line and bars; a run starts again with another keeper by choose(), on the seed it is
## handed.
static func _characters() -> Array:
	var out := []
	var w = World.new(1)
	_expect(out, "a world starts with the knight", w.character, "knight")
	_expect(out, "the knight's numbers are Config.PLAYER's", w.stats, Config.PLAYER)
	for id in Config.UPGRADES:
		var row: Dictionary = Config.UPGRADES[id].duplicate()
		row.erase("as")
		_expect(out, "the knight's %s reads as its row" % id, World.upgrade_row(id, "knight"), row)
	for id in Config.CHARACTERS:
		var c: Dictionary = Config.CHARACTERS[id]
		for key in ["name", "text", "trait", "bars", "stats"]:
			_expect(out, "character %s has %s" % [id, key], c.has(key), true)
		for key in c.stats:
			_expect(out, "character %s's stat %s is one PLAYER has" % [id, key], Config.PLAYER.has(key) or key in ["bolt", "chop"], true)
		var cw = World.new(1, id)
		_expect(out, "%s's max hp is its hp" % id, cw.max_hp(), c.stats.get("hp", Config.PLAYER.hp))
		_expect(out, "%s starts with full hearts" % id, cw.player.hp, cw.max_hp())
	var a = World.new(5)
	a.choose("mage", 5)
	var b = World.new(5, "mage")
	_expect(out, "choose() starts the run again as a world made with that keeper", [a.character, a.offer, a.player.hp, a.rng.state()], [b.character, b.offer, b.player.hp, b.rng.state()])
	_expect(out, "the knight's offer at dusk does not change when the world is made for it", World.new(5, "knight").offer, World.new(5).offer)
	return out


## The woodcutter's axe chops (attack "chop"): slower than the sword (its blow lands later and the swing lasts
## longer), and it comes down on a round in front of him, Config.CHARACTERS' chop: ahead pixels along his facing,
## radius pixels wide. A body a hair inside the round's far edge is struck, a hair outside is not; what presses
## against his back or his side is not struck (the sword's wide arc cuts both); a spin still goes round. It strikes
## hard (2 a blow: a slime falls at once) and knocks back further, lands at attack_hit_at and not before, strikes
## what comes into the round while the blow lands and not after, and the long haft and the wide chop move and widen
## the round.
static func _woodcutter() -> Array:
	var out := []
	var C: Dictionary = World.character_stats("woodcutter")
	var R: float = Config.ENEMY_TYPES.slime.radius
	var body: float = Config.PLAYER.radius
	_expect(out, "the axe swings slower than the sword", C.attack_time > Config.PLAYER.attack_time and C.attack_hit_at > Config.PLAYER.attack_hit_at, true)
	_expect(out, "the woodcutter chops", [C.attack, C.chop.has("ahead"), C.chop.has("radius")], ["chop", true, true])
	_expect(out, "the woodcutter aims as far as the round's far edge", World.new(1, "woodcutter").attack_range(), C.chop.ahead + C.chop.radius)
	# Where each slime stands, facing right, and whether the chop strikes it; the knight's sword against the same.
	var spots := [
		["in the middle of the round", Vector2(C.chop.ahead, 0.0), true, true],
		["a hair inside the far edge", Vector2(C.chop.ahead + C.chop.radius + R - 0.5, 0.0), true, false],
		["a hair outside the far edge", Vector2(C.chop.ahead + C.chop.radius + R + 0.5, 0.0), false, false],
		["a hair inside the edge, off to the side", Vector2(C.chop.ahead, 0.0) + Vector2.from_angle(1.2) * (C.chop.radius + R - 0.5), true, null],
		["a hair outside the edge, off to the side", Vector2(C.chop.ahead, 0.0) + Vector2.from_angle(1.2) * (C.chop.radius + R + 0.5), false, null],
		["pressed against his back", Vector2(-(body + R - 1.0), 0.0), false, true],
		["pressed against his side", Vector2(0.0, body + R - 1.0), false, true],
		["at his side, a step off", Vector2(0.0, body + R + 3.0), false, true],
		["behind him, a step off", Vector2(-(body + R + 3.0), 0.0), false, false],
	]
	for spot in spots: # [where, from the woodcutter, struck by the chop, struck by the sword (null: not compared)]
		for who in ["woodcutter", "knight"] if spot[3] != null else ["woodcutter"]:
			var w = _night(DARK, [], who)
			w.player.invuln = NEVER # what presses against him would hurt him and knock him about
			var e = _planted(w, "slime", spot[1])
			if who == "woodcutter":
				_expect(out, "World.in_chop and the hit agree on a slime %s" % spot[0], w.in_chop(e.pos, R), spot[2])
			w.player.attack_t = 0.0 # a swing just begun, facing right (pressing attack would turn it to the slime)
			w.player.struck = []
			_play(w, roundi(w.stat("attack_time") / Config.STEP))
			_expect(out, "a slime %s is struck by the %s" % [spot[0], who], e.hp < e.full_hp, spot[2] if who == "woodcutter" else spot[3])
	# A spin still goes round: the one against his back is cut then.
	var sw = _night(DARK, ["spin"], "woodcutter")
	sw.player.invuln = NEVER
	sw.player.swings = 2 # the next is the third: a spin
	var back = _planted(sw, "slime", Vector2(-(body + R - 1.0), 0.0))
	_play(sw, 1, "attack")
	_play(sw, SWING * 2)
	_expect(out, "the woodcutter's spin goes round: the slime at his back is struck", back.hp < back.full_hp, true)
	# The blow: not before attack_hit_at, 2 a blow, push times the sword's knockback.
	var w = _night(DARK, [], "woodcutter")
	var slime = _add(w, "slime", Vector2(C.chop.ahead, 0.0))
	var big = _add(w, "big_slime", Vector2(C.chop.ahead, 0.0).rotated(-0.5))
	w.player.attack_t = 0.0
	w.player.struck = []
	var land: int = ceili(C.attack_hit_at / Config.STEP - 0.0001)
	_play(w, land - 1)
	_expect(out, "the axe's blow has not landed before attack_hit_at", slime.hp, Config.ENEMY_TYPES.slime.hp)
	_play(w, 1)
	var axe_knock: float = big.knock.length() # in the step the blow lands
	_expect(out, "the axe lands on the step attack_hit_at is reached", [slime.hp, big.hp], [maxi(0, Config.ENEMY_TYPES.slime.hp - C.damage), Config.ENEMY_TYPES.big_slime.hp - C.damage])
	var k = _night(DARK)
	var kbig = _add(k, "big_slime", NEAR)
	k.player.attack_t = 0.0
	k.player.struck = []
	var sword_knock := 0.0
	for i in roundi(Config.PLAYER.attack_hit_until / Config.STEP):
		_play(k, 1)
		if sword_knock == 0.0 and kbig.hp < kbig.full_hp:
			sword_knock = kbig.knock.length()
	_expect(out, "the sword does its damage", kbig.hp, Config.ENEMY_TYPES.big_slime.hp - Config.PLAYER.damage)
	_expect(out, "the axe knocks back push times as far as the sword", snappedf(axe_knock / maxf(sword_knock, 0.001), 0.01), C.push)
	_play(w, roundi(C.attack_time / Config.STEP))
	_expect(out, "the axe's swing is over after its attack_time", w.player.attack_t, -1.0)
	# Into the round while the blow lands: struck. After attack_hit_until: not.
	var into := land + 2
	for at in [into, ceili(C.attack_hit_until / Config.STEP) + 1]:
		var t = _night(DARK, [], "woodcutter")
		t.player.attack_t = 0.0
		t.player.struck = []
		_play(t, at)
		var late = _planted(t, "slime", Vector2(C.chop.ahead, 0.0))
		_play(t, SWING)
		_expect(out, "a slime that comes into the round %d steps in: struck" % at, late.hp < late.full_hp, at == into)
	# The bot chops only when the blow would strike (World.foe_in_reach), stands with the foe under the round, and lands.
	var b = _night(DARK, [], "woodcutter")
	b.player.invuln = NEVER
	var dummy = _planted(b, "big_slime", Vector2(-40.0, 25.0)) # knocked about by each blow, so the bot must follow it
	dummy.hp = 1000
	var bot = Bot.new(1)
	var starts := 0
	var blind := 0
	for i in 300:
		var f = bot.frame(b)
		if f.is_pressed("attack") and b.player.attack_t < 0.0 and not b.foe_in_reach(b.player.pos):
			blind += 1
		var was: float = b.player.attack_t
		b.step(f)
		starts += 1 if was < 0.0 and b.player.attack_t >= 0.0 else 0
	_expect(out, "the bot never chops where the blow would strike nothing", blind, 0)
	_expect(out, "the bot chops a foe it fights, about as often as the axe lets it (5 seconds)", [starts > 0, starts >= 300 / ceili(C.attack_time / Config.STEP) / 2], [true, true])
	_expect(out, "the bot's chops land", dummy.hp < 1000, true)
	# With the long haft at its top the round starts past a bat at its feet: the bot steps back before it chops.
	var h = _night(DARK, ["long_blade", "long_blade"], "woodcutter")
	h.player.invuln = NEVER
	var bat = _planted(h, "bat", Vector2(3.0, 0.0))
	var hbot = Bot.new(1)
	var hblind := 0
	for i in 120:
		var f = hbot.frame(h)
		if f.is_pressed("attack") and h.player.attack_t < 0.0 and not h.foe_in_reach(h.player.pos):
			hblind += 1
		h.step(f)
	_expect(out, "the bot does not chop at a bat under its feet, outside the round; it steps back and cuts it", [hblind, bat.dead], [0, true])
	# The upgrades: the long haft brings the round further out, the wide chop widens it.
	for run in [[["long_blade"], 5.0, 0.0], [["long_blade", "long_blade"], 9.0, 0.0], [["wide_swing"], 0.0, 3.0], [["wide_swing", "wide_swing"], 0.0, 5.0],
			[["long_blade", "wide_swing"], 5.0, 3.0]]:
		var u = _night(DARK, run[0], "woodcutter")
		_expect(out, "the woodcutter's round with %s" % [run[0]], [u.chop_ahead(), u.chop_radius()], [C.chop.ahead + run[1], C.chop.radius + run[2]])
		var reach_edge: float = u.chop_ahead() + u.chop_radius() + R - 0.5 # struck now, past the plain round's edge
		var gain = _planted(u, "slime", Vector2(reach_edge, 0.0))
		u.player.attack_t = 0.0
		u.player.struck = []
		_play(u, SWING)
		_expect(out, "with %s a slime %.1f px ahead (past the plain round) is struck" % [run[0], reach_edge], [reach_edge > C.chop.ahead + C.chop.radius + R, gain.hp < gain.full_hp], [true, true])
	return out


const PACK := ["big_pack", "big_pack"] # the big pack at its second level: the woodcutter carries three


## The woodcutter carries one log, as the knight does, until the big pack (big_pack) adds more: two levels, three
## logs. He picks up one a step while there is room, never more; he walks slower with each (carry_speed, carry_slow less a log more); at the torch every log goes
## in, each worth its fuel (and his log_bonus), its score and its "fed" event; a thief takes one log of the stack; the
## attack key puts them all down.
static func _stack() -> Array:
	var out := []
	var C: Dictionary = World.character_stats("woodcutter")
	var bare = _night(Vector2(0.0, 80.0), [], "woodcutter")
	bare.logs = [bare.player.pos, bare.player.pos]
	_play(bare, 3)
	_expect(out, "without the big pack the woodcutter carries one log", [bare.carry(), bare.player.held, bare.logs.size()], [1, 1, 1])
	var w = _night(Vector2(0.0, 80.0), PACK, "woodcutter")
	_expect(out, "the big pack's two levels: three logs", w.carry(), C.carry + 2)
	for i in w.carry() + 1:
		w.logs.append(w.player.pos)
	for i in w.carry() + 2:
		_play(w, 1)
	_expect(out, "the woodcutter picks up logs until his arms are full, and no more", [w.player.held, w.logs.size()], [w.carry(), 1])
	var k = _night(Vector2(0.0, 80.0))
	k.logs = [k.player.pos, k.player.pos]
	_play(k, 3)
	_expect(out, "the knight carries one log", [k.player.held, k.logs.size()], [1, 1])
	var speeds := []
	for n in [1, 2, 3]:
		var s = _night(Vector2(0.0, 80.0), PACK, "woodcutter")
		for i in n:
			s.player.take_log(s.carry())
		_play(s, 1, "", "right")
		speeds.append(snappedf(s.player.vel.x, 0.01))
	_expect(out, "the woodcutter walks slower with each log", speeds, [C.carry_speed, C.carry_speed - C.carry_slow, C.carry_speed - 2.0 * C.carry_slow])
	_expect(out, "with his full stack he is no faster than the knight with one", speeds[2] <= Config.PLAYER.carry_speed, true)
	var q = _night(Vector2(0.0, 80.0), ["quick_hands"] + PACK, "woodcutter")
	for i in 3:
		q.player.take_log(q.carry())
	_play(q, 1, "", "right")
	_expect(out, "quick hands: a full stack does not slow him", q.player.vel.x, C.speed)
	# At the torch: all of them go in.
	w = _night(Vector2(0.0, 30.0), PACK, "woodcutter")
	w.fuel = 10.0
	for i in 3:
		w.player.take_log(w.carry())
	w.player.pos = Config.TORCH.pos + Vector2(0.0, Config.TORCH.reach)
	var score: int = w.score
	var told := _play(w, 1)
	_expect(out, "feeding the torch puts every log in", [w.player.held, w.player.carrying], [0, false])
	_expect(out, "each log is worth its fuel and the woodcutter's bonus", w.fuel, minf(w.max_fuel(), 10.0 + 3.0 * (Config.TORCH.log_fuel + C.log_bonus) - w.burn() * Config.STEP))
	_expect(out, "each log fed scores and is told", [w.score - score, told.count("fed")], [3 * Config.SCORE.log, 3])
	# A thief takes one.
	w = _night(Vector2(0.0, 80.0), PACK, "woodcutter")
	for i in 3:
		w.player.take_log(w.carry())
	w.player.invuln = NEVER
	var thief = _add(w, "thief", Vector2(3.0, 0.0))
	_play(w, 1)
	_expect(out, "a thief takes one log of the woodcutter's stack", [w.player.held, thief.carrying], [2, true])
	# The attack key puts them all down, and the axe comes down in the same press.
	_play(w, 1, "attack")
	_expect(out, "the attack key puts every log down and swings the axe", [w.player.held, w.player.carrying, w.logs.size(), w.player.attack_t >= 0.0], [0, false, 2, true])
	# Carrying a full stack, with an enemy where the axe comes down: one press hurts it.
	var c = _night(DARK, PACK, "woodcutter")
	for i in 3:
		c.player.take_log(c.carry())
	var foe = _add(c, "slime", c.player.face * c.chop_ahead())
	c.player.invuln = NEVER
	var foe_hp: int = foe.hp
	_play(c, 1, "attack")
	_play(c, SWING)
	_expect(out, "carrying three logs, one press of the attack key chops the enemy in front", [c.player.held, foe.hp < foe_hp or foe.dead], [0, true])
	return out


## The ember mage: 60 hp (3 hearts' worth); the attack shoots an ember along World.aim() at attack_hit_at (once a shot); it flies
## bolt.speed and burns the first enemy it touches, bolt.damage, lit_bonus more to one in the torch's light; a shade
## in the dark lets it through; the ember is drawn (Painter.bolt_discs) where it is and as big as what it hits; the
## spin upgrade as the mage has it fans three embers out every few shots; the bot as the mage shoots and backs off.
static func _mage() -> Array:
	var out := []
	var B: Dictionary = World.character_stats("mage").bolt
	var w = _night(DARK, [], "mage")
	_expect(out, "the mage has 4 hearts' worth of hp", [w.max_hp(), w.player.hp], [4 * HEART, 4 * HEART])
	var slime = _add(w, "big_slime", Vector2(40.0, 0.0))
	slime.T = slime.T.duplicate()
	slime.T.speed = 0.0
	_play(w, 1, "attack")
	_expect(out, "no ember before attack_hit_at", w.bolts.size(), 0)
	_play(w, roundi(w.stat("attack_hit_at") / Config.STEP))
	_expect(out, "one ember at attack_hit_at", w.bolts.size(), 1)
	var painter = Painter.new(1)
	var discs: Array = Painter.bolt_discs(w)
	_expect(out, "the ember is drawn where it is, as big as it hits", [discs[0][0], discs[0][1]], [w.bolts[0].pos, w.bolt_radius()])
	_expect(out, "the ember flies the aimed way at bolt.speed", snappedf(w.bolts[0].dir.x, 0.001), 1.0)
	_play(w, 30)
	_expect(out, "the ember burns a big slime in the dark for bolt.damage", slime.hp, Config.ENEMY_TYPES.big_slime.hp - B.damage)
	_expect(out, "the ember stops at the enemy it burns", w.bolts.size(), 0)
	# In the light: lit_bonus more.
	w = _night(Vector2(-40.0, 0.0), [], "mage")
	var lit = _add(w, "big_slime", Vector2(40.0, 0.0))
	lit.T = lit.T.duplicate()
	lit.T.speed = 0.0
	_play(w, 40, "attack")
	_expect(out, "the ember burns an enemy in the torch's light for damage + lit_bonus", lit.hp, Config.ENEMY_TYPES.big_slime.hp - B.damage - B.lit_bonus)
	w = _night(Vector2(-40.0, 0.0), ["fire_blade"], "mage")
	lit = _add(w, "big_slime", Vector2(40.0, 0.0))
	lit.T = lit.T.duplicate()
	lit.T.speed = 0.0
	_play(w, 40, "attack")
	_expect(out, "the fire upgrade as the mage has it: lit_damage more in the light", lit.hp, Config.ENEMY_TYPES.big_slime.hp - B.damage - B.lit_bonus - Config.UPGRADES.fire_blade.lit_damage)
	# A shade in the dark lets it through (the ember is spent on it all the same).
	w = _night(DARK, [], "mage")
	var shade = _add(w, "shade", Vector2(40.0, 0.0))
	shade.T = shade.T.duplicate()
	shade.T.speed = 0.0
	var told := _play(w, 40, "attack")
	_expect(out, "an ember through a shade in the dark: passed, no hp lost", [shade.hp, told.has("passed")], [Config.ENEMY_TYPES.shade.hp, true])
	# It stops at the first enemy unless it pierces.
	w = _night(DARK, [], "mage")
	var first = _add(w, "big_slime", Vector2(30.0, 0.0))
	var second = _add(w, "big_slime", Vector2(60.0, 0.0))
	for e in [first, second]:
		e.T = e.T.duplicate()
		e.T.speed = 0.0
	_play(w, 40, "attack")
	_expect(out, "in the dark the ember (pierce %d) burns the first enemy in line and not the one behind" % B.pierce, [first.hp < first.full_hp, second.hp], [true, second.full_hp])
	w = _night(Vector2(-50.0, 0.0), [], "mage") # in the light: it goes through lit_pierce more
	var line := []
	for i in B.lit_pierce + 2:
		var e = _add(w, "big_slime", Vector2(25.0 + 38.0 * i, 0.0)) # apart by more than a burst (bolt.splash)
		e.T = e.T.duplicate()
		e.T.speed = 0.0
		line.append(e)
	_play(w, 40, "attack")
	var burnt := line.map(func(e): return e.hp < e.full_hp)
	var want := []
	for i in line.size():
		want.append(i <= B.pierce + B.lit_pierce)
	_expect(out, "in the light the ember goes through lit_pierce (%d) more and stops at the next" % B.lit_pierce, burnt, want)
	# The fan: the spin upgrade as the mage has it.
	w = _night(DARK, ["spin"], "mage")
	var shots := []
	for i in 3:
		_play(w, 1, "attack")
		_play(w, roundi(w.stat("attack_hit_at") / Config.STEP) + 1)
		shots.append(w.bolts.size())
		w.bolts = []
		_play(w, roundi(w.stat("attack_time") / Config.STEP))
	_expect(out, "three embers in a fan on the third shot with the mage's spin", shots, [1, 1, 3])
	# It aims as far as the ember flies: an enemy well past a sword's reach turns the shot.
	w = _night(DARK, [], "mage")
	_add(w, "slime", Vector2(0.0, 60.0))
	w.player.face = Vector2.RIGHT
	_play(w, 1, "attack")
	_expect(out, "the mage's shot turns to an enemy 60 pixels off, within the ember's range", w.player.face.y > 0.99, true)
	# Bot: shoots a slime coming close, and backs off.
	var bot = Bot.new(1)
	w = _night(Vector2(0.0, 60.0), [], "mage")
	_add(w, "slime", Vector2(30.0, 0.0))
	var f = bot.frame(w)
	_expect(out, "the bot as the mage shoots what comes close", f.pressed.has("attack"), true)
	_expect(out, "the bot as the mage backs away from it", f.held.has("left") and not f.held.has("right"), true)
	# With the torch low and wood about, it keeps hauling: shoots on its way, and never drops its log to fight
	# something that is not right on it.
	w = _night(Vector2(0.0, 60.0), [], "mage")
	w.fuel = 0.3 * w.max_fuel()
	w.logs = [w.player.pos + Vector2(-60.0, 0.0)]
	_add(w, "slime", Vector2(30.0, 0.0))
	f = bot.frame(w)
	_expect(out, "a hungry torch: the bot as the mage shoots on its way to the wood", [f.pressed.has("attack"), f.held.has("left")], [true, true])
	w.player.take_log(w.carry())
	w.logs = []
	w.enemies[0].pos = w.player.pos + Vector2(Bot.SHOOT_DROP + 2.0, 0.0)
	f = bot.frame(w)
	_expect(out, "the bot as the mage does not drop its log for an enemy %.0f pixels off" % (Bot.SHOOT_DROP + 2.0), f.pressed.has("attack"), false)
	return out


## What looks hit by an ember is hit (World.in_bolt): a body whose edge it passes within its radius of, along its
## whole flight, up to bolt range plus the two radii; not one half a pixel further out, nor past the range.
static func _bolt_edges() -> Array:
	var out := []
	var B: Dictionary = World.character_stats("mage").bolt
	var r: float = Config.ENEMY_TYPES.big_slime.radius
	for case in [[Vector2(50.0, r + B.radius - 0.5), true], [Vector2(50.0, r + B.radius + 0.5), false],
			[Vector2(B.range + r + B.radius - 0.5, 0.0), true], [Vector2(B.range + r + B.radius + 0.5, 0.0), false]]:
		var w = _night(Vector2(-150.0, -60.0), [], "mage")
		var e = _add(w, "big_slime", case[0])
		e.T = e.T.duplicate()
		e.T.speed = 0.0
		w.player.face = Vector2.RIGHT
		w.player.attack_t = w.stat("attack_hit_at") - Config.STEP * 0.5 # fires on the next step, facing right
		_play(w, roundi(B.range / B.speed / Config.STEP) + 5)
		_expect(out, "an ember past a big slime at %s: hit" % case[0], e.hp < e.full_hp, case[1])
	_expect(out, "in_bolt: a body touching the stretch flown", World.in_bolt(Vector2.ZERO, Vector2(10.0, 0.0), 3.0, Vector2(5.0, 7.9), 5.0), true)
	_expect(out, "in_bolt: a body just clear of it", World.in_bolt(Vector2.ZERO, Vector2(10.0, 0.0), 3.0, Vector2(5.0, 8.1), 5.0), false)
	return out


## Upgrades read for the character that takes them (UPGRADES' as): the mage's long blade sends the ember further and
## leaves the reach alone, its wide swing makes the ember bigger and leaves the arc alone, its spin is a fan; the
## woodcutter's are named for the axe; every character's every level has a name and a text, and the mage's sword
## upgrades say nothing of a sword.
static func _character_upgrades() -> Array:
	var out := []
	var B: Dictionary = World.character_stats("mage").bolt
	var w = _night(DARK, ["long_blade"], "mage")
	_expect(out, "the mage's long blade: the ember flies 30 further, the reach is as it was", [w.bolt_range(), w.reach()], [B.range + 30.0, Config.PLAYER.reach])
	_expect(out, "the mage aims as far as the ember flies", w.attack_range(), w.bolt_range())
	w.picks.append("long_blade")
	_expect(out, "the mage's long blade at level 2: 50 further", w.bolt_range(), B.range + 50.0)
	w = _night(DARK, ["wide_swing", "wide_swing"], "mage")
	_expect(out, "the mage's wide swing at level 2: the ember is 3.5 bigger, the arc as it was", [w.bolt_radius(), w.arc()], [B.radius + 3.5, Config.PLAYER.arc])
	w = _night(DARK, ["spin"], "mage")
	_expect(out, "the mage's spin: no swing goes round", [w.mod("spin_every", 0), w.mod("spread_every", 0)], [0, 3])
	w = _night(DARK, ["long_blade", "vampire", "vampire"], "woodcutter")
	_expect(out, "the woodcutter's upgrades work as the knight's (the long haft also brings the chop out)", [w.reach(), w.vamp_need(), w.chop_ahead()], [Config.CHARACTERS.woodcutter.stats.reach + 8.0, 5, Config.CHARACTERS.woodcutter.stats.chop.ahead + 5.0])
	for id in ["long_blade", "wide_swing", "spin"]:
		for n in range(1, World.max_level(id) + 1):
			var u := World.upgrade(id, n, "woodcutter")
			if "휘두르기" in u.name or "베" in u.name + u.text:
				out.append("the woodcutter's %s at level %d still speaks of a sweep: %s / %s" % [id, n, u.name, u.text])
	for who in Config.CHARACTERS:
		for id in Config.UPGRADES.keys().filter(func(i): return World.open_to(i, who)):
			for n in range(1, World.max_level(id) + 1):
				var u := World.upgrade(id, n, who)
				if not (u.get("name", "") != "" and u.get("text", "") != ""):
					out.append("%s's %s at level %d has no name or text" % [who, id, n])
				if who == "mage" and Looks.side(id) == "keeper" and ("칼" in u.name + u.text or "베" in u.name + u.text):
					out.append("the mage's %s at level %d still speaks of a sword: %s / %s" % [id, n, u.name, u.text])
				if who == "woodcutter" and "칼" in u.name + u.text:
					out.append("the woodcutter's %s at level %d still speaks of a sword: %s / %s" % [id, n, u.name, u.text])
	_expect(out, "the knight's card texts are the rows'", World.upgrade("vampire", 2, "knight").text, Config.UPGRADES.vampire.levels[0].text)
	return out



## The dressed-up warnings keep the sizes the rules hurt at: the slime king's marked landing is drawn at the shock of
## the leap or hop under way (Painter.mark_radius), the debris its landing throws out ends at that shock (the "landed"
## event carries it), and the chevrons on a boar's band slide along its line, from the boar to where the charge ends,
## inside the band, toward its end and faster as the wind-up runs out.
static func _fx_sizes() -> Array:
	var out := []
	var L: Dictionary = Config.ENEMY_TYPES.slime_king.leap
	var w = _night(DARK)
	var king = _add(w, "slime_king", Vector2(-40.0, 0.0))
	_expect(out, "a leap's mark is drawn at its shock", Painter.mark_radius(king), L.shock)
	king.hops_left = 2
	_expect(out, "a hop's mark is drawn at the hop's shock", Painter.mark_radius(king), L.hops.shock)
	king.hops_left = 0
	king.move = "air"
	king.move_t = Config.STEP * 0.5
	king.move_to = king.pos + Vector2(10.0, 0.0)
	king.move_from = king.pos
	w.player.invuln = NEVER
	_play(w, 1)
	var landed: Array = w.events.filter(func(ev): return ev.kind == "landed")
	_expect(out, "a landing tells its shock", landed.map(func(ev): return ev.get("shock")), [L.shock])
	var fx = Effects.new(1)
	fx.step(w)
	_expect(out, "a landing throws one ring of debris", fx.rings.size(), 1)
	if fx.rings.size() == 1:
		var r: Dictionary = fx.rings[0]
		var radii := []
		for i in Effects.RINGS.debris[0]:
			radii.append(Effects.ring_radius(r))
			r.age += 1
		_expect(out, "the debris ends at the shock", snappedf(radii[-1], 0.001), L.shock)
		_expect(out, "the debris never goes past the shock", radii.all(func(x): return x <= L.shock + 0.001), true)
	var C: Dictionary = Config.ENEMY_TYPES.boar.charge
	w = _night(Vector2(-100.0, 30.0))
	w.fuel = 1.0e6
	var boar = _add(w, "boar", Vector2(-60.0, 0.0))
	boar.move_t = 0.0
	_play(w, 1)
	var first := []
	var slid := []
	for at in [2, 3, int(C.warn / Config.STEP) - 3, int(C.warn / Config.STEP) - 2]:
		while roundi((C.warn - boar.move_t) / Config.STEP) < at:
			_play(w, 1)
		var tips: PackedVector2Array = Painter.chevrons(boar)
		var length: float = boar.pos.distance_to(boar.charge_end())
		_expect(out, "there are chevrons on the band", tips.size() > 0, true)
		for t in tips:
			var along: float = (t - boar.pos).dot(boar.aim)
			if absf((t - boar.pos).dot(boar.aim.orthogonal())) > 0.01 or along < Painter.CHEVRON_SIZE - 0.01 or along > length + 0.01:
				out.append("a chevron's tip is off the band's line: %s" % (t - boar.pos))
				break
		first.append(((tips[0] - boar.pos).dot(boar.aim)) if tips.size() > 0 else 0.0)
	_expect(out, "a chevron's arms stay inside the band", Painter.CHEVRON_SIZE < boar.lane_half(), true)
	var early: float = fposmod(first[1] - first[0], Painter.CHEVRON_GAP)
	var late: float = fposmod(first[3] - first[2], Painter.CHEVRON_GAP)
	_expect(out, "the chevrons slide toward the end, faster as the wind-up runs out", early > 0.0 and late > early, true)
	out.append_array(_attack_fx())
	var B: Dictionary = World.character_stats("mage").bolt
	w = _night(DARK, [], "mage")
	_planted(w, "big_slime", Vector2(40.0, 0.0))
	var bfx = Effects.new(1)
	for i in 30:
		_play(w, 1, "attack" if i == 0 else "")
		bfx.step(w)
		if bfx.rings.size() > 0:
			break
	_expect(out, "an ember's burst throws one ring", bfx.rings.size(), 1)
	if bfx.rings.size() == 1:
		var ring: Dictionary = bfx.rings[0]
		var burst_radii := []
		for i in Effects.RINGS.burst[0]:
			burst_radii.append(Effects.ring_radius(ring))
			ring.age += 1
		_expect(out, "the burst's ring ends at the splash radius", snappedf(burst_radii[-1], 0.001), B.splash)
		_expect(out, "the burst's ring never goes past it", burst_radii.all(func(x): return x <= B.splash + 0.001), true)
	return out


## The keepers' own attacks are drawn as big as they hit: a swing's smear reaches exactly world.reach() (the long
## blade's too) and, over the swing, sweeps the whole arc world.swing_half() each side of the facing (and not past
## it); an ember's disc stays bolt_radius() however its middle flickers (the big ember's and each of a fan's too);
## an ember pops where it touched what it burned and fizzles exactly bolt_range() from where it was cast (the long
## ember's too); each keeper's blow plays its own mark; and the marks stay within Effects.MAX_FLASHES.
## The marks (Effects.flashes) the last fx.step() started: they are a step old.
static func _new_marks(fx) -> Array:
	return fx.flashes.filter(func(f): return f.age == 1)


static func _attack_fx() -> Array:
	var out := _chop_fx()
	var painter = Painter.new(1)
	for run in [[[], "knight"], [["long_blade", "long_blade"], "knight"], [["wide_swing"], "knight"], [["swift", "swift", "swift"], "knight"]]:
		var w = _night(DARK, run[0], run[1])
		var half: float = w.swing_half()
		var far := 0.0
		var low := INF
		var high := -INF
		_play(w, 1, "attack")
		for i in roundi(w.stat("attack_time") / Config.STEP) + 1:
			var centre: Vector2 = w.player.pos.round()
			for band in painter.smear(w):
				for at in band[0]:
					far = maxf(far, at.distance_to(centre))
					var turn: float = Vector2.RIGHT.angle_to(at - centre)
					low = minf(low, turn)
					high = maxf(high, turn)
			_play(w, 1)
		_expect(out, "the smear's outer edge is the reach (%s)" % [run], snappedf(far, 0.01), snappedf(w.reach(), 0.01))
		_expect(out, "the smear sweeps the whole arc and no further (%s)" % [run], [snappedf(low, 0.01), snappedf(high, 0.01)], [snappedf(-half, 0.01), snappedf(half, 0.01)])
	for run in [[[], 3], [["wide_swing", "wide_swing"], 3], [["spin"], 3], [["swift", "swift", "swift", "spin"], 3]]: # the big ember; the fan on its third shot
		var w = _night(DARK, run[0], "mage")
		w.player.swings = 2
		_play(w, 1, "attack")
		var radii := {}
		for i in 12:
			_play(w, 1)
			for d in Painter.bolt_discs(w):
				radii[snappedf(d[1], 0.001)] = true
		_expect(out, "every ember's disc is drawn as big as it hits, flicker or not (%s)" % [run[0]], radii.keys(), [snappedf(w.bolt_radius(), 0.001)])
	var cores: Array = Painter.BOLT_CORES.map(func(n): return Sprites.texture(n).get_width() / 2.0)
	_expect(out, "an ember's flickering middle and core stay inside its disc", Painter.BOLT_INNER.max() < 1.0 and cores.max() <= World.character_stats("mage").bolt.radius, true)
	for ups in [[], ["long_blade"], ["swift", "swift", "swift"]]:
		var w = _night(DARK, ups, "mage")
		var from: Vector2 = w.player.pos
		var fx = Effects.new(1)
		var marks := []
		for i in 60:
			_play(w, 1, "attack" if i == 0 else "")
			fx.step(w)
			marks.append_array(_new_marks(fx))
		var fizzles: Array = marks.filter(func(f): return f.kind == "fizzle")
		_expect(out, "an ember that hits nothing fizzles once, where its range ends (%s)" % [ups], fizzles.map(func(f): return snappedf(f.pos.distance_to(from), 0.01)), [snappedf(w.bolt_range(), 0.01)])
		_expect(out, "an ember that hits nothing pops nowhere (%s)" % [ups], marks.filter(func(f): return f.kind == "strike").size(), 0)
	for gap in [40.0, 6.0]: # in flight, and so close that the ember burns it on its first step and is gone
		var w = _night(DARK, [], "mage")
		var slime = _add(w, "big_slime", Vector2(gap, 0.0))
		slime.T = slime.T.duplicate()
		slime.T.speed = 0.0
		var fx = Effects.new(1)
		var told := []
		var marks := []
		var struck_at := Vector2.INF
		for i in 40:
			told.append_array(_play(w, 1, "attack" if i == 0 else ""))
			fx.step(w)
			for f in _new_marks(fx):
				marks.append(f)
				struck_at = slime.pos # where it was when burned (it is pushed off afterwards)
		_expect(out, "an ember that burns a big slime %d px off is told and pops once" % gap, [told.count("hit"), marks.size()], [1, 1])
		if marks.size() == 1:
			_expect(out, "the pop is where the ember touched it (%d px off)" % gap, [marks[0].kind, marks[0].frames, marks[0].pos.distance_to(struck_at) < w.bolt_radius() + slime.T.radius and (marks[0].pos - struck_at).x < 0.0], ["strike", Effects.STRIKES.mage.frames, true])
	var looks := {}
	for who in Effects.STRIKES:
		looks[Effects.STRIKES[who].frames] = who
	_expect(out, "each keeper's blow has its own mark", looks.size(), Config.CHARACTERS.size())
	for run in [[[], "knight"], [[], "woodcutter"], [["swift", "swift", "swift"], "knight"], [["swift", "swift", "swift"], "woodcutter"]]:
		var who: String = run[1]
		var w = _night(DARK, run[0], who)
		var slime = _add(w, "big_slime", NEAR)
		var fx = Effects.new(1)
		var juice = Juice.new(1)
		var marks := []
		var shook := false
		for i in SWING:
			_play(w, 1, "attack" if i == 0 else "")
			fx.step(w)
			juice.step(w)
			shook = shook or juice.shake_left > 0
			marks.append_array(_new_marks(fx))
		_expect(out, "the %s's blow does not shake the field %s" % [who, run[0]], shook, false)
		_expect(out, "the %s's blow plays its own mark once %s" % [who, run[0]], marks.map(func(f): return f.frames), [Effects.STRIKES[who].frames])
		var many = Effects.new(1)
		for i in Effects.MAX_FLASHES * 2:
			many._strike(Effects.STRIKES[who], Vector2.ZERO, Vector2.RIGHT)
		many.step(_night(DARK))
		_expect(out, "the marks stay within MAX_FLASHES (%s)" % who, many.flashes.size() <= Effects.MAX_FLASHES, true)
	return out


## The woodcutter's chop is drawn where and as big as it strikes: the swing sweeps no smear (a spin still does); while
## the blow lands, and only then, the dent's ring is world.chop_radius() about world.chop_centre() and every crack lies
## inside the round; the dust Effects throws out on each landing (one ring, struck or not) ends at the round's edge
## about the same centre; and the axe's head, down flat, lies on that centre. No chop shakes the field: one that kills
## three at once throws a ring of light (Effects.CRUSH) instead.
static func _chop_fx() -> Array:
	var out := []
	var painter = Painter.new(1)
	for run in [[], ["long_blade", "wide_swing"], ["long_blade", "long_blade", "wide_swing", "wide_swing"], ["swift", "swift", "swift"], ["fire_blade"]]:
		var w = _night(LIT if run.has("fire_blade") else DARK, run, "woodcutter")
		var fx = Effects.new(1)
		var shown := 0
		var heads := []
		var rings := []
		for turn in 2:
			w.player.face = Vector2.from_angle(1.9 * turn + 0.3)
			for i in roundi(w.stat("attack_time") / Config.STEP) + 2:
				_play(w, 1, "attack" if i == 0 else "")
				fx.step(w)
				for r in fx.rings.filter(func(x): return x.kind == "dust" and x.age == 1):
					rings.append(r)
				if not (painter.smear(w).is_empty() and painter.slash_lines(w).is_empty()):
					out.append("a chop draws a sweep's smear (%s)" % [run])
				var m: Dictionary = painter.chop_marks(w)
				var landing: bool = w.player.attack_t >= w.stat("attack_hit_at") and w.player.attack_t <= w.stat("attack_hit_until")
				if m.is_empty() != not landing:
					out.append("the chop's marks show %s the blow lands (%s at %.3f)" % ["outside the time" if landing == false else "not all the time", run, w.player.attack_t])
				if m.is_empty():
					continue
				shown += 1
				var centre: Vector2 = w.chop_centre(w.player.pos, w.player.face)
				_expect(out, "the dent is about the chop's centre and as wide as its round (%s)" % [run], [m.centre, m.radius], [centre, w.chop_radius()])
				for line in m.cracks:
					for at in line:
						if not w.in_chop(at, 0.0):
							out.append("a crack runs outside the round the chop strikes (%s, %s)" % [run, at - centre])
				var blade: Array = painter._blade(w)
				var sword: Texture2D = painter._sword_texture(w)
				var head: Vector2 = blade[0] + Vector2.from_angle(blade[1]) * (_steel_middle(sword_name(painter, w)) - Painter._grip(w).x) * blade[3]
				heads.append(head.distance_to(centre))
		_expect(out, "the chop's marks showed in each blow (%s)" % [run], shown > 0, true)
		_expect(out, "the axe's head comes down on the chop's centre (%s)" % [run], heads.filter(func(d): return d > 2.0), []) # the quiver moves it a pixel (diagonally, 1.41)
		_expect(out, "each chop throws one ring of dust (%s)" % [run], rings.size(), 2)
		for r in rings:
			var radii := []
			for i in Effects.RINGS.dust[0]:
				radii.append(Effects.ring_radius(r))
				r.age += 1
			_expect(out, "the dust ends at the round's edge (%s)" % [run], snappedf(radii[-1], 0.001), snappedf(w.chop_radius(), 0.001))
			_expect(out, "the dust never goes past it (%s)" % [run], radii.all(func(x): return x <= w.chop_radius() + 0.001), true)
	var spun = _night(DARK, ["spin"], "woodcutter")
	spun.player.swings = 2
	var swept := 0
	for i in SWING:
		_play(spun, 1, "attack" if i == 0 else "")
		swept += painter.smear(spun).size()
		if not painter.chop_marks(spun).is_empty():
			out.append("a spin draws a chop's dent")
	_expect(out, "the woodcutter's spin sweeps a smear round", swept > 0, true)
	# Bats in the round, killed by one chop: three never shake the field, they throw one crush wave (Effects.CRUSH);
	# two throw none.
	var crushes := []
	for n in [3, 2]:
		var w = _night(DARK, [], "woodcutter")
		w.player.invuln = NEVER # a hurt would flash the edge
		for i in n:
			_planted(w, "bat", Vector2(w.chop_ahead(), 0.0) + Vector2.from_angle((i - 1) * 1.6) * 4.0)
		var juice = Juice.new(1)
		var fx = Effects.new(1)
		var shook := false
		var waves := 0
		for i in SWING:
			_play(w, 1, "attack" if i == 0 else "")
			juice.step(w)
			fx.step(w)
			shook = shook or juice.shake_left > 0
			waves += fx.waves.filter(func(v): return v.kind == "crush" and v.age == 1).size()
			juice.frame()
		crushes.append([w.enemies.filter(func(e): return not e.dead).size(), shook, waves])
	_expect(out, "three killed at once throw a ring of light, two none; neither shakes the field", crushes, [[0, false, 1], [0, false, 0]])
	return out


## The axe sprite the painter draws now, by name (Painter.SWORD).
static func sword_name(painter, w) -> String:
	return Painter.SWORD % [Painter._weapon(w), "_long" if w.mod("reach_bonus", 0.0) > 0.0 else "", "_fire" if painter._burning(w) else ""]


## Where along a weapon sprite the middle of its head (its steel or fire pixels) is, in sprite pixels from its left.
static func _steel_middle(sprite: String) -> float:
	var sum := 0.0
	var n := 0
	for row in Sprites.rows(sprite):
		for x in row.length():
			if row[x] in ["a", "A", "Z", "f", "F", "x"]:
				sum += x + 0.5
				n += 1
	return sum / maxi(1, n)


## The words name the keeper being played: a line that speaks of the keeper ({who}, Looks.say) says the chosen
## character's name, with each particle after it in the form that name takes (을 after 나무꾼, 를 after 기사 and
## 불씨 술사, ...). No line a woodcutter or a mage is shown says 기사, and no string in src/ writes the knight's name out
## but its own row in Config.CHARACTERS (a line that wants it says {who}).
## The story (src/story.gd): each "밤의 이야기" card tells the first tale not yet heard on this device, and once all
## are heard the night's own; a boss's line is only for a boss there is; the filler that tells it is the one the ui
## looks for; the guide has a page for the tales, before the controls.
class _Told:
	var told := []
	func was_told(thing: String) -> bool:
		return told.has(thing)


static func _story() -> Array:
	var out := []
	var recs := _Told.new()
	_expect(out, "story: the first card tells the first tale", Story.next_tale(recs, 4), 0)
	recs.told = [Story.TALE_TOLD % 0, Story.TALE_TOLD % 2]
	_expect(out, "story: then the first not yet heard, in order", [Story.next_tale(recs, 4), Story.heard(recs)], [1, 2])
	recs.told = range(Story.TALES.size()).map(func(i): return Story.TALE_TOLD % i)
	_expect(out, "story: all heard, the night's own round the list", [Story.next_tale(recs, 1), Story.next_tale(recs, Story.TALES.size() + 2)], [0, 1])
	_expect(out, "story: with no records, the first", Story.next_tale(null, 7), 0)
	_expect(out, "story: the ui's tale is a filler", Config.FILLERS.has(Ui.TALE), true)
	for kind in Story.BOSSES:
		_expect(out, "story: a boss line is for a boss (%s)" % kind, Config.ENEMY_TYPES.get(kind, {}).get("boss", false), true)
	_expect(out, "story: the tales' page comes before the controls", [Guide.TALES < Guide.CONTROLS, Guide.CONTROLS == Guide.PAGES - 1, Ui.GUIDE_PAGES.size()], [true, true, Guide.PAGES])
	return out


static func _keeper_words() -> Array:
	var out := []
	var knight: String = Config.CHARACTERS.knight.name
	_expect(out, "particles after a vowel", ["를", "가", "는", "와", "로"].map(func(p): return Looks.particle("기사", p)), ["를", "가", "는", "와", "로"])
	_expect(out, "particles after a final consonant", ["를", "가", "는", "와", "로"].map(func(p): return Looks.particle("나무꾼", p)), ["을", "이", "은", "과", "으로"])
	_expect(out, "불씨 술사 ends in a vowel", ["를", "가"].map(func(p): return Looks.particle("불씨 술사", p)), ["를", "가"])
	_expect(out, "로 after ㄹ, 이 after it", [Looks.particle("슬라임 왕", "로"), Looks.particle("슬라임 왕", "가"), Looks.particle("횃불", "로")], ["으로", "이", "로"])
	_expect(out, "a word not ending in Korean reads as ending in a vowel", [Looks.particle("Bot", "를"), Looks.particle("", "가")], ["를", "가"])
	_expect(out, "the bat's hint names the woodcutter", Looks.hint("bat", "woodcutter"), "박쥐: 나무꾼을 쫓음. 빛 밖에서 더 빠름")
	_expect(out, "the bat's hint names the mage", Looks.hint("bat", "mage"), "박쥐: 불씨 술사를 쫓음. 빛 밖에서 더 빠름")
	_expect(out, "the bat's hint names the knight", Looks.hint("bat"), "박쥐: 기사를 쫓음. 빛 밖에서 더 빠름")
	_expect(out, "every particle after {who} is put in its form", Looks.say("{who}를 {who}가 {who}는 {who}와 {who}로 {who}의", "woodcutter"), "나무꾼을 나무꾼이 나무꾼은 나무꾼과 나무꾼으로 나무꾼의")
	_expect(out, "the keeper's side is named for the character", [Looks.side_name("keeper", "woodcutter"), Looks.side_name("keeper", "mage"), Looks.side_name("torch", "mage")], ["나무꾼의 힘", "불씨 술사의 힘", "횃불의 힘"])
	for who in Config.CHARACTERS:
		var lines := []
		for kind in Config.ENEMY_TYPES.keys() + ["berry"]:
			lines.append(Looks.hint(kind, who))
			for t in Looks.TIER_NAMES.get(kind, []).size():
				lines.append(Looks.hint(Looks.thing(kind, t + 2), who))
		for side in Looks.SIDES:
			lines.append(Looks.side_name(side, who))
		for id in Config.UPGRADES:
			for n in range(1, World.max_level(id) + 1):
				var u := World.upgrade(id, n, who)
				lines.append_array([u.name, u.text])
		for c in Config.CHARACTERS.values():
			lines.append_array([c.name, c.text, c.trait])
		for line in lines:
			if "{" in line or "}" in line:
				out.append("a line is shown to the %s with a blank in it: %s" % [who, line])
			if who != "knight" and knight in line and line != knight:
				out.append("a line shown to the %s says %s: %s" % [who, knight, line])
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	var found := []
	for path in Ui._scripts("res://src"):
		for m in strings.search_all(FileAccess.get_file_as_string(path)):
			if knight in m.get_string():
				found.append("%s: %s" % [path.get_file(), m.get_string()])
	_expect(out, "the knight's name is written out only in its own row (a line about the keeper says {who})", found, ["config.gd: \"%s\"" % knight])
	return out


## Swift (attack_mult) shortens the time between attacks for every keeper alike, its blow or its ember coming at the
## same share of the shorter attack; the bot keeps time with it. The torch offers it only from its from_night (10):
## never on the nights before, and on those nights the offers are drawn exactly as if it were not a row (so the
## runs up to night 9 are what they were), also when begin_at draws the nights before a late start.
static func _swift() -> Array:
	var out := []
	var from: int = Config.UPGRADES.swift.from_night
	_expect(out, "swift comes from night 10", from, 10)
	_expect(out, "swift is the last row, so the rows before it keep their order", Config.UPGRADES.keys()[-1], "swift")
	_expect(out, "swift is offered from its night only", [World.offered_on("swift", from - 1), World.offered_on("swift", from), World.offered_on("swift", from + 5), World.offered_on("spin", 1)], [false, true, true, true])
	var before := 0
	var after := 0
	var same := true
	for seed_value in range(1, 41):
		var w = World.new(seed_value)
		for n in [1, from - 1, from]:
			w.night = n
			var twin = World.new(seed_value) # draws from a pool that never held swift, on the same rng
			twin.rng = SimRng.new(seed_value + 1000)
			w.rng = SimRng.new(seed_value + 1000)
			w._offer()
			var pool: Array = Config.UPGRADES.keys().filter(func(id): return id != "swift" and World.open_to(id, "knight") and not Config.UPGRADES[id].has("needs"))
			var want := []
			while want.size() < Config.NIGHT.offer_size:
				want.append(twin._draw(pool))
			if n < from:
				before += w.offer.count("swift")
				same = same and w.offer == want and w.rng.state() == twin.rng.state()
			else:
				after += w.offer.count("swift")
	_expect(out, "swift is never offered before night %d" % from, before, 0)
	_expect(out, "before night %d the offers are drawn as if swift were not there" % from, same, true)
	_expect(out, "swift is offered on night %d (some of 40 draws)" % from, after > 0, true)
	var late_seen := 0
	for seed_value in range(1, 21):
		for slot in [1, 2, 3]:
			var w = World.new(seed_value)
			w.begin_at(from, slot)
			if w.picks.has("swift"):
				out.append("begin_at took swift before night %d (seed %d, slot %d)" % [from, seed_value, slot])
			late_seen += w.offer.count("swift")
			_expect(out, "begin_at ends on the night it starts", w.night, from)
	_expect(out, "begin_at's first offer, at the dusk of night %d, can hold swift" % from, late_seen > 0, true)
	# Each level shortens the attack for every keeper, and every time of it alike.
	for who in Config.CHARACTERS:
		var base := World.character_stats(who)
		var last := INF
		for n in range(0, World.max_level("swift") + 1):
			var ups := []
			for i in n:
				ups.append("swift")
			var w = _night(DARK, ups, who)
			var k: float = World.upgrade("swift", n, who).attack_mult if n > 0 else 1.0
			_expect(out, "%s with swift %d: every time of its attack is %.2f of its own" % [who, n, k],
				Config.ATTACK_TIMES.map(func(key): return snappedf(w.stat(key), 0.0001)), Config.ATTACK_TIMES.map(func(key): return snappedf(base[key] * k, 0.0001)))
			_play(w, 1, "attack")
			var steps := 1
			while w.player.attack_t >= 0.0 and steps < 200:
				_play(w, 1)
				steps += 1
			_expect(out, "%s with swift %d: the attack is over after its shortened time" % [who, n], steps, ceili(base.attack_time * k / Config.STEP - 0.0001))
			if not steps < last:
				out.append("%s: swift %d does not shorten the attack (%d steps, %s before)" % [who, n, steps, last])
			last = steps
	# The blow comes sooner: with swift at its last level an axe lands before the plain axe's attack_hit_at, and over
	# two seconds of holding the key a mage casts more embers.
	var cut := {}
	for ups in [[], ["swift", "swift", "swift"]]:
		var w = _night(DARK, ups, "woodcutter")
		var slime = _planted(w, "big_slime", NEAR)
		_play(w, 1, "attack")
		var at := 1
		while slime.hp == slime.full_hp and at < 60:
			_play(w, 1)
			at += 1
		cut[ups.size()] = at
	_expect(out, "the woodcutter's blow lands sooner with swift", cut[3] < cut[0], true)
	_expect(out, "the woodcutter's blow lands at the same share of its swing", cut[3], ceili(World.character_stats("woodcutter").attack_hit_at * World.upgrade("swift", 3, "woodcutter").attack_mult / Config.STEP - 0.0001))
	var cast := {}
	for ups in [[], ["swift", "swift", "swift"]]:
		var w = _night(DARK, ups, "mage")
		var told := []
		for i in 120:
			told.append_array(_play(w, 1, "attack"))
		cast[ups.size()] = told.count("cast")
	_expect(out, "the mage casts more embers with swift, about as many more as its attack is shorter (2 seconds)", [cast[3] > cast[0], absf(cast[3] * World.upgrade("swift", 3, "mage").attack_mult - cast[0]) <= 1.0], [true, true])
	# The bot keeps time with it: its beat is as much shorter as the swing (at the levels it still presses for itself).
	var swung := {}
	for ups in [[], ["swift"], ["swift", "swift"]]:
		var w = _night(DARK, ups)
		w.player.invuln = NEVER
		var king = _planted(w, "slime_king", Vector2(30.0, 0.0))
		king.hp = 1000
		var bot = Bot.new(1)
		var starts := 0
		for i in 240:
			var was: float = w.player.attack_t
			w.step(bot.frame(w))
			if was < 0.0 and w.player.attack_t >= 0.0:
				starts += 1
		swung[ups.size()] = starts
	_expect(out, "the bot swings more often with swift, more at each level", swung[0] < swung[1] and swung[1] < swung[2], true)
	return out


## Swift's last level attacks by itself (auto_attack): with an enemy in reach (World.attack_range()) and nothing in
## its arms, each keeper attacks as soon as its attack is ready, turned to the nearest enemy as a pressed attack is;
## not at the lower levels, not at the air, never while it carries logs (the key would put them down, it does not),
## and pressing the key as well never attacks faster. It is the same game every time it is played.
static func _auto_attack() -> Array:
	var out := []
	var top: int = World.max_level("swift")
	for who in Config.CHARACTERS:
		_expect(out, "only swift's last level attacks by itself (%s)" % who, range(1, top + 1).map(func(n): return World.upgrade("swift", n, who).get("auto_attack", false)), range(1, top + 1).map(func(n): return n == top))
		_expect(out, "swift's card says so at its last level (%s)" % who, range(1, top + 1).map(func(n): return "저절로" in World.upgrade("swift", n, who).text), range(1, top + 1).map(func(n): return n == top))
	for who in Config.CHARACTERS:
		var near := Vector2(14.0, 0.0) if who != "mage" else Vector2(60.0, 0.0) # in its reach: a blow's, or an ember's
		for n in [top - 1, top]:
			var w = _night(DARK, _times("swift", n), who)
			w.player.invuln = NEVER # touching it would stun the keeper, who cannot attack then
			var dummy = _planted(w, "big_slime", near)
			var told := []
			var starts := 0
			var ready := 0 # steps it began ready to attack (its last attack over): the sword's combo makes them uneven
			for i in 120:
				var was: float = w.player.attack_t
				told.append_array(_play(w, 1))
				_hold_still(dummy, w.player.pos + near)
				ready += 1 if was < 0.0 else 0
				starts += 1 if was < 0.0 and w.player.attack_t >= 0.0 else 0
			var cycle := ceili(World.character_stats(who).attack_time * World.upgrade("swift", n, who).attack_mult / Config.STEP - 0.0001)
			_expect(out, "%s with swift %d and an enemy in reach, no key pressed: attacks %s" % [who, n, "on every ready step" if n == top else "never"], [starts, starts >= ceili(120.0 / (cycle * 1.5))], [ready if n == top else 0, n == top])
			if n == top:
				_expect(out, "%s's own attacks land by themselves (%s)" % [who, "cast" if who == "mage" else "hit"], told.has("cast" if who == "mage" else "hit"), true)
				# Pressing the key every step as well: no more attacks than the cooldown lets.
				var k = _night(DARK, _times("swift", n), who)
				k.player.invuln = NEVER
				var target = _planted(k, "big_slime", near)
				var pressed := 0
				for i in 120:
					var was: float = k.player.attack_t
					k.step(_pressing("attack")) # the combo runs on, as it does for the attacks made by themselves
					_hold_still(target, k.player.pos + near)
					pressed += 1 if was < 0.0 and k.player.attack_t >= 0.0 else 0
				_expect(out, "%s at swift's top, pressing too, attacks no faster than its cooldown" % who, pressed, starts)
		# Nothing in reach: no swing at the air.
		var idle = _night(DARK, _times("swift", top), who)
		_planted(idle, "slime", Vector2(idle.attack_range() + Config.ENEMY_TYPES.slime.radius + 20.0, 0.0) if who != "mage" else Vector2(0.0, -(idle.attack_range() + 30.0)))
		var swung := false
		for i in 60:
			_play(idle, 1)
			swung = swung or idle.player.attack_t >= 0.0
		_expect(out, "%s at swift's top with nothing in reach does not attack" % who, swung, false)
		# Carrying: it never puts its logs down, nor attacks.
		var c = _night(DARK, _times("swift", top), who)
		for i in c.stats.carry:
			c.player.take_log(c.carry())
		c.player.invuln = NEVER
		_planted(c, "big_slime", near)
		var held: int = c.player.held
		var attacked := false
		for i in 60:
			_play(c, 1)
			attacked = attacked or c.player.attack_t >= 0.0
		_expect(out, "%s at swift's top carrying logs keeps them and does not attack" % who, [c.player.held, c.logs.size(), attacked], [held, 0, false])
	# A chop asks for an enemy inside the round it would come down on, not just within its far edge: with the long
	# haft at its top the round starts past a bat that overlaps the woodcutter's feet, and he does not chop at it.
	var haft = _night(DARK, _times("swift", top) + ["long_blade", "long_blade"], "woodcutter")
	haft.player.invuln = NEVER
	var under = _planted(haft, "bat", Vector2(3.0, 0.0))
	var chopped := false
	for i in 30:
		_play(haft, 1)
		_hold_still(under, haft.player.pos + Vector2(3.0, 0.0))
		chopped = chopped or haft.player.attack_t >= 0.0
	_expect(out, "the woodcutter at swift's top does not chop at a bat within reach but outside the round", [haft.player.pos.distance_to(under.pos) < haft.attack_range(), haft.foe_in_reach(haft.player.pos), chopped], [true, false, false])
	under.pos = haft.player.pos + Vector2(haft.chop_ahead(), 0.0)
	_expect(out, "... and does at one in the round", haft.foe_in_reach(haft.player.pos), true)
	# It turns to the nearest in reach: one in reach behind it, one nearer in reach above it.
	for who in ["knight", "woodcutter"]:
		var w = _night(DARK, _times("swift", top), who)
		w.player.face = Vector2.RIGHT
		_planted(w, "slime", Vector2(-18.0, 0.0))
		_planted(w, "slime", Vector2(0.0, -14.0))
		_play(w, 1)
		_expect(out, "%s at swift's top turns to the nearest enemy in reach" % who, [w.player.attack_t >= 0.0, w.player.face.is_equal_approx(Vector2.UP)], [true, true])
	var m = _night(DARK, _times("swift", top), "mage")
	m.player.face = Vector2.RIGHT
	_planted(m, "slime", Vector2(-70.0, 0.0))
	_planted(m, "slime", Vector2(0.0, 50.0))
	_play(m, 1)
	_expect(out, "the mage at swift's top shoots toward the nearest enemy within the ember's range", m.player.face.is_equal_approx(Vector2.DOWN), true)
	# The same game every time: two late runs with swift at its top, the bot playing, step for step.
	var ends := []
	for i in 2:
		var w = World.new(5, "woodcutter")
		w.begin_at(10, 1)
		w.picks.append_array(_times("swift", top - w.level("swift")))
		var bot = Bot.new(1)
		for s in 60 * 90:
			w.step(bot.frame(w))
		ends.append([w.night, w.time, w.score, w.player.pos, w.player.hp, w.enemies.size(), w.rng.state(), w.player.swings])
	_expect(out, "two runs with swift's auto attack end alike", ends[0], ends[1])
	return out


## A run is the night its seed gives, and every run a person starts gets a seed of its own. World.choose(id, seed)
## starts the run that keeper and that seed give, whatever the world was before: the offer a world made with them
## starts with and, played alike, the same world step for step. Another seed gives another offer. A world that
## restarts by itself keeps the seed it was handed. The ground the painter lays out again for a run
## (Painter.lay_ground) is its seed's, with nothing left of the run before. The seed main.gd draws from its two
## clocks (Main.fresh_seed) is always 1 to SEED_MOST, the same for the same clocks, another one a microsecond later,
## and a thousand starts a microsecond apart get nearly a thousand seeds, spread over the whole range.
static func _seeds() -> Array:
	var out := []
	var steps := 600
	var made = World.new(5, "mage")
	var chosen = World.new(1)
	chosen.choose("mage", 5)
	var played = World.new(9, "woodcutter")
	var bot = Bot.new(1)
	for i in steps:
		played.step(bot.frame(played))
	played.choose("mage", 5)
	for w in [chosen, played]:
		_expect(out, "choose(id, seed) starts the run a world made with that keeper and seed starts",
			[w.character, w.seed_value, w.offer, w.steps, w.rng.state()], [made.character, 5, made.offer, 0, made.rng.state()])
	var ends := []
	for w in [made, chosen, played]:
		for i in steps:
			w.step(bot.frame(w))
		ends.append(Replay.digest(w))
	_expect(out, "the worlds compared are not still at dusk: things have come at random while the bot played", made.rng.state() != World.new(5, "mage").rng.state(), true)
	_expect(out, "the same keeper and seed, played alike for %d steps, are the same world" % steps, [ends[1], ends[2]], [ends[0], ends[0]])
	var offers := {}
	for seed_value in range(1, 21):
		var w = World.new(1)
		w.choose("knight", seed_value)
		offers[",".join(w.offer)] = true
		_expect(out, "choose(knight, %d) deals seed %d's offer" % [seed_value, seed_value], w.offer, World.new(seed_value).offer)
	if offers.size() < 15:
		out.append("another seed gives another offer: 20 seeds dealt only %d different offers at dusk" % offers.size())
	var again = World.new(1)
	again.choose("knight", 6)
	var dusk: Array = again.offer.duplicate()
	again.phase = "out"
	_play(again, 1, "restart")
	_expect(out, "a world that restarts by itself keeps the seed it was handed", [again.seed_value, again.phase, again.offer], [6, "pick", dusk])
	var painter = Painter.new(1)
	var first: Array = painter.scenery.duplicate()
	painter.lay_ground(2)
	_expect(out, "the ground laid out again from another seed is that seed's, with nothing left of the last", [painter.scenery == Painter.new(2).scenery, painter.scenery == first], [true, false])
	painter.lay_ground(1)
	_expect(out, "and the first seed's again when it is laid out from that one", painter.scenery == first, true)
	var most: int = Main.SEED_MOST
	_expect(out, "a seed has at most six digits, to read off the screen and to type", most, 999999)
	var outside := []
	var edges := [0, 1, -1, 0x7fffffff, 0x80000000, 0xffffffff, 1 << 62, 9223372036854775807, -9223372036854775807 - 1, 1795766400000000]
	for a in edges:
		for b in edges:
			var s: int = Main.fresh_seed(a, b)
			if s < 1 or s > most:
				outside.append([a, b, s])
	var clock := 1795766400123456
	var ticks := 7654321
	var seed_then: int = Main.fresh_seed(clock, ticks)
	_expect(out, "fresh_seed is pure: the same two clocks give the same seed", Main.fresh_seed(clock, ticks), seed_then)
	_expect(out, "a microsecond later on either clock, or on both, the seed is another",
		[Main.fresh_seed(clock, ticks + 1) != seed_then, Main.fresh_seed(clock + 1, ticks) != seed_then, Main.fresh_seed(clock + 1, ticks + 1) != seed_then], [true, true, true])
	for moving in [[0, 1], [1, 0], [1, 1]]:
		var seen := {}
		var tenths := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		for i in 1000:
			var s: int = Main.fresh_seed(clock + i * moving[0], ticks + i * moving[1])
			if s < 1 or s > most:
				outside.append([clock + i * moving[0], ticks + i * moving[1], s])
			seen[s] = true
			tenths[clampi((s - 1) * 10 / most, 0, 9)] += 1
		if seen.size() < 990:
			out.append("1000 starts a microsecond apart (clocks moving by %s) got %d different seeds, want at least 990" % [moving, seen.size()])
		if tenths.min() < 50:
			out.append("1000 starts a microsecond apart (clocks moving by %s) got seeds that cluster: %s in the tenths of the range, want at least 50 in each" % [moving, tenths])
	_expect(out, "fresh_seed stays in 1..%d: for 0, 1, -1, the ends of an int and between, and for every start above ([clock, ticks, seed] outside)" % most, outside, [])
	return out


## The picture the paper ground's shader takes its colours from (Painter.ground_map) is the ground paint() paints
## without it: the view's size, GROUND out to the corners, and the clearing's own pixels where the clearing lies, so
## the earth under the torch is earth. The strips painted past it for a shake, with the view, fill the grown view.
static func _ground_map() -> Array:
	var out := []
	var map: Image = Painter.ground_map()
	_expect(out, "the ground map is the view's size", map.get_size(), Vector2i(Config.VIEW))
	var corners := []
	for at in [Vector2i.ZERO, Vector2i(Config.VIEW) - Vector2i.ONE]:
		corners.append(map.get_pixelv(at).to_html())
	_expect(out, "the ground map's far corners are GROUND", corners, [Painter.GROUND.to_html(), Painter.GROUND.to_html()])
	var earth: Image = Painter._clearing_image()
	var from := Vector2i(Painter.clearing_at())
	var wrong := []
	var bare := 0
	for y in Painter.CLEARING.y:
		for x in Painter.CLEARING.x:
			var own: Color = earth.get_pixel(x, y)
			var want: Color = own if own.a > 0.0 else Painter.GROUND
			bare += 1 if own.a > 0.0 else 0
			if map.get_pixelv(from + Vector2i(x, y)).to_html() != want.to_html() and wrong.size() < 5:
				wrong.append([x, y])
	_expect(out, "the ground map has the clearing's own colours where the clearing lies, GROUND round it (pixels of the clearing that differ)", wrong, [])
	var dirt: Array = Painter.LOOKS.forest.dirt.map(func(k): return Sprites.PALETTE[k].to_html())
	var under: String = map.get_pixelv(Vector2i(Config.TORCH.pos + Painter.CLEARING_DROP)).to_html()
	_expect(out, "under the torch the ground map is bare earth (%s is one of %s), and the clearing has earth in it" % [under, dirt], [dirt.has(under), bare > 0], [true, true])
	var view := Rect2(Vector2.ZERO, Config.VIEW)
	var area := view.get_area()
	var overlap := false
	for strip in Painter.margin_strips():
		area += strip.get_area()
		overlap = overlap or strip.intersects(view) or not view.grow(Juice.MARGIN).encloses(strip)
	_expect(out, "the strips past the view and the view fill the view grown by the shake's margin, the strips outside the view",
		[area, overlap], [view.grow(Juice.MARGIN).get_area(), false])
	return out


## Puts an enemy back where it stood, unhurt and unpushed: a target that stays in reach however often it is struck.
static func _hold_still(e, at: Vector2) -> void:
	e.pos = at
	e.hp = e.full_hp
	e.knock = Vector2.ZERO


## id, n times over: an upgrade at level n.
static func _times(id: String, n: int) -> Array:
	var out := []
	for i in n:
		out.append(id)
	return out


## The upgrades of a side that take one of its slots and that who can come to hold, in Config's order.
static func _slotted(side: String, who := "knight") -> Array:
	return Config.UPGRADES.keys().filter(func(id): return World.side(id) == side and World.takes_slot(id) and World.open_to(id, who))


## A world at its first dusk holding these upgrades (each at level 1), its offer drawn again for them.
static func _holding(seed_value: int, upgrades: Array, night := 1, who := "knight"):
	var w = World.new(seed_value, who)
	w.picks = upgrades.duplicate()
	w.night = night
	w._offer()
	return w


## A build with nothing left to offer: every slot of each side filled, each upgrade at its last level, and the
## upgrades that take no slot too.
static func _done_build() -> Array:
	var done := []
	for side in Config.BUILD.slots:
		for id in _slotted(side).filter(func(i): return World.max_level(i) > 1).slice(0, Config.BUILD.slots[side]):
			done.append_array(_times(id, World.max_level(id)))
	for id in Config.UPGRADES:
		if not World.takes_slot(id):
			done.append_array(_times(id, World.max_level(id)))
	return done


## build less the last level of n of its upgrades: those n, and nothing else, can still be offered.
static func _levels_short(build: Array, n: int) -> Array:
	var out := build.duplicate()
	for id in Config.UPGRADES:
		if n > 0 and out.count(id) > 1:
			out.erase(id)
			n -= 1
	return out


## The build (Config.BUILD): a side holds only so many different upgrades. A full side is never offered a new one and
## is still offered levels of what it holds; an upgrade with from_night takes no slot and is offered to a full side;
## over whole runs of offers no offer repeats a card, is ever short of a card, or takes a side past its slots; a rare
## card is drawn as often as its weight says. The table says what the screen and the rules need of it.
static func _build() -> Array:
	var out := []
	var B: Dictionary = Config.BUILD
	_expect(out, "each side the screen shows has slots, and no other does", B.slots.keys(), Looks.SIDES)
	var rare: Array = Config.UPGRADES.keys().filter(func(id): return Config.UPGRADES[id].get("rare", false))
	_expect(out, "some upgrades are rare, most are not", [rare.size() >= 2, rare.size() * 3 < Config.UPGRADES.size()], [true, true])
	_expect(out, "a rare card is drawn less often than another, but is drawn", B.rare_weight > 0.0 and B.rare_weight < 1.0, true)
	for id in Config.UPGRADES:
		_expect(out, "upgrade %s is on a side that has slots" % id, B.slots.has(Config.UPGRADES[id].get("side", "")), true)
		_expect(out, "the screen groups %s on the side the rules count it on" % id, Looks.side(id), World.side(id))
		_expect(out, "%s takes a slot unless it comes only from a later night or is a combined one" % id, World.takes_slot(id), not (Config.UPGRADES[id].has("from_night") or Config.UPGRADES[id].has("needs")))
		_expect(out, "%s weighs what its row says" % id, World.weight(id), B.combo_weight if Config.UPGRADES[id].has("needs") else B.rare_weight if rare.has(id) else 1.0)
	for side in B.slots:
		_expect(out, "the %s side has fewer slots than upgrades that want one, so a build is a choice" % side, [B.slots[side] >= 1, B.slots[side] < _slotted(side).size()], [true, true])
	for path in DirAccess.get_files_at("res://src/sim"):
		if path.ends_with(".gd"):
			_expect(out, "the simulation loads nothing from src/art (%s)" % path, FileAccess.get_file_as_string("res://src/sim/" + path).contains("res://src/art"), false)

	# A full side: never a new upgrade of that side, still the next levels of what it holds, and new ones of the other.
	for side in B.slots:
		var other: String = B.slots.keys().filter(func(s): return s != side)[0]
		var full: Array = _slotted(side).filter(func(id): return World.max_level(id) > 1).slice(0, B.slots[side])
		_expect(out, "the scene can fill the %s side with upgrades that have a next level" % side, full.size(), B.slots[side])
		var fresh := 0
		var levels := 0
		var others := 0
		for seed_value in range(1, 201):
			var w = _holding(seed_value, full)
			_expect(out, "a keeper holding %d %s upgrades has that side full" % [full.size(), side], [w.slots_used(side), w.slots_used(other)], [B.slots[side], 0])
			for id in w.offer:
				if Config.FILLERS.has(id):
					out.append("seed %d: a filler (%s) is offered while upgrades are left" % [seed_value, id])
				elif World.side(id) == side and not full.has(id) and World.takes_slot(id):
					fresh += 1
				elif World.side(id) == side:
					levels += 1
				else:
					others += 1
		_expect(out, "a full %s side is never offered a new upgrade (of 600 cards)" % side, fresh, 0)
		_expect(out, "a full %s side is still offered levels of what it holds, and the other side new upgrades" % side, [levels > 50, others > 50], [true, true])
		var w = _holding(1, full.slice(1))
		_expect(out, "one short of full, the %s side can still be offered a new upgrade" % side, _slotted(side).filter(func(id): return not full.has(id)).all(w.can_offer), true)

	# An upgrade that comes from a later night takes no slot: a full side is offered it and is no fuller for it.
	var late: Array = Config.UPGRADES.keys().filter(func(id): return Config.UPGRADES[id].has("from_night"))
	_expect(out, "some upgrade comes only from a later night", late.is_empty(), false)
	for id in late:
		var side: String = World.side(id)
		var from: int = Config.UPGRADES[id].from_night
		var full: Array = _slotted(side).slice(0, B.slots[side])
		var seen := 0
		for seed_value in range(1, 101):
			seen += _holding(seed_value, full, from).offer.count(id)
		_expect(out, "%s is offered to a full %s side from its night (some of 100 offers)" % [id, side], seen > 5, true)
		var w = _holding(1, full, from)
		_expect(out, "%s may be offered to a full side, not before its night" % id, [w.can_offer(id), _holding(1, full, from - 1).can_offer(id)], [true, false])
		w.offer = [id]
		_play(w, 1, "pick_1")
		_expect(out, "%s taken, the %s side holds one more upgrade and no more slots are used" % [id, side], [w.level(id), w.slots_used(side)], [1, B.slots[side]])

	# Whole runs of offers, a random card taken at each: every offer is full, repeats nothing, offers nothing that
	# cannot be taken, and no side ever holds more than its slots.
	var offers := 0
	var filler_offers := 0
	var per_night: int = 1 + Config.NIGHT.picks_at.size()
	for seed_value in range(1, 61):
		var w = World.new(seed_value)
		var dice = SimRng.new(seed_value + 500)
		var check := func(cards: Array) -> int:
			var once := {}
			for id in cards:
				once[id] = true
				if Config.UPGRADES.has(id) and not w.can_offer(id):
					out.append("seed %d night %d: %s is offered, but cannot be taken (levels %d, slots used %d)" % [seed_value, w.night, id, w.level(id), w.slots_used(World.side(id))])
			var there: int = Config.UPGRADES.keys().filter(w.can_offer).size() + Config.FILLERS.keys().filter(w.can_fill).size()
			if once.size() != cards.size() or cards.size() != mini(Config.NIGHT.offer_size, there):
				out.append("seed %d night %d: an offer holds %d different cards of %d (%d could come): %s" % [seed_value, w.night, once.size(), Config.NIGHT.offer_size, there, cards])
			var fillers: Array = cards.filter(func(id): return Config.FILLERS.has(id))
			if not fillers.is_empty() and cards.slice(cards.size() - fillers.size()) != fillers:
				out.append("seed %d night %d: fillers come before upgrades in an offer: %s" % [seed_value, w.night, cards])
			return dice.index(cards.size()) if seed_value % 2 == 0 else 0 # a random card, or always the first: a build done sooner
		for i in per_night * 24:
			w.play_offers(1, check)
			offers += 1
			filler_offers += 1 if w.offer.all(func(id): return Config.FILLERS.has(id)) else 0
			for side in B.slots:
				if w.slots_used(side) > B.slots[side]:
					out.append("seed %d night %d: the %s side holds %d upgrades in %d slots" % [seed_value, w.night, side, w.slots_used(side), B.slots[side]])
			for id in w.picks:
				if Config.FILLERS.has(id) or w.level(id) > World.max_level(id):
					out.append("seed %d night %d: the build holds %s %d times" % [seed_value, w.night, id, w.level(id)])
		_expect(out, "seed %d: 24 nights of offers end on the dusk of night 25" % seed_value, [w.night, w.picks_done, w.phase], [25, 0, "pick"])
	_expect(out, "the runs of offers reach builds with nothing left to offer", [offers, filler_offers > 0], [60 * per_night * 24, true])

	# A rare card is drawn as often as its weight says: the first card of 4000 first offers, where every upgrade
	# that may come on the first night is in the pool. Within a fifth of what the weights give (over three standard
	# deviations of the count); with the weight ignored it comes out near 470.
	var pool: Array = Config.UPGRADES.keys().filter(World.new(1).can_offer)
	_expect(out, "the first night's pool is the knight's rows that need no other upgrade and no later night", pool,
		Config.UPGRADES.keys().filter(func(id): return World.offered_on(id, 1) and World.open_to(id, "knight") and not Config.UPGRADES[id].has("needs")))
	var weights := 0.0
	var rare_weights := 0.0
	for id in pool:
		weights += B.rare_weight if rare.has(id) else 1.0 # from the table, not from World.weight: this is what holds it
		rare_weights += B.rare_weight if rare.has(id) else 0.0
	var draws := 4000
	var want: float = draws * rare_weights / weights
	var got := 0
	var each := {}
	for seed_value in range(1, draws + 1):
		var first: String = World.new(seed_value).offer[0]
		each[first] = each.get(first, 0) + 1
		got += 1 if rare.has(first) else 0
	if absf(got - want) > want * 0.2:
		out.append("a rare card comes first in %d of %d first offers; its weight (%.2f against 1) says %.0f, give or take a fifth" % [got, draws, B.rare_weight, want])
	_expect(out, "every upgrade of the first night comes first in some first offer", each.size(), pool.size())
	return out


## Fillers (Config.FILLERS): when the torch has fewer upgrades to offer than an offer holds, it fills the offer up
## with them, after the upgrades; with nothing left the offer is all fillers and a dusk is never empty. A filler
## taken does what its row says once, and is not part of the build.
static func _fillers() -> Array:
	var out := []
	var known := ["name", "text", "fuel", "heal", "logs", "log_at", "score", "dark_text"]
	for id in Config.FILLERS:
		var row: Dictionary = Config.FILLERS[id]
		_expect(out, "filler %s has a name and a text, and is not also an upgrade" % id, [row.get("name", "") != "", row.get("text", "") != "", Config.UPGRADES.has(id)], [true, true, false])
		_expect(out, "filler %s sets only keys the rules read" % id, row.keys().all(func(k): return known.has(k)), true)
		_expect(out, "filler %s gives something" % id, row.get("fuel", 0.0) > 0.0 or row.get("heal", 0) > 0 or row.get("logs", 0) > 0 or row.get("score", 0) > 0, true)
		_expect(out, "filler %s has its icon" % id, Sprites.SPRITES.has(Looks.ICON % id), true)
	_expect(out, "there is a filler, so an offer is never empty", Config.FILLERS.is_empty(), false)
	var done := _done_build()
	var fills: int = mini(Config.NIGHT.offer_size, Config.FILLERS.size())
	for seed_value in range(1, 41):
		var w = _holding(seed_value, done, 30)
		var once := {}
		for id in w.offer:
			once[id] = true
		_expect(out, "seed %d: with nothing left to offer, the offer is fillers, each once, and the clock stops for it" % seed_value,
			[w.offer.all(func(id): return Config.FILLERS.has(id)), w.offer.size(), once.size(), w.phase], [true, fills, fills, "pick"])
	var w = _holding(1, _levels_short(done, 1), 30)
	_expect(out, "with one upgrade left, the offer is that upgrade and then fillers", [Config.UPGRADES.has(w.offer[0]), w.can_offer(w.offer[0]), w.offer.size(), w.offer.slice(1).all(func(id): return Config.FILLERS.has(id))], [true, true, Config.NIGHT.offer_size, true])
	# What each gives, from a hurt keeper and a low torch, and to the brim of a full one.
	for id in Config.FILLERS:
		var row: Dictionary = Config.FILLERS[id]
		w = _holding(1, done, 30)
		w.fuel = 20.0
		w.player.hp = HEART
		w.logs = []
		w.offer = [id]
		var steps_before: int = w.steps
		var told := _play(w, 1, "pick_1")
		_expect(out, "filler %s taken: the night goes on, the build is as it was, and the screen is told" % id, [w.phase, w.picks, w.offer, told.has("took"), w.steps], ["night", done, [], true, steps_before + 1])
		_expect(out, "filler %s gives the fuel its row says, now" % id, w.fuel, 20.0 + row.get("fuel", 0.0))
		_expect(out, "filler %s heals the hp its row says, now" % id, w.player.hp, HEART + row.get("heal", 0))
		_expect(out, "filler %s drops the logs its row says" % id, w.logs.size(), row.get("logs", 0))
		_expect(out, "filler %s adds the score its row says, now" % id, w.score, row.get("score", 0))
		for l in w.logs:
			_expect(out, "filler %s drops each log its log_at from the torch, on the field, out of the torch's reach" % id,
				[snappedf(l.distance_to(Config.TORCH.pos), 0.001), Config.FIELD.has_point(l), l.distance_to(Config.TORCH.pos) > Config.TORCH.reach + Config.PLAYER.radius + Config.PLAYER.grab], [row.log_at, true, true])
		if w.logs.size() > 1:
			_expect(out, "filler %s drops its logs apart" % id, w.logs[0].distance_to(w.logs[1]) > Config.PLAYER.grab * 2.0, true)
		w = _holding(1, done, 30)
		w.fuel = w.max_fuel() - 1.0
		w.player.hp = w.max_hp()
		w.offer = [id]
		_play(w, 1, "pick_1")
		_expect(out, "filler %s fills neither the torch nor the keeper past full" % id, [w.fuel <= w.max_fuel(), w.player.hp], [true, w.max_hp()])
	# A filler that would give nothing is not offered: hearts to an unhurt keeper. The others may always come, and
	# there are enough of them to fill an offer, so an offer is never short of a card.
	var healers: Array = Config.FILLERS.keys().filter(func(id): return Config.FILLERS[id].keys().all(func(key): return ["name", "text", "heal"].has(key)))
	_expect(out, "some filler only heals, and the others, which can always come, fill an offer", [healers.is_empty(), Config.FILLERS.size() - healers.size() >= Config.NIGHT.offer_size], [false, true])
	var unhurt := 0
	var hurt := 0
	for seed_value in range(1, 101):
		w = _holding(seed_value, done, 30)
		w.player.hp = w.max_hp()
		w.fuel = w.max_fuel()
		w._offer()
		unhurt += w.offer.filter(func(id): return healers.has(id)).size()
		var each := {}
		for id in w.offer:
			each[id] = true
		_expect(out, "seed %d: an unhurt keeper by a full torch, its build done, is still offered a full offer: fillers that give something, each once" % seed_value,
			[w.offer.size(), each.size(), w.phase, w.offer.all(func(id): return Config.FILLERS.has(id) and w.can_fill(id))], [Config.NIGHT.offer_size, Config.NIGHT.offer_size, "pick", true])
		_press(w, "reroll")
		unhurt += w.offer.filter(func(id): return healers.has(id)).size()
		w.player.hp -= HEART
		w._offer()
		hurt += w.offer.filter(func(id): return healers.has(id)).size()
	_expect(out, "a filler that only heals is never offered to an unhurt keeper (100 offers, each rerolled)", unhurt, 0)
	_expect(out, "it is offered to a hurt one (100 offers)", hurt > 50, true)
	_expect(out, "the fuel filler's card says it stops at a full torch", Config.FILLERS.values().filter(func(row): return row.has("fuel")).all(func(row): return "가득" in row.text), true)
	w = _holding(1, done, 30)
	w.fuel = 20.0
	w.player.hp = HEART
	w.logs = []
	var skipped := []
	w.play_offers(3, func(cards: Array) -> int:
		skipped.append(cards[0])
		return 0)
	_expect(out, "fillers taken by play_offers give no fuel, no hearts and no logs", [skipped.size(), skipped.all(func(id): return Config.FILLERS.has(id)), w.fuel, w.player.hp, w.logs, w.picks], [3, true, 20.0, HEART, [], done])
	# A late start (begin_at) past a done build takes fillers on its way and still starts rested, the torch at its
	# start share, no logs lying.
	for slot in [1, 2, 3]:
		w = World.new(4)
		w.begin_at(30, slot)
		_expect(out, "begin_at(30) with slot %d starts at that dusk, rested, the torch at its start share, no filler's logs lying" % slot,
			[w.night, w.picks_done, w.phase, w.logs, w.player.hp, snappedf(w.fuel, 0.001)], [30, 0, "pick", [], w.max_hp(), snappedf(Config.TORCH.start_fuel * w.max_fuel() / Config.TORCH.max_fuel, 0.001)])
		_expect(out, "begin_at(30) with slot %d leaves no side past its slots" % slot, Config.BUILD.slots.keys().all(func(side): return w.slots_used(side) <= Config.BUILD.slots[side]), true)
	return out


static func _press(w, action: String) -> void:
	var f := InputFrame.new()
	f.pressed[action] = true
	w.step(f)


## Rerolls (Config.BUILD.rerolls a run): "reroll" pressed while an offer is up draws it again, leaving out the cards
## just shown wherever enough others exist, and uses one up; with none left, or outside the pick phase, it does
## nothing at all (the rng is not touched); a new run has them all again. The bot never rerolls.
static func _rerolls() -> Array:
	var out := []
	var most: int = Config.BUILD.rerolls
	_expect(out, "a run has a couple of rerolls", most >= 1 and most <= 3, true)
	var others_seen := 0
	for seed_value in range(1, 101):
		var w = World.new(seed_value)
		_expect(out, "seed %d: a run starts with every reroll" % seed_value, [w.rerolls, w.can_reroll()], [most, true])
		for n in most:
			var shown: Array = w.offer.duplicate()
			_press(w, "reroll")
			var again: Array = w.offer.filter(func(id): return shown.has(id))
			others_seen += w.offer.size() - again.size()
			if not again.is_empty():
				out.append("seed %d: reroll %d shows %s again (was %s, now %s), with %d other upgrades to draw" % [seed_value, n + 1, again, shown, w.offer, Config.UPGRADES.size() - shown.size()])
			_expect(out, "seed %d: reroll %d costs one, keeps the offer up and full, and takes nothing" % [seed_value, n + 1],
				[w.rerolls, w.phase, w.offer.size(), w.picks, w.steps], [most - n - 1, "pick", Config.NIGHT.offer_size, [], n + 1])
		var shown: Array = w.offer.duplicate()
		var state = w.rng.state()
		_press(w, "reroll")
		_expect(out, "seed %d: with none left a reroll does nothing: the same cards, the rng untouched" % seed_value, [w.rerolls, w.offer, w.rng.state(), w.can_reroll(), w.phase], [0, shown, state, false, "pick"])
		_press(w, "pick_1")
		_expect(out, "seed %d: a rerolled offer is taken like any other" % seed_value, [w.picks, w.phase], [[shown[0]], "night"])
		state = w.rng.state()
		w.rerolls = most
		w.next_spawn = NEVER
		w.next_wood = NEVER
		w.next_berry = NEVER
		w.surges_due = []
		_press(w, "reroll")
		_expect(out, "seed %d: outside the pick phase a reroll is ignored" % seed_value, [w.rerolls, w.offer, w.rng.state(), w.phase, w.can_reroll()], [most, [], state, "night", false])
		w.rerolls = 0
		w.reset()
		_expect(out, "seed %d: a new run has every reroll again" % seed_value, w.rerolls, most)
	_expect(out, "rerolls showed other cards", others_seen, 100 * most * Config.NIGHT.offer_size)
	# Too few others: the cards just shown come back only to fill the offer, after the others.
	var size: int = Config.NIGHT.offer_size
	var w = _holding(1, _levels_short(_done_build(), size + 1), 30)
	var left: Array = Config.UPGRADES.keys().filter(w.can_offer)
	var shown: Array = w.offer.duplicate()
	_expect(out, "the scene has one more upgrade to offer than an offer holds", [left.size(), shown.all(func(id): return left.has(id))], [size + 1, true])
	_press(w, "reroll")
	_expect(out, "with one other upgrade to draw, a reroll shows it first and fills the offer with cards just shown, no filler",
		[shown.has(w.offer[0]), w.offer.size(), w.offer.slice(1).all(func(id): return shown.has(id)), w.rerolls], [false, size, true, most - 1])
	# No other card at all: a reroll would only shuffle the same cards, so it is not taken and costs nothing.
	w = _holding(1, _levels_short(_done_build(), size), 30)
	shown = w.offer.duplicate()
	_expect(out, "the scene has as many upgrades to offer as an offer holds", shown.all(func(id): return Config.UPGRADES.has(id)), true)
	_press(w, "reroll")
	_expect(out, "with no card but those shown, a reroll does nothing and costs nothing", [w.offer, w.rerolls, w.can_reroll()], [shown, most, false])
	# Fewer upgrades than an offer holds: they stay, and the fillers beside them are others where there are others.
	w = _holding(1, _levels_short(_done_build(), size - 1), 30)
	shown = w.offer.duplicate()
	_press(w, "reroll")
	var fresh: int = mini(1, Config.FILLERS.size() - 1)
	_expect(out, "with fewer upgrades than an offer holds, a reroll keeps them and draws other fillers where there are any",
		[w.offer.slice(0, size - 1).all(func(id): return Config.UPGRADES.has(id) and shown.has(id)), w.offer.slice(size - 1).filter(func(id): return not shown.has(id)).size(), w.rerolls], [true, fresh, most - fresh])
	var both := InputFrame.new()
	both.pressed["reroll"] = true
	both.pressed["pick_2"] = true
	w = World.new(3)
	w.rerolls = 0
	var cards: Array = w.offer.duplicate()
	w.step(both)
	_expect(out, "with no reroll left, a card picked in the same step as a reroll press is taken", [w.picks, w.phase, w.rerolls], [[cards[1]], "night", 0])
	w = World.new(3)
	w.step(both)
	_expect(out, "with a reroll left, a reroll pressed with a pick draws again and takes nothing", [w.picks, w.phase, w.rerolls, w.offer.any(func(id): return cards.has(id))], [[], "pick", most - 1, false])
	# The bot plays its runs without one: the replay, the balance tool and the demo are what they are without rerolls.
	for slot in [1, 2, 3]:
		var run = World.new(slot + 20)
		var bot = Bot.new(slot)
		var pressed := 0
		var offers := 0
		for s in 60 * 150:
			var f = bot.frame(run)
			pressed += 1 if f.is_pressed("reroll") else 0
			offers += 1 if run.phase == "pick" else 0
			run.step(f)
			if run.phase in ["out", "dead"]:
				break
		_expect(out, "the bot (slot %d) never rerolls: it met offers, pressed no reroll and has them all left" % slot, [offers >= 3, pressed, run.rerolls], [true, 0, most])
	return out


## The HUD's slots (Painter.tiles, Painter.empty_slots): each side's row is as long as its slots, the held upgrades
## from the left, the rest empty; an upgrade that takes no slot has its tile past the row's last slot; no two overlap.
static func _slot_tiles() -> Array:
	var out := []
	var B: Dictionary = Config.BUILD
	var free: Array = Config.UPGRADES.keys().filter(func(id): return not World.takes_slot(id))
	for held in [[], [_slotted("torch")[0]], _slotted("keeper").slice(0, B.slots.keeper) + free, _slotted("torch").slice(0, B.slots.torch) + _slotted("keeper").slice(0, 2) + free]:
		var w = _night(LIT, held)
		var tiles: Dictionary = Painter.tiles(w)
		var empty: Array = Painter.empty_slots(w)
		_expect(out, "holding %d upgrades, each has a tile" % held.size(), tiles.size(), held.size())
		var rects := []
		for row in Looks.SIDES.size():
			var side: String = Looks.SIDES[row]
			var filled: Array = held.filter(func(id): return World.side(id) == side and World.takes_slot(id))
			var hollow: Array = empty.filter(func(s): return s[1] == side)
			_expect(out, "holding %d upgrades, the %s side shows its slots: the filled and the empty make up all of them" % [held.size(), side], filled.size() + hollow.size(), B.slots[side])
			var last_slot_end: float = Painter.HUD_PICKS.x + (B.slots[side] - 1) * Painter.TILE_STEP.x + Painter.TILE.x
			for id in filled:
				_expect(out, "%s sits in a slot of its row" % id, [tiles[id].x + Painter.TILE.x <= last_slot_end, tiles[id].y], [true, Painter.HUD_PICKS.y + row * Painter.TILE_STEP.y])
			for s in hollow:
				_expect(out, "an empty %s slot is in its row, right of the filled ones" % side, [s[0].y, s[0].x + Painter.TILE.x <= last_slot_end, filled.all(func(id): return tiles[id].x < s[0].x)], [Painter.HUD_PICKS.y + row * Painter.TILE_STEP.y, true, true])
			for id in held.filter(func(i): return World.side(i) == side and not World.takes_slot(i)):
				_expect(out, "%s, which takes no slot, is past its row's last slot" % id, tiles[id].x > last_slot_end, true)
		for at in tiles.values() + empty.map(func(s): return s[0]):
			rects.append(Rect2(at, Painter.TILE))
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				if rects[i].intersects(rects[j]):
					out.append("holding %d upgrades, two HUD tiles overlap: %s and %s" % [held.size(), rects[i], rects[j]])
			_expect(out, "holding %d upgrades, the HUD's panel is behind every tile" % held.size(), rects[i].end.y <= Painter.hud_bottom(w) and rects[i].end.x <= Painter.new(1).hud_right(w), true)
	# The offer's box has the reroll button to fit under its cards and the HUD's two rows of slots above it: no
	# card's words (any upgrade at any level for any keeper, any filler) take more lines than Ui.CARD_LINES.
	# An ingredient's card also says what it combines into (Ui.combo_hint), on lines of its own under its words.
	var font := Ui.font(Ui.SMALL)
	var texts := Config.FILLERS.values().map(func(row): return [row.text])
	for who in Config.CHARACTERS:
		var keeper = _night(LIT, [], who)
		for id in Config.UPGRADES:
			for n in range(1, World.max_level(id) + 1):
				texts.append([World.upgrade(id, n, who).text, Ui.combo_hint(keeper, id)])
	for text in texts:
		var lines := 0
		for part in text:
			lines += Ui.wrapped(font, part, Ui.CARD_TEXT_WIDTH).count("\n") + 1 if part != "" else 0
		if lines > Ui.CARD_LINES:
			out.append("a card's words take %d lines (at most %d fit the offer under the HUD): %s" % [lines, Ui.CARD_LINES, text])
	return out


## Every Label under node, in the order drawn.
static func _labels(node: Node) -> Array:
	var out := []
	for c in node.get_children():
		if c is Label:
			out.append(c)
		out.append_array(_labels(c))
	return out


## The pause box as the real Ui lays it out for w: how big it is, how many of the upgrades held have what they do
## written in it, and how many of the held ingredients whose combination can still happen say so.
static func _paused(ui, w) -> Dictionary:
	ui.set_paused(true, w)
	var said: Array = _labels(ui.pause_list).map(func(l): return l.text.replace("\n", " "))
	var held: Array = Painter.held(w)
	var live: Array = held.filter(func(id): return Ui.combo_hint(w, id) != "")
	return { "size": ui.pause_box.get_combined_minimum_size(), "held": held.size(), "live": live.size(),
		"words": held.filter(func(id): return said.has(World.upgrade(id, w.level(id), w.character).text)).size(),
		"hints": live.filter(func(id): return said.has(Ui.combo_hint(w, id))).size() }


## The pause screen says what every upgrade held does, inside the view, for any build a run can reach: over random
## builds at many nights and the biggest builds there are (every combined upgrade with its ingredients, a side's
## other slots filled each way, at the first level and the last), for each character. A held ingredient's line also
## says what it can still combine into, unless the box would then pass the view: then none says it, and what each
## upgrade does is still there. Laid out by the real Ui in the tree (tools/verify.gd waits a frame for that).
static func _pause() -> Array:
	var out := []
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	ui.setup(Painter.new(1), null, Node2D.new(), 0, World.new(1))
	var most := Vector2(Painter.VIEW.x, Painter.VIEW.y - Ui.PAUSE_EDGE)
	var combos: Array = Config.UPGRADES.keys().filter(func(id): return Config.UPGRADES[id].has("needs"))
	var parts := []
	for made in combos:
		parts.append_array(Config.UPGRADES[made].needs)
	var per_night: int = 1 + Config.NIGHT.picks_at.size()
	for who in Config.CHARACTERS:
		var builds := []
		for n in [3, 6, 9, 12, 16, 20]:
			for seed_value in range(1, 11):
				var w = World.new(seed_value, who)
				var rng = SimRng.new(seed_value * 100 + n)
				w.play_offers(per_night * (n - 1) + 1, func(cards: Array) -> int:
					return rng.index(maxi(1, cards.filter(func(id): return Config.UPGRADES.has(id)).size())))
				builds.append(w.picks.duplicate())
		var spare := {}
		for side in Config.BUILD.slots:
			spare[side] = _slotted(side, who).filter(func(id): return not parts.has(id))
			_expect(out, "the combined upgrades' ingredients leave a %s slot over (the pause scene fills it each way)" % side, parts.filter(func(id): return World.side(id) == side).size(), Config.BUILD.slots[side] - 1)
		var free: Array = Config.UPGRADES.keys().filter(func(id): return not World.takes_slot(id))
		for torch in spare.torch:
			for keeper in spare.keeper:
				for full in [false, true]:
					for with in [combos, []]:
						var picks := []
						for id in parts + [torch, keeper] + free.filter(func(i): return with.has(i) or not combos.has(i)):
							picks.append_array(_times(id, World.max_level(id) if full else 1))
						builds.append(picks)
		var shown := 0
		var hinted := 0
		var unhinted := 0
		for picks in builds:
			var w = _night(LIT, picks, who)
			w.night = 20
			var box := _paused(ui, w)
			if box.words == box.held and box.size.x <= most.x and box.size.y <= most.y:
				shown += 1
			elif out.size() < 12:
				out.append("%s paused holding %s: the box says what %d of the %d do and is %s (the view leaves it %s)" % [who, Painter.held(w), box.words, box.held, box.size, most])
			if box.live == 0:
				continue
			ui._pause_rows(w, true)
			var fits: bool = ui.pause_box.get_combined_minimum_size().y <= most.y
			hinted += 1 if fits else 0
			unhinted += 0 if fits else 1
			_expect(out, "%s paused holding %s: the %d ingredients that can still combine say so when that fits the view (%s), and none does when it does not" % [who, Painter.held(w), box.live, fits], box.hints, box.live if fits else 0)
		_expect(out, "%s: the pause box says what every upgrade held does, inside the view, in each of %d builds" % [who, builds.size()], shown, builds.size())
		_expect(out, "%s: in those builds the lines that say what can still combine are there, and always fit" % who, [hinted > 0, unhinted], [true, 0])
		# More than any run can hold: the box passes the view, so the lines about combining go, and none about what an upgrade does.
		var every: Array = Config.UPGRADES.keys().filter(func(id): return World.open_to(id, who) and not combos.has(id))
		var crowded := _paused(ui, _night(LIT, every, who))
		_expect(out, "%s paused holding every upgrade there is but the combined ones: the box is past the view, no line says what could combine, and every line still says what its upgrade does" % who,
			[crowded.size.y > most.y, crowded.live > 0, crowded.hints, crowded.words], [true, true, 0, every.size()])
		# The verifier's smallest case: five torch upgrades and a sixth, then the combined one on top.
		var small := ["slow_burn", "big_logs", "ember_ring", "warm_glow", "woodpile", "bright"]
		for build in [small, small + ["scorch"]]:
			var box := _paused(ui, _night(LIT, build, who))
			_expect(out, "%s paused holding %s: every upgrade says what it does, and every ingredient what it can combine into" % [who, build], [box.words, box.hints, box.live > 0], [build.size(), box.live, true])
	ui.free()
	return out


## Every card that was on a table over a run of offers for who: nights of them, a random card taken at each.
static func _offered(who: String, seed_value: int, nights: int) -> Dictionary:
	var w = World.new(seed_value, who)
	var dice = SimRng.new(seed_value + 900)
	var seen := {}
	w.play_offers(nights * (1 + Config.NIGHT.picks_at.size()), func(cards: Array) -> int:
		for id in cards:
			seen[id] = seen.get(id, 0) + 1
		return dice.index(cards.size()))
	return seen


## Upgrades of one character (a row's only): the torch offers the row to that character and never to another, over
## many runs of offers; to its own it comes like any other row and takes a slot of its side. Each character has two.
static func _only() -> Array:
	var out := []
	var own := {}
	for who in Config.CHARACTERS:
		own[who] = []
	for id in Config.UPGRADES:
		var row: Dictionary = Config.UPGRADES[id]
		if not row.has("only"):
			continue
		_expect(out, "%s is for a character there is, takes a slot and combines nothing" % id, [Config.CHARACTERS.has(row.only), World.takes_slot(id), row.has("needs")], [true, true, false])
		if own.has(row.only):
			own[row.only].append(id)
		for who in Config.CHARACTERS:
			_expect(out, "%s may be offered to %s only if it is theirs" % [id, who], [World.open_to(id, who), World.new(1, who).can_offer(id)], [who == row.only, who == row.only])
	for who in Config.CHARACTERS:
		_expect(out, "%s has its own upgrades (the knight two more for its combo)" % who, own[who].size(), 4 if who == "knight" else 2)
		var seen := {}
		for seed_value in range(1, 81):
			var run := _offered(who, seed_value, 12)
			for id in run:
				seen[id] = seen.get(id, 0) + run[id]
		for id in seen:
			if Config.UPGRADES.has(id) and not World.open_to(id, who):
				out.append("%s is offered %s, which is %s's alone, %d times over 80 runs of offers" % [who, id, Config.UPGRADES[id].only, seen[id]])
		for id in own[who]:
			_expect(out, "%s is offered its own %s over 80 runs of offers" % [who, id], seen.get(id, 0) > 20, true)
			var w = _night(LIT, [], who)
			var used: int = w.slots_used(World.side(id))
			w.picks.append(id)
			_expect(out, "%s held takes one of the %s side's slots" % [id, World.side(id)], w.slots_used(World.side(id)), used + 1)
	return out


## Combined upgrades (a row's needs): offered only while both upgrades it names are held, never with one or none;
## whoever holds both sees it within a few offers (Config.BUILD.combo_weight); it takes no slot, so a full side is
## offered it too; an ingredient's card says what it combines with and into what, until the combined one is held.
static func _needs() -> Array:
	var out := []
	var combos: Array = Config.UPGRADES.keys().filter(func(id): return Config.UPGRADES[id].has("needs"))
	_expect(out, "there are combined upgrades, and one is drawn more often than any other card", [combos.size() >= 4, Config.BUILD.combo_weight > 1.0], [true, true])
	var parts := {}
	for made in combos:
		var needs: Array = Config.UPGRADES[made].needs
		var side: String = World.side(made)
		_expect(out, "%s combines two different upgrades, neither combined nor one character's alone, and is no one's alone" % made,
			[needs.size(), needs[0] != needs[-1], needs.all(func(id): return Config.UPGRADES.has(id) and not Config.UPGRADES[id].has("needs") and not Config.UPGRADES[id].has("only")), Config.UPGRADES[made].has("only")], [2, true, true, false])
		_expect(out, "%s takes no slot, has one level and weighs what a combined card weighs" % made, [World.takes_slot(made), World.max_level(made), World.weight(made)], [false, 1, Config.BUILD.combo_weight])
		for id in needs:
			_expect(out, "%s goes into one combined upgrade only (its card has one line to say so)" % id, parts.has(id), false)
			parts[id] = made
		for who in Config.CHARACTERS:
			var soon := 0
			for seed_value in range(1, 101):
				for held in [[], [needs[0]], [needs[1]]]:
					var short = _holding(seed_value, held, 1, who)
					var shown: Array = short.offer.duplicate()
					for again in Config.BUILD.rerolls:
						_press(short, "reroll")
						shown.append_array(short.offer)
					if short.can_offer(made) or shown.has(made):
						out.append("seed %d: %s holding %s is offered %s, which needs %s" % [seed_value, who, held, made, needs])
				var w = _holding(seed_value, needs, 1, who)
				_expect(out, "seed %d: %s holding %s may be offered %s" % [seed_value, who, needs, made], w.can_offer(made), true)
				var seen: bool = w.offer.has(made)
				for again in 2:
					w._offer()
					seen = seen or w.offer.has(made)
				soon += 1 if seen else 0
			_expect(out, "%s holding %s sees %s within three offers in most of 100 seeds (%d)" % [who, needs, made, soon], soon >= 75, true)
			var w = _holding(1, needs, 1, who)
			var used: int = w.slots_used(side)
			w.offer = [made]
			_play(w, 1, "pick_1")
			_expect(out, "%s taken by %s: held, no slot of the %s side used for it, and not offered again" % [made, who, side], [w.level(made), w.slots_used(side), w.can_offer(made)], [1, used, false])
			var keeper = _night(LIT, [], who)
			for i in 2:
				_expect(out, "%s's card for %s says what it combines with and into what" % [who, needs[i]], Ui.combo_hint(keeper, needs[i]),
					Ui.COMBO_HINT % [World.upgrade_row(needs[1 - i], who).name, World.upgrade_row(made, who).name])
			keeper.picks = [made]
			_expect(out, "once %s holds %s its ingredients say nothing of it" % [who, made], [Ui.combo_hint(keeper, needs[0]), Ui.combo_hint(keeper, needs[1])], ["", ""])
			for i in 2:
				var part: String = needs[i]
				var other: String = needs[1 - i]
				var most: int = Config.BUILD.slots[World.side(other)]
				var rest: Array = _slotted(World.side(other), who).filter(func(id): return not needs.has(id))
				var room: int = most - (1 if World.side(part) == World.side(other) else 0)
				keeper.picks = [part] + rest.slice(0, room)
				_expect(out, "%s holding %s with no slot left for %s: %s can no longer happen, and %s's line says nothing of it" % [who, part, other, made, part],
					[keeper.slots_used(World.side(other)), keeper.can_combine(made), Ui.combo_hint(keeper, part)], [most, false, ""])
				keeper.picks = [part] + rest.slice(0, room - 1)
				_expect(out, "%s holding %s with a slot left for %s: %s can still happen, and %s's line says so" % [who, part, other, made, part],
					[keeper.can_combine(made), Ui.combo_hint(keeper, part)], [true, Ui.COMBO_HINT % [World.upgrade_row(other, who).name, World.upgrade_row(made, who).name]])
				keeper.picks = [part, other] + rest.slice(0, room - 1)
				_expect(out, "%s holding both %s and %s on full sides: %s can still happen" % [who, part, other, made], [keeper.slots_used(World.side(other)), keeper.can_combine(made)], [most, true])
			if World.side(needs[0]) == World.side(needs[1]):
				var rest: Array = _slotted(side, who).filter(func(id): return not needs.has(id))
				keeper.picks = rest.slice(0, Config.BUILD.slots[side] - 1)
				_expect(out, "%s holding neither of %s with one %s slot left: %s cannot happen" % [who, needs, side, made], [keeper.can_combine(made), Ui.combo_hint(keeper, needs[0])], [false, ""])
				keeper.picks = rest.slice(0, Config.BUILD.slots[side] - 2)
				_expect(out, "%s holding neither of %s with two %s slots left: %s can happen" % [who, needs, side, made], keeper.can_combine(made), true)
		var full: Array = needs.duplicate()
		for id in _slotted(side):
			if not full.has(id) and full.filter(func(x): return World.side(x) == side).size() < Config.BUILD.slots[side]:
				full.append(id)
		var w = _holding(1, full)
		_expect(out, "%s is offered to a full %s side that holds both" % [made, side], [w.slots_used(side), w.can_offer(made)], [Config.BUILD.slots[side], true])
	var plain: Array = Config.UPGRADES.keys().filter(func(id): return not parts.has(id) and not combos.has(id))
	_expect(out, "an upgrade that goes into no combined one says nothing of one", Ui.combo_hint(_night(LIT), plain[0]), "")
	_expect(out, "a combined card has its own colour, not the rare one's nor a plain card's", [Ui.COMBO != Ui.RARE, Ui.COMBO != Ui.CARD_EDGE, Ui.RARE, Ui.COMBO], [true, true, Sprites.PALETTE["p"], Sprites.PALETTE["L"]])
	return out


## The characters' own upgrades do what their rows say. guard: a hit keeps the knight safe longer and throws back
## what stands round it. momentum: a kill makes it walk faster for a while. splitter: an enemy the woodcutter's axe
## kills leaves a log now and then, rolled on the world's rng and only by one who has it. big_pack: one more log
## carried. piercing: the mage's ember goes through more. kindle: an enemy an ember kills throws a spark at the
## nearest other in reach, and that spark's kill throws none.
static func _own_rows() -> Array:
	var out := []
	for n in [0, 1, 2]:
		var G: Dictionary = World.upgrade("guard", maxi(n, 1))
		var w = _night(LIT, _times("guard", n))
		var hitter = _planted(w, "slime", Vector2(8.0, 0.0))
		var near = _planted(w, "slime", Vector2(0.0, 34.0))
		var mid = _planted(w, "slime", Vector2(0.0, -46.0))
		var far = _planted(w, "slime", Vector2(-70.0, 0.0))
		_expect(out, "the guard scene's slimes stand where the levels' reaches tell them apart",
			[34.0 < World.upgrade("guard", 1).guard_reach + near.T.radius, 46.0 < World.upgrade("guard", 1).guard_reach + mid.T.radius, 46.0 < World.upgrade("guard", 2).guard_reach + mid.T.radius, 70.0 < World.upgrade("guard", 2).guard_reach + far.T.radius], [true, false, true, false])
		var told := _play(w, 1)
		_expect(out, "guard at level %d: a hit costs a heart and keeps the knight from the next for its invuln more" % n,
			[w.player.hp, snappedf(w.player.invuln, 0.001)], [Config.PLAYER.hp - HEART, snappedf(w.keeper_invuln() + (G.guard_invuln if n > 0 else 0.0), 0.001)])
		var dmg: int = G.guard_damage if n > 0 else 0
		_expect(out, "guard at level %d: the hit throws back the enemies within its reach, away from the knight, and does them its damage" % n,
			[near.knock.y > 0.0, mid.knock.y < 0.0, far.knock != Vector2.ZERO, told.count("wave"), hitter.hp, near.hp, mid.hp, far.hp],
			[n >= 1, n >= 2, false, mini(n, 1), hitter.full_hp - dmg, near.full_hp - dmg, mid.full_hp - (dmg if n >= 2 else 0), far.full_hp])
		if told.has("wave"):
			var wave: Dictionary = w.events.filter(func(ev): return ev.kind == "wave")[0]
			_expect(out, "guard at level %d tells the screen where and how far" % n, [wave.pos, wave.radius, Effects.RINGS.has(wave.ring)], [w.player.pos, G.guard_reach, true])
	for n in [0, 1, 2]:
		var M: Dictionary = World.upgrade("momentum", maxi(n, 1))
		var w = _night(LIT, _times("momentum", n))
		_add(w, "bat", NEAR)
		var told := _play(w, SWING, "attack")
		var from: float = w.player.pos.x
		_play(w, 30, "", "right")
		var fast: float = (w.player.pos.x - from) / (30 * Config.STEP)
		var swing: float = w.stat("attack_time")
		_play(w, roundi(M.haste_time / Config.STEP))
		from = w.player.pos.x
		_play(w, 30, "", "right")
		var after: float = (w.player.pos.x - from) / (30 * Config.STEP)
		_expect(out, "momentum at level %d: after a kill the knight walks its haste times as fast and its swing takes haste_attack of its time; both as before once haste_time is over" % n,
			[told.has("kill"), snappedf(fast, 0.01), snappedf(swing, 0.0001), snappedf(after, 0.01), w.stat("attack_time")],
			[true, snappedf(Config.PLAYER.speed * (M.haste if n > 0 else 1.0), 0.01), snappedf(Config.PLAYER.attack_time * (M.haste_attack if n > 0 else 1.0), 0.0001), Config.PLAYER.speed, Config.PLAYER.attack_time])
	for n in [0, 1, 2]:
		var chance: float = World.upgrade("splitter", n).log_chance if n > 0 else 0.0
		var w = _night(LIT, _times("splitter", n), "woodcutter")
		var state: int = w.rng.state()
		var kills := 600
		for i in kills:
			var e = _add(w, "slime", Vector2(20.0, 0.0))
			w._damage(e, e.hp, w.player.pos, true)
		var spread: float = 4.0 * sqrt(kills * chance * (1.0 - chance))
		if absf(w.logs.size() - kills * chance) > spread:
			out.append("splitter at level %d: %d of %d enemies the axe killed left a log; its chance (%.2f) says %.0f, give or take %.0f" % [n, w.logs.size(), kills, chance, kills * chance, spread])
		_expect(out, "splitter at level %d: the logs lie where the enemies fell, and only one who has it rolls for them" % n,
			[w.logs.all(func(l): return l == w.player.pos + Vector2(20.0, 0.0)), w.rng.state() == state], [true, n == 0])
	var w = _night(LIT, _times("splitter", 2), "woodcutter")
	var state: int = w.rng.state()
	for i in 200:
		var e = _add(w, "slime", Vector2(20.0, 0.0))
		w._damage(e, e.hp, w.player.pos)
	_expect(out, "splitter: an enemy killed by anything but the keeper's own blow leaves no log and rolls nothing", [w.logs.size(), w.rng.state()], [0, state])
	for i in 200:
		var e = _add(w, "slime", Vector2.ZERO)
		e.pos = Config.FIELD.end + Vector2(10.0, 10.0)
		w._damage(e, e.hp, w.player.pos, true)
	_expect(out, "splitter: a log left by an enemy killed off the field lies on its edge", [w.logs.size() > 10, w.logs.all(func(l): return l == Config.FIELD.end)], [true, true])
	w = _night(LIT, _times("splitter", 2), "woodcutter")
	for i in 40:
		_add(w, "bat", Vector2(w.chop_ahead(), 0.0))
		_play(w, roundi(w.stat("attack_time") / Config.STEP) + 2, "attack")
	_expect(out, "splitter: 40 bats chopped down leave some logs, not forty", [w.enemies.size(), w.logs.size() > 0, w.logs.size() < 20], [0, true, true])
	for n in [0, 1, 2]:
		var carry: int = World.character_stats("woodcutter").carry
		var more: int = World.upgrade("big_pack", n, "woodcutter").carry_bonus if n > 0 else 0
		w = _night(DARK, _times("big_pack", n), "woodcutter")
		for i in carry + 3:
			w.logs.append(w.player.pos)
		_play(w, carry + 4)
		_expect(out, "big_pack at level %d: the woodcutter carries %d more logs, and no more" % [n, more], [w.carry(), w.player.held, w.logs.size()], [carry + more, carry + more, 3 - more])
		w.fuel = 10.0
		w.player.pos = Config.TORCH.pos
		var told := _play(w, 1)
		_expect(out, "big_pack at level %d: every log carried goes on the fire" % n, [told.count("fed"), w.player.held, w.score], [carry + more, 0, (carry + more) * Config.SCORE.log])
	var B: Dictionary = World.character_stats("mage").bolt
	for lit in [false, true]:
		for n in [0, 1, 2]:
			w = _night(Vector2(-50.0, 0.0) if lit else DARK, _times("piercing", n), "mage")
			var line := []
			for i in 4:
				line.append(_still(_add(w, "slime", Vector2(12.0 + 24.0 * i, 0.0)))) # apart by more than a burst reaches
			var told := _play(w, 60, "attack")
			var through: int = B.pierce + (B.lit_pierce if lit else 0) + (World.upgrade("piercing", n).pierce_bonus if n > 0 else 0)
			var want := []
			for i in line.size():
				want.append(i <= through)
			_expect(out, "piercing at level %d, %s: the ember burns %d in a line and stops" % [n, "in the light" if lit else "in the dark", through + 1], line.map(func(e): return e.hp < e.full_hp), want)
			_expect(out, "piercing at level %d, %s: the ember bursts where it stops, and with piercing on each enemy it goes through" % [n, "in the light" if lit else "in the dark"], told.count("burst"), through + 1 if n > 0 else 1)
	for n in [0, 1, 2]:
		var reach: float = World.upgrade("kindle", n).kindle_reach if n > 0 else 0.0
		for gap in [44.0, 70.0]: # how far beside the bat the other stands: within the first level's reach, within the second's only
			w = _night(DARK, _times("kindle", n), "mage")
			var bat = _still(_add(w, "bat", Vector2(30.0, 0.0)))
			var other = _still(_add(w, "big_slime", Vector2(30.0, gap)))
			var far = _still(_add(w, "big_slime", Vector2(30.0, -120.0)))
			var thrown: bool = gap - other.T.radius < reach
			var told := _play(w, 70, "attack")
			_expect(out, "kindle at level %d, another enemy %d away: the bat the ember kills throws a spark at it only within its reach, and it burns for a spark's damage" % [n, gap],
				[bat.dead, told.count("shot"), other.hp, far.hp, w.sparks.size()], [true, 1 if thrown else 0, other.full_hp - (Config.SPARK.damage if thrown else 0), far.full_hp, 0])
	w = _night(DARK, ["kindle"], "mage")
	_still(_add(w, "bat", Vector2(30.0, 0.0)))
	var second = _still(_add(w, "bat", Vector2(30.0, 30.0)))
	var third = _still(_add(w, "big_slime", Vector2(30.0, 62.0)))
	var told := _play(w, 70, "attack")
	_expect(out, "kindle: the spark kills the second bat, and a spark's kill throws no spark", [second.dead, told.count("shot"), third.hp], [true, 1, third.full_hp])
	return out


## Steps w, pressing press on the first step. Returns, for each spark fired on the way ("shot"), the way it left.
static func _shots(w, steps: int, press := "") -> Array:
	var ways := []
	for i in steps:
		if _play(w, 1, press if i == 0 else "").has("shot"):
			ways.append(w.sparks[-1].vel.normalized())
	return ways


## Presses attack and steps w until the blow lands on e (its hp drops). Returns the way of each spark fired meanwhile.
static func _blow(w, e) -> Array:
	var hp: int = e.hp
	var ways := _shots(w, 1, "attack")
	for i in 90:
		if e.hp < hp:
			break
		ways.append_array(_shots(w, 1))
	return ways


## Whether shots is one spark, fired from the torch's mouth at at.
static func _one_shot_at(shots: Array, at: Vector2) -> bool:
	return shots.size() == 1 and shots[0].dot((at - Config.TORCH.pos - Config.SPARK.mouth).normalized()) > 0.999


## The combined upgrades do what their rows say, and nothing without them. scorch: every scorch_every seconds the
## ember ring burns away the last point of the enemies in it, a boss's never. beacon: the keeper's blow on an enemy
## in the light makes the torch fire a spark at once, at that enemy or, when the blow killed it, at the nearest a
## spark reaches, once every beacon_every seconds and apart from the torch's own sparks. bramble: a dash hurts each
## enemy it passes through, once. blast: logs put on the fire throw back the enemies near the torch.
static func _combined_rows() -> Array:
	var out := []
	var finish: float = World.upgrade("scorch", 1).scorch_every
	_expect(out, "scorch finishes more slowly than the ring burns at any level", range(1, World.max_level("ember_ring") + 1).all(func(n): return World.upgrade("ember_ring", n).ember_every < finish), true)
	for with in [false, true]:
		var w = _night(DARK, ["ember_ring", "warm_glow"] + (["scorch"] if with else []))
		var e = Enemy.new("slime", Config.TORCH.pos + Vector2(20.0, 0.0))
		var king = Enemy.new("slime_king", Config.TORCH.pos + Vector2(-20.0, 0.0))
		king.hp = 2 * HEART
		var beyond = Enemy.new("slime", Config.TORCH.pos + Vector2(0.0, w.mod("ember_radius", 0.0) + 2.0))
		beyond.hp = HEART
		for foe in [e, king, beyond]:
			w.enemies.append(_still(foe))
		w.next_scorch = finish # as if the ring had just finished what it could
		var told := _play(w, roundi(finish / Config.STEP) - 2)
		_expect(out, "the ember ring %s: until scorch_every is up, a slime and a boss in it are burnt down to a heart's worth and left there" % ("with scorch" if with else "alone"),
			[e.hp, king.hp, told.has("kill")], [HEART, HEART, false])
		told = _play(w, 4)
		_expect(out, "the ember ring %s: when scorch_every is up, the slime at a heart's worth %s; the boss at as much and the slime outside the ring are left" % ["with scorch" if with else "alone", "is burnt away, and scored" if with else "is left too"],
			[e.dead, told.count("kill"), w.score, king.hp, king.dead, beyond.hp], [with, 1 if with else 0, Config.SCORE.kill if with else 0, HEART, false, HEART])
		_play(w, roundi(finish * 3.0 / Config.STEP))
		_expect(out, "the ember ring %s never finishes a boss, however long it stands in it" % ("with scorch" if with else "alone"), [king.hp, king.dead], [HEART, false])
	for who in Config.CHARACTERS:
		var every: float = World.upgrade("beacon", 1, who).beacon_every
		var stand := Vector2(-70.0, 0.0) if who == "mage" else Vector2(40.0, 0.0)
		for with in [false, true]:
			var w = _night(stand, ["spark", "fire_blade"] + (["beacon"] if with else []), who)
			w.fuel = Config.TORCH.max_fuel
			w.next_spark = NEVER # the torch's own sparks stay out of the scene
			var by_torch = _still(_add(w, "big_slime", Vector2.ZERO))
			by_torch.pos = Config.TORCH.pos + Vector2(0.0, 24.0) # nearer the torch than the one the keeper strikes
			var struck = _still(_add(w, "big_slime", Vector2(w.chop_ahead() if who == "woodcutter" else 40.0 if who == "mage" else NEAR.x, 0.0)))
			struck.hp = 99 * HEART
			var swing: int = roundi(w.stat("attack_time") / Config.STEP) + 1
			var shots := _blow(w, struck)
			_expect(out, "%s's blow lands on the enemy in the light and leaves it alive (the beacon scene)" % who, [struck.hp < 99 * HEART, struck.dead, w.in_light(struck.pos)], [true, false, true])
			_expect(out, "%s %s: a blow on an enemy in the light makes the torch fire %s" % [who, "with beacon" if with else "without", "one spark at once, at that enemy" if with else "nothing"],
				[shots.size(), _one_shot_at(shots, struck.pos)], [1 if with else 0, with])
			_expect(out, "%s %s: the torch's own sparks come when they would have" % [who, "with beacon" if with else "without"], w.next_spark, NEVER)
			_play(w, swing)
			var hp_was: int = struck.hp
			shots = _blow(w, struck)
			_expect(out, "%s %s: a second blow within beacon_every of the first lands and fires nothing" % [who, "with beacon" if with else "without"], [struck.hp < hp_was, w.time < w.next_beacon, shots.size()], [true, with, 0])
			_play(w, swing + roundi(every / Config.STEP))
			shots = _blow(w, struck)
			_expect(out, "%s %s: a blow after beacon_every fires %s" % [who, "with beacon" if with else "without", "again" if with else "nothing"], [shots.size(), _one_shot_at(shots, struck.pos)], [1 if with else 0, with])
		# The blow kills what it lands on: the spark goes for the enemy nearest the torch that a spark reaches, lit or not.
		var reach: float = Config.SPARK.speed * Config.SPARK.life
		for far in [24.0, 130.0, reach + 40.0]:
			var w = _night(stand, ["spark", "fire_blade", "beacon"], who)
			w.fuel = Config.TORCH.max_fuel
			w.next_spark = NEVER
			var other = _still(_add(w, "big_slime", Vector2.ZERO))
			other.pos = Config.TORCH.pos + Vector2(0.0, far)
			var struck = _still(_add(w, "slime", Vector2(w.chop_ahead() if who == "woodcutter" else 40.0 if who == "mage" else NEAR.x, 0.0)))
			struck.hp = 1
			var shots := _shots(w, roundi(w.stat("attack_time") / Config.STEP) + 1, "attack")
			var reached: bool = far <= reach
			_expect(out, "%s with beacon: the blow kills the enemy in the light, and the spark goes for the other one %d from the torch (%s) %s" % [who, far, "in the light" if w.in_light(other.pos) else "in the dark", "" if reached else "only if a spark flies that far: it does not, and the wait does not start"],
				[struck.dead, shots.size(), _one_shot_at(shots, other.pos), w.next_beacon > w.time], [true, 1 if reached else 0, reached, reached])
	var dark = _night(DARK, ["spark", "fire_blade", "beacon"])
	dark.next_spark = NEVER
	var unlit = _still(_add(dark, "big_slime", NEAR))
	var none := _shots(dark, SWING, "attack")
	_expect(out, "beacon: a blow on an enemy outside the light fires nothing", [unlit.hp < unlit.full_hp, none.size()], [true, 0])
	var ring = _night(Vector2(40.0, 0.0), ["spark", "fire_blade", "beacon", "ember_ring"])
	ring.next_spark = NEVER
	_still(_add(ring, "big_slime", Vector2(-20.0, 0.0)))
	_expect(out, "beacon: what is not the keeper's own blow (the ember ring's burn) fires nothing", _shots(ring, 5).size(), 0)
	for with in [false, true]:
		var w = _night(LIT, ["dash", "thorns"] + (["bramble"] if with else []))
		var dmg: int = World.upgrade("bramble", 1).dash_damage if with else 0
		w.next_thorn = NEVER
		var inway = _still(_add(w, "big_slime", Vector2(18.0, 0.0)))
		var aside = _still(_add(w, "big_slime", Vector2(18.0, 40.0)))
		_play(w, 1, "dash", "right")
		while w.player.dash_t > 0.0:
			_play(w, 1, "", "right")
		_expect(out, "a dash through an enemy %s: it is hurt %d, once, the one aside not, and the dashing keeper not" % ["with bramble" if with else "without", dmg],
			[w.player.pos.x > inway.pos.x + inway.T.radius, inway.hp, aside.hp, w.player.hp], [true, inway.full_hp - dmg, aside.full_hp, Config.PLAYER.hp])
		_play(w, roundi(w.mod("dash_every", 1.0) / Config.STEP) + 2)
		_play(w, 1, "dash", "left")
		while w.player.dash_t > 0.0:
			_play(w, 1, "", "left")
		_expect(out, "a second dash back through it %s hurts it again" % ["with bramble" if with else "without"], [w.player.pos.x < inway.pos.x - inway.T.radius, inway.hp, w.player.hp], [true, inway.full_hp - 2 * dmg, Config.PLAYER.hp])
	for with in [false, true]: # the mage's bramble: a blink hurts what it passes over, once, and not what is aside
		var w = _night(LIT, ["dash", "thorns"] + (["bramble"] if with else []), "mage")
		var dmg: int = World.upgrade("bramble", 1, "mage").dash_damage if with else 0
		w.next_thorn = NEVER
		var inway = _still(_add(w, "big_slime", Vector2(26.0, 0.0)))
		var aside = _still(_add(w, "big_slime", Vector2(26.0, 40.0)))
		var M: Dictionary = World.character_stats("mage")
		_play(w, 1, "dash", "right")
		_expect(out, "a blink over an enemy %s: it is hurt %d, the one aside not, and the mage not" % ["with bramble" if with else "without", dmg],
			[w.player.pos.x > inway.pos.x + inway.T.radius, inway.hp, aside.hp, w.player.hp], [true, inway.full_hp - dmg, aside.full_hp, M.hp])
	for with in [false, true]:
		var L: Dictionary = World.upgrade("blast", 1)
		var w = _night(Vector2.ZERO, ["big_logs", "woodpile"] + (["blast"] if with else []))
		var on = _planted(w, "slime", Vector2(15.0, 0.0))
		var edge = _planted(w, "slime", Vector2(0.0, L.feed_reach + 5.0)) # its body just inside feed_reach
		var beyond = _planted(w, "slime", Vector2(-(L.feed_reach + 12.0), 0.0))
		_play(w, 1)
		var smothered: float = w.burn_rate()
		w.player.take_log(w.carry())
		var told := _play(w, 1)
		_expect(out, "a log on the fire %s: the slime on the torch and the one at the edge of feed_reach are thrown back from the torch, the one beyond is not, none is hurt" % ["with blast" if with else "without"],
			[on.at_torch, told.count("fed"), told.count("wave"), on.knock.x > 0.0, edge.knock.y > 0.0, beyond.knock != Vector2.ZERO, on.hp], [true, 1, 1 if with else 0, with, with, false, on.full_hp])
		if told.has("wave"):
			var wave: Dictionary = w.events.filter(func(ev): return ev.kind == "wave")[0]
			_expect(out, "blast tells the screen where and how far", [wave.pos, wave.radius, Effects.RINGS.has(wave.ring)], [Config.TORCH.pos, L.feed_reach, true])
		_play(w, 30)
		_expect(out, "a log on the fire %s: the slime that smothered the torch %s" % ["with blast" if with else "without", "is off it, and the fire burns freely" if with else "is still on it"],
			[on.at_torch, w.burn_rate() < smothered], [not with, with])
	return out


## A pack of moths (Config.SURGE.own.moth) holds at most own.most whatever the night's packs hold, so one no one
## answers takes at most MOTH_PACK_FUEL of the fuel, at every size and tier; it comes out of the warned spot one moth
## at a time, own.apart apart, so that fuel goes over (size - 1) * apart seconds and never two moths' worth at once.
## Every night plans its moth packs no bigger than that, and the trickle makes up for what they really hold.
const MOTH_PACK_FUEL := 30.0
static func _moth_packs() -> Array:
	var out := []
	var S: Dictionary = Config.SURGE
	var own: Dictionary = S.own.moth
	var burns: float = Config.ENEMY_TYPES.moth.burns
	var biggest := 0
	for r in S.packs:
		biggest = maxi(biggest, r.most)
	_expect(out, "the biggest moth pack is smaller than the biggest pack, and takes at most MOTH_PACK_FUEL", [own.most < biggest, own.most * burns <= MOTH_PACK_FUEL], [true, true])
	var tiers := {}
	for scene in [[1, 2, 0], [1, 3, 0], [1, 4, 0], [1, 8, 0], [1, 10, 0], [16, 10, 0], [16, 10, 1], [16, 10, 2], [16, 10, 3], [16, 10, 4], [16, 10, 5]]: # [night, the most that night's packs hold, rolls before its tier's]
		var size: int = World.pack_size("moth", scene[1])
		var from := Vector2(Config.FIELD.position.x - Config.ENEMY.edge, Config.TORCH.pos.y - 40.0)
		var plain = _night(Vector2(0.0, 100.0))
		var w = _night(Vector2(0.0, 100.0))
		for world in [plain, w]:
			world.night = scene[0]
			world.fuel = 1.0e6
			world.time = 5.0
		for i in scene[2]:
			w.rng.next()
		w.surges_due = [{ "kind": "moth", "at": w.time, "size": size, "from": from }]
		var came := [] # the night time each moth came out, and where
		var burned := [] # the night time each burned up
		var hps := {}
		var tier := 0
		var seen := {}
		for i in int(12.0 / Config.STEP):
			plain.step(InputFrame.new())
			w.step(InputFrame.new())
			for e in w.enemies:
				if not seen.has(e):
					seen[e] = true
					came.append([w.time, e.pos.distance_to(from) < e.T.speed * Config.STEP * 1.5])
					hps[e.hp] = true
					tier = e.tier
			for ev in w.events:
				if ev.kind == "burned":
					burned.append(w.time)
		tiers[tier] = true
		var name := "a pack of %d moths (of %d a pack, tier %d)" % [size, scene[1], tier]
		_expect(out, "%s holds min(size, own.most), each of one heart's worth of hp" % name, [size, came.size(), hps.keys()], [mini(scene[1], own.most), size, [HEART]])
		var even := true
		for i in range(1, came.size()):
			even = even and absf(came[i][0] - came[i - 1][0] - own.apart) < 1.5 * Config.STEP
		_expect(out, "%s comes out of the warned spot one by one, own.apart apart" % name, [came.all(func(c): return c[1]), even], [true, true])
		_expect(out, "%s, unanswered, takes burns each and at most MOTH_PACK_FUEL" % name, [snappedf(plain.fuel - w.fuel, 0.001), plain.fuel - w.fuel <= MOTH_PACK_FUEL + 0.001, burned.size()], [snappedf(size * burns, 0.001), true, size])
		if burned.size() == size:
			var close := INF
			for i in range(1, size):
				close = minf(close, burned[i] - burned[i - 1])
			_expect(out, "%s burns up over (size - 1) * apart seconds, no two moths at once" % name, [snappedf(burned[-1] - burned[0], 0.05), close > own.apart * 0.8], [snappedf((size - 1) * own.apart, 0.05), true])
	_expect(out, "moth packs of every tier were played", tiers.keys().size(), Config.TIERS.size() + 1)
	var planned := {}
	for seed_value in range(1, 41):
		for night in [3, 8, 12]:
			var w = _dusk_at(seed_value, night)
			var most: int = w.surge_packs()[1]
			var held := 0
			for s in w.surges_due:
				held += s.size
				if s.kind == "moth":
					planned[s.size] = true
					if s.size > own.most:
						_expect(out, "seed %d night %d: a planned moth pack holds no more than own.most" % [seed_value, night], s.size, own.most)
				elif s.size > most:
					_expect(out, "seed %d night %d: a planned pack holds no more than the night's most" % [seed_value, night], s.size, most)
			if held > 0:
				var bodies: float = w._bodies_tonight()
				var slow: float = bodies / (bodies - held * S.makes_up)
				if absf(w.surge_slow - slow) > 0.0001:
					_expect(out, "seed %d night %d: the trickle makes up for what the packs really hold" % [seed_value, night], w.surge_slow, slow)
	_expect(out, "moth packs were planned, the biggest of own.most", planned.keys().max(), own.most)
	return out


## How far an enemy moves in steps.
static func _went(w, e, steps: int) -> float:
	var from: Vector2 = e.pos
	_play(w, steps)
	return e.pos.distance_to(from)


## The moth (Config.ENEMY_TYPES.moth): it flies to the flame and burns up there, taking burns of the fuel (the same at
## every tier, and one blow fells it at every tier) and nothing else: it smothers nothing and is no kill. One that dies on the way (to a blow, a spark, the ember
## ring's scorch) takes nothing. It hurts no one. Nights 1 and 2 have no moth and no new kind.
static func _moth() -> Array:
	var out := []
	var M: Dictionary = Config.ENEMY_TYPES.moth
	var steps := int(40.0 / M.speed / Config.STEP) + 20
	for tier in [1, 2, 3]:
		var plain = _night(DARK)
		var w = _night(DARK)
		var moth = Enemy.new("moth", Config.TORCH.pos + Vector2(-40.0, 0.0), tier)
		w.enemies.append(moth)
		_play(plain, steps)
		var told := _play(w, steps)
		_expect(out, "a tier %d moth that reaches the flame burns up and takes burns of the fuel, no more: it smothers nothing" % tier,
			[moth.gone, moth.dead, w.enemies.size(), snappedf(plain.fuel - w.fuel, 0.001), told.count("burned")], [true, false, 0, snappedf(M.burns, 0.001), 1])
		_expect(out, "a tier %d moth has one heart's worth of hp and is faster than the tier below" % tier, [moth.hp, tier == 1 or moth.T.speed > Enemy.row("moth", tier - 1).speed], [HEART, true])
		_expect(out, "a tier %d moth burning up is no kill" % tier, [w.score, told.has("kill")], [0, false])
	_expect(out, "a moth takes a fifth of a log", M.burns, Config.TORCH.log_fuel / 5.0)
	var plain = _night(DARK)
	var w = _night(DARK)
	var moth = _add(w, "moth", NEAR)
	_play(plain, SWING)
	var told := _play(w, SWING, "attack")
	_expect(out, "a moth cut down on the way takes nothing, and is a kill", [moth.dead, told.has("burned"), snappedf(plain.fuel - w.fuel, 0.001), w.score], [true, false, 0.0, Config.SCORE.kill])
	plain = _night(DARK, ["spark"])
	w = _night(DARK, ["spark"])
	moth = Enemy.new("moth", Config.TORCH.pos + Vector2(-60.0, 0.0))
	w.enemies.append(moth)
	_play(plain, 150)
	told = _play(w, 150)
	_expect(out, "a moth the torch's spark burns on the way takes nothing", [moth.dead, told.has("burned"), snappedf(plain.fuel - w.fuel, 0.001)], [true, false, 0.0])
	var build := ["ember_ring", "warm_glow", "scorch"]
	plain = _night(DARK, build)
	w = _night(DARK, build)
	moth = Enemy.new("moth", Config.TORCH.pos + Vector2(-(World.upgrade("ember_ring", 1).ember_radius - 2.0), 0.0))
	w.enemies.append(moth)
	_play(plain, 30)
	told = _play(w, 30)
	_expect(out, "a moth the ring's scorch finishes takes nothing", [moth.dead, told.has("burned"), snappedf(plain.fuel - w.fuel, 0.001)], [true, false, 0.0])
	w = _night(DARK)
	moth = _add(w, "moth", Vector2.ZERO)
	_play(w, 2)
	_expect(out, "a moth that flies through the keeper does not hurt it", w.player.hp, Config.PLAYER.hp)
	_expect(out, "moths come from the third night, in twos, later in threes", [Config.NIGHTS.map(func(r): return r.who.has("moth")).find(true) + 1, Config.NIGHTS[2].with.moth, Config.NIGHTS[-1].with.moth], [3, ["moth"], ["moth", "moth"]])
	_expect(out, "the first night is as it was", Config.NIGHTS[0], { "burn": 2.0, "spawn": [3.0, 2.0], "who": { "slime": 0.8, "bat": 0.2 } })
	_expect(out, "the second night is as it was", Config.NIGHTS[1], { "burn": 2.4, "spawn": [2.5, 1.7], "who": { "slime": 0.6, "bat": 0.2, "thief": 0.2 } })
	return out


## The spitter (Config.ENEMY_TYPES.spitter): it hunts the keeper but stops spit.range off and stands there; on the
## field and in range it fixes its line, puffs up for spit.warn (hurting no one yet), then spits a blob that flies
## along that line, where the keeper stood when the warning began, for spit.reach or to the field's edge. The blob
## hurts a keeper who stayed on the line and misses one who stepped off it; a blow or an ember bursts it. It never
## spits from beyond the field, nor from out of range, and one killed while it puffs spits nothing.
static func _spitter() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMY_TYPES.spitter
	var S: Dictionary = T.spit
	var warn_steps := int(round(S.warn / Config.STEP))
	var fly_steps := int(S.reach / S.speed / Config.STEP) + 3
	var w = _night(Vector2(-120.0, 60.0))
	var toad = _add(w, "spitter", Vector2(S.range + 40.0, 0.0))
	toad.move_t = NEVER
	_play(w, int(60.0 / T.speed / Config.STEP))
	var off: float = toad.pos.distance_to(w.player.pos)
	_expect(out, "the spitter walks up to spit.range of the keeper and stops there", [off <= S.range, off > S.range - T.speed * Config.STEP * 2.0, _went(w, toad, 60) < 0.01], [true, true, true])
	for dodge in [false, true]:
		w = _night(Vector2(-120.0, 60.0))
		toad = _add(w, "spitter", Vector2(S.range - 10.0, 0.0))
		toad.move_t = 0.0
		var told := _play(w, 1)
		var line: Vector2 = toad.aim
		var from: Vector2 = toad.pos
		_expect(out, "the spitter fixes its line at the keeper, puffs up and says so (dodge %s)" % dodge, [toad.move, line.is_equal_approx(Vector2.LEFT), told.has("warn"), toad.move_to.is_equal_approx(from + line * S.reach)], ["warn", true, true, true])
		told = _play(w, warn_steps - 2, "", "up" if dodge else "")
		_expect(out, "while it puffs nothing flies and no one is hurt (dodge %s)" % dodge, [toad.move, w.blobs.size(), w.player.hp, told.has("spat")], ["warn", 0, Config.PLAYER.hp, false])
		told = _play(w, 2, "", "up" if dodge else "")
		_expect(out, "after spit.warn it spits one blob along the line it showed, not at where the keeper is now (dodge %s)" % dodge,
			[w.blobs.size(), told.count("spat"), w.blobs.size() == 1 and w.blobs[0].dir.is_equal_approx(line)], [1, 1, true])
		var strayed := 0.0
		var furthest := 0.0
		for i in fly_steps:
			_play(w, 1)
			for b in w.blobs:
				strayed = maxf(strayed, absf((b.pos - from).dot(line.orthogonal())))
				furthest = maxf(furthest, (b.pos - from).dot(line))
		_expect(out, "the blob keeps to its line (dodge %s)" % dodge, strayed < 0.01, true)
		_expect(out, "the blob hurts a keeper who stayed on the line, and misses one who stepped off it (dodge %s)" % dodge, w.player.hp, Config.PLAYER.hp - (0 if dodge else HEART))
		_expect(out, "the blob is gone (dodge %s)" % dodge, w.blobs.size(), 0)
		if dodge:
			_expect(out, "a blob that meets no one flies spit.reach and no further", [furthest <= S.reach + 0.01, furthest > S.reach - S.speed * Config.STEP * 1.5], [true, true])
	w = _night(Vector2.ZERO)
	w.player.pos = Vector2(Config.FIELD.end.x - 6.0, Config.TORCH.pos.y)
	toad = _add(w, "spitter", Vector2(-40.0, 0.0))
	toad.move_t = 0.0
	_play(w, warn_steps + 1, "", "up")
	var past := 0.0
	for i in fly_steps:
		_play(w, 1, "", "up")
		for b in w.blobs:
			past = maxf(past, b.pos.x - Config.FIELD.end.x)
	_expect(out, "a blob dies at the field's edge", [w.blobs.size(), past <= 0.0], [0, true])
	for who in ["knight", "woodcutter", "mage"]:
		w = _night(Vector2(-120.0, 60.0), [], who)
		var at: Vector2 = w.player.pos + (Vector2(60.0, 0.0) if who == "mage" else NEAR)
		w.blobs.append({ "pos": at, "dir": Vector2.LEFT, "left": 200.0, "radius": S.radius, "speed": 0.0 if who != "mage" else S.speed })
		var told := _play(w, 40, "attack")
		_expect(out, "the %s's blow bursts a blob before it hurts" % who, [w.blobs.size(), told.count("splat"), w.player.hp], [0, 1, w.stats.hp])
	w = _night(Vector2.ZERO)
	w.player.pos = Vector2(Config.FIELD.position.x + 30.0, Config.TORCH.pos.y)
	toad = Enemy.new("spitter", Vector2(Config.FIELD.position.x - Config.ENEMY.edge, Config.TORCH.pos.y))
	w.enemies.append(toad)
	toad.move_t = 0.0
	var before: float = toad.pos.x
	_play(w, 5)
	_expect(out, "a spitter beyond the field does not spit, in range or not: it walks in first", [toad.move, toad.pos.x > before, w.blobs.size()], ["", true, 0])
	_play(w, int((Config.ENEMY.edge + 2.0) / T.speed / Config.STEP))
	_expect(out, "once on the field it lines up", [toad.move, Config.FIELD.has_point(toad.pos)], ["warn", true])
	w = _night(Vector2(-120.0, 60.0))
	toad = _add(w, "spitter", Vector2(S.range + 20.0, 0.0))
	toad.move_t = 0.0
	_play(w, 1)
	_expect(out, "the spitter does not spit from out of range", toad.move, "")
	w = _night(Vector2(-120.0, 60.0))
	toad = _add(w, "spitter", Vector2(S.range - 10.0, 0.0))
	toad.move_t = 0.0
	_play(w, 5)
	w._damage(toad, T.hp, toad.pos + Vector2(4.0, 0.0))
	_play(w, warn_steps + 5)
	_expect(out, "a spitter killed while it puffs spits nothing", [toad.dead, w.blobs.size(), w.player.hp], [true, 0, Config.PLAYER.hp])
	_expect(out, "its warning is long enough to step off the line: the keeper, carrying, clears the blob's width in a third of it", (S.radius + Config.PLAYER.radius) / Config.PLAYER.carry_speed < S.warn / 3.0, true)
	_expect(out, "its blob is slower than the keeper carrying a log", S.speed < Config.PLAYER.speed and S.range < S.reach, true)
	return out


## The drummer (Config.ENEMY_TYPES.drummer): it walks to the edge of the torch's light (drum.gap outside it) and stands
## there, following the light as it shrinks. On the field it beats every drum.beat; every other enemy within
## drum.radius walks drum.speed_mult times as fast, and is marked (Enemy.drum, which the painter reads). One beyond
## the radius is not; two drummers do no more than one; another drummer is not sped; and when the drummer dies the
## enemy walks as before from its next step.
static func _drummer() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMY_TYPES.drummer
	var D: Dictionary = T.drum
	var w = _night(Vector2(0.0, 100.0))
	w.fuel = 1.0e6
	var imp = Enemy.new("drummer", Config.TORCH.pos + Vector2(200.0, 0.0))
	w.enemies.append(imp)
	_play(w, int(120.0 / T.speed / Config.STEP))
	var ring: float = w.light_radius() + D.gap + T.radius
	_expect(out, "the drummer walks to the edge of the light and stops just outside it",
		[absf(imp.pos.distance_to(Config.TORCH.pos) - ring) <= Config.ENEMY.drum_slack + 0.5, w.in_light(imp.pos), _went(w, imp, 60) < 0.01], [true, false, true])
	w.fuel = 30.0
	_play(w, int(80.0 / T.speed / Config.STEP))
	ring = w.light_radius() + D.gap + T.radius
	_expect(out, "when the light shrinks the drummer follows its edge in", absf(imp.pos.distance_to(Config.TORCH.pos) - ring) <= Config.ENEMY.drum_slack + 1.0, true)
	# what hears it: [how many drummers, how far the slime is from the first]
	var steps := 60
	var went := {}
	for scene in [[0, 30.0], [1, 30.0], [1, D.radius + 10.0], [2, 30.0]]:
		w = _night(Vector2(0.0, 100.0))
		w.fuel = 1.0e6
		var at: Vector2 = Config.TORCH.pos + Vector2(w.light_radius() + D.gap + T.radius, 0.0)
		var imps := []
		for i in scene[0]:
			var d = Enemy.new("drummer", at + Vector2(0.0, -6.0 * i))
			d.move_t = 0.0
			w.enemies.append(d)
			imps.append(d)
		var slime = Enemy.new("slime", at + Vector2(0.0, scene[1]))
		w.enemies.append(slime)
		_play(w, 1)
		went[scene] = _went(w, slime, steps)
		var marked: bool = slime.drum != null
		_expect(out, "with %d drummers, a slime %d from the first is marked as hearing one: %s" % [scene[0], scene[1], scene[0] > 0 and scene[1] <= D.radius], marked, scene[0] > 0 and scene[1] <= D.radius)
		if scene == [2, 30.0]:
			_expect(out, "a drummer does not speed another drummer", imps[1].drum, null)
		if scene == [1, 30.0]: # killed right after a beat, with all of that beat still to carry the slime
			var waited := 0
			while not _play(w, 1).has("beat") and waited < 100:
				waited += 1
			w._damage(imps[0], T.hp, imps[0].pos + Vector2(4.0, 0.0))
			var short: int = int(D.beat / Config.STEP) - 5
			var after: float = _went(w, slime, short)
			_expect(out, "when the drummer dies, what it drove walks as before from its next step, and is no longer marked", [snappedf(after / (went[[0, 30.0]] * short / steps), 0.01), slime.drum], [1.0, null])
	_expect(out, "a slime within drum.radius walks speed_mult times as fast", snappedf(went[[1, 30.0]] / went[[0, 30.0]], 0.01), snappedf(D.speed_mult, 0.01))
	_expect(out, "a slime beyond drum.radius walks as it always does", snappedf(went[[1, D.radius + 10.0]] / went[[0, 30.0]], 0.01), 1.0)
	_expect(out, "two drummers speed it no more than one", snappedf(went[[2, 30.0]] / went[[1, 30.0]], 0.01), 1.0)
	w = _night(Vector2(0.0, 100.0))
	imp = Enemy.new("drummer", Vector2(Config.FIELD.end.x + Config.ENEMY.edge, Config.TORCH.pos.y))
	imp.move_t = 0.0
	w.enemies.append(imp)
	var told := _play(w, 3)
	_expect(out, "a drummer beyond the field does not beat", told.has("beat"), false)
	told = _play(w, int(Config.ENEMY.edge / T.speed / Config.STEP) + 3 + int(D.beat / Config.STEP))
	_expect(out, "on the field it beats, and says so", told.has("beat"), true)
	var gaps := []
	var since := -1 # steps since the last beat heard here, -1 before the first
	for i in roundi(D.beat / Config.STEP) * 5:
		since += 1 if since >= 0 else 0
		if _play(w, 1).has("beat"):
			if since >= 0 and not gaps.has(since):
				gaps.append(since)
			since = 0
	_expect(out, "it beats every drum.beat seconds, to the step", gaps, [roundi(D.beat / Config.STEP)])
	_expect(out, "the drummer is weak itself: no tougher than a slime", T.hp <= Config.ENEMY_TYPES.slime.hp, true)
	return out


## The boar chief (Config.ENEMY_TYPES.boar_chief), the boss that hunts the keeper: a set of charge.count charges,
## each lined up afresh and warned for charge.warn, then it stands winded for charge.winded (and only then: the short
## stops between its charges are not the winded one), and after charge.every walking it starts again. A charge hurts a
## keeper who stayed in its lane and misses one who left it. Logs on its line slide ahead and aside (none is lost,
## none jumps), a keeper it runs down drops the logs it carries (a boar's charge leaves them), and its line stops
## short of the torch: it never runs through the torch's spot. With its charge due on the torch's spot, or with no
## more line than the torch leaves it, it starts none: it walks straight out from the fire first.
static func _chief() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMY_TYPES.boar_chief
	var C: Dictionary = T.charge
	var warn_steps := int(round(C.warn / Config.STEP))
	var w = _night(Vector2(-150.0, 80.0))
	w.player.hp = 1000
	w.fuel = 1.0e6
	var chief = _add(w, "boar_chief", Vector2(200.0, 0.0))
	chief.summon_t = NEVER
	chief.move_t = 0.0
	var moves := [] # each part of its pattern as it begins: [move, spent()]
	var warned := 0
	var warn_len := 0
	var guard := 0
	while not chief.spent() and guard < 2000:
		guard += 1
		var was: String = chief.move
		warned += _play(w, 1).count("warn")
		if chief.move == "warn" and moves.count(["warn", false]) <= 1 and was == "warn":
			warn_len += 1
		if chief.move != was and chief.move != "":
			moves.append([chief.move, chief.spent()])
	var want := []
	for i in C.count:
		want.append_array([["warn", false], ["charge", false], ["rest", i == C.count - 1]])
	_expect(out, "the chief charges charge.count times in a row, each warned, and only then stands winded", [moves, warned], [want, C.count])
	_expect(out, "each of its charges is warned for charge.warn", absi(warn_len + 1 - warn_steps) <= 1, true)
	var at: Vector2 = chief.pos
	_expect(out, "the skid puff where it stopped starts at its first frame", Painter.skid_frame(chief), 0)
	var puffs := {}
	var told := []
	for i in int(C.winded / Config.STEP) - 3:
		told.append_array(_play(w, 1))
		puffs[Painter.skid_frame(chief)] = true
	var frames: Array = puffs.keys()
	frames.sort()
	_expect(out, "and plays each of its frames once through the winded stop, then clears", frames, [-1] + range(Effects.POOF.size()))
	_expect(out, "winded, it stands still for charge.winded and lines nothing up", [chief.spent(), chief.pos.distance_to(at) < 0.01, told.has("warn")], [true, true, false])
	_play(w, 5)
	_expect(out, "then it walks again", [chief.move, chief.spent()], ["", false])
	told = _play(w, int(C.every / Config.STEP) - 8)
	_expect(out, "and waits charge.every before its next set", told.has("warn"), false)
	_expect(out, "which then begins", _play(w, 12).has("warn"), true)
	for dodge in [false, true]:
		w = _night(Vector2(-150.0, 80.0))
		w.fuel = 1.0e6
		chief = _add(w, "boar_chief", Vector2(200.0, 0.0))
		chief.summon_t = NEVER
		chief.move_t = 0.0
		_play(w, warn_steps - 2, "", "up" if dodge else "")
		_expect(out, "the chief has hurt no one while it paws (dodge %s)" % dodge, [chief.move, w.player.hp], ["warn", Config.PLAYER.hp])
		_play(w, int(210.0 / C.speed / Config.STEP), "", "up" if dodge else "")
		_expect(out, "its charge hurts a keeper who stayed in its lane, and misses one who left it (dodge %s)" % dodge, w.player.hp, Config.PLAYER.hp - (0 if dodge else HEART))
	w = _night(Vector2(-150.0, 80.0))
	w.fuel = 1.0e6
	w.player.pos = Vector2(Config.FIELD.position.x + 4.0, Config.TORCH.pos.y + 80.0)
	chief = Enemy.new("boar_chief", Vector2(Config.FIELD.end.x - 100.0, Config.TORCH.pos.y + 80.0))
	w.enemies.append(chief)
	chief.summon_t = NEVER
	chief.move_t = 0.0
	var laid := [chief.pos + Vector2(-60.0, 0.0), chief.pos + Vector2(-90.0, 8.0), chief.pos + Vector2(-90.0, 45.0)]
	w.logs = laid.duplicate()
	var jump := 0.0
	var close := INF
	for i in warn_steps + int(C.dist / C.speed / Config.STEP) + 2:
		var were: Array = w.logs.duplicate()
		_play(w, 1, "", "up")
		for k in mini(were.size(), w.logs.size()):
			jump = maxf(jump, w.logs[k].distance_to(were[k]))
			if chief.move == "charge":
				close = minf(close, w.logs[k].distance_to(chief.pos))
	_expect(out, "logs on the chief's line are pushed along, and none is lost", [w.logs.size(), w.logs[0].distance_to(laid[0]) > 20.0, w.logs[1].distance_to(laid[1]) > 4.0], [3, true, true])
	_expect(out, "a log beside its lane lies where it lay", w.logs[2], laid[2])
	_expect(out, "a pushed log slides: it never moves further in a step than the charge does", jump <= C.speed * Config.STEP * 1.5, true)
	_expect(out, "no log stays under the charging chief", close >= T.radius + C.plough - 0.01, true)
	_expect(out, "every pushed log is still on the field", w.logs.all(func(l): return Config.FIELD.has_point(l)), true)
	for kind in ["boar_chief", "boar"]:
		w = _night(Vector2(-150.0, 80.0), PACK, "woodcutter")
		w.fuel = 1.0e6
		var runner = _add(w, kind, Vector2(100.0, 0.0))
		runner.summon_t = NEVER
		runner.move_t = 0.0
		for i in 3:
			w.player.take_log(w.carry())
		_play(w, int(round(runner.T.charge.warn / Config.STEP)) + int(110.0 / runner.T.charge.speed / Config.STEP))
		var dropped: bool = kind == "boar_chief"
		_expect(out, "a keeper run down by a %s %s the logs it carries" % [kind, "drops" if dropped else "keeps"], [w.player.hp, w.player.held, w.player.carrying, w.logs.size()], [w.stats.hp - HEART, 0 if dropped else 3, not dropped, 3 if dropped else 0])
		if dropped:
			_expect(out, "the logs knocked out of its arms land beside the lane, out of its reach, on the field",
				w.logs.all(func(l): return absf((l - runner.pos).dot(runner.aim.orthogonal())) >= runner.lane_half() and l.distance_to(w.player.pos) > w.stats.grab and Config.FIELD.has_point(l)), true)
	var keep: float = Config.TORCH.reach + T.radius + C.torch_gap
	w = _night(Vector2(120.0, 0.0))
	w.fuel = 1.0e6
	w.player.hp = 1000
	chief = Enemy.new("boar_chief", Config.TORCH.pos + Vector2(-120.0, 0.0))
	w.enemies.append(chief)
	chief.summon_t = NEVER
	chief.move_t = 0.0
	_play(w, 1)
	_expect(out, "a line through the torch stops short of it: its end, and the end of the band drawn for it, are torch_gap clear",
		[chief.move, snappedf(chief.move_to.distance_to(Config.TORCH.pos), 0.01), chief.charge_end().is_equal_approx(chief.move_to)], ["warn", snappedf(keep, 0.01), true])
	var nearest := INF
	guard = 0
	while chief.move in ["warn", "charge"] and guard < 600:
		guard += 1
		_play(w, 1)
		nearest = minf(nearest, chief.pos.distance_to(Config.TORCH.pos))
	_expect(out, "the charge itself never comes nearer the torch than that", [chief.move, nearest >= keep - C.speed * Config.STEP], ["rest", true])
	w = _night(Vector2(120.0, 60.0))
	chief = Enemy.new("boar_chief", Config.TORCH.pos + Vector2(-120.0, 60.0))
	w.enemies.append(chief)
	chief.move_t = 0.0
	_play(w, 1)
	_expect(out, "a line that passes clear of the torch runs its whole length", [chief.move, chief.run], ["warn", C.dist])
	for scene in [[Vector2(26.0, 14.0), Vector2(-4.0, 3.0)], [Vector2(0.0, 40.0), Vector2.ZERO], [Vector2(60.0, 0.0), Vector2(-20.0, 0.0)], [Vector2.ZERO, Vector2(-20.0, 0.0)]]: # [the keeper, the chief], from the torch
		w = _night(scene[0])
		w.fuel = 1.0e6
		w.player.hp = 1000
		chief = Enemy.new("boar_chief", Config.TORCH.pos + scene[1])
		w.enemies.append(chief)
		chief.summon_t = NEVER
		chief.move_t = 0.0
		var name := "the chief %s from the torch with its charge due, the keeper %s from it" % [scene[1], scene[0]]
		var off: float = chief.pos.distance_to(Config.TORCH.pos)
		var inward := false
		guard = 0
		while chief.move == "" and guard < 600:
			guard += 1
			_play(w, 1)
			inward = inward or chief.pos.distance_to(Config.TORCH.pos) < off - 0.001
			off = chief.pos.distance_to(Config.TORCH.pos)
		_expect(out, "%s: it lines nothing up on the fire, steps straight off it and only then paws, a whole lane's width of line before it" % name,
			[chief.move, chief.by_torch(), inward, off >= keep, chief.run >= chief.lane_half()], ["warn", false, false, true, true])
		nearest = INF
		guard = 0
		while chief.move in ["warn", "charge"] and guard < 600:
			guard += 1
			_play(w, 1)
			nearest = minf(nearest, chief.pos.distance_to(Config.TORCH.pos))
		_expect(out, "%s: its charge from there does not cross the torch's spot either" % name, [chief.move, nearest >= keep - C.speed * Config.STEP], ["rest", true])
	w = _night(DARK)
	chief = _add(w, "boar_chief", Vector2(60.0, 0.0))
	chief.move_t = NEVER
	_play(w, int(T.summon.every / Config.STEP) + 1)
	_expect(out, "the chief calls boars", w.enemies.filter(func(e): return e.kind == "boar").size(), T.summon.count)
	_expect(out, "the chief is a boss the nights can bring, and hunts the keeper", [T.get("boss", false), Config.BOSS.kinds.has("boar_chief"), T.target], [true, true, "player"])
	_expect(out, "its warning is long enough to leave its lane carrying a log", (chief.lane_half() + T.radius) / Config.PLAYER.carry_speed < C.warn, true)
	return out


## The order the bosses take turns in (World.boss_order) is drawn from the run's rng at the dusk of its first boss
## night and kept: nothing is drawn for it before (the dusk of the night before draws the same with or without an
## order), that dusk draws one number per place but the last, one seed gives one order, seeds differ, and the first
## boss night brings the first of the order.
static func _boss_order() -> Array:
	var out := []
	var every: int = Config.BOSS.every
	var kinds: Array = Config.BOSS.kinds
	var sorted: Array = kinds.duplicate()
	sorted.sort()
	var orders := {}
	var firsts := {}
	for seed_value in range(1, 61):
		var w = World.new(seed_value)
		var fresh: Array = w.boss_order.duplicate()
		w.night = every - 1
		w._dusk()
		var early: Array = w.boss_order.duplicate()
		w.night = every
		w._dusk()
		var order: Array = w.boss_order.duplicate()
		var again = World.new(seed_value)
		again.night = every - 1
		again._dusk()
		again.night = every
		again._dusk()
		var same: Array = order.duplicate()
		same.sort()
		if fresh != [] or early != [] or same != sorted or again.boss_order != order or w.bosses_due[0].kind != order[0]:
			_expect(out, "seed %d: no order before the first boss night, then a shuffle of BOSS.kinds, the same each time, whose first comes that night" % seed_value,
				[fresh, early, same, again.boss_order, w.bosses_due[0].kind], [[], [], sorted, order, order[0]])
		w.night = every * 2
		w._dusk()
		if w.boss_order != order or w.boss_kinds() != [order[1]]:
			_expect(out, "seed %d: the order is kept, and the second boss night brings its second" % seed_value, [w.boss_order, w.boss_kinds()], [order, [order[1]]])
		orders[order] = true
		firsts[order[0]] = true
		w.reset()
		if w.boss_order != []:
			_expect(out, "seed %d: a new run has no order yet" % seed_value, w.boss_order, [])
	_expect(out, "over 60 seeds every boss opens some run, and most orders turn up", [firsts.size(), orders.size() >= 5], [kinds.size(), true])
	for night in [every - 1, every]:
		var a = World.new(7)
		var b = World.new(7)
		a.night = night
		b.night = night
		a.omen = ""
		b.omen = ""
		if night == every:
			for i in kinds.size() - 1: # what the shuffle draws, drawn first here
				b.rng.next()
		b.boss_order = kinds.duplicate()
		a._plan_night()
		b._plan_night()
		_expect(out, "night %d: planning the night draws %d numbers for the order" % [night, kinds.size() - 1 if night == every else 0], a.rng.state(), b.rng.state())
	var w = World.new(11)
	w.begin_at(every, 1)
	_expect(out, "a run started at the first boss night (begin_at) has its order and that night's boss from it", [w.boss_order.size(), w.bosses_due.map(func(b): return b.kind)], [kinds.size(), [w.boss_order[0]]])
	w = World.new(11)
	w.begin_at(every * 4, 1)
	_expect(out, "a night with two bosses brings two different kinds", [w.boss_kinds().size(), w.boss_kinds()[0] != w.boss_kinds()[1]], [2, true])
	return out


## Stronger tiers come early enough to be met (Config.TIER_NIGHTS): from the fifth night a tenth of what comes is tier
## 2, none tier 3, and the fourth night has none (_tier_nights holds each row to its shares).
static func _early_tiers() -> Array:
	var out := []
	_expect(out, "the first tier row is the fifth night's: a tenth tier 2, no tier 3", [Config.TIER_NIGHTS[0].from, Config.TIER_NIGHTS[0].shares], [5, [0.9, 0.1, 0.0]])
	var got := {}
	for night in [4, 5]:
		var w = _night(DARK)
		w.night = night
		got[night] = w.tier_shares()
	_expect(out, "the fourth night rolls no tier, the fifth rolls the first row", [got[4], got[5]], [[], Config.TIER_NIGHTS[0].shares])
	_expect(out, "every regular kind has a row at every tier, the new ones too", Config.ENEMY_TYPES.keys().filter(func(k): return not Config.ENEMY_TYPES[k].get("boss", false)).all(func(k): return Enemy.row(k, 2).hp >= Config.ENEMY_TYPES[k].hp and Enemy.row(k, 3).speed > Config.ENEMY_TYPES[k].speed), true)
	return out


## Fairness: a keeper who answers a new kind is not hurt by it, and loses nothing to it. The bot, alone with a boar
## chief through two of its sets (or until it has cut it down), leaves every lane in time, whoever it plays; a keeper
## who waits by the fire for a pair of moths cuts both before the flame; the bot walks out and kills a drummer without
## being touched. (The spitter's blob: _spitter, where the keeper who steps off the line is missed.)
static func _fair() -> Array:
	var out := []
	for who in Config.CHARACTERS:
		var w = _night(Vector2(-100.0, 60.0), [], who)
		var chief = _add(w, "boar_chief", Vector2(180.0, 0.0))
		chief.summon_t = NEVER
		var bot = Bot.new(1)
		var sets := 0
		var was := false
		for i in 60 * 40:
			w.fuel = w.max_fuel()
			w.step(bot.frame(w))
			if chief.spent() and not was:
				sets += 1
			was = chief.spent()
			if chief.dead or sets >= 2:
				break
		_expect(out, "the %s's bot is not hurt by the chief through two sets of charges (or until it has killed it)" % who, [w.player.hp, sets >= 2 or chief.dead], [w.stats.hp, true])
	var w = _night(Vector2(-20.0, 0.0))
	var plain = _night(Vector2(-20.0, 0.0))
	var pair := [Enemy.new("moth", Config.TORCH.pos + Vector2(-150.0, 0.0)), Enemy.new("moth", Config.TORCH.pos + Vector2(-150.0, Config.ENEMY.with_gap))]
	w.enemies.append_array(pair)
	var told := []
	for i in 60 * 6:
		var f := InputFrame.new()
		if w.foe_in_reach(w.player.pos):
			f.pressed["attack"] = true
		w.step(f)
		plain.step(InputFrame.new())
		told.append_array(w.events.map(func(ev): return ev.kind))
	_expect(out, "a keeper waiting by the fire cuts a pair of moths before the flame: the fire loses nothing", [pair.map(func(m): return m.dead), told.has("burned"), snappedf(plain.fuel - w.fuel, 0.001)], [[true, true], false, 0.0])
	w = _night(Vector2(0.0, 20.0))
	w.fuel = 1.0e6
	var imp = Enemy.new("drummer", Config.TORCH.pos + Vector2(160.0, 0.0))
	w.enemies.append(imp)
	var bot = Bot.new(1)
	for i in 60 * 20:
		w.step(bot.frame(w))
		if imp.dead:
			break
	_expect(out, "the bot leaves the fire, kills a drummer and is not touched", [imp.dead, w.player.hp], [true, Config.PLAYER.hp])
	return out


## The arrow for a boss or a pack on its way (Painter.coming_arrow) is drawn clear of the HUD's panels wherever it
## comes from: along the top edge it sits below the panel that would hide it; elsewhere it stays on its edge.
static func _coming_arrow() -> Array:
	var out := []
	var painter = Painter.new(1)
	painter.score_panel = Vector2(70.0, 25.0)
	painter.fuel_text_width = 40.0
	var w = _night(DARK, ["spark", "sturdy", "big_logs"])
	var edge: Rect2 = Config.FIELD.grow(Config.ENEMY.edge)
	var panels: Array = painter.hud_rects(w)
	_expect(out, "the HUD has its three panels along the top during a night", panels.size(), 3)
	var hidden := 0
	var moved := 0
	var spots := []
	for x in range(int(edge.position.x), int(edge.end.x) + 1, 4):
		spots.append(Vector2(x, edge.position.y))
		spots.append(Vector2(x, edge.end.y))
	for y in range(int(edge.position.y), int(edge.end.y) + 1, 4):
		spots.append(Vector2(edge.position.x, y))
		spots.append(Vector2(edge.end.x, y))
	for f in spots:
		var arrow: PackedVector2Array = painter.coming_arrow(w, f)
		if panels.any(func(p): return Array(arrow).any(func(v): return p.has_point(v))):
			hidden += 1
		if painter.coming_spot(w, f) != f.clamp(Vector2.ZERO, Painter.VIEW):
			moved += 1
	_expect(out, "no arrow for what is coming has a corner under a HUD panel, from any of %d spots round the field" % spots.size(), hidden, 0)
	_expect(out, "some of them had to be moved clear, most stay on their edge", [moved > 10, moved < spots.size() / 2], [true, true])
	var free := Vector2((panels[0].end.x + panels[1].position.x) / 2.0, edge.position.y)
	_expect(out, "a top arrow between two panels stays at the edge", painter.coming_spot(w, free), free.clamp(Vector2.ZERO, Painter.VIEW))
	var under := Vector2(panels[1].get_center().x, edge.position.y)
	_expect(out, "a top arrow under the clock sits just below it, pointing up", [painter.coming_spot(w, under).y, painter.coming_arrow(w, under)[0].y < painter.coming_arrow(w, under)[1].y], [panels[1].end.y + Painter.COMING_CLEAR, true])
	return out


## A night of a journey (or endless: region "") under way on night n, with nothing coming but its bosses, the keeper
## hard to kill and the torch full, so a scene can run to the night's end.
static func _journey_night(region: String, n: int, meta := {}, who := "knight"):
	var w = World.new(1, who, region, meta)
	w.night = n
	if not w.climb.is_empty(): # the heart's climb: tonight's outpost (the throne room on the last night)
		Climb.settle(w, n)
		w.player.pos = w.torch + Config.TERRAIN.start
	w.offer = []
	w.phase = "night"
	w._plan_night() # its bosses (the run's boss order drawn on its first boss night), and its surges, taken back
	w.surges_due = []
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.player.hp = 1000
	w.fuel = 1.0e6
	return w


## A region's endless night, as _journey_night: the region's endless at night n.
static func _endless_night(region: String, n: int):
	var w = World.new(1, "knight", region, {}, 0, true)
	w.night = n
	w.offer = []
	w.phase = "night"
	w.boss_order = []
	w._dusk()
	w.surges_due = []
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.player.hp = 1000
	w.fuel = 1.0e6
	return w


## Every region has its own endless (Config.REGION_ENDLESS): laid out as the region's journey is (the heart's in the
## throne room, one screen, no climb), with the region's look, nights' rows and hazards; its nights in order, then on
## past its table, each night past it burning more and coming quicker as the classic endless does past Config.NIGHTS;
## its boss nights coming round again, stronger each round (the forest's turn-taking bosses going on through the run's
## order); never a clear: its last night's dawn is a dawn. The heart's lord comes on each of its nights: it swallows the
## torch and when it falls dawn comes at once, not the journey's end. No gear, no mastery; the classic endless is as
## it was.
static func _region_endless() -> Array:
	var out := []
	var L: float = Config.NIGHT.length
	var LN: Dictionary = Config.LATER_NIGHTS
	for id in Config.REGIONS:
		var R: Dictionary = Config.REGIONS[id]
		var e = World.new(7, "knight", id, { "gear": { "knight": { "weapon": "rapier" } } }, 2, true)
		var j = World.new(7, "knight", id)
		_expect(out, "%s endless: an endless run, no mastery, no gear" % id, [e.endless, e.mastery, e.meta.has("gear"), j.endless], [true, 0, false, false])
		if R.get("climb", false):
			_expect(out, "heart endless: the throne room (one screen, the torch at its place, no road, no walls)", [e.throne, e.climb.is_empty(), e.field, e.arena, e.map_size, e.torch, e.walls.size()], [true, true, Config.FIELD, Config.FIELD, Config.VIEW, Config.TORCH.pos, 0])
		else:
			_expect(out, "%s endless: laid out as its journey (same seed, same ground)" % id, [e.layout, e.walls, e.torch, e.bogs.size(), e.throne], [j.layout, j.walls, j.torch, j.bogs.size(), false])
		var table: Array = R.get("nights_table", Config.NIGHTS)
		for n in range(1, table.size() + 1):
			var w = _endless_night(id, n)
			_expect(out, "%s endless night %d: the region's own row" % [id, n], [w._night_row(), w.burn()], [table[n - 1], table[n - 1].burn])
		var past = _endless_night(id, table.size() + 3)
		var row: Dictionary = table[-2] if R.get("finale", false) else table[-1] # the heart's lord row is its lord's alone
		_expect(out, "%s endless, 3 nights past its table: its last torch row, burning more, coming quicker" % id, [past._night_row(), past.burn(), snappedf(past._gap_at(0.0), 0.001)], [row, row.burn + LN.burn * 3, snappedf(maxf(row.spawn[0] * pow(LN.spawn, 3), LN.min_gap) * (Config.BOSS.spawn_mult if past._boss_night() else 1.0), 0.001)])
		var far = _endless_night(id, 40)
		_expect(out, "%s endless, night 40: its gap never under the least" % id, far._gap_at(L) >= LN.min_gap, true)
		_expect(out, "%s endless: no last night" % id, [_endless_night(id, R.nights).last_night(), e.goal_night()], [false, Config.GOAL.night])
		for n in R.bosses:
			var first = _endless_night(id, n)
			var again = _endless_night(id, n + R.nights)
			var third = _endless_night(id, n + 2 * R.nights)
			_expect(out, "%s endless: its night %d's bosses come round again on %d and %d" % [id, n, n + R.nights, n + 2 * R.nights], [first._boss_night(), again._boss_night(), third._boss_night(), _endless_night(id, n + 1)._boss_night() and not R.bosses.has(n + 1)], [true, true, true, false])
			var kind: String = first.boss_kinds()[0]
			_expect(out, "%s endless: each round's bosses stronger" % id, [snappedf(again.boss_strength(again.boss_kinds()[0]) / R.bosses[n].strength, 0.001), snappedf(third.boss_strength(third.boss_kinds()[0]) / R.bosses[n].strength, 0.001), first.boss_strength(kind) == R.bosses[n].strength], [1.0 + Config.REGION_ENDLESS.boss_grow, 1.0 + 2.0 * Config.REGION_ENDLESS.boss_grow, true])
			if R.bosses[n].has("kinds"):
				_expect(out, "%s endless: its night %d's own kinds, round after round" % [id, n], [again.boss_kinds(), third.boss_kinds()], [R.bosses[n].kinds, R.bosses[n].kinds])
		_expect(out, "%s endless: the bosses' strength never past its most" % id, _endless_night(id, R.bosses.keys()[0] + 40 * R.nights).boss_strength("slime_king") <= Config.REGION_ENDLESS.boss_most * R.bosses[R.bosses.keys()[0]].strength + 0.001, true)
	# the forest's turn-taking bosses go on through the run's order, round after round
	var order := []
	for n in [3, 5, 8, 10, 13]:
		var f = World.new(1, "knight", "forest", {}, 0, true)
		f.night = n
		f.boss_order = ["slime_king", "shade_lord", "boar_chief"]
		order.append(f.boss_kinds()[0])
	_expect(out, "forest endless: its bosses take turns through the run's order", order, ["slime_king", "shade_lord", "boar_chief", "slime_king", "shade_lord"])
	# never a clear: the last night's dawn is a dawn, with its boss dead
	for id in ["forest", "swamp", "ruins"]:
		var w = _endless_night(id, Config.REGIONS[id].nights)
		w.bosses_due = []
		w.time = L - Config.STEP * 0.5
		var heard := _play(w, 1)
		_expect(out, "%s endless: its last night's dawn is a dawn, not a clear" % id, [heard.has("dawn"), w.phase, w.night], [true, "pick", Config.REGIONS[id].nights + 1])
	# the heart's lord comes round: it swallows the torch; when it falls the torch comes back and dawn comes at once
	for n in [5, 10]:
		var h = _endless_night("heart", n)
		_expect(out, "heart endless night %d: the lord's night, its braziers, its row" % n, [Realm.finale_night(h), h.boss_kinds(), h.braziers.size(), h._night_row()], [true, ["night_lord"], Config.FINALE.braziers.size(), Config.HEART_NIGHTS[-1]])
		_expect(out, "heart endless night %d: not the night after" % n, Realm.finale_night(_endless_night("heart", n + 1)), false)
		h.time = h.bosses_due[0].at
		_play(h, 1)
		var lord = h.enemies.filter(func(e): return e.kind == "night_lord")
		_expect(out, "heart endless night %d: the lord comes" % n, lord.size(), 1)
		if lord.is_empty():
			continue
		lord[0].pos = h.torch
		_play(h, 2)
		_expect(out, "heart endless night %d: it swallows the torch" % n, [h.dark, h.torchless()], [true, true])
		h.time = L + 5.0
		_play(h, 1)
		_expect(out, "heart endless night %d: dawn waits for the lord" % n, [h.phase, h.night], ["night", n])
		Realm.relight(h)
		lord[0].dead = true
		var heard := _play(h, 1)
		_expect(out, "heart endless night %d: the lord fell, dawn at once, no clear" % n, [heard.has("dawn"), h.phase, h.night, h.dark, h.fuel > 0.0, h.finale_won], [true, "pick", n + 1, false, true, false])
	var classic = World.new(1)
	_expect(out, "the classic endless is as it was: endless, no region, no throne", [classic.endless, classic.region, classic.throne, classic.goal_night()], [true, "", false, Config.GOAL.night])
	return out


## Steps a world with no input until its phase is no longer phase, at most steps times. Returns the steps taken.
static func _until_not(w, phase: String, steps: int) -> int:
	for i in steps:
		if w.phase != phase:
			return i
		w.step(InputFrame.new())
	return steps


## A journey has its region's nights (Config.REGIONS' nights): dawn comes as usual until the last, which ends the run
## as "clear" at its dawn with dawn's score, once its bosses are dead; while one is still to come or standing the
## night goes on past its end. Endless has no last night, and nights past a region's table use its last row.
static func _journey() -> Array:
	var out := []
	var L: float = Config.NIGHT.length
	for id in Config.REGIONS:
		var reg: Dictionary = Config.REGIONS[id]
		var w = _journey_night(id, reg.nights - 1)
		_expect(out, "%s: night %d is not the last" % [id, reg.nights - 1], w.last_night(), false)
		w.bosses_due = []
		w.time = L - Config.STEP * 0.5
		w.step(InputFrame.new())
		if reg.get("climb", false): # the heart: up the road first, and the night begins at the throne room's stand
			_expect(out, "%s: the night before the last ends in a dawn on the road" % id, [w.night, w.phase, w.travel], [reg.nights, "night", true])
			w.player.pos = w.climb.stands[-1]
			w.step(InputFrame.new())
		_expect(out, "%s: the night before the last ends in a dawn" % id, [w.night, w.phase], [reg.nights, "pick"])
		_expect(out, "%s: night %d is the last" % [id, reg.nights], w.last_night(), true)
		# the last night, its boss coming: the night does not end at its end, but when the boss falls
		w = _journey_night(id, reg.nights)
		_expect(out, "%s: its last night has its bosses" % id, w.boss_kinds(), _region_kinds(id, reg.nights, w))
		w.bosses_due[0].at = NEVER
		w.time = L - Config.STEP * 0.5
		_until_not(w, "night", roundi(5.0 / Config.STEP))
		_expect(out, "%s: past the last night's end with its boss still to come, the night goes on" % id, [w.phase, w.dawn_waits()], ["night", true])
		w.bosses_due[0].at = w.time + Config.BOSS.warn
		_until_not(w, "night", roundi(Config.BOSS.warn / Config.STEP) + 2)
		var boss = w.enemies.filter(func(e): return e.T.get("boss", false))
		_expect(out, "%s: the boss comes" % id, boss.size(), 1)
		if boss.is_empty():
			continue
		_until_not(w, "night", roundi(3.0 / Config.STEP))
		_expect(out, "%s: with the boss standing, still night" % id, [w.phase, w.dawn_waits()], ["night", true])
		var score: int = w.score
		boss[0].pos = Config.TORCH.pos + LIT # where blows reach a shade lord too
		boss[0].move = ""
		w._damage(boss[0], 10000, Config.TORCH.pos)
		var told := _play(w, 1)
		_expect(out, "%s: the boss falls and the journey is cleared at once, with dawn's score" % id, [w.phase, w.score - score - boss[0].T.score, told.has("dawn")], ["clear", Config.SCORE.dawn, true])
		_expect(out, "%s: a cleared run stays cleared" % id, [_until_not(w, "clear", 30), w.phase], [30, "clear"])
		w.step(_pressing("restart"))
		_expect(out, "%s: R from a clear starts the journey again" % id, [w.phase, w.night, w.region], ["pick", 1, id])
		# killed before the night is out: dawn ends it
		w = _journey_night(id, reg.nights)
		w.bosses_due = []
		w.time = L - Config.STEP * 0.5
		w.step(InputFrame.new())
		_expect(out, "%s: the last night with its bosses dead ends at its dawn, cleared" % id, [w.phase, w.night, w.nights_kept()], ["clear", reg.nights, reg.nights])
	var e = _journey_night("", 5)
	e.bosses_due = []
	e.time = L - Config.STEP * 0.5
	e.step(InputFrame.new())
	_expect(out, "endless: no night is the last, night 5 dawns into night 6", [e.last_night(), e.night, e.phase], [false, 6, "pick"])
	# a journey has no night-goal win (main's Config.GOAL is endless's): its dawns never tell "won"
	var g = _journey_night("forest", 3)
	g.goal = 3
	g.bosses_due = []
	g.time = L - Config.STEP * 0.5
	var heard := _play(g, 1)
	_expect(out, "a journey's dawn at the goal's night is no win", [heard.has("dawn"), heard.has("won"), g.won], [true, false, false])
	for id in Config.REGIONS:
		var h = World.new(1, "knight", id)
		_expect(out, "%s: the HUD counts toward its last night, not the win" % id, [Painter.goal_pips(h).size(), Ui.dusk_words(h).contains("여정 완료")], [Config.REGIONS[id].nights, true])
	_expect(out, "endless: the HUD counts toward the win as before", Painter.goal_pips(World.new(1)).size(), Config.GOAL.night)
	for id in Config.REGIONS: # what the map says of each region, its last night's boss among it
		var said: Array = Ui.place_info(id, null, null)
		_expect(out, "%s: the map names its last night's boss" % id, said[0].contains("마지막 밤에 ·"), false)
	var eg = _journey_night("", 3)
	eg.goal = 3
	eg.bosses_due = []
	eg.time = L - Config.STEP * 0.5
	_expect(out, "endless wins at its goal as before", [_play(eg, 1).has("won"), eg.won], [true, true])
	var s = _journey_night("swamp", 9)
	_expect(out, "a night past a region's table uses its last row", s._night_row(), Config.REGIONS.swamp.nights_table[-1])
	return out


static func _pressing(action: String) -> InputFrame:
	var f := InputFrame.new()
	f.pressed[action] = true
	return f


## A region's bosses come on its own boss nights (Config.REGIONS' bosses) and nowhere else, as strong as its row
## says; the swamp's slime king calls poison slimes; a boss's fall is counted for the shards, a decoy's is not.
static func _journey_bosses() -> Array:
	var out := []
	for id in Config.REGIONS:
		var reg: Dictionary = Config.REGIONS[id]
		for n in range(1, reg.nights + 1):
			var w = _journey_night(id, n)
			var want: Array = _region_kinds(id, n, w)
			_expect(out, "%s night %d brings bosses %s" % [id, n, want], w.boss_kinds(), want)
			if want.is_empty():
				_expect(out, "%s night %d spawns at its table's pace (before surges and omens)" % [id, n], w._gap_at(0.0), reg.get("nights_table", Config.NIGHTS)[n - 1].spawn[0])
				continue
			var boss = w._boss(want[0], Config.TORCH.pos + DARK)
			_expect(out, "%s night %d's boss is as strong as its row" % [id, n], boss.full_hp, Enemy.scaled_hp(Config.ENEMY_TYPES[want[0]].hp, reg.bosses[n].strength))
	var king = _journey_night("swamp", 6)._boss("slime_king", Config.TORCH.pos + DARK)
	_expect(out, "the swamp's slime king calls poison slimes", king.summon_kind, "poison_slime")
	var w = _journey_night("swamp", 6)
	w.enemies.append(king)
	king.summon_t = Config.STEP * 0.5
	king.move_t = NEVER
	w.step(InputFrame.new())
	_expect(out, "it calls them onto the field", w.enemies.filter(func(e): return e.kind == "poison_slime").size(), king.summons)
	var plain = _journey_night("", 3)._boss("slime_king", Config.TORCH.pos + DARK)
	_expect(out, "the endless slime king calls slimes", plain.summon_kind, "slime")
	w = _journey_night("forest", 3)
	var lord = w._boss("shade_lord", Config.TORCH.pos + LIT)
	var decoy = Enemy.new("shade_lord", Config.TORCH.pos + LIT)
	decoy.decoy = true
	decoy.lord = lord
	w.enemies.append_array([lord, decoy])
	w._damage(decoy, 1, Config.TORCH.pos)
	_expect(out, "a decoy's fall is not a boss killed", w.bosses_killed, 0)
	w._damage(lord, 10000, Config.TORCH.pos)
	_expect(out, "a boss's fall is counted", w.bosses_killed, 1)
	return out


## The bosses a region's night brings: its row's kinds, or the run's boss order at its turn (World.boss_order;
## Config.BOSS.kinds in order when no order has been drawn yet).
static func _region_kinds(id: String, n: int, w) -> Array:
	var B: Dictionary = Config.REGIONS[id].bosses.get(n, {})
	if B.is_empty():
		return []
	var order: Array = w.boss_order if not w.boss_order.is_empty() else Config.BOSS.kinds # the run's, drawn at its first boss night
	return B.kinds if B.has("kinds") else [order[B.turn % order.size()]]


## The swamp's mud (Config.REGIONS.swamp.bog): laid from the seed (the same seed, the same mud; another seed, other
## mud), wholly on the field and clear of the torch; nowhere else has any. Inside a patch, right up to its edge, the
## keeper walks slow times as fast and a walking enemy enemy_slow times; just outside, at full speed; what flies is
## never slowed. The painter fills exactly the pixels whose middles are in the mud.
static func _bog() -> Array:
	var out := []
	var B: Dictionary = Config.REGIONS.swamp.bog
	var a = World.new(1, "knight", "swamp")
	var b = World.new(1, "mage", "swamp")
	var c = World.new(2, "knight", "swamp")
	_expect(out, "the swamp has mud", a.bogs.size() > 0, true)
	_expect(out, "the same seed lays the same mud, whoever keeps the torch", str(a.bogs), str(b.bogs))
	_expect(out, "another seed lays other mud", str(a.bogs) != str(c.bogs), true)
	_expect(out, "the forest and endless have none", [World.new(1, "knight", "forest").bogs, World.new(1).bogs], [[], []])
	for w in [a, c]:
		for g in w.bogs:
			_expect(out, "a patch lies wholly on the field (%s)" % g, Config.FIELD.encloses(Rect2(g.pos - Vector2.ONE * g.radius, Vector2.ONE * g.radius * 2.0)), true)
			_expect(out, "a patch is clear of the torch (%s)" % g, g.pos.distance_to(w.torch) - g.radius >= B.keep_away, true)
			for o in w.bogs:
				if o != g:
					_expect(out, "patches lie apart (%s, %s)" % [g, o], g.pos.distance_to(o.pos) - g.radius - o.radius >= B.apart, true)
	# what is painted is what slows
	var wrong := 0
	for g in a.bogs:
		var box: Rect2i = Painter.disc_rect(g).grow(2)
		var img: Image = Painter.disc_image(g, Painter.LOOKS.swamp.bog)
		var at: Vector2i = Painter.disc_rect(g).position
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var inside: bool = Vector2(x + 0.5, y + 0.5).distance_to(g.pos) < g.radius
				var p := Vector2i(x, y) - at
				var painted := p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and img.get_pixel(p.x, p.y).a > 0.0
				if inside != painted:
					wrong += 1
	_expect(out, "every pixel of mud painted is a pixel of mud, and no more", wrong, 0)
	var rim_out := 0
	var rim_on := 0
	for g in a.bogs:
		var rim: Image = Painter.disc_image(g, Painter.BOG_RIM)
		var at: Vector2i = Painter.disc_rect(g).position
		for y in rim.get_height():
			for x in rim.get_width():
				if rim.get_pixel(x, y).a > 0.0:
					rim_on += 1
					var d: float = Vector2(at.x + x + 0.5, at.y + y + 0.5).distance_to(g.pos)
					if d >= g.radius or d < g.radius - 1.5:
						rim_out += 1
	_expect(out, "the rim seen in the dark is the mud's last pixel and a half, inside it", [rim_on > 0, rim_out], [true, 0])
	# the keeper at the edge, inside and out
	var g: Dictionary = a.bogs[0]
	var out_dir := Vector2.ZERO
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		if not a.in_bog(g.pos + d * (g.radius + 0.5)) and Config.FIELD.has_point(g.pos + d * (g.radius + 0.5)):
			out_dir = d
			break
	_expect(out, "a patch has an edge with dry ground beyond it", out_dir != Vector2.ZERO, true)
	for side in [[-0.25, B.slow], [0.25, 1.0]]:
		var w = World.new(1, "knight", "swamp")
		w.picks = []
		w.offer = []
		w.phase = "night"
		w.next_spawn = NEVER
		w.player.pos = g.pos + out_dir * (g.radius + side[0])
		_play(w, 1, "", "down")
		var speed: float = Config.PLAYER.speed * (w.mod("lit_speed_mult", 1.0))
		_expect(out, "the keeper %.2f px %s the mud's edge walks at %.1f" % [absf(side[0]), "inside" if side[0] < 0.0 else "outside", speed * side[1]], snappedf(w.player.vel.length(), 0.001), snappedf(speed * side[1], 0.001))
		for kind in ["slime", "bat", "poison_slime"]:
			var e = Enemy.new(kind, g.pos + out_dir * (g.radius + side[0]))
			w.enemies = [e]
			e.step(w)
			var base: float = e.T.speed * (1.0 if w.in_light(e.pos) else e.T.get("dark_speed_mult", 1.0))
			var want: float = base * (B.enemy_slow if side[0] < 0.0 and not e.T.get("flies", false) else 1.0)
			_expect(out, "a %s %s the mud's edge moves at %.1f" % [kind, "inside" if side[0] < 0.0 else "outside", want], snappedf(e.vel.length(), 0.001), snappedf(want, 0.001))
	return out


## The poison slime (Config.ENEMY_TYPES.poison_slime, Config.POISON): it hunts the keeper; a hurt it gives poisons
## them, and poisoned they walk slow times as fast for time seconds, then at full speed again; a plain hurt does
## not poison. Where it dies it leaves a puddle of puddle_radius for puddle_life: standing in it poisons, it dries
## up, and dawn clears it. A plain slime leaves none.
static func _poison() -> Array:
	var out := []
	var P: Dictionary = Config.POISON
	var w = _night(DARK)
	_expect(out, "a poison slime hunts the keeper", Config.ENEMY_TYPES.poison_slime.target, "player")
	var e = _add(w, "poison_slime", Vector2(Config.PLAYER.radius + e_radius("poison_slime") - 1.0, 0.0))
	var hp: int = w.player.hp
	w.step(InputFrame.new())
	_expect(out, "it hurts and poisons the keeper it touches", [w.player.hp, w.player.poison_t], [hp - HEART, P.time])
	w.enemies.clear()
	var hurt_steps := roundi(Config.PLAYER.hurt_time / Config.STEP) + 2
	_play(w, hurt_steps, "", "down")
	_expect(out, "poisoned, the keeper walks at %.1f" % (Config.PLAYER.speed * P.slow), snappedf(w.player.vel.length(), 0.001), snappedf(Config.PLAYER.speed * P.slow, 0.001))
	_play(w, roundi(P.time / Config.STEP) - hurt_steps, "", "down")
	_expect(out, "still poisoned just before it wears off", w.player.poison_t > 0.0, true)
	_play(w, 2, "", "down")
	_expect(out, "once it wears off, full speed again", [w.player.poison_t, snappedf(w.player.vel.length(), 0.001)], [0.0, Config.PLAYER.speed])
	w = _night(DARK)
	_add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
	w.step(InputFrame.new())
	_expect(out, "a bat's hurt does not poison", w.player.poison_t, 0.0)
	# its puddle
	w = _night(LIT)
	w.player.invuln = NEVER
	var slime = _add(w, "poison_slime", Vector2(60.0, 0.0))
	var plain = _add(w, "slime", Vector2(-60.0, 0.0))
	w._damage(plain, 100, w.player.pos)
	_expect(out, "a plain slime leaves no puddle", w.puddles.size(), 0)
	w._damage(slime, 100, w.player.pos)
	_expect(out, "a poison slime leaves a puddle where it died", w.puddles.map(func(pd): return [pd.pos, pd.radius, pd.life]), [[slime.pos, P.puddle_radius, P.puddle_life]])
	var pd: Dictionary = w.puddles[0]
	for d in [[-0.25, true], [0.25, false]]:
		var at: Vector2 = pd.pos + Vector2(0.0, pd.radius + d[0])
		_expect(out, "%.2f px %s the puddle's edge is %s it" % [absf(d[0]), "inside" if d[1] else "outside", "in" if d[1] else "not in"], w.in_puddle(at), d[1])
	w.player.pos = pd.pos
	w.step(InputFrame.new())
	_expect(out, "standing in the puddle poisons", w.player.poison_t, P.puddle_time)
	w.player.pos = pd.pos + Vector2(0.0, pd.radius + 30.0)
	_play(w, roundi(P.puddle_time / Config.STEP) + 1)
	_expect(out, "out of it, the poison wears off after puddle_time", w.player.poison_t, 0.0)
	_play(w, roundi(P.puddle_life / Config.STEP))
	_expect(out, "the puddle dries up after puddle_life", w.puddles.size(), 0)
	w.puddles.append({ "pos": w.player.pos, "radius": 5.0, "life": 99.0 })
	w.player.poison_t = 1.0
	w.time = Config.NIGHT.length
	w.step(InputFrame.new())
	_expect(out, "dawn clears puddles and poison", [w.puddles.size(), w.player.poison_t], [0, 0.0])
	return out


static func e_radius(kind: String) -> float:
	return Config.ENEMY_TYPES[kind].radius


## The swamp's fog: at any fuel its light is light_mult of the forest's (which is endless's); what the light does
## (an enemy in it, the light bonus) follows the smaller light. main.gd sizes the torch's light from light_radius().
static func _fog() -> Array:
	var out := []
	var k: float = Config.REGIONS.swamp.light_mult
	_expect(out, "the swamp's fog is a mild one", k > 0.6 and k < 1.0, true)
	for fuel in [10.0, 50.0, 100.0]:
		var swamp = World.new(1, "knight", "swamp")
		var forest = World.new(1, "knight", "forest")
		var endless = World.new(1)
		for w in [swamp, forest, endless]:
			w.fuel = fuel
		_expect(out, "at fuel %d the forest's light is endless's" % fuel, forest.light_radius(), endless.light_radius())
		_expect(out, "at fuel %d the swamp's light is %.2f of the forest's" % [fuel, k], snappedf(swamp.light_radius(), 0.0001), snappedf(forest.light_radius() * k, 0.0001))
		var edge := Vector2(forest.light_radius() - 1.0, 0.0) # from each one's torch: the layouts put it in other places
		_expect(out, "at fuel %d just inside the forest's light is outside the swamp's" % fuel, [forest.in_light(forest.torch + edge), swamp.in_light(swamp.torch + edge)], [true, false])
	return out


## The camp (Config.CAMP) on top of the character, level by level: vigor hearts, kindling's fuel at the start,
## haul's quicker carry and longer reach for a log, reroll's draws again (each drawing the offer anew, none past the
## last), head_start's upgrades taken before the first offer. No levels is the character as it is. The same levels
## give the same run; a level from anywhere (a string, too high, below 0) is read within its range.
static func _camp() -> Array:
	var out := []
	var plain = World.new(1)
	_expect(out, "no camp levels: the character's own stats, fuel, no rerolls, nothing taken", [plain.stats == World.character_stats("knight"), plain.fuel, plain.rerolls, plain.picks], [true, Config.TORCH.start_fuel, Config.BUILD.rerolls, []])
	for who in Config.CHARACTERS:
		var base: Dictionary = World.character_stats(who)
		for n in range(1, Config.CAMP.vigor.levels.size() + 1):
			var w = World.new(1, who, "", { "vigor": n })
			_expect(out, "%s vigor %d: %d hearts, full" % [who, n, base.hp + Config.CAMP.vigor.levels[n - 1].value], [w.max_hp(), w.player.hp], [base.hp + Config.CAMP.vigor.levels[n - 1].value, base.hp + Config.CAMP.vigor.levels[n - 1].value])
		for n in range(1, Config.CAMP.haul.levels.size() + 1):
			var w = World.new(1, who, "", { "haul": n })
			var row: Dictionary = Config.CAMP.haul.levels[n - 1]
			_expect(out, "%s haul %d: carries at %.1f, reaches %.1f for a log" % [who, n, base.carry_speed * row.value, base.grab + row.grab_bonus], [w.player.carry_speed(), w.stats.grab], [base.carry_speed * row.value, base.grab + row.grab_bonus])
	for n in range(1, Config.CAMP.kindling.levels.size() + 1):
		var w = World.new(1, "knight", "", { "kindling": n })
		_expect(out, "kindling %d: the torch starts at %.1f" % [n, Config.TORCH.start_fuel * (1.0 + Config.CAMP.kindling.levels[n - 1].value)], w.fuel, Config.TORCH.start_fuel * (1.0 + Config.CAMP.kindling.levels[n - 1].value))
	for n in range(1, Config.CAMP.head_start.levels.size() + 1):
		var w = World.new(1, "knight", "", { "head_start": n })
		var again = World.new(1, "knight", "", { "head_start": n })
		_expect(out, "head start %d: one upgrade taken to level %d before the first offer, which is still made" % [n, n], [w.picks.size(), w.level(w.picks[0]) if not w.picks.is_empty() else 0, w.phase, w.offer.size()], [n, n, "pick", Config.NIGHT.offer_size])
		_expect(out, "head start %d: the same upgrades on the same seed" % n, w.picks, again.picks)
		_expect(out, "head start %d: only small upgrades" % n, w.picks.all(func(id): return Config.CAMP.head_start.from.has(id)), true)
	# rerolls: the camp's add to the run's own (Config.BUILD.rerolls), through the same reroll
	var base: int = Config.BUILD.rerolls
	_expect(out, "no camp reroll: the run's own rerolls", plain.rerolls, base)
	for n in range(1, Config.CAMP.reroll.levels.size() + 1):
		var r = World.new(1, "knight", "", { "reroll": n })
		_expect(out, "camp reroll %d: %d more draws again" % [n, Config.CAMP.reroll.levels[n - 1].value], r.rerolls, base + Config.CAMP.reroll.levels[n - 1].value)
		var used := 0
		for i in base + n + 2:
			if r.can_reroll():
				r.step(_pressing("reroll"))
				used += 1
		_expect(out, "camp reroll %d: every one of them can be used, as the run's own are" % n, [used, r.rerolls], [base + Config.CAMP.reroll.levels[n - 1].value, 0])
	# the same profile, the same run
	var full: Dictionary = Balance.max_meta()
	var runs := []
	for levels in [full, full, {}]:
		var w = World.new(5, "knight", "forest", levels)
		var bot = Bot.new(2)
		for i in 60 * 90:
			w.step(bot.frame(w))
		runs.append(Replay.digest(w))
	_expect(out, "the same camp levels give the same run", runs[0], runs[1])
	_expect(out, "other camp levels give another run", runs[0] != runs[2], true)
	for odd in [["2", 0], [99, Config.CAMP.vigor.levels.size()], [-3, 0], [1.0, 1], [null, 0]]:
		_expect(out, "a camp level of %s reads as %d" % [odd[0], odd[1]], World.camp_level({ "vigor": odd[0] }, "vigor"), odd[1])
	return out


## The shards a run earns (Config.SHARDS, World.shards()): for each night kept (all of a cleared region's), for each
## score_per points, for each boss killed, and a region's clear_shards for clearing it; nothing for a clear that is not.
static func _shards() -> Array:
	var out := []
	var S: Dictionary = Config.SHARDS
	var w = World.new(1)
	w.night = 4
	w.score = 1234
	w.bosses_killed = 1
	w.phase = "dead"
	_expect(out, "an endless run that fell on night 4 with 1234 points and a boss", w.shards(), { "nights": 3 * S.night, "score": 1234 / S.score_per, "bosses": S.boss, "clear": 0, "mastery": 0, "camp": 0, "total": 3 * S.night + 1234 / S.score_per + S.boss })
	for id in Config.REGIONS:
		var reg: Dictionary = Config.REGIONS[id]
		var c = World.new(1, "knight", id)
		c.night = reg.nights
		c.score = 2000
		c.bosses_killed = reg.bosses.size()
		c.phase = "clear"
		var want: int = reg.nights * S.night + 2000 / S.score_per + reg.bosses.size() * S.boss + reg.clear_shards
		_expect(out, "clearing the %s earns %d" % [id, want], c.shards().total, want)
		c.phase = "out"
		_expect(out, "falling on the %s's last night earns no clear and one night fewer" % id, c.shards().total, want - reg.clear_shards - S.night)
	_expect(out, "the swamp, harder, pays more for a clear than the forest", Config.REGIONS.swamp.clear_shards > Config.REGIONS.forest.clear_shards, true)
	return out


## Endless is as it was, whatever the camp holds: a run with no camp levels is step for step the run made without the
## argument at all; the demo bot (and with it the replay and the balance tool, which make their worlds with none) never
## gets the saved levels, and a person does (main.gd's run_levels, Meta.run_levels).
static func _endless_clean() -> Array:
	var out := []
	var a = World.new(12)
	var b = World.new(12, "knight", "", {})
	var bot_a = Bot.new(1)
	var bot_b = Bot.new(1)
	var same := true
	for i in 60 * 30:
		a.step(bot_a.frame(a))
		b.step(bot_b.frame(b))
		if i % 60 == 0 and Replay.digest(a) != Replay.digest(b):
			same = false
	_expect(out, "endless with no camp levels is the run with no levels given", same, true)
	var saved: Dictionary = Balance.max_meta()
	_expect(out, "the demo bot plays with no camp levels", Main.run_levels(true, "", saved), {})
	_expect(out, "the demo bot ignores --meta=max too", Main.run_levels(true, "max", saved), {})
	_expect(out, "a person plays with what the camp bought", Main.run_levels(false, "", { "vigor": 1 }), { "vigor": 1 })
	_expect(out, "--meta=max gives a person every level", Main.run_levels(false, "max", {}), saved)
	_expect(out, "--meta=none gives a person none", Main.run_levels(false, "none", saved), {})
	return out


## Mastery (Config.MASTERY): level 0 is the region as it is, step for step; level n draws what comes out of the dark
## over row n's tier shares (none of it before), spawns row n's spawn times as far apart, makes the night's bosses
## boss_strength more per level as strong, and pays shards more per level on top of the rest. It is held within
## 0 and most, and endless has none, whatever it is given. The same level, the same run.
static func _hits_to_fall(w) -> int:
	var hits := 0
	while not w.player.dead and hits < 20:
		w.player.invuln = 0.0
		w.player.hurt(w.player.pos + Vector2.RIGHT)
		hits += 1
	return hits


static func _mastery() -> Array:
	var out := []
	var M: Dictionary = Config.MASTERY
	var plain = World.new(7, "knight", "swamp")
	var zero = World.new(7, "knight", "swamp", {}, 0)
	var bots := [Bot.new(1), Bot.new(1)]
	var same := true
	for i in 60 * 40:
		plain.step(bots[0].frame(plain))
		zero.step(bots[1].frame(zero))
		if i % 60 == 0 and Replay.digest(plain) != Replay.digest(zero):
			same = false
	_expect(out, "mastery 0 is the region as it is", same, true)
	_expect(out, "endless has no mastery, whatever it is given", World.new(1, "knight", "", {}, 2).mastery, 0)
	_expect(out, "mastery is held to its most", World.new(1, "knight", "forest", {}, 9).mastery, M.most)
	for n in range(0, M.most + 1):
		var w = _journey_night("forest", 4, {})
		w.mastery = n
		var base = _journey_night("forest", 4, {})
		_expect(out, "mastery %d: tier shares" % n, w.tier_shares(), M.levels[n - 1].tiers if n > 0 else [])
		_expect(out, "mastery %d: spawn gap" % n, snappedf(w.spawn_gap(), 0.0001), snappedf(base.spawn_gap() * (M.levels[n - 1].spawn if n > 0 else 1.0), 0.0001))
		var b = _journey_night("forest", 5, {})
		b.mastery = n
		var boss = b._boss("shade_lord", Config.TORCH.pos + DARK)
		_expect(out, "mastery %d: the last night's boss" % n, boss.full_hp, Enemy.scaled_hp(Config.ENEMY_TYPES.shade_lord.hp, Config.REGIONS.forest.bosses[5].strength * (1.0 + M.boss_strength * n)))
		b.phase = "clear"
		b.score = 2000
		b.bosses_killed = 2
		var base_shards: int = 5 * Config.SHARDS.night + 20 + 2 * Config.SHARDS.boss + Config.REGIONS.forest.clear_shards
		_expect(out, "mastery %d: shards" % n, [b.shards().mastery, b.shards().total], [roundi(base_shards * M.shards * n), base_shards + roundi(base_shards * M.shards * n)])
	# the last levels' own rules (berry, hurt), kept by every level after the one that brings them; each level harder
	# than the one before; the map has words for every level; the chests draw rarer up to the top level's clear
	for n in range(0, M.most + 1):
		var w = World.new(1, "knight", "forest", { "sweet_berry": 1 }, n)
		var row: Dictionary = M.levels[n - 1] if n > 0 else {}
		_expect(out, "mastery %d: seconds between berries" % n, snappedf(w.berry_every(), 0.0001), snappedf(Config.CAMP.sweet_berry.levels[0].every * row.get("berry", 1.0), 0.0001))
		w.player.hurt(w.player.pos + Vector2.RIGHT)
		_expect(out, "mastery %d: what a hit costs" % n, w.max_hp() - w.player.hp, HEART + row.get("hurt", 0))
		if n > 0:
			_expect(out, "mastery %d has words for the map" % n, String(row.get("text", "")) != "", true)
		if n > 1:
			var was: Dictionary = M.levels[n - 2]
			_expect(out, "mastery %d is no easier than %d" % [n, n - 1], [row.spawn <= was.spawn, row.tiers[0] <= was.tiers[0], row.get("berry", 1.0) >= was.get("berry", 1.0), row.get("hurt", 0) >= was.get("hurt", 0)], [true, true, true, true])
	_expect(out, "mastery 5: a hit costs the knight 30 and the mage falls to its third", [World.new(1, "knight", "heart", {}, 5).stats.hurt_hp, _hits_to_fall(World.new(1, "mage", "heart", {}, 5))], [30, 3])
	_expect(out, "the chests have a row for every mastery's clear", Config.GEAR_CHESTS.weights.size(), M.most + 1 + Config.GEAR_CHESTS.clear_lift)
	# with mastery, tiers above the first come out of the dark on the first night already
	var t = _journey_night("forest", 1, {})
	t.mastery = M.most
	t.next_spawn = 0.0
	var tiers := {}
	for i in 200:
		t.next_spawn = 0.0
		t.time = 1.0
		t._spawns()
	for e in t.enemies:
		tiers[e.tier] = true
	_expect(out, "at the top mastery every tier comes on the first night", tiers.keys().size(), 3)
	var runs := []
	for k in 3:
		var w = World.new(4, "knight", "swamp", {}, 2 if k < 2 else 1)
		var bot = Bot.new(1)
		for i in 60 * 60:
			w.step(bot.frame(w))
		runs.append(Replay.digest(w))
	_expect(out, "the same mastery, the same run; another, another", [runs[0] == runs[1], runs[0] != runs[2]], [true, true])
	return out


## The characters' own camp items (Config.CAMP_CHARACTERS), each only for its character, through World.run_stats,
## never touching the tables they start from. Knight: sweep spins every value-th swing (a taken spin upgrade's own
## count wins), long_arm reaches further, ward turns aside the first hit each night (no heart lost, a "warded" event,
## the time unhurt all the same; dawn gives it back). Woodcutter: wide_chop strikes a wider
## round, ember_axe feeds the torch for each axe kill (and not for a thorn's); dry_wood makes its logs worth more. Mage: big_splash bursts wider, far_ember
## flies further, first_pierce sends the night's first ember through every enemy in its way (the next stops as usual;
## dawn gives it back).
static func _char_camp() -> Array:
	var out := []
	var C: Dictionary = Config.CAMP_CHARACTERS
	_expect(out, "a knight's item does nothing for the woodcutter", World.new(1, "woodcutter", "", { "knight": { "long_arm": 2, "ward": 1 } }).stats == World.character_stats("woodcutter"), true)
	# knight: sweep: the finisher cuts deeper, nothing else does
	for n in [1, 2]:
		var more: int = C.knight.sweep.levels[n - 1].value
		var got := []
		for blow in Config.COMBO.blows.size():
			var w = _night(DARK, [], "knight")
			w.stats = World.run_stats("knight", { "knight": { "sweep": n } })
			w.player.P = w.stats
			got.append(_strike_with(w, blow, NEAR)[0])
		var want: Array = Config.COMBO.blows.map(func(b): return Config.PLAYER.damage + b.damage + (more if b.heavy else 0))
		_expect(out, "sweep %d: the finisher does %d more, the other blows as they were" % [n, more], got, want)
	for n in [1, 2]:
		var w = World.new(1, "knight", "", { "knight": { "long_arm": n } })
		_expect(out, "long arm %d: reach +%s" % [n, C.knight.long_arm.levels[n - 1].value], w.reach(), Config.PLAYER.reach + C.knight.long_arm.levels[n - 1].value)
	# knight: ward
	var g = _night(DARK, [], "knight")
	g.stats = World.run_stats("knight", { "knight": { "ward": 1 } })
	g.player.P = g.stats
	g.player.wards = g.stats.ward
	var hp: int = g.player.hp
	_add(g, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
	var told := _play(g, 1)
	_expect(out, "ward: the first hit costs no heart, says so, and leaves the keeper unhurtable a while", [g.player.hp, told.has("warded"), g.player.invuln > 0.0, g.player.wards], [hp, true, true, 0])
	_play(g, roundi(g.player.invuln_for / Config.STEP) + 2)
	_expect(out, "ward: the next hit hurts", g.player.hp, hp - HEART)
	g.enemies.clear()
	g.time = Config.NIGHT.length
	g.step(InputFrame.new())
	_expect(out, "ward: dawn gives it back", g.player.wards, 1)
	# woodcutter
	for n in [1, 2]:
		var w = World.new(1, "woodcutter", "", { "woodcutter": { "dry_wood": n, "wide_chop": n } })
		_expect(out, "dry wood %d: each log %s more fuel" % [n, C.woodcutter.dry_wood.levels[n - 1].value], w.stats.log_bonus, Config.CHARACTERS.woodcutter.stats.log_bonus + C.woodcutter.dry_wood.levels[n - 1].value)
		_expect(out, "wide chop %d: the round is %s wider" % [n, C.woodcutter.wide_chop.levels[n - 1].value], w.chop_radius(), Config.CHARACTERS.woodcutter.stats.chop.radius + C.woodcutter.wide_chop.levels[n - 1].value)
	_expect(out, "wide chop leaves the character's own table as it was", Config.CHARACTERS.woodcutter.stats.chop.radius, 14.0)
	var dry = _night(DARK, [], "woodcutter")
	dry.stats = World.run_stats("woodcutter", { "woodcutter": { "dry_wood": 1 } })
	dry.player.P = dry.stats
	dry.fuel = 10.0
	dry.player.pos = Config.TORCH.pos + Vector2(Config.TORCH.reach + 2.0, 0.0)
	dry.player.take_log(dry.carry())
	_play(dry, 1)
	_expect(out, "dry wood: a log fed is worth its more", snappedf(dry.fuel - 10.0 + dry.burn_rate() * Config.STEP, 0.01), snappedf(Config.TORCH.log_fuel + Config.CHARACTERS.woodcutter.stats.log_bonus + C.woodcutter.dry_wood.levels[0].value, 0.01))
	var k = _night(DARK, [], "woodcutter")
	k.stats = World.run_stats("woodcutter", { "woodcutter": { "ember_axe": 1 } })
	k.player.P = k.stats
	k.fuel = 50.0
	var foe = _add(k, "slime", Vector2(30.0, 0.0))
	k._damage(foe, 100, k.player.pos, true)
	_expect(out, "ember axe: an axe kill feeds the torch", k.fuel, 50.0 + C.woodcutter.ember_axe.levels[0].value)
	var thorned = _add(k, "slime", Vector2(30.0, 0.0))
	k._damage(thorned, 100, k.player.pos)
	_expect(out, "ember axe: a kill not by the axe does not", k.fuel, 50.0 + C.woodcutter.ember_axe.levels[0].value)
	k.fuel = k.max_fuel() - 0.5
	k._damage(_add(k, "slime", Vector2(30.0, 0.0)), 100, k.player.pos, true)
	_expect(out, "ember axe: never past a full torch", k.fuel, k.max_fuel())
	# mage
	for n in [1, 2]:
		var w = World.new(1, "mage", "", { "mage": { "big_splash": n, "far_ember": n } })
		_expect(out, "big splash %d" % n, w.stats.bolt.splash, Config.CHARACTERS.mage.stats.bolt.splash + C.mage.big_splash.levels[n - 1].value)
		_expect(out, "far ember %d" % n, w.bolt_range(), Config.CHARACTERS.mage.stats.bolt.range + C.mage.far_ember.levels[n - 1].value)
	_expect(out, "the mage's own table is left as it was", [Config.CHARACTERS.mage.stats.bolt.splash, Config.CHARACTERS.mage.stats.bolt.range], [16.0, 100.0])
	var m = _night(DARK, [], "mage")
	m.stats = World.run_stats("mage", { "mage": { "first_pierce": 1 } })
	m.player.P = m.stats
	m.first_shot = true
	var row := []
	for i in 3:
		var e = _add(m, "big_slime", Vector2(24.0 + 32.0 * i, 0.0)) # further apart than a burst reaches
		e.hp = 100
		row.append(e)
	m.step(_pressing("attack"))
	_play(m, 60)
	_expect(out, "first pierce: the night's first ember goes through all three", row.map(func(e): return e.hp < 100), [true, true, true])
	for e in row:
		e.hp = 100
		e.pos = m.player.pos + Vector2(24.0 + 32.0 * row.find(e), 0.0)
		e.knock = Vector2.ZERO
	m.player.attack_t = -1.0
	m.step(_pressing("attack"))
	_play(m, 60)
	_expect(out, "first pierce: the next ember stops at the first", row.map(func(e): return e.hp < 100), [true, false, false])
	m.enemies.clear()
	m.time = Config.NIGHT.length
	m.step(InputFrame.new())
	_expect(out, "first pierce: dawn gives it back", m.first_shot, true)
	return out


## A night under way as _night() makes it, but from these camp levels (World's meta): the keeper at at from the torch,
## facing right, nothing else on the field.
static func _camp_night(at: Vector2, levels: Dictionary, who := "knight"):
	var w = World.new(1, who, "", levels)
	w.picks = []
	w.offer = []
	w.phase = "night"
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.player.pos = Config.TORCH.pos + at
	w.player.face = Vector2.RIGHT
	return w


## The camp's later shared items (Config.CAMP), each doing what its row says at every level. stride: the keeper walks
## value times as fast with empty hands, and carries as before. sweet_berry: a berry heals value more, and berries
## come every times as often. near_wood: a log that falls by itself lands value times as far from the torch along
## the same line, never nearer than WOOD.keep_away. banked: the first value seconds of a night burn mult as much
## fuel. gleaning: the run's shards (mastery's share and all) value more. room: the slots each side has, and a fifth
## keeper upgrade offered once it has one. second_wind: a fall gets the keeper up once a run with value hearts, said
## and shown, unhurtable and with room round it; the next fall ends the run.
static func _camp_more() -> Array:
	var out := []
	var C: Dictionary = Config.CAMP
	# stride
	var plain = _camp_night(Vector2(-60.0, 40.0), {})
	_play(plain, 30, "", "right")
	var walked: float = plain.player.pos.x - (Config.TORCH.pos.x - 60.0)
	for n in range(1, C.stride.levels.size() + 1):
		var w = _camp_night(Vector2(-60.0, 40.0), { "stride": n })
		_play(w, 30, "", "right")
		_expect(out, "stride %d: walks %s as far with empty hands" % [n, C.stride.levels[n - 1].value], snappedf(w.player.pos.x - (Config.TORCH.pos.x - 60.0), 0.01), snappedf(walked * C.stride.levels[n - 1].value, 0.01))
		_expect(out, "stride %d: carries as fast as before" % n, w.player.carry_speed(), plain.player.carry_speed())
	# sweet berry
	for n in range(0, C.sweet_berry.levels.size() + 1):
		var levels: Dictionary = { "sweet_berry": n } if n > 0 else {}
		var w = _camp_night(Vector2(0.0, 40.0), levels)
		w.player.hp = 1
		w.berries = [w.player.pos]
		var told := _play(w, 1)
		var more: int = C.sweet_berry.levels[n - 1].value if n > 0 else 0
		_expect(out, "sweet berry %d: a berry heals %d" % [n, Config.BERRY.heal + more], [w.player.hp, told.has("healed")], [1 + Config.BERRY.heal + more, true])
		var every: float = C.sweet_berry.levels[n - 1].every if n > 0 else 1.0
		var fresh = World.new(1, "knight", "", levels)
		_expect(out, "sweet berry %d: the first berry of the night comes at %.1f s" % [n, Config.BERRY.first * every], snappedf(fresh.next_berry, 0.001), snappedf(Config.BERRY.first * every, 0.001))
		w.time = 10.0
		w.next_berry = w.time
		w.berries = []
		w._spawns()
		_expect(out, "sweet berry %d: the next berry %.1f s later" % [n, Config.BERRY.every * every], snappedf(w.next_berry - w.time, 0.001), snappedf(Config.BERRY.every * every, 0.001))
	# near wood: the same spots as without it (no draw more), pulled toward the torch
	for n in range(1, C.near_wood.levels.size() + 1):
		var a = _camp_night(Vector2(0.0, 40.0), {})
		var b = _camp_night(Vector2(0.0, 40.0), { "near_wood": n })
		var k: float = C.near_wood.levels[n - 1].value
		var bad := 0
		var nearer := 0
		for i in 30:
			for w in [a, b]:
				w.logs = []
				w.next_wood = 0.0
				w._spawns()
			if a.logs.size() != 1 or b.logs.size() != 1:
				bad += 1
				continue
			var away: Vector2 = a.logs[0] - Config.TORCH.pos
			var want: Vector2 = Config.TORCH.pos + away.normalized() * maxf(Config.WOOD.keep_away, away.length() * k)
			if b.logs[0].distance_to(want) > 0.001 or b.logs[0].distance_to(Config.TORCH.pos) < Config.WOOD.keep_away - 0.001:
				bad += 1
			if b.logs[0].distance_to(Config.TORCH.pos) < a.logs[0].distance_to(Config.TORCH.pos) - 0.5:
				nearer += 1
		_expect(out, "near wood %d: every log lands %s as far along the same line, never inside keep_away" % [n, k], bad, 0)
		_expect(out, "near wood %d: most logs land nearer than they would have" % n, nearer > 20, true)
	# banked
	for n in range(1, C.banked.levels.size() + 1):
		var row: Dictionary = C.banked.levels[n - 1]
		var w = _camp_night(Vector2(0.0, 40.0), { "banked": n })
		var p = _camp_night(Vector2(0.0, 40.0), {})
		var got := []
		var want := []
		for t in [0.5, row.value - 0.1, row.value + 0.1, 40.0]:
			w.time = t
			p.time = t
			got.append(snappedf(w.burn_rate(), 0.0001))
			want.append(snappedf(p.burn_rate() * (row.mult if t < row.value else 1.0), 0.0001))
		_expect(out, "banked %d: the first %s s of the night burn %s as much" % [n, row.value, row.mult], got, want)
		var fuel_was: float = w.fuel
		w.time = 0.0
		_play(w, 60)
		_expect(out, "banked %d: a second of dusk burns half the fuel" % n, snappedf(fuel_was - w.fuel, 0.01), snappedf(p.burn() * row.mult, 0.01))
	# gleaning
	for n in range(0, C.gleaning.levels.size() + 1):
		var w = World.new(1, "knight", "forest", { "gleaning": n } if n > 0 else {}, 1)
		w.night = 5
		w.score = 2000
		w.bosses_killed = 2
		w.phase = "clear"
		var base: int = 5 * Config.SHARDS.night + 2000 / Config.SHARDS.score_per + 2 * Config.SHARDS.boss + Config.REGIONS.forest.clear_shards
		var mastery: int = roundi(base * Config.MASTERY.shards)
		var more: int = roundi((base + mastery) * (C.gleaning.levels[n - 1].value if n > 0 else 0.0))
		_expect(out, "gleaning %d: a forest clear at mastery 1 earns %d more" % [n, more], [w.shards().camp, w.shards().total], [more, base + mastery + more])
	# room
	var keepers := ["long_blade", "sturdy", "thorns", "wide_swing"]
	for n in range(0, C.room.levels.size() + 1):
		var w = World.new(1, "knight", "", { "room": n } if n > 0 else {})
		var row: Dictionary = C.room.levels[n - 1] if n > 0 else { "keeper": 0, "torch": 0 }
		_expect(out, "room %d: slots" % n, [w.slots("keeper"), w.slots("torch")], [Config.BUILD.slots.keeper + row.keeper, Config.BUILD.slots.torch + row.torch])
		w.picks = keepers.slice(0, Config.BUILD.slots.keeper)
		_expect(out, "room %d: a fifth keeper upgrade offered" % n, w.can_offer("fire_blade"), row.keeper > 0)
	# second wind
	for n in range(1, C.second_wind.levels.size() + 1):
		var row: Dictionary = C.second_wind.levels[n - 1]
		var w = _camp_night(DARK, { "second_wind": n })
		w.player.hp = 1
		var bat = _add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
		var told := _play(w, 1)
		_expect(out, "second wind %d: a fall gets the keeper up with %d hearts, says so, unhurtable a while, and throws back what is near" % [n, row.value],
			[w.phase, w.player.dead, w.player.hp, told.has("revived"), told.has("wave"), w.player.invuln >= row.invuln - Config.STEP, bat.knock.length() > 0.0, w.second_winds],
			["night", false, row.value, true, true, true, true, 0])
		w.enemies.clear()
		w.player.invuln = 0.0
		w.player.hp = 1
		_add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
		_play(w, 1)
		_expect(out, "second wind %d: only once a run" % n, w.phase, "dead")
		w.step(_pressing("restart"))
		_expect(out, "second wind %d: a new run has it again" % n, w.second_winds, 1)
	var none = _camp_night(DARK, {})
	none.player.hp = 1
	_add(none, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
	_play(none, 1)
	_expect(out, "without the second wind a fall ends the run", none.phase, "dead")
	return out


## The characters' later camp items (Config.CAMP_CHARACTERS), each only for its character. Knight: vigil heals value
## more at dawn; bane cuts a boss one deeper every value-th blow that lands (not a blow the dark lets through, not a
## blow on an enemy that is no boss). Woodcutter: quick_chop shortens its chop's times, leaving its table as it was;
## log_guard lets a carried log take the first value hits of a night (lost, said, no heart), not with empty hands,
## and dawn gives them back. Mage: hand_lamp lets its embers strike an enemy whose body is within value of it as one in
## the light (the dark shields it no more, the light's damage), not one further; flare bursts round it when a hit
## costs a heart: value damage within reach, none past it.
static func _char_camp_more() -> Array:
	var out := []
	var C: Dictionary = Config.CAMP_CHARACTERS
	var others := { "knight": { "vigil": 2, "bane": 2 }, "woodcutter": { "quick_chop": 2, "log_guard": 2 }, "mage": { "hand_lamp": 2, "flare": 2 } }
	for who in others:
		for other in others:
			if other != who:
				_expect(out, "%s's later items do nothing for the %s" % [other, who], World.run_stats(who, { other: others[other] }), World.character_stats(who))
	# knight: vigil
	for n in range(0, C.knight.vigil.levels.size() + 1):
		var w = _camp_night(DARK, { "knight": { "vigil": n } } if n > 0 else {})
		w.player.hp = HEART
		w.time = Config.NIGHT.length
		w.step(InputFrame.new())
		var more: int = C.knight.vigil.levels[n - 1].value if n > 0 else 0
		_expect(out, "vigil %d: dawn heals %d" % [n, Config.DAWN.heal + more], w.player.hp, HEART + Config.DAWN.heal + more)
	# knight: bane
	for n in range(0, C.knight.bane.levels.size() + 1):
		var w = _camp_night(Vector2(0.0, 30.0), { "knight": { "bane": n } } if n > 0 else {})
		var king = _planted(w, "slime_king", NEAR)
		king.hp = 100 * HEART
		var slime = _planted(w, "slime", NEAR + Vector2(0.0, 6.0))
		slime.hp = 100 * HEART
		for i in 4:
			w.player.struck = []
			w.melee(w.player)
		var every: int = C.knight.bane.levels[n - 1].value if n > 0 else 0
		_expect(out, "bane %d: four blows on a boss do %d hearts' worth, on a slime 4" % [n, 4 + (4 / every if every > 0 else 0)], [100 * HEART - king.hp, 100 * HEART - slime.hp], [(4 + (4 / every if every > 0 else 0)) * HEART, 4 * HEART])
	var dark = _camp_night(DARK, { "knight": { "bane": 2 } })
	var lord = _planted(dark, "shade_lord", NEAR)
	lord.hp = 100
	for i in 2:
		dark.player.struck = []
		dark.melee(dark.player)
	_expect(out, "bane: a blow the dark lets through a boss does not count", [lord.hp, dark.boss_blows], [100, 0])
	# woodcutter: quick chop
	var W: Dictionary = Config.CHARACTERS.woodcutter.stats
	for n in range(1, C.woodcutter.quick_chop.levels.size() + 1):
		var k: float = C.woodcutter.quick_chop.levels[n - 1].value
		var w = World.new(1, "woodcutter", "", { "woodcutter": { "quick_chop": n } })
		_expect(out, "quick chop %d: the chop's times %s as long" % [n, k], Config.ATTACK_TIMES.map(func(t): return snappedf(w.stat(t), 0.0001)), Config.ATTACK_TIMES.map(func(t): return snappedf(W[t] * k, 0.0001)))
		var c = _camp_night(DARK, { "woodcutter": { "quick_chop": n } }, "woodcutter")
		var steps := 0
		c.step(_pressing("attack"))
		while c.player.attack_t >= 0.0 and steps < 600:
			c.step(InputFrame.new())
			steps += 1
		_expect(out, "quick chop %d: a chop is over sooner" % n, steps + 1, ceili(W.attack_time * k / Config.STEP - 0.0001))
	_expect(out, "quick chop leaves the woodcutter's table as it was", W.attack_time, 0.38)
	# woodcutter: log guard
	for n in range(1, C.woodcutter.log_guard.levels.size() + 1):
		var w = _camp_night(DARK, { "woodcutter": { "log_guard": n } }, "woodcutter")
		w.picks = PACK.duplicate()
		w.player.take_log(w.carry())
		w.player.take_log(w.carry())
		w.player.take_log(w.carry())
		var hp: int = w.player.hp
		var held: int = w.player.held
		for i in n:
			w.enemies.clear()
			w.player.invuln = 0.0
			_add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
			var told := _play(w, 1)
			_expect(out, "log guard %d: hit %d with logs costs a log, says so, and no heart" % [n, i + 1], [w.player.hp, w.player.held, told.has("warded"), w.player.invuln > 0.0], [hp, held - i - 1, true, true])
		w.enemies.clear()
		w.player.invuln = 0.0
		_add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
		_play(w, 1)
		_expect(out, "log guard %d: the next hit tonight costs a heart" % n, [w.player.hp, w.player.held], [hp - HEART, held - n])
		w.enemies.clear()
		w.time = Config.NIGHT.length
		w.step(InputFrame.new())
		_expect(out, "log guard %d: dawn gives it back" % n, w.player.log_guards, n)
	var bare = _camp_night(DARK, { "woodcutter": { "log_guard": 1 } }, "woodcutter")
	var bare_hp: int = bare.player.hp
	_add(bare, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
	_play(bare, 1)
	_expect(out, "log guard: with empty hands a hit costs a heart and keeps the guard", [bare.player.hp, bare.player.log_guards], [bare_hp - HEART, 1])
	# mage: hand lamp
	var B: Dictionary = Config.CHARACTERS.mage.stats.bolt
	for n in range(1, C.mage.hand_lamp.levels.size() + 1):
		var lamp: float = C.mage.hand_lamp.levels[n - 1].value
		var got := []
		for gap in [lamp + e_radius("shade") - 2.0, lamp + e_radius("shade") + 2.0]:
			var w = _camp_night(DARK, { "mage": { "hand_lamp": n } }, "mage")
			var shade = _planted(w, "shade", Vector2(gap, 0.0))
			shade.hp = 100
			w.step(_pressing("attack"))
			_play(w, 60)
			got.append(100 - shade.hp)
		_expect(out, "hand lamp %d: a shade in the dark just inside %s takes the light's ember, one just outside is shielded" % [n, lamp], got, [B.damage + B.lit_bonus, 0])
	var unlit = _camp_night(DARK, {}, "mage")
	var far_shade = _planted(unlit, "shade", Vector2(e_radius("shade") + 10.0, 0.0))
	far_shade.hp = 100
	unlit.step(_pressing("attack"))
	_play(unlit, 60)
	_expect(out, "hand lamp: without it the dark shields a shade right beside the mage", far_shade.hp, 100)
	# mage: flare
	for n in range(1, C.mage.flare.levels.size() + 1):
		var row: Dictionary = C.mage.flare.levels[n - 1]
		var w = _camp_night(DARK, { "mage": { "flare": n } }, "mage")
		var hp: int = w.player.hp
		var near = _planted(w, "slime", Vector2(0.0, row.reach + e_radius("slime") - 2.0))
		near.hp = 100
		var far = _planted(w, "slime", Vector2(0.0, -(row.reach + e_radius("slime") + 2.0)))
		far.hp = 100
		_add(w, "bat", Vector2(Config.PLAYER.radius + e_radius("bat") - 1.0, 0.0))
		var told := _play(w, 1)
		_expect(out, "flare %d: a hit that costs a heart burns %d within %s, none past it, and shows it" % [n, row.value, row.reach], [w.player.hp, 100 - near.hp, 100 - far.hp, told.has("wave"), near.knock.length() > 0.0], [hp - HEART, row.value, 0, true, true])
		near.hp = 100
		var guarded = _play(w, 1)
		_expect(out, "flare %d: no burst while no heart is lost" % n, [100 - near.hp, guarded.has("wave")], [0, false])
	return out

## A finale night (the heart's last) under way with the night lord already past its intro: the torch swallowed, the
## braziers unlit, the lord at at from the torch, walking, its next pattern far off. Nothing else comes.
static func _finale(at := Vector2(0.0, -60.0), who := "knight") -> Array:
	var w = _journey_night("heart", Config.REGIONS.heart.nights, {}, who)
	w.bosses_due = []
	w.player.hp = 5 * HEART
	w.player.pos = Config.TORCH.pos + Vector2(0.0, 40.0)
	var lord = w._boss("night_lord", Config.TORCH.pos + at)
	w.enemies.append(lord)
	Realm.dusk(w)
	Realm.swallow(w)
	lord.move = ""
	lord.move_t = NEVER
	return [w, lord]


## The ruins' rubble (Config.REGIONS.ruins.rubble): laid from the seed, wholly on the field and clear of the torch;
## the keeper cannot walk through a wall, what walks goes round one to reach the torch, what flies goes over, an
## arrow breaks on one, and no log falls on one. Nowhere else has rubble.
static func _rubble() -> Array:
	var out := []
	var B: Dictionary = Config.REGIONS.ruins.rubble
	var a = World.new(1, "knight", "ruins")
	var b = World.new(1, "mage", "ruins")
	_expect(out, "the ruins have rubble", a.walls.size() > 0, true)
	_expect(out, "the same seed lays the same rubble", str(a.walls), str(b.walls))
	_expect(out, "another seed lays other rubble", str(a.walls) != str(World.new(2, "knight", "ruins").walls), true)
	_expect(out, "endless has none (every region has its own obstacles: tools/terrain_test.gd)", World.new(1).walls, [])
	for i in a.walls.size():
		if a.looks[i] != "rubble":
			continue
		var r: Rect2 = a.walls[i]
		_expect(out, "a wall lies on the field, clear of its edge (%s)" % r, Config.FIELD.grow(-B.edge).encloses(r), true)
		_expect(out, "a wall is clear of the torch (%s)" % r, a.torch.distance_to(a.torch.clamp(r.position, r.end)) >= B.keep_away, true)
	var wall: Rect2 = a.walls[0]
	# the keeper walking right into its left face stops at it
	var w = _night(Vector2.ZERO)
	w.walls = [wall]
	w.player.pos = Vector2(wall.position.x - Config.PLAYER.radius - 2.0, wall.get_center().y)
	_play(w, 60, "", "right")
	_expect(out, "the keeper cannot walk into a wall", w.player.pos.x <= wall.position.x - Config.PLAYER.radius + 0.01, true)
	# a slime behind a wall from the torch goes round it and reaches the torch; a bat goes straight over
	w = _night(Vector2(-150.0, 0.0))
	w.player.invuln = NEVER
	var screen := Rect2(Config.TORCH.pos + Vector2(-20.0, 40.0), Vector2(40.0, 9.0))
	w.walls = [screen]
	var slime = Enemy.new("slime", Config.TORCH.pos + Vector2(0.0, 75.0))
	w.enemies = [slime]
	var touched := false
	for i in roundi(12.0 / Config.STEP):
		w.step(InputFrame.new())
		touched = touched or Realm.in_wall(w.walls, slime.pos, slime.T.radius - 0.01)
		if slime.at_torch:
			break
	_expect(out, "a slime behind a wall goes round it to the torch, never into it", [slime.at_torch, touched], [true, false])
	var bat_at: Vector2 = screen.get_center()
	var bat = Enemy.new("bat", bat_at)
	w.enemies = [bat]
	w.step(InputFrame.new())
	_expect(out, "a bat flies over a wall", Realm.in_wall(w.walls, bat.pos, 0.0), true)
	# an arrow breaks on a wall
	w = _night(Vector2(0.0, 80.0))
	w.walls = [screen]
	w.arrows = [{ "pos": Config.TORCH.pos + Vector2(0.0, 70.0), "dir": Vector2.UP, "left": 200.0, "radius": 2.0, "speed": 92.0, "fuel": 4.0 }]
	w.player.pos = Config.TORCH.pos + Vector2(100.0, 0.0)
	var fuel: float = w.fuel
	_play(w, roundi(1.0 / Config.STEP))
	_expect(out, "an arrow breaks on a wall before it reaches the torch", [w.arrows.size(), w.fuel < fuel - 3.0], [0, false])
	# logs never fall on rubble
	var on := 0
	for sd in range(1, 6):
		var r = World.new(sd, "knight", "ruins")
		for i in 40:
			var spot = r._free_spot(Config.WOOD.keep_away)
			if spot != null and Realm.in_wall(r.walls, spot, 0.0):
				on += 1
	_expect(out, "no log falls on a wall", on, 0)
	# a detour around a wall stays clear of it all the way
	_expect(out, "with no wall in the way a detour is the goal itself", Realm.detour([screen], Vector2(0.0, 0.0), Vector2(10.0, 0.0), 6.0), Vector2(10.0, 0.0))
	return out


## The archer (Config.ENEMY_TYPES.archer.bow): it backs off a keeper nearer than near, stands between near and far,
## draws a line at the keeper for warn seconds and looses an arrow along it that hurts the keeper it touches; with
## the keeper further than torch_from it shoots the torch instead, and its arrow knocks fuel out. A blow breaks an arrow.
static func _archer() -> Array:
	var out := []
	var B: Dictionary = Config.ENEMY_TYPES.archer.bow
	var w = _night(LIT)
	var e = _add(w, "archer", Vector2(B.near - 20.0, 0.0))
	e.move_t = NEVER
	var was: float = e.pos.distance_to(w.player.pos)
	_play(w, 30)
	_expect(out, "an archer backs off a keeper too near", e.pos.distance_to(w.player.pos) > was, true)
	w = _night(LIT)
	e = _add(w, "archer", Vector2((B.near + B.far) / 2.0, 0.0))
	e.move_t = 0.0
	var start: Vector2 = e.pos
	var told := _play(w, 1)
	_expect(out, "between near and far it stands and draws a line at the keeper", [told.has("warn"), e.move, e.aim.round()], [true, "warn", Vector2.LEFT])
	w.player.pos += Vector2(0.0, 30.0) # the keeper steps aside: the line stays where it was drawn
	told = _play(w, roundi(B.warn / Config.STEP))
	_expect(out, "after warn it looses one arrow along its line", [told.has("loosed"), w.arrows.size(), w.arrows[0].dir.round() if not w.arrows.is_empty() else null, e.pos.distance_to(start) < 1.0], [true, 1, Vector2.LEFT, true])
	w = _night(LIT)
	w.player.invuln = 0.0
	w.arrows = [{ "pos": w.player.pos + Vector2(20.0, 0.0), "dir": Vector2.LEFT, "left": 100.0, "radius": B.radius, "speed": B.speed, "fuel": B.fuel }]
	var hp: int = w.player.hp
	_play(w, roundi(0.5 / Config.STEP))
	_expect(out, "an arrow that reaches the keeper hurts it and is gone", [w.player.hp, w.arrows.size()], [hp - HEART, 0])
	w = _night(Vector2(0.0, 120.0))
	e = _add(w, "archer", Vector2(0.0, -B.far + 1.0)) # the keeper further than torch_from from it, the torch between
	e.pos = Config.TORCH.pos + Vector2(60.0, 0.0)
	w.player.pos = e.pos + Vector2(0.0, B.torch_from + 10.0)
	w.player.pos = w.player.pos.clamp(Config.FIELD.position, Config.FIELD.end)
	e.move_t = 0.0
	if e.pos.distance_to(w.player.pos) <= B.far and e.pos.distance_to(w.player.pos) > B.torch_from:
		_play(w, 1)
		_expect(out, "with the keeper far it aims at the torch", e.aim.round(), Vector2.LEFT)
	w = _night(Vector2(0.0, 80.0))
	w.arrows = [{ "pos": Config.TORCH.pos + Vector2(30.0, 0.0), "dir": Vector2.LEFT, "left": 100.0, "radius": B.radius, "speed": B.speed, "fuel": B.fuel }]
	w.fuel = 50.0
	var fuel: float = w.fuel
	told = _play(w, roundi(0.5 / Config.STEP))
	_expect(out, "an arrow that reaches the flame knocks fuel out", snappedf(fuel - w.fuel - w.burn() * 0.5, 0.01) >= B.fuel - 0.1 and told.has("burned"), true)
	w = _night(Vector2.ZERO)
	w.arrows = [{ "pos": w.player.pos + NEAR, "dir": Vector2.LEFT, "left": 100.0, "radius": B.radius, "speed": 0.0, "fuel": B.fuel }]
	_play(w, SWING, "attack")
	_expect(out, "a blow breaks an arrow", w.arrows.size(), 0)
	return out


## The shieldman (Config.ENEMY_TYPES.shieldman.shield): a blow from its front is blocked (not an ember), one from
## behind lands; its
## shield turns toward the keeper no faster than turn; it braces and bashes, then stands open, and then a blow from
## the front lands too.
static func _shieldman() -> Array:
	var out := []
	var S: Dictionary = Config.ENEMY_TYPES.shieldman.shield
	var w = _night(LIT)
	var e = _add(w, "shieldman", NEAR)
	e.guard = Vector2.LEFT # facing the keeper
	e.move_t = NEVER
	var hp: int = e.hp
	var told := _play(w, SWING, "attack")
	_expect(out, "a blow at its shield is blocked", [e.hp, told.has("blocked")], [hp, true])
	w._damage(e, HEART, e.pos + e.guard * 10.0, true, 1.0, true)
	_expect(out, "an ember from its front burns past the shield", e.hp, hp - HEART)
	hp = e.hp
	e.guard = Vector2.RIGHT # its back to the keeper
	w.player.attack_t = -1.0
	_play(w, SWING, "attack")
	_expect(out, "a blow at its back lands", e.hp, hp - HEART)
	var g = _night(LIT)
	var t = _add(g, "shieldman", Vector2(0.0, 60.0))
	t.guard = Vector2.DOWN # away from the keeper, above it
	t.move_t = NEVER
	_play(g, 1)
	_expect(out, "its shield turns at most turn a step", snappedf(absf(Vector2.DOWN.angle_to(t.guard)), 0.0001), snappedf(S.turn * Config.STEP, 0.0001))
	var b = _night(LIT)
	var s = _add(b, "shieldman", Vector2(S.range - 10.0, 0.0))
	s.guard = Vector2.LEFT
	s.move_t = 0.0
	told = _play(b, 1)
	_expect(out, "with the keeper in range it braces", [s.move, told.has("warn")], ["warn", true])
	b.player.invuln = NEVER
	_play(b, roundi((S.warn + S.dist / S.speed) / Config.STEP) + 2)
	_expect(out, "then bashes and stands open", s.move, "open")
	b.player.pos = s.pos + s.guard * 14.0
	b.player.face = -s.guard
	b.player.attack_t = -1.0
	var shp: int = s.hp
	_play(b, SWING, "attack")
	_expect(out, "open, a blow from the front lands", s.hp, shp - HEART)
	return out


## The gargoyle (statue): while the keeper looks its way within range it stands still as stone; with the keeper's
## back to it, it walks to the torch.
static func _gargoyle() -> Array:
	var out := []
	var w = _night(Vector2(-40.0, 0.0))
	w.player.face = Vector2.LEFT
	var e = _add(w, "gargoyle", Vector2(-50.0, 0.0))
	var at: Vector2 = e.pos
	_play(w, 30)
	_expect(out, "looked at, a gargoyle stands still", e.pos, at)
	w.player.face = Vector2.RIGHT
	_play(w, 30)
	_expect(out, "its back turned, it walks toward the torch", e.pos.distance_to(Config.TORCH.pos) < at.distance_to(Config.TORCH.pos), true)
	return out


## The leech (cling): it clings to the keeper it touches, slowing it to slow (least at most with many); after bite
## seconds it bites and drops off; a blow kills it as it clings, and the keeper walks at full speed again.
static func _leech() -> Array:
	var out := []
	var C: Dictionary = Config.ENEMY_TYPES.leech.cling
	var w = _night(DARK)
	var e = _add(w, "leech", Vector2(Config.PLAYER.radius + 3.0, 0.0))
	_play(w, 1)
	_expect(out, "a leech that touches the keeper clings", [e.clinging, w.clung], [true, 1])
	_play(w, 2, "", "down")
	_expect(out, "with one clinging the keeper walks at %.1f" % (Config.PLAYER.speed * C.slow), snappedf(w.player.vel.length(), 0.001), snappedf(Config.PLAYER.speed * C.slow, 0.001))
	_expect(out, "it rides on the keeper", e.pos.distance_to(w.player.pos) < Config.PLAYER.radius + 4.0, true)
	var hp: int = w.player.hp
	_play(w, roundi(C.bite / Config.STEP))
	_expect(out, "after bite seconds it bites and drops off", [w.player.hp, e.gone, w.clung], [hp - HEART, true, 0])
	w = _night(DARK)
	e = _add(w, "leech", Vector2(Config.PLAYER.radius + 3.0, 0.0))
	_play(w, 1)
	_play(w, SWING, "attack")
	_expect(out, "a blow kills a leech as it clings", [e.dead, w.clung], [true, 0])
	w.player.invuln = 0.0
	_play(w, 2, "", "down")
	_expect(out, "and the keeper walks at full speed again", snappedf(w.player.vel.length(), 0.001), Config.PLAYER.speed)
	w.clung = 9
	_expect(out, "many clinging slow it no more than least", Foes.cling_slow(w), C.least)
	w.clung = 0
	return out


## The night lord's marks hurt exactly where they are drawn: a slam's circle (the keeper's body touching it), the
## sweep's sector, the charge's band; just outside each, nothing. The painter's sector and band are those shapes.
static func _lord_marks() -> Array:
	var out := []
	var R: Dictionary = Config.REIGN
	var pr: float = Config.PLAYER.radius
	var w
	var lord
	var mark: Vector2 = Config.TORCH.pos + Vector2(60.0, 60.0)
	for d in [[-0.5, true], [0.5, false]]:
		w = _finale()[0]
		lord = w.enemies[0]
		lord.move = "slam"
		lord.move_t = Config.STEP * 0.5
		lord.marks = [mark]
		w.player.pos = mark + Vector2(R.slam.radius + pr + d[0], 0.0)
		w.player.invuln = 0.0
		var hp: int = w.player.hp
		var told := _play(w, 1)
		_expect(out, "a slam hurts a keeper %.1f px %s its circle's reach" % [absf(d[0]), "inside" if d[1] else "outside"], [w.player.hp < hp, told.has("landed")], [d[1], true])
	for d in [[-0.5, true], [0.5, false]]:
		w = _finale()[0]
		lord = w.enemies[0]
		lord.move = "sweep"
		lord.move_t = Config.STEP * 0.5
		lord.aim = Vector2.DOWN
		w.player.pos = lord.pos + Vector2(0.0, R.sweep.radius + pr + d[0])
		w.player.invuln = 0.0
		var hp: int = w.player.hp
		_play(w, 1)
		_expect(out, "a sweep hurts a keeper %.1f px %s its reach" % [absf(d[0]), "inside" if d[1] else "outside"], w.player.hp < hp, d[1])
	w = _finale()[0]
	lord = w.enemies[0]
	lord.aim = Vector2.DOWN
	var behind: Vector2 = lord.pos + Vector2(0.0, -R.sweep.radius * 0.5)
	_expect(out, "behind the sweep is safe", Boss.sweep_hits(lord, behind), false)
	# the painter's sector is the sweep: points just inside it are hit, just past its arc not
	var poly: PackedVector2Array = BossPainter.sector(lord)
	var wrong := 0
	for i in 40:
		var p: Vector2 = lord.pos + Vector2.from_angle(lord.aim.angle() + (i - 20) * 0.08) * (R.sweep.radius - 2.0)
		if Geometry2D.is_point_in_polygon(p, poly) and not Boss.sweep_hits(lord, p):
			wrong += 1
	_expect(out, "every point of the drawn sweep is in what it hits", wrong, 0)
	w = _finale()[0]
	lord = w.enemies[0]
	lord.move = "charge_warn"
	lord.move_to = lord.pos + Vector2(120.0, 0.0)
	var half: float = Boss.band_half(lord)
	_expect(out, "a charge's band hurts inside it and not just outside it", [Boss.marked(lord, lord.pos + Vector2(60.0, half - 0.5)), Boss.marked(lord, lord.pos + Vector2(60.0, half + 0.5))], [true, false])
	return out


## The night lord's phases, its stagger, the dark it brings: it swallows the torch as it comes and the night is not
## lost to a dead torch then; below each share of REIGN.phases a new phase begins with a roar; staggered (after a
## charge, or when a brazier is lit) it takes FINALE.stagger_mult; its fall brings the torch back and clears the
## journey.
static func _lord_fight() -> Array:
	var out := []
	var F: Dictionary = Config.FINALE
	var R: Dictionary = Config.REIGN
	# its coming: it walks to the torch and swallows it
	var w = _journey_night("heart", Config.REGIONS.heart.nights)
	w.bosses_due[0].at = w.time + Config.BOSS.warn
	_play(w, roundi((Config.BOSS.warn + 0.1) / Config.STEP))
	var lord = w.enemies.filter(func(e): return e.kind == "night_lord")
	_expect(out, "the night lord comes on the heart's last night, walking to the torch", [lord.size(), lord[0].move if not lord.is_empty() else ""], [1, "intro"])
	var told := _play(w, roundi(8.0 / Config.STEP))
	_expect(out, "it swallows the torch: dark, no fuel", [told.has("swallowed"), w.dark, w.fuel], [true, true, 0.0])
	_play(w, roundi(3.0 / Config.STEP))
	_expect(out, "with the torch gone the night is not lost to it", w.phase, "night")
	# phases
	var f: Array = _finale()
	w = f[0]
	lord = f[1]
	lord.hp = floori(lord.full_hp * R.phases[0]) - 1
	lord.move_t = Config.STEP * 0.5
	w.player.pos = lord.pos + Vector2(0.0, 30.0)
	told = _play(w, 1)
	_expect(out, "below its first share it enters its second phase with a roar", [lord.phase_n, lord.move, told.has("boss"), told.has("wave")], [1, "roar", true, true])
	lord.hp = floori(lord.full_hp * R.phases[1]) - 1
	lord.move = ""
	lord.move_t = Config.STEP * 0.5
	_play(w, 1)
	_expect(out, "below its second share, its third", lord.phase_n, 2)
	lord.move = ""
	lord.move_t = Config.STEP * 0.5
	var pool: Array = R.pools[2]
	_play(w, 1)
	_expect(out, "in its third phase it draws from the third pool", pool.has(lord.act), true)
	# stagger
	f = _finale()
	w = f[0]
	lord = f[1]
	w.player.pos = lord.pos + Vector2(0.0, lord.T.radius + 10.0)
	w.player.face = Vector2.UP
	var hp: int = lord.hp
	_play(w, SWING, "attack")
	var plain: int = hp - lord.hp
	lord.stagger(w, 5.0)
	hp = lord.hp
	w.player.attack_t = -1.0
	_play(w, SWING, "attack")
	_expect(out, "staggered, a blow on it does %d times as much" % F.stagger_mult, [plain, hp - lord.hp], [Config.PLAYER.damage, Config.PLAYER.damage * F.stagger_mult])
	# after a charge it stands staggered
	f = _finale()
	w = f[0]
	lord = f[1]
	w.player.invuln = NEVER
	lord.act = "charge"
	lord.move = "charge"
	lord.aim = Vector2.RIGHT
	lord.move_to = lord.pos + Vector2(20.0, 0.0)
	_play(w, 10)
	_expect(out, "at a charge's end it stands staggered", lord.move, "stagger")
	# its fall
	f = _finale()
	w = f[0]
	lord = f[1]
	w._damage(lord, 100000, lord.pos + Vector2.DOWN)
	told = _play(w, 1)
	_expect(out, "its fall brings the torch back and clears the journey", [told.has("relit") or w.fuel > 0.0, w.dark, w.phase], [true, false, "clear"])
	return out


## The lantern and the braziers of the dark (Config.FINALE): the lantern burns down over lantern.time and its light
## shrinks with it; empty, it costs starve_hp every starve seconds; a blow on the lord refills hit of it and spills a
## glow that lights the ground; a log carried to a brazier lights it, fills the lantern and staggers the lord; the
## lord's snuff puts a lit brazier out, and a log lights it again; its drain wave takes lantern and dims the
## braziers from a keeper outside their rings, and nothing from one inside a lit ring.
static func _lantern() -> Array:
	var out := []
	var F: Dictionary = Config.FINALE
	var R: Dictionary = Config.REIGN
	var f: Array = _finale()
	var w = f[0]
	var lord = f[1]
	w.player.pos = Config.TORCH.pos + Vector2(0.0, 80.0)
	var r0: float = Realm.lantern_radius(w)
	_play(w, roundi(5.0 / Config.STEP))
	_expect(out, "the lantern burns down over its time", snappedf(w.lantern, 0.001), snappedf(1.0 - 5.0 / F.lantern.time, 0.001))
	_expect(out, "and its light shrinks", Realm.lantern_radius(w) < r0, true)
	_expect(out, "the lantern lights round the keeper in the dark", [w.in_light(w.player.pos + Vector2(Realm.lantern_radius(w) - 1.0, 0.0)), w.in_light(w.player.pos + Vector2(Realm.lantern_radius(w) + 1.0, 0.0))], [true, false])
	w.lantern = 0.0
	var hp: int = w.player.hp
	_play(w, roundi(F.lantern.starve / Config.STEP) + 1)
	_expect(out, "empty, it costs starve_hp every starve seconds, and the night goes on", [w.player.hp, w.phase], [hp - F.lantern.starve_hp, "night"])
	w.lantern = 0.5
	w.player.pos = lord.pos + Vector2(0.0, lord.T.radius + 10.0)
	w.player.face = Vector2.UP
	_play(w, SWING, "attack")
	_expect(out, "a blow on the lord refills the lantern and spills a glow", [snappedf(w.lantern, 0.01) >= snappedf(0.5 + F.lantern.hit - 0.01, 0.01), w.glows.size() > 0], [true, true])
	if not w.glows.is_empty():
		_expect(out, "the glow lights the ground round it", w.in_light(w.glows[0].pos + Vector2(F.glow.radius - 1.0, 0.0)), true)
	# a brazier lit
	f = _finale(Vector2(0.0, -90.0))
	w = f[0]
	lord = f[1]
	var b: Dictionary = w.braziers[0]
	w.lantern = 0.3
	w.player.pos = b.pos + Vector2(F.brazier.reach + 2.0, 0.0)
	w.player.take_log(1)
	var told := _play(w, 1)
	_expect(out, "a log carried to a brazier lights it, fills the lantern, staggers the lord", [b.lit, w.lantern, lord.move, w.player.held, told.has("kindled")], [1.0, 1.0, "stagger", 0, true])
	_expect(out, "a lit brazier lights its ring", [w.in_light(b.pos + Vector2(F.brazier.ring - 1.0, 0.0)), Realm.in_ring(w, b.pos + Vector2(F.brazier.ring - 1.0, 0.0))], [true, true])
	_expect(out, "and widens the lantern for good", Realm.lantern_radius(w), F.lantern.radius[1] + F.lantern.grow)
	# the snuff, and lighting it again
	lord.move = "snuff"
	lord.target = 0
	lord.move_t = Config.STEP * 0.5
	told = _play(w, 1)
	_expect(out, "its snuff puts the lit brazier out", [b.lit, told.has("faded")], [0.0, true])
	w.player.take_log(1)
	_play(w, 1)
	_expect(out, "a log lights it again, and the lord staggers again", [b.lit, lord.move], [1.0, "stagger"])
	# the drain wave: inside a lit ring nothing, outside it the lantern and the braziers
	for inside in [true, false]:
		f = _finale(Vector2(0.0, -90.0))
		w = f[0]
		lord = f[1]
		var br: Dictionary = w.braziers[0]
		br.lit = 1.0
		w.player.pos = br.pos + (Vector2(4.0, 0.0) if inside else Vector2(F.brazier.ring + 20.0, 0.0))
		w.lantern = 1.0
		lord.move = "wave"
		lord.wave_r = 0.0
		told = _play(w, roundi(2.5 / Config.STEP))
		var lantern_want: float = 1.0 if inside else 1.0 - R.drain.lantern
		_expect(out, "a drain wave reaching a keeper %s a lit ring" % ("inside" if inside else "outside"), [snappedf(w.lantern, 0.05) >= snappedf(lantern_want - 0.06, 0.05) and snappedf(w.lantern, 0.05) <= snappedf(lantern_want + 0.06, 0.05), br.lit, told.has("drained")], [true, 1.0 if inside else 1.0 - R.drain.dim, not inside])
	# the bot steps out of a mark under it
	f = _finale()
	w = f[0]
	lord = f[1]
	lord.move = "slam"
	lord.move_t = 1.0
	lord.marks = [w.player.pos]
	var bot = Bot.new(1)
	for i in 30:
		w.step(bot.frame(w))
	_expect(out, "the bot steps out of the slam marked under it", Boss.slam_hits(lord, w.player.pos), false)
	# and, out of a mark between it and the lord, it waits there for the mark to land instead of walking back into it
	# to fight (the knight and the woodcutter took most of the lord's hits that way, docs/DECISIONS.md)
	for who in ["knight", "woodcutter"]:
		f = _finale(Vector2(0.0, -90.0), who)
		w = f[0]
		lord = f[1]
		var toward: Vector2 = Vector2.DOWN
		lord.move = "slam"
		lord.move_t = 1.0
		lord.marks = [lord.pos + toward * 30.0]
		w.player.pos = lord.marks[0] + toward * (R.slam.radius + Config.PLAYER.radius + 3.0)
		var walker = Bot.new(1)
		var stepped_in := false
		for i in 50:
			w.step(walker.frame(w))
			stepped_in = stepped_in or Boss.slam_hits(lord, w.player.pos)
		_expect(out, "the bot as the %s waits out of a slam marked between it and the lord" % who, [stepped_in, w.player.hp], [false, w.max_hp()])
	# the lord drinks the light (unlit): an ember burns it as in the dark, though it stands in its own core's light

	f = _finale(Vector2(0.0, -40.0), "mage")
	w = f[0]
	lord = f[1]
	w.lantern = 1.0
	w.player.pos = lord.pos + Vector2(0.0, 40.0)
	w.player.face = Vector2.UP
	var bolt: Dictionary = w.stats.bolt
	var lord_hp: int = lord.hp
	_expect(out, "the lord stands in light", w.lit_for_keeper(lord.pos, lord.T.radius), true)
	_play(w, 30, "attack")
	_expect(out, "an ember burns the lord as in the dark (no light bonus)", lord_hp - lord.hp, bolt.damage)
	return out


## Hit-stop and the slowed fall of a boss only move when a step comes, never what it is: the bot's run stepped through
## main.gd's gate (Main.gated, with Juice.step after each step, as main.gd does) is the same run, digest for digest,
## as the same run stepped straight on (the replay's way), though the gate held it many frames. A player's presses
## made while the world was held each reach the next step, none lost and none twice.
static func _hit_stop() -> Array:
	var out := []
	var steps := 60 * 100
	var straight = World.new(Replay.ReplayScript.SEED)
	var bot_a = Bot.new(1)
	var marks_a := []
	for s in steps:
		straight.step(bot_a.frame(straight))
		if (s + 1) % 60 == 0:
			marks_a.append(Replay.digest(straight))
	var gated = World.new(Replay.ReplayScript.SEED)
	var bot_b = Bot.new(1)
	var juice = Juice.new(1)
	juice.seen(gated)
	var marks_b := []
	var held := 0
	var frames := 0
	while gated.steps < steps and frames < steps * 3:
		frames += 1
		if Main.gated(juice, InputFrame.new()) == null:
			held += 1
			continue
		gated.step(bot_b.frame(gated))
		juice.step(gated)
		if gated.steps % 60 == 0:
			marks_b.append(Replay.digest(gated))
	_expect(out, "the gate held the bot's run for a while (or this scene shows nothing)", held > 20, true)
	_expect(out, "the bot's run through the gate is the run stepped straight on, digest for digest", marks_b, marks_a)
	_expect(out, "every frame either stepped once or held", frames, steps + held)
	# A player pressing attack every sixth frame (a hold is never longer than five: two presses in one hold are one
	# press, D6), swinging into a crowd of slimes that the blows hold for.
	var w = _night(DARK)
	w.player.invuln = NEVER
	var j2 = Juice.new(1)
	j2.seen(w)
	var made := 0
	var reached := 0
	var made_held := 0
	for frame in 600:
		if frame % 40 == 0:
			for k in 3:
				_planted(w, "slime", NEAR + Vector2(0.0, (k - 1) * 5.0))
		var f := InputFrame.new()
		if frame % 6 == 0 and frame < 590:
			f.pressed["attack"] = true
			made += 1
		var go = Main.gated(j2, f)
		if go == null:
			made_held += 1 if f.pressed.has("attack") else 0
			continue
		reached += 1 if go.pressed.has("attack") else 0
		w.step(go)
		j2.step(w)
	_expect(out, "some presses were made while the blows held the world (or this scene shows nothing)", made_held > 0, true)
	_expect(out, "each press reached exactly one step, held or not", reached, made)
	return out


## The holds of blows and kills draw on Juice.BUDGET: the woodcutter chopping into a crowd that never ends holds the
## game, but never more than the budget's most and its refill in any second, and on the long run at most the refill.
static func _hit_stop_budget() -> Array:
	var out := []
	var w = _night(DARK, [], "woodcutter")
	w.player.invuln = NEVER
	var juice = Juice.new(1)
	juice.seen(w)
	var held := []
	for frame in 1200:
		if w.enemies.filter(func(e): return not e.dead).size() < 4:
			for k in 3:
				_planted(w, "slime", Vector2(w.chop_ahead(), (k - 1) * 4.0))
		var f := InputFrame.new()
		f.held["attack"] = true
		f.pressed["attack"] = true
		var go = Main.gated(juice, f)
		held.append(1 if go == null else 0)
		if go != null:
			w.step(go)
			juice.step(w)
	var most := 0
	for i in held.size() - 60:
		most = maxi(most, held.slice(i, i + 60).reduce(func(a, b): return a + b, 0))
	var all: int = held.reduce(func(a, b): return a + b, 0)
	_expect(out, "chopping a crowd holds the game (or this scene shows nothing)", all > 0, true)
	_expect(out, "never more than the budget's most and refill in any 60 frames (%d)" % most, most <= int(Juice.BUDGET.most + Juice.BUDGET.refill), true)
	_expect(out, "on the long run no more than the refill a second (%d in %d frames)" % [all, held.size()], all <= int(Juice.BUDGET.most + Juice.BUDGET.refill * held.size() / 60.0), true)
	return out


## Juice after one step of a world that told these events (the keeper's swing under way or not).
static func _told(w, juice, events: Array) -> void:
	w.events = events
	juice.step(w)


## The field shakes for a boss's fall and the slime king's landing only, and a little. A blow, a kill, two or three
## killed at once, a hurt, a boss's arrival, a feeding, a cast never shake it. Each kind waits Juice.SHAKE_APART frames
## before it shakes again, never moves the field more than Juice.SHAKE_MOST pixels and is still within
## Juice.SHAKE_LONGEST frames.
static func _big_shakes() -> Array:
	var out := []
	var kill := { "kind": "kill", "enemy": "slime", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }
	var quiet := [
		[{ "kind": "hit", "enemy": "slime", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }],
		[kill],
		[{ "kind": "kill", "enemy": "bat", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }, { "kind": "kill", "enemy": "bat", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }],
		[{ "kind": "burst", "pos": Vector2.ZERO, "radius": 10.0 }, kill, kill, kill],
		[{ "kind": "boss", "enemy": "slime_king", "pos": Vector2.ZERO }],
		[{ "kind": "fed", "pos": Vector2.ZERO }],
		[{ "kind": "burst", "pos": Vector2.ZERO, "radius": 10.0 }],
		[{ "kind": "cast", "pos": Vector2.ZERO }],
	]
	for events in quiet:
		var w = _night(DARK)
		var juice = Juice.new(1)
		juice.seen(w)
		_told(w, juice, events)
		_expect(out, "%s does not shake the field" % [events.map(func(e): return e.kind)], juice.shake_left, 0)
	var hurt = _night(DARK)
	var ouch = Juice.new(1)
	ouch.seen(hurt)
	hurt.player.hp -= 1
	_told(hurt, ouch, [])
	_expect(out, "a hurt does not shake the field, it flashes the edge red", [ouch.shake_left, ouch.hurt_flash > 0], [0, true])
	var big := {
		"boss_kill": [{ "kind": "kill", "enemy": "slime_king", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }],
		"landed": [{ "kind": "landed", "enemy": "slime_king", "pos": Vector2.ZERO, "shock": 30.0 }],
	}
	_expect(out, "only these may shake the field", big.keys(), Juice.SHAKE_KINDS)
	for kind in big:
		var w = _night(DARK)
		var juice = Juice.new(1)
		juice.seen(w)
		var starts := []
		var most := 0.0
		var moving := 0 # the last frame of the first shake with the field off its place
		for frame in Juice.SHAKE_APART[kind] * 2 + 2:
			if frame == 0 or frame == 1 or frame == Juice.SHAKE_APART[kind] - 1 or frame == Juice.SHAKE_APART[kind] + 1:
				var before: int = juice.shake_left
				_told(w, juice, big[kind])
				starts.append(juice.shake_left == Juice.SHAKE[kind][1] and before != juice.shake_left)
			juice.frame()
			most = maxf(most, maxf(absf(juice.offset.x), absf(juice.offset.y)))
			if juice.offset != Vector2.ZERO and frame < Juice.SHAKE_APART[kind] - 1:
				moving = frame + 1
		_expect(out, "%s shakes the field, not again within Juice.SHAKE_APART, and again after it" % kind, starts, [true, false, false, true])
		_expect(out, "%s moves the field, at most Juice.SHAKE_MOST pixels" % kind, [most <= Juice.SHAKE_MOST, most >= 1.0], [true, true])
		_expect(out, "%s's shake is over within Juice.SHAKE_LONGEST frames" % kind, moving <= Juice.SHAKE_LONGEST, true)
	return out


## No blow moves the view: the knight's swing, the woodcutter's chop, the mage's cast leave the field where it is
## (players found the view's kick on every blow too much). The body carries the blow instead (src/art/motion.gd):
## before the blow lands it draws back a pixel, as it lands it lunges toward it, and once the swing is over it stands
## where it was.
static func _still_view() -> Array:
	var out := []
	for who in ["knight", "woodcutter", "mage"]:
		var w = _night(DARK, [], who)
		var juice = Juice.new(1)
		var painter = Painter.new(1)
		juice.seen(w)
		var moved := []
		var before := []
		var strike := []
		var after := Vector2.ONE
		for i in 50:
			_play(w, 1, "attack" if i == 0 else "")
			juice.step(w)
			painter.effects.step(w)
			juice.frame()
			if juice.offset != Vector2.ZERO:
				moved.append(juice.offset)
			var at: Vector2 = Motion.keeper(painter, w).at
			var t: float = w.player.attack_t
			var since: float = (t - w.stat("attack_hit_at")) / Config.STEP
			if t >= 0.0 and since < -0.001:
				before.append(at.dot(w.player.face))
			elif t >= 0.0 and since < Motion.STRIKE_STEPS - 0.5:
				strike.append(at.dot(w.player.face))
			elif t < 0.0 and i > 2:
				after = at
		_expect(out, "the %s's blow does not move the view" % who, moved, [])
		_expect(out, "the %s draws back first, before the blow" % who, [before.size() > 1, not before.is_empty() and before[0] < 0.0], [true, true])
		_expect(out, "the %s lunges into the blow as it lands" % who, not strike.is_empty() and strike.all(func(x): return x >= 1.0 and x <= Motion.MOST), true)
		_expect(out, "the %s stands where it was once the swing is over" % who, after, Vector2.ZERO)
	return out


## The keeper's body outside a swing (src/art/motion.gd): it bobs a pixel as it walks; carrying logs, its head sinks
## a pixel at a step and the logs with it; a hit crumples it a moment; a dash lunges it low along the dash; it hops as
## it falls, and Effects counts the steps it has been down and throws its ring and spark once. Every pose is whole
## pixels, at most Motion.MOST off its place, its head within Motion.RISE.
static func _keeper_motion() -> Array:
	var out := []
	var painter = Painter.new(1)
	var w = _night(DARK)
	var bobs := {}
	var poses := []
	for i in Motion.WALK_STEPS * 4:
		_play(w, 1, "", "right")
		var pose: Dictionary = Motion.keeper(painter, w)
		bobs[pose.at.y] = true
		poses.append(pose)
	_expect(out, "walking bobs a pixel", bobs.keys().size(), 2)
	var c = _night(DARK)
	c.player.carrying = true
	c.player.held = 1
	var sinks := {}
	for i in Motion.WALK_STEPS * 4:
		_play(c, 1, "", "right")
		var pose: Dictionary = Motion.keeper(painter, c)
		sinks[pose.rise] = pose.load.y
		poses.append(pose)
	_expect(out, "carrying, the head sinks a pixel at a step and the logs with it", sinks, { 0: 0.0, -1: 1.0 })
	var h = _night(DARK)
	h.player.hurt(h.player.pos + Vector2(-10.0, 0.0))
	_expect(out, "a hit crumples the keeper", Motion.keeper(painter, h).rise, -1)
	var d = _night(DARK)
	d.player.dash_t = 0.1
	d.player.dash_dir = Vector2.LEFT
	_expect(out, "a dash lunges low along it", [Motion.keeper(painter, d).at, Motion.keeper(painter, d).rise], [Vector2.LEFT, -1])
	var fx = Effects.new(1)
	var down = _night(DARK)
	fx.step(down)
	down.player.dead = true
	var hops := []
	for i in Motion.DEATH_HOP.size() + 1:
		fx.step(down)
		hops.append(-Motion.keeper(painter, down, fx.dead_steps).at.y)
		poses.append(Motion.keeper(painter, down, fx.dead_steps))
	_expect(out, "falling, it hops and comes down", [hops.max() >= 1.0, hops[-1]], [true, 0.0])
	_expect(out, "the fallen keeper throws its ring and spark once", [fx.waves.filter(func(v): return v.kind == "fell").size(), fx.wisps.size()], [1, 1])
	for who in ["knight", "woodcutter", "mage"]:
		var s = _night(DARK, [], who)
		for i in 50:
			_play(s, 1, "attack" if i == 0 else "")
			poses.append(Motion.keeper(painter, s))
	var bad := poses.filter(func(p): return p.at != p.at.round() or absf(p.at.x) > Motion.MOST or absf(p.at.y) > Motion.MOST or p.rise < Motion.RISE[0] or p.rise > Motion.RISE[1])
	_expect(out, "every pose is whole pixels, near its place", bad, [])
	return out


## The waves and wisps answer what happened (src/art/effects.gd), each once: a kill flashes white the size of its
## body and a wisp rises off it in its death's colours (a shade's is a pale soul); a blow on a boss throws a bigger
## ring; a cast a ring at the hand; an ember bursting a ring out to its splash; the fed torch a ring and embers; a
## taken upgrade two rings, the second after TOOK_AGAIN steps, and sparkles. However many die at once, the waves and
## wisps stay within their caps; the rings are whole pixels, round and closed (src/art/pixels.gd).
static func _fx_waves() -> Array:
	var out := []
	var told := {
		"kill": [{ "kind": "kill", "enemy": "slime", "pos": Vector2(100.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }],
		"shade": [{ "kind": "kill", "enemy": "shade", "pos": Vector2(100.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }],
		"boss_hit": [{ "kind": "hit", "enemy": "slime_king", "pos": Vector2(100.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }],
		"cast": [{ "kind": "cast", "pos": Vector2(100.0, 100.0) }],
		"burst": [{ "kind": "burst", "pos": Vector2(100.0, 100.0), "radius": 12.0 }],
		"fed": [{ "kind": "fed", "pos": Config.TORCH.pos }],
		"took": [{ "kind": "took", "id": "bright" }],
	}
	var want := {
		"kill": [["flash"], 1], "shade": [["flash"], 1], "boss_hit": [["boss_hit"], 0], "cast": [["muzzle"], 0],
		"burst": [["shock"], 0], "fed": [["fed"], Effects.WISPS.fed[0]], "took": [["took", "took"], Effects.WISPS.took[0]],
	}
	for name in told:
		var w = _night(DARK)
		var fx = Effects.new(1)
		fx.step(w)
		w.events = told[name]
		fx.step(w)
		_expect(out, "%s throws its waves and wisps" % name, [fx.waves.map(func(v): return v.kind), fx.wisps.size()], want[name])
		if name == "took":
			_expect(out, "a taken upgrade's second ring starts later", fx.waves.map(func(v): return v.age), [1, 1 - Effects.TOOK_AGAIN])
		if name == "shade":
			_expect(out, "a shade's wisp is a pale soul", fx.wisps[0].head, Sprites.PALETTE[Effects.DEATHS.smoke.wisp[0]])
	var many = _night(DARK)
	var crowd = Effects.new(1)
	for i in 30:
		many.events = []
		for j in 12:
			many.events.append({ "kind": "kill", "enemy": "slime", "pos": Vector2(50.0 + j * 9.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 })
		many.events.append({ "kind": "fed", "pos": Config.TORCH.pos })
		many.events.append({ "kind": "took", "id": "bright" })
		crowd.step(many)
		_expect(out, "the waves and wisps stay within their caps", [crowd.waves.size() <= Effects.MAX_WAVES, crowd.wisps.size() <= Effects.MAX_WISPS], [true, true])
	for r in [1, 2, 5, 9, 16]:
		var img: Image = Pixels.ring_image(r)
		var lit := 0
		var holes := 0
		for i in 64: # walk round it: every step lands on (or next to) a lit pixel
			var at: Vector2 = Vector2(r, r) + Vector2.from_angle(TAU * i / 64.0) * r
			var near := false
			for d in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var p: Vector2i = Vector2i((at + d).round())
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and img.get_pixel(p.x, p.y).a > 0.0:
					near = true
			holes += 0 if near else 1
		for y in img.get_height():
			for x in img.get_width():
				lit += 1 if img.get_pixel(x, y).a > 0.0 else 0
				if img.get_pixel(x, y) != img.get_pixel(img.get_width() - 1 - x, y):
					holes += 1
		_expect(out, "a ring of %d px is closed, round and only a line" % r, [holes, lit <= roundi(TAU * r) + 8], [0, true])
	return out


## The run of kills: each kill within Juice.COMBO_STEPS steps of the last carries it on, and the kill sounds rise
## Juice.COMBO_PITCH a kill, to at most COMBO_PITCH_MOST steps up; past the window it is over (0). The word for it
## grows and does not shrink as the run gets longer.
static func _combo() -> Array:
	var out := []
	var w = _night(DARK)
	var juice = Juice.new(1)
	juice.seen(w)
	var kill := { "kind": "kill", "enemy": "bat", "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "tier": 1 }
	var counts := []
	var pitches := []
	for n in 12:
		_told(w, juice, [kill])
		counts.append(juice.combo)
		pitches.append(snappedf(juice.pitches.get("kill", 1.0), 0.001))
		for i in Juice.COMBO_STEPS - 1:
			_told(w, juice, [])
	_expect(out, "kills each within the window count on", counts, range(1, 13))
	var want := []
	for n in 12:
		want.append(snappedf(1.0 + Juice.COMBO_PITCH * mini(n, Juice.COMBO_PITCH_MOST), 0.001))
	_expect(out, "each kill of the run sounds higher, up to the cap", pitches, want)
	_told(w, juice, [])
	_expect(out, "the last step of the window still holds the run", juice.combo, 12)
	_told(w, juice, [])
	_expect(out, "one step past the window the run is over", juice.combo, 0)
	_told(w, juice, [kill])
	_expect(out, "and the next kill starts a new one at its own pitch", [juice.combo, juice.pitches.get("kill", 1.0)], [1, 1.0])
	_told(w, juice, [kill, kill])
	_expect(out, "two kills on one step count two", juice.combo, 3)
	var sizes := []
	for n in range(Juice.COMBO_SHOWN, 30):
		sizes.append(Ui.combo_look(n)[0])
	var sorted := sizes.duplicate()
	sorted.sort()
	_expect(out, "the combo's word never gets smaller as the run grows", sizes, sorted)
	_expect(out, "and a long run is drawn bigger than a short one", sizes[-1] > sizes[0], true)
	return out


## Each kill bursts the way its kind dies (Looks' death): a slime's goo stains the ground as it lands, a shade's
## smoke curls up in wisps, a bat's chunks hop off the ground; each pops a white ring; a boss bursts with a ring of
## debris. The stains stay within Effects.MAX_STAINS, and a crowd killed at once bursts its kind's way only
## Effects.DEATHS_A_STEP times.
static func _deaths() -> Array:
	var out := []
	var w = _night(DARK)
	for kind in ["slime", "shade", "bat", "slime_king"]:
		var fx = Effects.new(1)
		w.events = [{ "kind": "kill", "enemy": kind, "pos": Vector2(200.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }]
		fx.step(w)
		var rings: Array = fx.rings.map(func(r): return r.kind)
		var hops: bool = fx.bits.any(func(b): return b.floor != INF)
		var rising: bool = fx.bits.any(func(b): return b.fade and b.fall < 0.0)
		w.events = []
		var stained := false
		for i in 60:
			fx.step(w)
			stained = stained or not fx.stains.is_empty()
		var death: String = Looks.enemy(kind).death
		_expect(out, "a %s pops a white ring" % kind, rings.has("pop"), true)
		_expect(out, "a %s's goo stains the ground: %s" % [kind, death == "goo"], stained, death == "goo")
		_expect(out, "a %s's smoke rises in wisps: %s" % [kind, death == "smoke"], [rising, rings.has("wisp")], [death == "smoke", death == "smoke"])
		_expect(out, "a %s's chunks hop: %s" % [kind, death == "chunks"], hops, death == "chunks")
		_expect(out, "a %s bursts with a ring of debris: %s" % [kind, kind == "slime_king"], rings.has("debris"), kind == "slime_king")
	var many = Effects.new(1)
	for i in 40:
		w.events = [{ "kind": "kill", "enemy": "big_slime", "pos": Vector2(200.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }]
		many.step(w)
	w.events = []
	for i in 30:
		many.step(w)
	_expect(out, "the stains stay within MAX_STAINS (%d)" % many.stains.size(), many.stains.size() <= Effects.MAX_STAINS, true)
	var crowd = Effects.new(1)
	var kill := { "kind": "kill", "enemy": "slime", "pos": Vector2(200.0, 100.0), "dir": Vector2.RIGHT, "tier": 1 }
	w.events = []
	for i in 20:
		w.events.append(kill)
	crowd.step(w)
	_expect(out, "twenty killed in one step: only the first DEATHS_A_STEP burst their kind's way", crowd.rings.filter(func(r): return r.kind == "pop").size(), Effects.DEATHS_A_STEP)
	return out


## The sounds the journey's merge left waiting: the swamp has its own bed and the forest and the endless night the
## night's; the journey's end plays its fanfare once; the keeper being poisoned and a poison puddle appearing are heard.
static func _new_sounds() -> Array:
	var out := []
	_expect(out, "each place's bed", [Sfx.bed("swamp"), Sfx.bed("forest"), Sfx.bed("")], ["swamp", "night", "night"])
	_expect(out, "every bed is a loop the game has", Sfx.BEDS.values().all(func(b): return Sfx.LOOPS.has(b)), true)
	var w = _night(DARK)
	var juice = Juice.new(1)
	juice.seen(w)
	w.player.poison_t = 1.0
	_told(w, juice, [])
	_expect(out, "poisoned: the poison sound", juice.sounds, ["poison"])
	_told(w, juice, [])
	_expect(out, "and not again while it lasts", juice.sounds, [])
	w.puddles.append({ "pos": Vector2.ZERO, "radius": 8.0, "life": 3.0 })
	_told(w, juice, [])
	_expect(out, "a new puddle: the puddle sound", juice.sounds, ["puddle"])
	w.phase = "clear"
	_told(w, juice, [])
	_told(w, juice, [])
	_expect(out, "the journey's end: its fanfare, once", juice.sounds, [])
	var end = _night(DARK)
	var ear = Juice.new(1)
	ear.seen(end)
	end.phase = "clear"
	_told(end, ear, [])
	_expect(out, "the step that ends the journey plays its fanfare and not the game over", [ear.sounds.has("journey"), ear.sounds.has("over")], [true, false])
	return out



## Health counted in hp (Config.HEART hp a heart, docs/DECISIONS.md). Every hp and heal the tables hold is a whole
## number of hearts' worth, every blow a whole hp (the gear's shares can make one of any size, docs/DECISIONS.md); a
## tier's and a boss night's hp round up to whole hearts. So a slime takes two of the knight's blows and a big slime
## five (the woodcutter's two and four, one for a bat, two for a shieldman), a stronger bat two and a red slime four; the knight falls
## to the fifth hit, the mage to the fourth, a knight with the glass charm (a hit costs half again) to the fourth and
## the mage with it to the third. A blow is exact: the same blow takes the same hp and draws nothing from the rng.
static func _hp_scale() -> Array:
	var out := []
	var found := []
	for table in [["PLAYER", Config.PLAYER], ["CHARACTERS", Config.CHARACTERS], ["SPARK", Config.SPARK], ["BERRY", Config.BERRY],
			["DAWN", Config.DAWN], ["HARDEN", Config.HARDEN], ["ENEMY_TYPES", Config.ENEMY_TYPES], ["UPGRADES", Config.UPGRADES],
			["FILLERS", Config.FILLERS], ["FINALE", Config.FINALE], ["GEAR", Config.GEAR]]:
		_hp_numbers_in(table[1], table[0], HP_KEYS, found)
	for id in ["vigor", "sweet_berry", "second_wind"]:
		for row in Config.CAMP[id].levels:
			found.append(["CAMP.%s.value" % id, row.value])
	for item in [["knight", "vigil", "value"], ["knight", "bane", "damage"], ["mage", "flare", "value"]]:
		for row in Config.CAMP_CHARACTERS[item[0]][item[1]].levels:
			found.append(["CAMP_CHARACTERS.%s.%s.%s" % item, row[item[2]]])
	_expect(out, "the tables name hp, blows and heals (%d of them)" % found.size(), found.size() > 60, true)
	_expect(out, "every hp and heal in the tables is a whole number of hearts' worth (Config.HEART), every blow a whole hp",
		found.filter(func(f): return typeof(f[1]) != TYPE_INT or (f[1] % HEART != 0 and not String(f[0]).ends_with("damage"))), [])
	for kind in Config.ENEMY_TYPES:
		for tier in ([1] if Config.ENEMY_TYPES[kind].get("boss", false) else [1, 2, 3]):
			_expect(out, "%s at tier %d has whole hearts' worth of hp" % [kind, tier], Enemy.row(kind, tier).hp % HEART, 0)
	for k in [0.5, 0.6, 0.7, 1.4, 1.6, 1.5 * 1.3]:
		for kind in ["slime_king", "shade_lord", "boar_chief", "night_lord"]:
			var hearts: int = Config.ENEMY_TYPES[kind].hp / HEART
			_expect(out, "%s at strength %.2f: as many hearts' worth of hp as it had hearts" % [kind, k], Enemy.scaled_hp(Config.ENEMY_TYPES[kind].hp, k), ceili(hearts * k) * HEART)
	# blows to fell, as with hearts
	for case in [["knight", "slime", 1, 2], ["knight", "big_slime", 1, 5], ["woodcutter", "big_slime", 1, 4], ["woodcutter", "slime", 1, 2],
			["woodcutter", "bat", 1, 1], ["woodcutter", "shieldman", 1, 2],
			["knight", "bat", 2, 2], ["knight", "slime", 3, 4], ["knight", "moth", 3, 1], ["knight", "shieldman", 1, 3]]:
		var w = _night(DARK, [], case[0])
		var e = _planted(w, case[1], Vector2(60.0, 0.0))
		e.tier = case[2]
		e.T = Enemy.row(case[1], case[2])
		e.hp = e.T.hp
		var state = w.rng.state()
		var blows := 0
		var took := []
		while not e.dead and blows < 20:
			var before: int = e.hp
			w._damage(e, w.stats.damage, e.pos + Vector2(4.0, 0.0), false, 0.0, true)
			took.append(before - e.hp if not e.dead else w.stats.damage)
			blows += 1
		_expect(out, "the %s fells a tier %d %s in %d blows, as with hearts" % [case[0], case[2], case[1], case[3]], blows, case[3])
		_expect(out, "the %s's blows on a %s are exact and draw nothing from the rng" % [case[0], case[1]], [took.all(func(t): return t == w.stats.damage), w.rng.state()], [true, state])
	# hits to fall, as with hearts
	for case in [["knight", {}, 5], ["mage", {}, 4], ["woodcutter", {}, 5], ["knight", { "gear": { "knight": { "glass_charm": 0 } } }, 4],
			["mage", { "gear": { "mage": { "glass_charm": 0 } } }, 3]]:
		var w = World.new(1, case[0], "forest" if case[1].has("gear") else "", case[1])
		var hits := 0
		while not w.player.dead and hits < 20:
			w.player.invuln = 0.0
			w.player.hurt(w.player.pos + Vector2.RIGHT)
			hits += 1
		_expect(out, "the %s%s falls to hit %d, as with hearts" % [case[0], " with the glass charm" if case[1].has("gear") else "", case[2]], hits, case[2])
	return out


## The keys of the tables whose numbers are hp: health, blows, heals, what a hit costs.
const HP_KEYS := ["hp", "damage", "hurt_hp", "heal", "lit_bonus", "splash_damage", "hp_bonus", "thorns", "prickle", "lit_damage",
	"guard_damage", "dash_damage", "ember_damage", "vamp_heal", "hp_first", "hp_step", "hp_most", "starve_hp", "tip_damage",
	"charge_damage", "hurt_more"]


## Every number under one of keys in table (dictionaries and arrays, all the way down), as [where, value].
static func _hp_numbers_in(table, path: String, keys: Array, found: Array) -> void:
	if typeof(table) == TYPE_DICTIONARY:
		for k in table:
			var v = table[k]
			if keys.has(k) and (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT):
				found.append(["%s.%s" % [path, k], v])
			else:
				_hp_numbers_in(v, "%s.%s" % [path, k], keys, found)
	elif typeof(table) == TYPE_ARRAY:
		for i in table.size():
			_hp_numbers_in(table[i], "%s[%d]" % [path, i], keys, found)


## Plays steps as _play does, showing each to nums: returns [text, kind] of every number that went up on the way.
static func _shown(w, nums, steps: int, press: String = "") -> Array:
	var up := []
	for i in steps:
		_play(w, 1, press if i == 0 else "")
		nums.step(w)
		for n in nums.live:
			if n.on and n.age == 0:
				up.append([n.text, n.kind])
	return up


## The numbers that rise off a blow (src/art/numbers.gd): one for each blow the world tells of, saying the hp it took,
## white for a plain blow and gold, in the bigger digits, for one with a bonus on it (the fire blade in the light, the
## mage's ember there, a staggered lord); the keeper's own hurt in red with its minus, a heal in green with its plus;
## several blows at once each have their own, none covering another; nothing for a new run's hp, and nothing at all
## with the setting off.
static func _hp_numbers() -> Array:
	var out := []
	_expect(out, "the numbers' colours", [Numbers.COLOURS.hit, Numbers.COLOURS.big, Numbers.COLOURS.hurt, Numbers.COLOURS.heal], ["W", "Y", "i", "g"])
	var w = _night(DARK)
	var slime = _still(_add(w, "slime", NEAR))
	var nums = Numbers.new()
	nums.step(w)
	var up := _shown(w, nums, SWING + 10, "attack")
	_expect(out, "a plain blow on a slime: one white number of what it took", [up, slime.hp], [[[str(Config.PLAYER.damage), "hit"]], Config.ENEMY_TYPES.slime.hp - Config.PLAYER.damage])
	up = _shown(w, nums, SWING + 10, "attack")
	_expect(out, "the blow that fells it has its number too", [up, slime.dead], [[[str(Config.PLAYER.damage), "hit"]], true])
	w = _night(LIT, ["fire_blade"])
	_planted(w, "big_slime", NEAR)
	nums = Numbers.new()
	nums.step(w)
	up = _shown(w, nums, SWING, "attack")
	_expect(out, "the fire blade in the light: one gold number, the blow and its bonus", up, [[str(Config.PLAYER.damage + Config.UPGRADES.fire_blade.lit_damage), "big"]])
	w = _night(Vector2(-40.0, 0.0), [], "mage")
	_planted(w, "big_slime", Vector2(40.0, 0.0))
	nums = Numbers.new()
	nums.step(w)
	var B: Dictionary = World.character_stats("mage").bolt
	up = _shown(w, nums, 40, "attack")
	_expect(out, "the mage's ember on an enemy in the light: gold, damage and lit_bonus", up, [[str(B.damage + B.lit_bonus), "big"]])
	# several at once: one each, none covering another
	w = _night(DARK)
	for at in [NEAR, NEAR + Vector2(0.0, -3.0), NEAR + Vector2(1.0, 3.0)]:
		_planted(w, "big_slime", at)
	nums = Numbers.new()
	nums.step(w)
	var told := 0
	var shown := 0
	for i in SWING:
		_play(w, 1, "attack" if i == 0 else "")
		told += w.events.filter(func(ev): return ev.kind == "hit" or ev.kind == "kill").size()
		nums.step(w)
		shown += nums.live.filter(func(n): return n.on and n.age == 0).size()
	var rects: Array = nums.live.filter(func(n): return n.on).map(func(n): return nums.rect(n))
	var covered := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			covered = covered or rects[i].intersects(rects[j])
	_expect(out, "three slimes in one swing: three blows told, three numbers, none covering another", [told, shown, covered], [3, 3, false])
	# the keeper: hurt in red, healed in green
	w = _night(DARK)
	nums = Numbers.new()
	nums.step(w)
	_planted(w, "bat", Vector2(4.0, 0.0))
	up = _shown(w, nums, 1)
	_expect(out, "the keeper hurt: one red number with its minus", up, [["-%d" % Config.PLAYER.hurt_hp, "hurt"]])
	w = _night(DARK)
	w.player.hp = 3 * HEART
	nums = Numbers.new()
	nums.step(w)
	w.berries.append(w.player.pos)
	up = _shown(w, nums, 1)
	_expect(out, "a berry eaten: one green number with its plus", up, [["+%d" % Config.BERRY.heal, "heal"]])
	# a staggered lord takes stagger_mult and says it is a bigger blow
	var f: Array = _finale()
	w = f[0]
	var lord = f[1]
	w.player.pos = lord.pos + Vector2(0.0, lord.T.radius + 10.0)
	w.player.face = Vector2.UP
	lord.stagger(w, 5.0)
	nums = Numbers.new()
	nums.step(w)
	up = _shown(w, nums, SWING, "attack")
	_expect(out, "a blow on the staggered lord: gold, stagger_mult times the blow", up, [[str(Config.PLAYER.damage * Config.FINALE.stagger_mult), "big"]])
	# a new run is no hurt nor heal; the setting off shows none
	nums = Numbers.new()
	w = _night(DARK)
	w.player.hp = HEART
	nums.step(w)
	var fresh = _night(DARK)
	_play(fresh, 1)
	nums.step(fresh)
	_expect(out, "a new run's full hp is not told as a heal", nums.count(), 0)
	w = _night(DARK)
	slime = _still(_add(w, "slime", NEAR))
	nums = Numbers.new()
	nums.shown = false
	nums.step(w)
	up = _shown(w, nums, SWING, "attack")
	_expect(out, "with the setting off no number rises, and the struck slime's bar shows all the same", [up, nums.count(), nums.bar_shows(slime)], [[], 0, true])
	return out


## The bar over a struck enemy: none until it is hurt; once hurt, its health's share over its picture, clear of it,
## as wide as its body (within BAR_WIDTH); gone BAR_STEPS after its last hurt, or when it dies. One blow that fells
## shows none; a boss has its big bar instead.
static func _hp_bars() -> Array:
	var out := []
	var w = _night(DARK)
	var slime = _still(_add(w, "slime", NEAR))
	var nums = Numbers.new()
	nums.step(w)
	_play(w, 3)
	nums.step(w)
	_expect(out, "an unhurt slime has no bar", nums.bar_shows(slime), false)
	_shown(w, nums, SWING + 10, "attack")
	var r: Rect2 = nums.bar_rect(slime)
	_expect(out, "struck once, it has a bar", nums.bar_shows(slime), true)
	_expect(out, "the bar is as wide as its body and clear above its picture", [r.size.x, r.end.y + 1.0 <= slime.pos.y - nums.top("slime")],
		[clampf(roundf(slime.T.radius * 2.0), Numbers.BAR_WIDTH[0], Numbers.BAR_WIDTH[1]), true])
	_shown(w, nums, Numbers.BAR_STEPS - SWING - 12)
	_expect(out, "it still shows a little before BAR_STEPS", nums.bar_shows(slime), true)
	_shown(w, nums, SWING + 4)
	_expect(out, "BAR_STEPS after its last hurt the bar is gone", nums.bar_shows(slime), false)
	_shown(w, nums, SWING + 10, "attack")
	_expect(out, "its death takes the bar too", [slime.dead, nums.bar_shows(slime)], [true, false])
	w = _night(DARK)
	var bat = _planted(w, "bat", NEAR)
	nums = Numbers.new()
	nums.step(w)
	var ever := false
	for i in SWING + 10:
		_shown(w, nums, 1, "attack" if i == 0 else "")
		ever = ever or nums.bar_shows(bat)
	_expect(out, "a bat one blow fells never shows a bar", [bat.dead, ever], [true, false])
	w = _night(DARK)
	var king = _planted(w, "slime_king", Vector2(22.0, 0.0))
	nums = Numbers.new()
	nums.step(w)
	_shown(w, nums, SWING + 10, "attack")
	_expect(out, "a struck boss has its big bar, not a small one", [king.hp < king.full_hp, nums.bar_shows(king)], [true, false])
	return out


## At most Numbers.MOST numbers are up at once, however many blows land: a new one takes the oldest's place, so the
## newest always shows. The health bar's notches, a heart's worth apart, never crowd closer than HP_NOTCH.
static func _hp_cap() -> Array:
	var out := []
	var nums = Numbers.new()
	for i in Numbers.MOST * 2 + 3:
		nums.add(Vector2(100.0 + i * 20.0, 100.0), str(i), "hit")
	_expect(out, "%d numbers put up: %d show" % [Numbers.MOST * 2 + 3, Numbers.MOST], nums.count(), Numbers.MOST)
	_expect(out, "the newest are the ones that show", nums.live.filter(func(n): return n.on).map(func(n): return int(n.text)).all(func(t): return t >= Numbers.MOST + 3), true)
	var w = _night(DARK)
	nums = Numbers.new()
	nums.step(w)
	_play(w, 1)
	for i in 50:
		w.events.append({ "kind": "hit", "pos": w.player.pos + Vector2(i * 7.0, 0.0), "dir": Vector2.RIGHT, "enemy": "slime", "tier": 1, "dmg": HEART, "big": false })
	nums.step(w)
	_expect(out, "fifty blows in one step: %d numbers" % Numbers.MOST, nums.count(), Numbers.MOST)
	var many: Array = Painter.hp_notches(17 * HEART)
	var apart := true
	for i in range(1, many.size()):
		apart = apart and many[i] - many[i - 1] >= Painter.HP_NOTCH - 1.0
	_expect(out, "the health bar's notches: one each heart's worth at 100 hp; fewer, never crowded, at 340", [Painter.hp_notches(Config.PLAYER.hp), many.size() < 16, apart], [[27.0, 39.0, 51.0, 63.0], true, true])
	return out


## The heart's finale night for who (with the camp's levels meta and the upgrades picks), the night lord already in,
## the torch swallowed, the braziers unlit, no omen; nothing else comes.
static func _finale_for(who: String, meta := {}, picks := []):
	var w = World.new(1, who, "heart", meta)
	w.night = Config.REGIONS.heart.nights
	Climb.settle(w, w.night)
	w.player.pos = w.torch + Config.TERRAIN.start
	w.offer = []
	w.phase = "night"
	w._plan_night()
	w.omen = ""
	w.surges_due = []
	w.bosses_due = []
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.picks = picks.duplicate()
	w.player.hp = 1000
	var lord = w._boss("night_lord", w.torch + Vector2(0.0, -90.0))
	lord.move = ""
	lord.move_t = NEVER
	w.enemies.append(lord)
	Realm.dusk(w)
	Realm.swallow(w)
	return w


## What the torch offers on the heart's finale night (World.torchless, from its dusk until the lord falls): never what
## works only through the torch (by_torch), at dusk nor at midnight, for any keeper; the same cards come on any
## other night. The kindling filler (fuel) comes there only once the dark has fallen and the lantern is not full. A
## combined upgrade that needs the torch is not hinted there. A card that has a dark_text says it there, its text
## elsewhere. The beacon fires nothing in the dark. Every torch-side upgrade and every filler says whether it needs
## the torch, by a by_torch or a dark_text, or works there as it says (TORCH_FREE), so a new one cannot slip by.
static func _finale_offers() -> Array:
	var out := []
	var TORCH_FREE := ["warm_glow", "woodpile"] # their own words hold in the dark: the lantern's light slows, logs feed braziers
	for id in Config.UPGRADES:
		var row: Dictionary = Config.UPGRADES[id]
		if row.side == "torch":
			_expect(out, "torch upgrade %s says what it does in the finale (by_torch, dark_text or TORCH_FREE)" % id, row.get("by_torch", false) or row.has("dark_text") or TORCH_FREE.has(id), true)
		for lv in row.get("levels", []):
			if row.has("dark_text"):
				_expect(out, "every level of %s says its dark_text" % id, lv.has("dark_text") or not lv.has("text"), true)
	for id in Config.FILLERS:
		var f: Dictionary = Config.FILLERS[id]
		_expect(out, "filler %s that gives fuel says what it gives in the finale" % id, not f.has("fuel") or f.has("dark_text"), true)
	var by_torch: Array = Config.UPGRADES.keys().filter(func(id): return Config.UPGRADES[id].get("by_torch", false))
	var seen := {}
	for who in Config.CHARACTERS:
		for s in range(1, 9):
			var w = World.new(s, who, "heart")
			w.begin_at(Config.REGIONS.heart.nights, 1 + s % 3)
			_expect(out, "%s seed %d: the finale's night has no torch" % [who, s], [w.torchless(), w.phase], [true, "pick"])
			for id in w.offer:
				seen[id] = true
				if by_torch.has(id) or id == "kindling":
					out.append("%s seed %d: the finale's dusk offers %s, which needs the torch" % [who, s, id])
			w._take(w.offer[0])
			Realm.swallow(w)
			w.lantern = 0.5
			w.offer_now() # its midnight
			for id in w.offer:
				if by_torch.has(id):
					out.append("%s seed %d: the finale's midnight offers %s, which needs the torch" % [who, s, id])
			_expect(out, "%s seed %d: the finale's midnight offers a full hand" % [who, s], w.offer.size(), Config.NIGHT.offer_size)
	var n = _journey_night("heart", 4)
	_expect(out, "a night before the finale has its torch: its cards are offered", [n.torchless(), n.can_offer("ember_ring"), n.can_offer("spark"), n.can_fill("kindling")], [false, true, true, true])
	var f = _finale_for("knight")
	_expect(out, "in the finale they are not", [f.can_offer("ember_ring"), f.can_offer("spark")], [false, false])
	_expect(out, "the slow fire, the big torch, the bright fire still are: they carry over", [f.can_offer("slow_burn"), f.can_offer("big_torch"), f.can_offer("bright"), f.can_offer("big_logs")], [true, true, true, true])
	f.lantern = 1.0
	var kindling := [f.can_fill("kindling")]
	f.lantern = 0.5
	kindling.append(f.can_fill("kindling"))
	f.dark = false
	kindling.append(f.can_fill("kindling"))
	_expect(out, "kindling in the finale: not with a full lantern, yes with a low one, not before the dark", kindling, [false, true, false])
	f.dark = true
	f.picks = ["ember_ring", "warm_glow"]
	_expect(out, "a combined upgrade that needs the torch is not hinted in the finale", [f.can_combine("scorch"), n.can_combine("scorch")], [false, true])
	_expect(out, "a card with a dark_text says it in the finale, its text elsewhere", [f.card_text(World.upgrade("slow_burn", 2)), n.card_text(World.upgrade("slow_burn", 2))],
		[Config.UPGRADES.slow_burn.levels[0].dark_text, Config.UPGRADES.slow_burn.levels[0].text])
	_expect(out, "a card without one says its text in the finale", f.card_text(World.upgrade("sturdy", 1)), Config.UPGRADES.sturdy.text)
	var b = _finale_for("knight", {}, ["spark", "fire_blade", "beacon"])
	var foe = _add(b, "slime", Vector2(12.0, 0.0))
	b._beacon(foe)
	_expect(out, "the beacon fires nothing from the swallowed torch", b.sparks.size(), 0)
	return out


## What would sit idle once the torch is swallowed carries over onto the lantern and the braziers (Realm's stand-ins),
## one rule each: the torch's tank and burn make the lantern last (big_torch, slow_burn, the camp's kindling), the
## camp's banked embers make it burn at their mult early in the night, the torch's light grows the lantern's and the
## braziers' (bright) and the mage's hand lamp the lantern's, a log's bonus fuel makes a drain wave dim a brazier
## less (big_logs, the woodcutter's dry wood), fuel put on the fire fills the lantern (the kindling filler, the ember
## axe), and the camp's near wood drops logs nearer the braziers.
static func _finale_stand_ins() -> Array:
	var out := []
	var L: Dictionary = Config.FINALE.lantern
	var T: Dictionary = Config.TORCH
	var C: Dictionary = Config.CAMP
	var plain = _finale_for("knight")
	_expect(out, "a plain lantern lasts its time", Realm.lantern_time(plain), L.time)
	var cases := [
		["slow fire 2", _finale_for("knight", {}, ["slow_burn", "slow_burn"]), L.time / Config.UPGRADES.slow_burn.levels[0].burn_mult],
		["big torch 2", _finale_for("knight", {}, ["big_torch", "big_torch"]), L.time * (T.max_fuel + Config.UPGRADES.big_torch.levels[0].fuel_bonus) / T.max_fuel],
		["camp kindling 3", _finale_for("knight", { "kindling": 3 }), L.time * (1.0 + C.kindling.levels[2].value)],
	]
	for c in cases:
		_expect(out, "%s: the lantern lasts longer" % c[0], snappedf(Realm.lantern_time(c[1]), 0.001), snappedf(c[2], 0.001))
		var w = c[1]
		w.time = 20.0 # past the banked embers' seconds, before midnight
		w.player.pos = w.torch + Vector2(0.0, 40.0)
		_play(w, 60)
		_expect(out, "%s: and burns down that much slower" % c[0], snappedf(1.0 - w.lantern, 0.00001), snappedf(1.0 / c[2], 0.00001))
	var banked = _finale_for("knight", { "banked": 1 })
	banked.time = 1.0
	banked.player.pos = banked.torch + Vector2(0.0, 40.0)
	_play(banked, 60)
	_expect(out, "banked embers: early in the night the lantern burns at their mult", snappedf(1.0 - banked.lantern, 0.00001), snappedf(C.banked.levels[0].mult / L.time, 0.00001))
	banked.time = C.banked.levels[0].value + 1.0
	banked.lantern = 1.0
	_play(banked, 60)
	_expect(out, "banked embers: and at its own pace after", snappedf(1.0 - banked.lantern, 0.00001), snappedf(1.0 / L.time, 0.00001))
	var bright = _finale_for("knight", {}, ["bright", "bright"])
	var mult: float = Config.UPGRADES.bright.levels[0].light_mult
	bright.braziers[0].lit = 1.0
	_expect(out, "bright fire: the lantern's and the braziers' light grow as the torch's would",
		[snappedf(Realm.lantern_radius(bright), 0.01), snappedf(Realm.brazier_radius(bright, bright.braziers[0]), 0.01)],
		[snappedf(L.radius[1] * mult, 0.01), snappedf(Config.FINALE.brazier.ring * mult, 0.01)])
	_expect(out, "bright fire: a brazier lights as far as its grown ring", bright.in_light(bright.braziers[0].pos + Vector2(Config.FINALE.brazier.ring * mult - 1.0, 0.0)), true)
	var lamp = _finale_for("mage", { "mage": { "hand_lamp": 2 } })
	_expect(out, "hand lamp: the lantern lights half its reach further", Realm.lantern_radius(lamp), L.radius[1] + Config.CAMP_CHARACTERS.mage.hand_lamp.levels[1].value / 2.0)
	var logs = _finale_for("knight", {}, ["big_logs"])
	_expect(out, "dry logs: a drain wave dims a brazier as much less as a log feeds more", snappedf(Realm.drain_dim(logs), 0.0001), snappedf(Config.REIGN.drain.dim * T.log_fuel / (T.log_fuel + Config.UPGRADES.big_logs.log_bonus), 0.0001))
	var dry = _finale_for("woodcutter", { "woodcutter": { "dry_wood": 2 } })
	var bonus: float = Config.CHARACTERS.woodcutter.stats.log_bonus + Config.CAMP_CHARACTERS.woodcutter.dry_wood.levels[1].value
	_expect(out, "the woodcutter's dry wood too", snappedf(Realm.drain_dim(dry), 0.0001), snappedf(Config.REIGN.drain.dim * T.log_fuel / (T.log_fuel + bonus), 0.0001))
	var lord = logs.enemies.filter(func(e): return e.kind == "night_lord")[0]
	var br: Dictionary = logs.braziers[0]
	br.lit = 1.0
	logs.player.pos = br.pos + Vector2(Config.FINALE.brazier.ring + 20.0, 0.0)
	lord.move = "wave"
	lord.wave_r = 0.0
	_play(logs, roundi(2.5 / Config.STEP))
	_expect(out, "dry logs: and a wave that reaches the keeper dims it so", snappedf(br.lit, 0.0001), snappedf(1.0 - Realm.drain_dim(logs), 0.0001))
	var fill = _finale_for("knight")
	fill.lantern = 0.4
	fill._fill(Config.FILLERS.kindling)
	_expect(out, "kindling in the dark fills the lantern by its share of the torch's tank, the torch left out", [snappedf(fill.lantern, 0.001), fill.fuel], [snappedf(0.4 + Config.FILLERS.kindling.fuel / T.max_fuel, 0.001), 0.0])
	var axe = _finale_for("woodcutter", { "woodcutter": { "ember_axe": 1 } })
	axe.lantern = 0.5
	axe._damage(_add(axe, "slime", Vector2(20.0, 0.0)), 1000, axe.player.pos, true)
	_expect(out, "ember axe: an axe kill in the dark fills the lantern", [snappedf(axe.lantern, 0.001), axe.fuel], [snappedf(0.5 + Config.CAMP_CHARACTERS.woodcutter.ember_axe.levels[0].value / T.max_fuel, 0.001), 0.0])
	var near = _finale_for("knight", { "near_wood": 2 })
	var spot := Vector2(400.0, 60.0)
	var nearest: Vector2 = near.braziers[0].pos
	for b in near.braziers:
		if spot.distance_to(b.pos) < spot.distance_to(nearest):
			nearest = b.pos
	_expect(out, "near wood in the finale: toward the brazier nearest the log, the torch elsewhere", [Realm.wood_anchor(near, spot), Realm.wood_anchor(_journey_night("heart", 4), spot)], [nearest, _journey_night("heart", 4).torch])
	near.next_wood = 0.0
	_play(near, 1)
	if near.logs.is_empty():
		out.append("near wood in the finale: no log fell")
	else:
		var at: Vector2 = near.logs[-1]
		_expect(out, "near wood in the finale: the log keeps its distance from that brazier", at.distance_to(Realm.wood_anchor(near, at)) >= Config.WOOD.keep_away - 0.01, true)
	return out
