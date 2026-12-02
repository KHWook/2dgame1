## Short-lived pictures that answer what just happened in the world (world.events): pixels that fly off an enemy
## that is hit (and fire, from a blade that burns), a puff where one dies, sparks, a ring of embers and a brighter torch when it is fed, and hearts
## rising off a keeper who ate a berry, and dust where the slime king lands with a ring of debris thrown out to the
## shock's edge, and rings of smoke where a boss breaks out of the dark and where a decoy appears or breaks; and where
## the keeper's own blow lands, each character's mark (STRIKES): the sword's ring, the axe's bite with flying chips,
## the ember's pop, a spark trail behind each ember in flight and a fizzle where one flies out its range unspent.
## A struck enemy kicks up a puff of dust at its feet; a killed one bursts the way its kind dies (Looks' death, DEATHS):
## chunks that fly and bounce, goo thrown up that splats on the ground and stains it a moment, or wisps of smoke
## curling up, with a white ring popping out of it; a boss bursts three times as hard, with a ring of debris.
## Over these, waves (WAVES: rings and discs of whole pixels) and wisps (WISPS: a few pixels rising and swaying): the
## white flash of a kill and the wisp that rises off it (an ember, a bubble, a pale soul), a ring round each blow and a
## bigger one on a boss, a ring at the hand that casts and out to an ember's splash, the fed torch's ring and embers,
## a taken upgrade's two gold rings and sparkles, a ring of light for three kills at one blow (CRUSH), a log picked up,
## a dash's dust, sparks off a keeper that is hurt and its fall. Embers drag a tail of whole pixels. Everything is
## drawn in whole field pixels (src/art/pixels.gd), each list kept within its cap.
## View only (D4): it reads the world and never writes to it. It runs on simulation steps with its own seeded
## generator, so the same night always shows the same effects.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Looks := preload("res://src/art/looks.gd")
const Pixels := preload("res://src/art/pixels.gd")

## The pixels each event throws out: how many, how wide a fan around the event's direction (radians to each side),
## speed (px/s) and life (s) ranges, and the share of its speed a pixel keeps after one second.
const BURSTS := {
	"hit": { "count": 4, "fan": 0.9, "speed": [40.0, 100.0], "life": [0.12, 0.25], "keep": 0.01 },
	"kill": { "count": 10, "fan": PI, "speed": [30.0, 120.0], "life": [0.2, 0.45], "keep": 0.01 },
	"sparks": { "count": 14, "fan": 0.8, "speed": [20.0, 70.0], "life": [0.4, 0.9], "keep": 0.15 }, # rise off the fed flame
	"wave": { "count": 24, "fan": PI, "speed": [130.0, 150.0], "life": [0.3, 0.4], "keep": 0.1 }, # embers ringing out from it
	"passed": { "count": 3, "fan": 0.5, "speed": [40.0, 80.0], "life": [0.15, 0.3], "keep": 0.05 }, # a blow went through
	"shot": { "count": 5, "fan": 0.7, "speed": [20.0, 60.0], "life": [0.15, 0.3], "keep": 0.05 }, # the torch fires a spark
	"arrive": { "count": 24, "fan": PI, "speed": [40.0, 140.0], "life": [0.3, 0.7], "keep": 0.02 }, # a boss comes
	"burn": { "count": 8, "fan": 1.2, "speed": [30.0, 90.0], "life": [0.25, 0.5], "keep": 0.05 }, # a fire blade's blow
	"landed": { "count": 28, "fan": PI, "speed": [60.0, 130.0], "life": [0.25, 0.45], "keep": 0.02 }, # the slime king comes down
	"heal": { "count": 9, "fan": 1.0, "speed": [20.0, 55.0], "life": [0.4, 0.8], "keep": 0.15 }, # rise off the keeper
	# the keeper's own blows (STRIKES); "streak" draws a pixel as a short line along its flight, "fall" pulls it down (px/s²)
	"clang": { "count": 6, "fan": 0.6, "speed": [100.0, 170.0], "life": [0.07, 0.14], "keep": 0.01, "streak": true },
	"pierce": { "count": 7, "fan": 0.14, "speed": [150.0, 240.0], "life": [0.07, 0.13], "keep": 0.01, "streak": true },
	"boss_hit": { "count": 8, "fan": 0.9, "speed": [110.0, 190.0], "life": [0.08, 0.16], "keep": 0.01, "streak": true }, # a blow on a boss
	"chop": { "count": 10, "fan": 1.1, "speed": [50.0, 120.0], "life": [0.3, 0.5], "keep": 0.05, "fall": 300.0, "chip": true },
	"pick": { "count": 5, "fan": 1.2, "speed": [25.0, 55.0], "life": [0.2, 0.35], "keep": 0.05, "fall": 160.0, "chip": true }, # bark off a log picked up
	"kick": { "count": 6, "fan": 0.7, "speed": [20.0, 50.0], "life": [0.18, 0.3], "keep": 0.05, "rise": 30.0, "fade": true }, # dust off a dash's start
	"ouch": { "count": 7, "fan": PI, "speed": [40.0, 90.0], "life": [0.12, 0.24], "keep": 0.02, "streak": true }, # off a keeper that is hurt
	"ground": { "count": 8, "fan": PI, "speed": [30.0, 70.0], "life": [0.2, 0.35], "keep": 0.05, "fall": 200.0 }, # chips and dirt off a chop's landing
	"pop": { "count": 8, "fan": PI, "speed": [40.0, 90.0], "life": [0.12, 0.25], "keep": 0.02 },
	"fizzle": { "count": 3, "fan": 0.6, "speed": [8.0, 20.0], "life": [0.3, 0.5], "keep": 0.3 }, # smoke rising off a spent ember
	"cast": { "count": 4, "fan": 0.45, "speed": [40.0, 90.0], "life": [0.08, 0.16], "keep": 0.02 }, # out of the mage's hand
	"cast_fan": { "count": 9, "fan": 0.85, "speed": [50.0, 100.0], "life": [0.1, 0.2], "keep": 0.02 }, # three at once
	"trail": { "count": 1, "fan": 0.7, "speed": [10.0, 30.0], "life": [0.08, 0.18], "keep": 0.05 }, # shed by an ember in flight
	# a struck enemy's feet; "fade" thins a pixel out over its life, "rise" lifts it (px/s², against fall)
	"dust": { "count": 3, "fan": 0.9, "speed": [14.0, 34.0], "life": [0.16, 0.28], "keep": 0.05, "rise": 30.0, "fade": true },
	# how a kill bursts (DEATHS); "bounce" lets a piece hop off the ground under where it burst, "stain" leaves a drop
	# where it lands, "size" is how big it starts (pixels square, to half its life)
	"chunks": { "count": 6, "fan": 1.4, "speed": [45.0, 95.0], "life": [0.45, 0.7], "keep": 0.35, "fall": 320.0, "bounce": true, "size": 3.0 },
	"goo": { "count": 8, "fan": 1.2, "speed": [50.0, 110.0], "life": [0.3, 0.5], "keep": 0.3, "fall": 380.0, "stain": true },
	"smoke": { "count": 8, "fan": PI, "speed": [8.0, 26.0], "life": [0.5, 0.9], "keep": 0.2, "rise": 45.0, "fade": true },
}
## How a killed enemy bursts, by its Looks death: the burst, which way it is thrown (up, or the blow's way), its
## colours (PALETTE keys added to the kind's own bits), a ring (RINGS) if any, and the wisp that rises off it (its
## head and tail keys; none: the kind's own two first colours).
const DEATHS := {
	"chunks": { "burst": "chunks", "up": true, "keys": ["k"], "ring": "", "wisp": ["F", "x"] }, # an ember rises off it
	"goo": { "burst": "goo", "up": true, "keys": [], "ring": "", "wisp": [] }, # a bubble of its own colour
	"smoke": { "burst": "smoke", "up": true, "keys": ["K", "z", "X"], "ring": "wisp", "wisp": ["7", "8"] }, # a pale soul
}
const BOSS_POP := 3 # a boss's death bursts this many times over
const BOSS_DEBRIS := 34.0 # pixels out its ring of debris goes
const POP_RING := 5.0 # pixels past the enemy's radius the white ring of a kill ends at
const STAIN_LIFE := 0.9 # seconds a drop of goo stays on the ground
const BOUNCE := [0.35, 0.6] # what a bouncing piece keeps of its speed up and along at a hop
const DUST_FOOT := 0.7 # the dust leaves this share of the enemy's radius under its middle
## A crowd killed (or struck) at once by the rings: past this many kills in one step the rest burst only the plain way
## (the kill's pixels and puff), and past this many hits the rest kick up no dust, so a late night costs no more to
## show than a busy one.
const DEATHS_A_STEP := 4
## Where one of the keeper's own blows lands, per character: a picture played frame by frame (steps per frame) and
## a burst of BURSTS in colours (PALETTE keys). A blade's blow is a hit told while its swing lands (blow()), an ember's
## where it touched (the embers are followed from step to step: _follow); FIZZLE plays where an ember ran out of range.
const STRIKES := {
	"knight": { "frames": ["clang_a", "clang_b"], "steps": 3, "burst": "clang", "colours": ["W", "a", "A"], "wave": "hit" },
	"woodcutter": { "frames": ["chop_a", "chop_b"], "steps": 4, "burst": "chop", "colours": ["o", "O", "y", "A", "M"], "wave": "hit" },
	"mage": { "frames": ["pop_a", "pop_b", "pop_c"], "steps": 3, "burst": "pop", "colours": ["f", "F", "x"], "wave": "shock" },
}
## The sword combo's thrust (Config.COMBO turn 0) lands as the sword's blow does, but its sparks fly on through the
## enemy in a narrow spray along the stab ("pierce"), where a cut's fan out (clang).
const THRUST_STRIKE := { "frames": ["clang_a", "clang_b"], "steps": 3, "burst": "pierce", "colours": ["W", "a", "A"], "wave": "hit" }
const FIZZLE := { "frames": ["fizzle_a", "fizzle_b", "fizzle_c"], "steps": 4, "burst": "fizzle", "colours": ["K", "z", "X"] }
const TRAIL := ["F", "x", "X"] # an ember's sparks; one more each step while it flies in the light, where it burns harder
const MUZZLE := 5.0 # pixels ahead of the mage the cast's sparks leave from
const STREAK := 0.03 # seconds of flight a streaking pixel is drawn long
const CHIP_TURN := 3 # steps a tumbling chip of wood lies one way before it turns
## PALETTE keys of flying pixels that are not an enemy's own (those are in looks.gd).
const FIRE := ["f", "F", "x"]
const HEAL := ["i", "W", "I"]
const DUST := ["m", "M", "c"] # thrown up off the ground
const SPIT := Color("#9be8ff") # a spitter's blob, and the line it will fly (painter.gd)
const SPIT_DARK := Color("#3f8fd0")
const SPLAT := [SPIT, SPIT_DARK, Color.WHITE] # a blob, burst
const HEAD := Vector2(0.0, -8.0) # from the keeper's position
const BIG_UNTIL := 0.5 # a flying pixel is 2x2 for this share of its life, then 1x1
const POOF := ["poof_a", "poof_b", "poof_c", "poof_d"]
const POOF_STEPS := 4 # simulation steps per poof frame
const POOF_ANCHOR := Vector2(8.0, 9.0)
const FLAME_MOUTH := Vector2(0.0, -6.0) # sparks leave from here, measured from the torch position
const FLARE_TIME := 0.5 # seconds the fed torch burns brighter
## The most flying pixels and puffs on screen at once. A crowd mown down by the ember ring throws out hundreds a
## second; past these the oldest go first, so a big fight costs no more to show than a busy one.
const MAX_BITS := 320
const MAX_POOFS := 40
const MAX_RINGS := 12
const MAX_FLASHES := 24
const MAX_STAINS := 32
## Rings thrown out from a spot: debris chunks out to a landing's shock (its "landed" event's shock: as far as it
## hurt), or smoke puffs round a boss breaking in or a decoy. kind -> [steps it lasts, pieces round it, radius it
## ends at (0: the event's shock)].
## A burst: an ember bursting on the enemy it stopped in, out to its "burst" event's radius (World.in_splash: what
## the ring is seen to cover, it burns).
## Dust: a chop coming down, out to the edge of the round it strikes (world.chop_radius(), about world.chop_centre()).
## Pop: the white ring a kill throws out, drawn as a line round to the enemy's radius and POP_RING more.
const RINGS := { "debris": [18, 16, 0.0], "smoke": [16, 6, 14.0], "wisp": [16, 4, 8.0], "burst": [12, 14, 0.0], "dust": [14, 14, 0.0], "pop": [7, 0, 0.0] }
const DEBRIS := ["m", "M", "t", "T", "c"]
const DEBRIS_HOP := 3.0 # pixels a chunk rises on its way out
## Waves: rings and discs of whole pixels (src/art/pixels.gd) that answer a moment: kind -> [steps it lasts, PALETTE
## keys from its start to its end, pixels thick, "ring" or "disc"]. Each goes out from a start radius to an end radius
## (wave()), fast at first, and fades.
##   hit: round a blade's or an axe's blow; boss_hit: bigger, on a boss; shock: an ember bursting, out to its splash;
##   muzzle: where an ember leaves the hand; flash: the white of a kill, the size of the body, for its first steps;
##   fed: the fed torch's flare; took: a keeper taking an upgrade (two, one after the other); crush: three or more of
##   the keeper's own kills at once (CRUSH), in place of the shake it once had; fell: the keeper falling; pick: a log
##   picked up.
const WAVES := {
	"hit": [6, ["W", "a", "A"], 1, "ring"], "boss_hit": [9, ["W", "f", "F", "x"], 2, "ring"],
	"shock": [8, ["f", "F", "x", "X"], 1, "ring"], "muzzle": [4, ["W", "f", "F"], 1, "ring"],
	"flash": [3, ["W", "W", "a"], 1, "disc"], "fed": [14, ["f", "F", "x", "X"], 1, "ring"],
	"took": [16, ["W", "Y", "F"], 1, "ring"], "crush": [12, ["W", "Y", "F"], 2, "ring"],
	"fell": [16, ["W", "a", "A"], 1, "ring"], "pick": [6, ["y", "o"], 1, "ring"],
}
const CRUSH := 3 # the keeper's own kills in one step that throw the crush wave
const CRUSH_RING := 20.0 # pixels out the crush wave goes
const FED_RING := 18.0 # and the fed torch's
const TOOK_RING := 16.0 # and a taken upgrade's first ring (its second goes 4 less)
const HIT_RING := 7.0 # and a blow's
const HANDS := Vector2(0.0, -9.0) # from the keeper's position: where it takes a log up
const TOOK_AGAIN := 5 # steps after the first the second ring of a taken upgrade starts
const MAX_WAVES := 16
## Wisps: a few pixels that rise off what happened, swaying a pixel side to side, and wink out: an ember off a kill
## (a soul off a shade, a bubble off a slime: DEATHS' wisp), embers off the fed torch, sparkles round a keeper who
## took an upgrade, the keeper's own spark as it falls. kind -> [how many, how far round the spot they start (px),
## rise (px/s), life (s), PALETTE keys: head, tail].
const WISPS := {
	"kill": [1, 2.0, 22.0, 0.8, []], "boss": [4, 10.0, 26.0, 1.1, []],
	"fed": [5, 5.0, 30.0, 0.9, ["f", "x"]], "took": [8, 9.0, 24.0, 1.0, ["Y", "W"]],
	"crush": [4, 8.0, 26.0, 0.8, ["W", "Y"]], "fell": [1, 0.0, 14.0, 1.6, ["W", "l"]],
}
const WISP_SWAY := [1.0, 9.0] # pixels to each side, radians a second
const MAX_WISPS := 24
## The tail an ember drags: its last TRAIL_POINTS places, drawn as whole pixels from its head (TRAIL_LINE's first key)
## back to its tail (the last).
const TRAIL_POINTS := 4
const TRAIL_LINE := ["f", "F", "F", "x", "x", "X"]

var rng # its own generator, so effects never draw from world.rng
var bits: Array = [] # flying pixels: { pos, vel, keep, age, life, colour }
var poofs: Array = [] # { pos, age in steps }
var rings: Array = [] # { pos, age in steps, kind (RINGS), radius it ends at }
var flashes: Array = [] # a blow's mark or a fizzle: { pos, age in steps, kind ("strike"/"fizzle"), frames, steps }
var stains: Array = [] # drops of goo on the ground: { pos, age (s), colour }
var _flying: Array = [] # the embers in flight after the last step: [bolt, enemies it had hit, where it was]
var flare := 0.0 # 1 the moment the torch is fed, fading to 0: how much brighter it burns
var view: Rect2 = Config.FIELD # set by the painter: the field's rect the view shows in the world, where a boss breaking in is shown
var _was_t := -1.0 # the keeper's attack_t after the last step: a chop lands on the step it passes attack_hit_at
var waves: Array = [] # { pos, age in steps (below 0: not started yet), kind (WAVES), from, to: radii }
var wisps: Array = [] # { pos, age (s), life, rise, head, tail: colours, phase: of its sway }
var trails: Array = [] # [bolt, its last places, newest first] for each ember in flight
var dead_steps := 0 # steps the keeper has been down (Motion's fall), 0 while it stands
var _was := {} # the keeper on the last step: hp, held, dash_t, dead


func _init(seed_value: int) -> void:
	rng = SimRng.new(seed_value)


## Call once after each world.step(): start what the step's events ask for, and move what is already showing.
func step(w) -> void:
	var cast := false
	var deaths := 0
	var dusts := 0
	var own: Array = [] # where the keeper's own blows killed this step (CRUSH)
	for ev in w.events:
		if ev.kind == "cast":
			cast = true
		if (ev.kind == "hit" or ev.kind == "kill") and Config.ENEMY_TYPES[ev.enemy].get("boss", false) and ev.has("dir"):
			_burst(BURSTS.boss_hit, ev.pos, ev.dir, _keys(["W", "f", "F"])) # a boss struck: bigger sparks and a ring
			wave("boss_hit", ev.pos, 3.0, Config.ENEMY_TYPES[ev.enemy].radius + 4.0)
		if (ev.kind == "hit" or ev.kind == "kill") and blow(w, ev):
			_strike(THRUST_STRIKE if _thrusting(w) else STRIKES.get(w.character, STRIKES.knight), ev.pos, ev.dir)
			if ev.kind == "kill":
				own.append(ev.pos)
		elif (ev.kind == "hit" or ev.kind == "kill") and cast and _point_blank(w, ev):
			_strike(STRIKES.get(w.character, STRIKES.knight), ev.pos - ev.dir * Config.ENEMY_TYPES[ev.enemy].radius, ev.dir)
		match ev.kind:
			"cast":
				var fan: bool = w.bolts.filter(func(x): return not _flying.any(func(f): return is_same(f[0], x))).size() >= 3
				_burst(BURSTS.cast_fan if fan else BURSTS.cast, ev.pos + w.player.face * MUZZLE, w.player.face, _keys(FIRE))
				wave("muzzle", ev.pos + w.player.face * MUZZLE, 1.0, 4.0)
			"hit", "passed":
				_burst(BURSTS[ev.kind], ev.pos, ev.dir, Looks.bit_colours(ev.enemy, ev.tier))
				if ev.kind == "hit" and not Looks.enemy(ev.enemy).flies and dusts < DEATHS_A_STEP:
					dusts += 1
					_burst(BURSTS.dust, ev.pos + Vector2(0.0, Config.ENEMY_TYPES[ev.enemy].radius * DUST_FOOT), ev.dir, _keys(DUST))
				if ev.kind == "hit" and _burning(w):
					_burst(BURSTS.burn, ev.pos, ev.dir, _keys(FIRE))
			"kill", "banished":
				if ev.kind == "kill" and _burning(w):
					_burst(BURSTS.burn, ev.pos, ev.dir, _keys(FIRE))
				_burst(BURSTS.kill, ev.pos, ev.dir, Looks.bit_colours(ev.enemy, ev.tier))
				poofs.append({ "pos": ev.pos, "age": 0 })
				if ev.kind == "kill" and (deaths < DEATHS_A_STEP or Config.ENEMY_TYPES[ev.enemy].get("boss", false)):
					_death(ev)
				deaths += 1
			"fed":
				_burst(BURSTS.sparks, ev.pos + FLAME_MOUTH, Vector2.UP, _keys(FIRE))
				_burst(BURSTS.wave, ev.pos, Vector2.UP, _keys(FIRE))
				wave("fed", ev.pos + FLAME_MOUTH, 4.0, FED_RING)
				_wisps("fed", ev.pos + FLAME_MOUTH)
				flare = 1.0
			"took": # an upgrade taken: two gold rings out from the keeper's feet, sparkles rising round it
				wave("took", w.player.pos, 3.0, TOOK_RING)
				wave("took", w.player.pos, 2.0, TOOK_RING - 4.0, -TOOK_AGAIN)
				_wisps("took", w.player.pos + HEAD * 0.5)
			"blink": # the mage blinks: a flash and a ring of embers where it was, a ring where it stands now
				wave("flash", ev.from + HEAD * 0.5, 2.0, 7.0)
				_burst(BURSTS.kill, ev.from + HEAD * 0.5, Vector2.UP, _keys(FIRE))
				wave("muzzle", ev.to + HEAD * 0.5, 9.0, 2.0)
			"shot":
				_burst(BURSTS.shot, ev.pos, Vector2.UP, _keys(FIRE))
			"boss":
				var at: Vector2 = ev.pos.clamp(view.position, view.end) # where it breaks in: on screen
				_burst(BURSTS.arrive, at, Vector2.UP, Looks.bit_colours(ev.enemy, 1))
				poofs.append({ "pos": at, "age": 0 })
				_ring("smoke", at)
			"decoy", "faded": # a decoy of a boss appears, or breaks into smoke
				_burst(BURSTS.kill, ev.pos, Vector2.UP, Looks.bit_colours(ev.enemy, 1))
				poofs.append({ "pos": ev.pos, "age": 0 })
				_ring("wisp", ev.pos)
			"landed":
				_burst(BURSTS.landed, ev.pos, Vector2.UP, _keys(DUST) + Looks.bit_colours(ev.enemy, 1))
				poofs.append({ "pos": ev.pos, "age": 0 })
				_ring("debris", ev.pos, ev.get("shock", 0.0))
			"healed":
				_burst(BURSTS.heal, ev.pos + HEAD, Vector2.UP, _keys(HEAL))
			"revived": # the camp's second wind: the keeper gets up, hearts rising over it (the throw back is its own "wave")
				_burst(BURSTS.heal, ev.pos + HEAD, Vector2.UP, _keys(HEAL))
				_burst(BURSTS.heal, ev.pos, Vector2.UP, _keys(HEAL))
			"warded": # a camp ward (the knight's) or log guard (the woodcutter's) turned a hit aside: a puff round it and a glint over its head
				_ring("wisp", ev.pos)
				_burst(BURSTS.heal, ev.pos + HEAD, Vector2.UP, _keys(HEAL))
			"burst":
				_ring("burst", ev.pos, ev.radius)
				wave("shock", ev.pos, 2.0, ev.radius + 2.0)
			"wave":
				_ring(ev.ring, ev.pos, ev.radius)
			"burned":
				_burst(BURSTS.kill, ev.pos, Vector2.UP, Looks.bit_colours(ev.enemy, ev.tier))
				_burst(BURSTS.sparks, w.torch + FLAME_MOUTH, Vector2.UP, _keys(FIRE))
				poofs.append({ "pos": ev.pos, "age": 0 })
			"splat":
				_burst(BURSTS.pop, ev.pos, Vector2.UP, SPLAT)
	_follow(w)
	if own.size() >= CRUSH: # three or more at one blow: a ring of light out from the middle of them
		var mid := Vector2.ZERO
		for at in own:
			mid += at / own.size()
		wave("crush", mid, 4.0, CRUSH_RING)
		_wisps("crush", mid)
	_keeper(w)
	if landed(w, _was_t):
		var at: Vector2 = w.chop_centre(w.player.pos, w.player.face)
		_ring("dust", at, w.chop_radius())
		_burst(BURSTS.ground, at, Vector2.UP, _keys(STRIKES.woodcutter.colours + DUST))
	_was_t = w.player.attack_t
	if bits.size() > MAX_BITS:
		bits = bits.slice(bits.size() - MAX_BITS)
	if poofs.size() > MAX_POOFS:
		poofs = poofs.slice(poofs.size() - MAX_POOFS)
	if rings.size() > MAX_RINGS:
		rings = rings.slice(rings.size() - MAX_RINGS)
	var kept := 0
	for b in bits:
		b.pos += b.vel * Config.STEP
		b.vel *= pow(b.keep, Config.STEP)
		b.vel.y += b.fall * Config.STEP
		b.age += Config.STEP
		if b.floor != INF and b.pos.y > b.floor and b.vel.y > 0.0: # a piece hits the ground and hops
			b.pos.y = b.floor
			b.vel = Vector2(b.vel.x * BOUNCE[1], -b.vel.y * BOUNCE[0])
		if b.age < b.life:
			bits[kept] = b
			kept += 1
		elif b.stain:
			stains.append({ "pos": b.pos.round(), "age": 0.0, "colour": b.colour })
	bits.resize(kept)
	if stains.size() > MAX_STAINS:
		stains = stains.slice(stains.size() - MAX_STAINS)
	kept = 0
	for st in stains:
		st.age += Config.STEP
		if st.age < STAIN_LIFE:
			stains[kept] = st
			kept += 1
	stains.resize(kept)
	if flashes.size() > MAX_FLASHES:
		flashes = flashes.slice(flashes.size() - MAX_FLASHES)
	kept = 0
	for f in flashes:
		f.age += 1
		if f.age < f.frames.size() * f.steps:
			flashes[kept] = f
			kept += 1
	flashes.resize(kept)
	kept = 0
	for p in poofs:
		p.age += 1
		if p.age < POOF.size() * POOF_STEPS:
			poofs[kept] = p
			kept += 1
	poofs.resize(kept)
	kept = 0
	for r in rings:
		r.age += 1
		if r.age < RINGS[r.kind][0]:
			rings[kept] = r
			kept += 1
	rings.resize(kept)
	if waves.size() > MAX_WAVES:
		waves = waves.slice(waves.size() - MAX_WAVES)
	kept = 0
	for v in waves:
		v.age += 1
		if v.age < WAVES[v.kind][0]:
			waves[kept] = v
			kept += 1
	waves.resize(kept)
	if wisps.size() > MAX_WISPS:
		wisps = wisps.slice(wisps.size() - MAX_WISPS)
	kept = 0
	for s in wisps:
		s.age += Config.STEP
		s.pos.y -= s.rise * Config.STEP
		if s.age < s.life:
			wisps[kept] = s
			kept += 1
	wisps.resize(kept)
	flare = maxf(0.0, flare - Config.STEP / FLARE_TIME)


## What the keeper itself did on the step that no event tells: hurt (sparks off it), a log picked up (bark and a
## ring at its hands), a dash begun (dust kicked up behind), down (a ring and its spark rising; dead_steps counts on).
func _keeper(w) -> void:
	var p = w.player
	if not _was.is_empty():
		if p.hp < _was.hp and not p.dead:
			_burst(BURSTS.ouch, p.pos + HEAD * 0.5, Vector2.UP, _keys(["W", "i", "I"]))
		if p.held > _was.held:
			var hands: Vector2 = p.pos + HANDS
			_burst(BURSTS.pick, hands, Vector2.UP, _keys(["o", "O", "y"]))
			wave("pick", hands, 2.0, 6.0)
		if p.dash_t > 0.0 and _was.dash_t <= 0.0:
			_burst(BURSTS.kick, p.pos + Vector2(0.0, 4.0), -p.dash_dir, _keys(DUST))
		if p.dead and not _was.dead:
			wave("fell", p.pos, 3.0, 14.0)
			_wisps("fell", p.pos + HEAD * 0.5)
			_burst(BURSTS.kick, p.pos + Vector2(0.0, 3.0), Vector2.UP, _keys(DUST))
	dead_steps = dead_steps + 1 if p.dead else 0
	_was = { "hp": p.hp, "held": p.held, "dash_t": p.dash_t, "dead": p.dead }


## Starts a wave (WAVES) about at, going out from radius from to radius to; it starts after -age steps if age < 0.
func wave(kind: String, at: Vector2, from: float, to: float, age := 0) -> void:
	waves.append({ "pos": at, "age": age, "kind": kind, "from": from, "to": to })


## How far out a wave is at its age: fast at first, ending at its to.
static func wave_radius(v: Dictionary) -> float:
	var k := clampf(float(v.age) / maxi(1, WAVES[v.kind][0] - 1), 0.0, 1.0)
	return lerpf(v.from, v.to, 1.0 - (1.0 - k) * (1.0 - k))


## Starts WISPS[kind] about at; colours: [head, tail], or the kind's own (WISPS' keys).
func _wisps(kind: String, at: Vector2, colours: Array = []) -> void:
	var W: Array = WISPS[kind]
	var cs: Array = colours if not colours.is_empty() else _keys(W[4])
	for i in W[0]:
		var off := Vector2(rng.range_f(-W[1], W[1]), rng.range_f(-W[1], W[1]) * 0.5)
		wisps.append({ "pos": at + off, "age": rng.range_f(0.0, 0.15) * float(i), "life": W[3] * rng.range_f(0.8, 1.1),
			"rise": W[2] * rng.range_f(0.8, 1.2), "head": cs[0], "tail": cs[mini(1, cs.size() - 1)], "phase": rng.range_f(0.0, TAU) })


## Whether a hit (or kill) told this step is the keeper's own blade landing: it swings a weapon, the blow is landing
## now (attack_hit_at to attack_hit_until) and what was struck is in the blow (world.in_blow). Thorns or the torch's
## sparks that happen to strike during a swing count too; it only chooses a picture.
static func blow(w, ev) -> bool:
	if Looks.character(w.character).weapon == "" or w.player.attack_t < 0.0:
		return false
	var t: float = w.player.attack_t
	if t < w.stat("attack_hit_at") - Config.STEP or t > w.stat("attack_hit_until") + Config.STEP:
		return false
	return w.in_blow(ev.pos, Config.ENEMY_TYPES[ev.enemy].radius + 2.0)


## Whether a chop came down on the last step (it was at was before it): the keeper chops (a spin goes round
## instead) and its attack passed attack_hit_at, whether or not anything was there to strike.
static func landed(w, was: float) -> bool:
	if w.stats.attack != "chop" or w.player.spin or w.player.dead:
		return false
	var hit_at: float = w.stat("attack_hit_at")
	return w.player.attack_t >= hit_at and was < hit_at


## A hit on the step an ember was cast, close enough for that ember to have reached it already: an ember that burns
## what it touches on its first step and stops is gone before _follow() ever sees it fly.
func _point_blank(w, ev) -> bool:
	if not w.stats.has("bolt"):
		return false
	var B: Dictionary = w.stats.bolt
	return ev.pos.distance_to(w.player.pos) <= B.speed * Config.STEP + w.bolt_radius() + Config.ENEMY_TYPES[ev.enemy].radius + 1.0


## The embers from step to step: one that touched another enemy pops where it touched it (the point of the stretch it
## flew closest to that enemy, inside its radius, as world.in_bolt() hits); one gone without touching anything flew
## its whole range (world._bolts() stops it exactly there) and fizzles where it ended. Each ember in flight sheds sparks
## and drags a tail of its last TRAIL_POINTS places.
func _follow(w) -> void:
	for f in _flying:
		var b: Dictionary = f[0]
		var gone: bool = not w.bolts.any(func(x): return is_same(x, b))
		if b.hit.size() > f[1]:
			for e in b.hit.slice(f[1]):
				var touch: Vector2 = Geometry2D.get_closest_point_to_segment(e.pos, f[2], b.pos)
				_strike(STRIKES.mage, touch, b.dir)
		elif gone and b.left <= 0.0:
			_strike(FIZZLE, b.pos, Vector2.UP)
	for b in w.bolts:
		for i in 2 if w.in_light(b.pos) else 1:
			_burst(BURSTS.trail, b.pos - b.dir * 2.0, -b.dir, _keys(TRAIL))
	var was := trails
	trails = []
	for b in w.bolts:
		var places := [b.pos]
		for t in was:
			if is_same(t[0], b):
				places.append_array(t[1].slice(0, TRAIL_POINTS - 1))
				break
		trails.append([b, places])
	_flying = w.bolts.map(func(b): return [b, b.hit.size(), b.pos])


## A kill bursts the way its kind dies (Looks' death, DEATHS): a white flash the size of its body, a white ring popping
## out, its pieces, and a wisp rising off it (an ember, a bubble of its colour, a pale soul); a boss three times over,
## with a ring of debris round it and wisps.
func _death(ev: Dictionary) -> void:
	var d: Dictionary = DEATHS[Looks.enemy(ev.enemy).death]
	var T: Dictionary = Config.ENEMY_TYPES[ev.enemy]
	var boss: bool = T.get("boss", false)
	var own: Array = Looks.bit_colours(ev.enemy, ev.tier)
	var colours: Array = own + _keys(d.keys)
	var b: Dictionary = BURSTS[d.burst]
	var dir: Vector2 = Vector2.UP if d.up else ev.get("dir", Vector2.UP)
	for i in BOSS_POP if boss else 1:
		_burst(b, ev.pos, dir, colours, ev.pos.y + T.radius * DUST_FOOT)
	if d.ring != "":
		_ring(d.ring, ev.pos)
	_ring("pop", ev.pos, T.radius + POP_RING * (2.0 if boss else 1.0))
	var flash := maxf(2.0, roundf(T.radius * 0.7))
	wave("flash", ev.pos, flash, flash)
	var wisp: Array = _keys(d.wisp) if not d.wisp.is_empty() else [own[0], own[mini(1, own.size() - 1)]]
	_wisps("boss" if boss else "kill", ev.pos + Vector2(0.0, -T.radius * 0.5), wisp)
	if boss:
		_burst(BURSTS.kill, ev.pos, Vector2.UP, colours)
		_burst(BURSTS.kill, ev.pos, Vector2.UP, _keys(DUST))
		_ring("debris", ev.pos, BOSS_DEBRIS)
		_ring("smoke", ev.pos)


## The keeper's own blow lands at: its mark (STRIKES), its burst thrown along the blow, and its wave.
func _strike(s: Dictionary, at: Vector2, dir: Vector2) -> void:
	flashes.append({ "pos": at, "age": 0, "kind": "fizzle" if s == FIZZLE else "strike", "frames": s.frames, "steps": s.steps })
	_burst(BURSTS[s.burst], at, dir, _keys(s.colours))
	if s.has("wave"):
		wave(s.wave, at, 2.0, HIT_RING)


## Whether the keeper's swing under way is the combo's thrust (as the painter draws it: a spin still sweeps round).
static func _thrusting(w) -> bool:
	return w.stats.attack == "swing" and w.combo_blow().turn == 0 and not w.player.spin


## True while a blow does the fire blade's extra damage: it is held and the keeper stands in the light, as
## world.melee() decides it.
func _burning(w) -> bool:
	return w.mod("lit_damage", 0) > 0 and w.in_light(w.player.pos)


## Everything in whole field pixels (src/art/pixels.gd): what stays on the ground, the rings, the waves, the embers'
## tails, the puffs and marks, the flying pixels (a streak as a line from its bright head to the burst's colour; a chip
## of wood tumbling, two pixels long, turning every CHIP_TURN steps), and the wisps on top.
func paint(c: CanvasItem) -> void:
	for st in stains:
		var k: float = st.age / STAIN_LIFE
		c.draw_rect(Rect2(st.pos - Vector2(1.0, 0.0), Vector2(2.0, 1.0)), Color(st.colour, 0.8 * (1.0 - k * k)))
	for r in rings:
		_paint_ring(c, r)
	for v in waves:
		_paint_wave(c, v)
	var tail := _keys(TRAIL_LINE)
	for t in trails:
		for i in t[1].size() - 1:
			var from: Vector2 = t[1][i]
			var to: Vector2 = t[1][i + 1]
			Pixels.line(c, from, to, tail.slice(i * 2, i * 2 + 2) if i * 2 < tail.size() else [tail[-1]])
	for p in poofs:
		c.draw_texture(Sprites.texture(POOF[p.age / POOF_STEPS]), (p.pos - POOF_ANCHOR).round())
	for f in flashes:
		var tex := Sprites.texture(f.frames[mini(f.frames.size() - 1, f.age / f.steps)])
		c.draw_texture(tex, (f.pos - tex.get_size() / 2.0).round())
	var white: Color = Sprites.PALETTE["W"]
	for b in bits:
		if b.streak:
			Pixels.line(c, b.pos, b.pos - b.vel * STREAK, [white if b.age < b.life * 0.5 else b.colour, b.colour])
			continue
		var colour: Color = b.colour
		if b.fade:
			colour.a = 1.0 - b.age / b.life
		if b.chip:
			var turn: bool = (int(b.age / Config.STEP) / CHIP_TURN) % 2 == 0
			c.draw_rect(Rect2(b.pos.round(), Vector2(2.0, 1.0) if turn else Vector2(1.0, 2.0)), colour)
			continue
		var size: float = b.size if b.age < b.life * BIG_UNTIL else maxf(1.0, b.size - 1.0)
		c.draw_rect(Rect2((b.pos - Vector2(size, size) / 2.0).round(), Vector2(size, size)), colour)
	for s in wisps:
		var k: float = s.age / s.life
		var sway := roundf(sin(s.phase + s.age * WISP_SWAY[1]) * WISP_SWAY[0])
		var at: Vector2 = (s.pos + Vector2(sway, 0.0)).round()
		var head := Color(s.head, 1.0 - k * k)
		var size := 2.0 if k < 0.45 else 1.0
		c.draw_rect(Rect2(at, Vector2(size, size)), head)
		c.draw_rect(Rect2(at + Vector2(0.0, size + 1.0), Vector2.ONE), Color(s.tail, 0.8 * (1.0 - k)))
		if k < 0.6:
			c.draw_rect(Rect2(at + Vector2(-sway, size + 3.0), Vector2.ONE), Color(s.tail, 0.45 * (1.0 - k)))


## A wave (WAVES) at its age: a ring or a disc of whole pixels, its colour going through its keys, fading.
func _paint_wave(c: CanvasItem, v: Dictionary) -> void:
	if v.age < 0:
		return
	var W: Array = WAVES[v.kind]
	var k: float = float(v.age) / W[0]
	var key: String = W[1][mini(W[1].size() - 1, int(k * W[1].size()))]
	var colour := Color(Sprites.PALETTE[key], 1.0 - k * k)
	var r := wave_radius(v)
	if W[3] == "disc":
		Pixels.disc(c, v.pos, r, colour)
	else:
		Pixels.ring(c, v.pos, r, colour, W[2] if k < 0.5 else 1)


func _ring(kind: String, at: Vector2, shock := 0.0) -> void:
	var to: float = RINGS[kind][2] if RINGS[kind][2] > 0.0 else shock
	rings.append({ "pos": at, "age": 0, "kind": kind, "radius": to })


## How far out a ring's pieces are at its age: fast at first, ending at its radius (a landing's: the shock).
static func ring_radius(r: Dictionary) -> float:
	var k := clampf(float(r.age) / (RINGS[r.kind][0] - 1), 0.0, 1.0)
	return r.radius * (1.0 - (1.0 - k) * (1.0 - k))


func _paint_ring(c: CanvasItem, r: Dictionary) -> void:
	var life: int = RINGS[r.kind][0]
	var n: int = RINGS[r.kind][1]
	var k := float(r.age) / life
	var out := ring_radius(r)
	if r.kind == "pop": # a white ring out to the radius, thinning to nothing
		Pixels.ring(c, r.pos, maxf(1.0, out), Color(1.0, 1.0, 1.0, 0.9 * (1.0 - k)), 2 if k < 0.4 else 1)
		return
	for i in n:
		var a := TAU * (i + 0.37 * (i % 3)) / n
		var at: Vector2 = r.pos + Vector2.from_angle(a) * out
		if r.kind == "burst": # tongues of fire, white-hot at first, cooling as they reach the edge
			var size := 2.0 if k < 0.5 else 1.0
			var colour: Color = Sprites.PALETTE[FIRE[mini(FIRE.size() - 1, int(k * FIRE.size() + (i % 2) * 0.5))]]
			c.draw_rect(Rect2((at - Vector2(size, size) / 2.0).round(), Vector2(size, size)), Color(colour, 1.0 - k * k))
		elif r.kind == "dust": # dirt thrown out along the ground to the round's edge, thinning as it settles
			var size := 2.0 if k < 0.4 and i % 2 == 0 else 1.0
			var colour: Color = Sprites.PALETTE[DUST[i % DUST.size()]]
			var half := Vector2(size, size) / 2.0
			c.draw_rect(Rect2((at - Vector2.from_angle(a) * half.x - half).round(), Vector2(size, size)), Color(colour, 1.0 - k * k))
		elif r.kind == "debris":
			var size := 2.0 if k < 0.5 and i % 2 == 0 else 1.0
			var colour: Color = Sprites.PALETTE[DEBRIS[i % DEBRIS.size()]]
			at.y -= sin(k * PI) * DEBRIS_HOP
			c.draw_rect(Rect2((at - Vector2(size, size) / 2.0).round(), Vector2(size, size)), Color(colour, 1.0 - k * k))
		else:
			var frame: int = mini(POOF.size() - 1, r.age * POOF.size() / life)
			c.draw_texture(Sprites.texture(POOF[frame]), (at - POOF_ANCHOR).round(), Color(0.62, 0.58, 0.82, (0.8 if r.kind == "smoke" else 0.6) * (1.0 - k)))


## The colours of PALETTE keys.
static func _keys(keys: Array) -> Array:
	return keys.map(func(k): return Sprites.PALETTE[k])


## Throws out b's pixels, each in one of colours: an enemy's in its tier's (Looks.bit_colours). ground: where a
## bouncing piece hops (b's bounce), under where it burst.
func _burst(b: Dictionary, at: Vector2, dir: Vector2, colours: Array, ground := INF) -> void:
	for i in b.count:
		var angle: float = dir.angle() + rng.range_f(-b.fan, b.fan)
		bits.append({
			"pos": at, "vel": Vector2.from_angle(angle) * rng.range_f(b.speed[0], b.speed[1]), "keep": b.keep,
			"age": 0.0, "life": rng.range_f(b.life[0], b.life[1]), "colour": colours[rng.index(colours.size())],
			"streak": b.get("streak", false), "fall": b.get("fall", 0.0) - b.get("rise", 0.0),
			"floor": ground if b.get("bounce", false) else INF, "stain": b.get("stain", false),
			"fade": b.get("fade", false), "size": b.get("size", 2.0), "chip": b.get("chip", false),
		})
