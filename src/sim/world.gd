## The simulation: keeping the torch alive night after night. Pure data (S1): no nodes, no engine input, no clock.
## Same seed + same inputs = same game, step for step (tools/replay_test.gd holds us to it).
##
## Phases: "pick" (time stands still while you choose a torch upgrade: at every dusk, and at set hours of the
## night), "night", and the endings, "out" (the torch died), "dead" (you did) and, on a journey, "clear" (the
## region's last night kept, its bosses dead). Reaching dawn starts the next night. R restarts from an ending; while
## picking, "reroll" draws the offer again (Config.BUILD.rerolls a run, and the camp's reroll more).
##
## A run is endless (the game with its night-goal win: region "", the classic one, or a region's own endless,
## Config.REGION_ENDLESS: its nights in order and on past its table, never cleared) or a journey through one of
## Config.REGIONS (no win at goal: a region ends at its own clear). It starts from the camp's levels it is given (meta: Config.CAMP id
## -> level, and a character's own items under its id; {} for none), and a journey at a mastery level
## (Config.MASTERY, 0 for none; endless never has one). All are inputs like the seed: the same seed, keeper, region,
## meta and mastery give the same run. With no region and no meta, nothing here differs from the game without them.
##
## events is how the world tells whoever shows it what happened in the last step. The rules only add to it and
## never read it. Kinds: "hit" and "kill" { pos, dir (away from the blow), enemy (its kind), tier, dmg (the hp the blow
## took), big (it took more than the plain blow: a bonus such as the light's, a staggered lord's) }; "passed", the same
## for a blow that went through an enemy the dark protects; "banished", the same for an enemy the dawn clears
## away; "fed" { pos } for a log put on the torch; "healed" { pos } for a berry eaten or a blade that drank enough;
## "warded" { pos } for a hit the knight's camp ward or the woodcutter's log guard turned aside; "revived" { pos } where
## the camp's second wind gets a fallen keeper up;
## "dawn" { night } for the night that just ended; "shot" { pos } for a spark the torch fired; "cast" { pos } for an
## ember the keeper fired (a character whose attack is "shoot"); "boss" { enemy, pos }
## for a boss that came out of the dark; "boss_coming" { enemy, pos } Config.BOSS.warn seconds before it does, from
## there; "warn" { pos, at, enemy } for a boss about to strike (at: where), "landed" { pos, enemy } for the slime
## king coming down from a leap or a hop, "decoy" { pos, enemy } where the shade lord's decoy appears and "faded"
## { pos, enemy } where one breaks or fades (src/sim/enemy.gd); "pack_coming" { enemy, pos, count } Config.SURGE.warn
## seconds before a surge comes, from there, and "pack" { enemy, pos, count } when it does; "took" { id } for a card
## taken from the offer (an upgrade or a filler); "wave" { pos, radius, ring } for enemies thrown back from pos out to
## radius (ring: the ring the screen throws out there, one of Effects.RINGS); "burned" { pos, enemy, tier } for a moth
## burning up in the flame, "spat" { pos, enemy } for a spitter letting its blob go and "beat" { pos, enemy } for a
## drummer's beat (src/sim/enemy.gd); "splat" { pos, hurt } where a blob bursts on the keeper (hurt) or under a blow or an ember;
## "won" { night } on the step of the dawn that ends night goal (Config.GOAL), once a run, right after its "dawn".
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Player := preload("res://src/sim/player.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Realm := preload("res://src/sim/realm.gd")
const Foes := preload("res://src/sim/foes.gd")
const Terrain := preload("res://src/sim/terrain.gd")
const Climb := preload("res://src/sim/climb.gd")
const Gear := preload("res://src/sim/gear.gd")
const T := Config.TORCH
const N := Config.NIGHT
const ENDINGS := ["out", "dead", "clear"] # the phases that end a run

var seed_value: int
var character := "knight" # who keeps the torch this run (Config.CHARACTERS); choose() changes it
var region := "" # the run's region (Config.REGIONS), "" for the classic endless
var endless := false # an endless run: region "" always, and a region's own endless (Config.REGION_ENDLESS)
var meta := {} # the camp's levels this run starts with (Config.CAMP id -> level; a character's own under its id)
var R := {} # the region's row, {} for the classic endless
var mastery := 0 # the journey's mastery level (Config.MASTERY), 0 for none and always 0 endless
var stats: Dictionary # Config.PLAYER with the character's stats over it: the player's numbers
var rng
var phase := "pick"
var night := 1 # which night this is, from 1
var time := 0.0 # seconds into this night; stands still while picking
var steps := 0
var schedule: Array = [] # [{ "at": night time, "fn": Callable }]: things that happen later (D3)
var player
var enemies: Array = []
var born: Array = [] # enemies that appeared during this step (a big slime's halves); they join enemies at its end
var logs: Array = [] # Vector2 positions on the ground
var berries: Array = [] # Vector2 positions on the ground
var fuel := 0.0
var score := 0
var picks: Array = [] # upgrade ids chosen so far, in order: the build (a filler taken is not in it)
var offer: Array = [] # the cards on the table while phase == "pick": ids of Config.UPGRADES, then of Config.FILLERS
var rerolls := 0 # how many times this run an offer can still be drawn again
var picks_done := 0 # how many of NIGHT.picks_at have been offered
var next_spawn := 0.0
var next_wood := 0.0
var next_berry := 0.0
var next_ember := 0.0
var next_scorch := 0.0
var next_spark := 0.0
var next_thorn := 0.0
var sparks: Array = [] # embers the torch fired: { pos, vel, life }
var thrown: Array = [] # logs the woodcutter threw, in flight: { pos, dir, left (pixels it still flies) } (Config.THROW)
var bolts: Array = [] # embers the keeper fired: { pos, dir, left (pixels it still flies), radius, pierce, hit (enemies it went through) }
var blobs: Array = [] # what the spitters spat, in flight: { pos, dir, left (pixels it still flies), radius, speed }
var boss_order: Array = [] # Config.BOSS.kinds in the order they take turns this run: drawn at the dusk of the run's
						 # first boss night (_plan_night), [] until then
var bosses_due: Array = [] # tonight's bosses still to come, first first: { kind, at (night time), from }; from is
						 # where it comes from once its warning is given (Config.BOSS.warn before at), null until then
var omen := "" # tonight's omen (Config.OMENS), "" on a night without one
var surges_due: Array = [] # tonight's surges still to come, first first: { kind, at, size, from }, as bosses_due
var surge_slow := 1.0 # what the gap between the trickle's enemies is multiplied by tonight, to make up for the surges
var blade_kills := 0 # kills by the sword toward the next heal from the vampire upgrade
var haste_until := 0.0 # the night time until which the keeper walks and attacks faster for a kill (haste, haste_attack)
var next_beacon := 0.0 # the night time from which a blow in the light makes the torch fire again (beacon_every)
var events: Array = [] # what happened in the last step; see the top of this file
var bosses_killed := 0 # this run, for the shards (shards())
var bogs: Array = [] # the region's mud: { pos, radius } (Config.REGIONS' bog), laid at the start of the run
var puddles: Array = [] # poison left where a poison slime died: { pos, radius, life }
var walls: Array = [] # what blocks the way: [Rect2] (the ruins' rubble, every region's obstacles: src/sim/terrain.gd), laid at the start of the run
var looks: Array = [] # what each of walls is (Config.TERRAIN's kinds, or "rubble"), for the painter: one for each wall
var torch: Vector2 = T.pos # where the torch stands: TORCH.pos, but a region's layout puts it elsewhere and the heart's climb carries it up the road
var field: Rect2 = Config.FIELD # where bodies may be: the map less its border (taller than the view on the heart's climb)
var arena: Rect2 = Config.FIELD # where tonight is played: what comes comes in over its edges, wood and berries fall inside it, what leaves it is gone
var map_size: Vector2 = Config.VIEW # the whole map in pixels: the camera never shows past it (src/art/painter.gd's camera)
var layout := "" # the region's layout this run (Config.TERRAIN's layouts), "" for endless
var grove = null # where most of the wood falls (a Rect2: the forest's edge, a river's or a ridge's near side), null without
var climb := {} # the heart's castle road (src/sim/climb.gd): its outposts and the way between them; {} elsewhere
var throne := false # the heart's endless: every night in the throne room (the one-screen field, src/sim/terrain.gd)
var travel := false # walking the road up to the next outpost at dawn (src/sim/climb.gd): no clock, no burning, few foes
var _near: Array = [] # walls_near(), and what it was worked out for
var _near_arena := Rect2()
var _near_count := -1
var _near_of = null
var arrows: Array = [] # what the archers loosed, in flight: { pos, dir, left, radius, speed, fuel }
var clung := 0 # leeches clinging to the keeper (src/sim/foes.gd)
var dark := false # the finale: the night lord has swallowed the torch (Config.FINALE, src/sim/realm.gd)
var lantern := 1.0 # the keeper's lantern in the dark, 1 full to 0 empty
var braziers: Array = [] # the finale's braziers: { pos, lit (its strength, 0 unlit) }, [] on any other night
var glows: Array = [] # embers spilled off the night lord: { pos, life }
var lit_ever := 0 # braziers lit for the first time tonight: each widens the lantern's light for good
var starve_t := 0.0 # seconds the lantern has been empty, toward the next heart it costs
var finale_won := false # the night lord fell: the journey is won
var first_shot := true # the mage's first ember tonight is still to come (its camp's first_pierce)
var second_winds := 0 # how many more times this run a keeper that falls gets up (the camp's second_wind)
var boss_blows := 0 # blows the sword has landed on bosses this run, toward the knight's camp bane
var gear_state := {} # what the gear worn keeps between steps this run (src/sim/gear.gd): its counts and charges
var goal: int = Config.GOAL.night # the dawn that ends this night wins the run (main.gd moves it for the long night and --goal=N)
var won := false # the run has seen that dawn. Told once (the "won" event); no rule reads it, so the nights after are the same
var _mods := {} # what mod() looks up: key -> the values the picks set it to (see _remod)
var _mods_for = null # the picks array _mods was worked out for (picks only ever grows, or is replaced)
var _mods_count := -1 # and how many it held then
var _mods_omen := ""
var _light := 0.0 # light_radius() at _light_fuel
var _light_fuel := NAN


func _init(seed_value_: int = 1, character_: String = "knight", region_: String = "", meta_: Dictionary = {}, mastery_: int = 0, endless_ := false) -> void:
	seed_value = seed_value_
	character = character_
	_run_inputs(region_, meta_, mastery_, endless_)
	reset()


func _run_inputs(region_: String, meta_: Dictionary, mastery_: int, endless_: bool) -> void:
	region = region_
	R = Config.REGIONS.get(region, {})
	endless = endless_ or R.is_empty()
	meta = meta_.duplicate(true)
	if endless: # gear is worn on journeys only (src/sim/gear.gd): endless stays the game it always was
		meta.erase("gear")
	mastery = clampi(mastery_, 0, Config.MASTERY.most) if not endless else 0


## Start a new run of another region ("" for the classic endless; endless_ for that region's endless) from other camp
## levels and mastery: the same seed and keeper. Only before the run's first step, or from an ending (the journey's
## map, src/journey.gd, picks where it goes).
func set_run(region_: String, meta_: Dictionary, mastery_: int = 0, endless_ := false) -> void:
	_run_inputs(region_, meta_, mastery_, endless_)
	reset()


## Start the run again with a keeper (Config.CHARACTERS) and a seed: the night that seed gives, the offers drawn for
## that keeper. It keeps this seed when it restarts by itself. Only before the run's first step, or from an ending.
func choose(id: String, seed_value_: int) -> void:
	character = id
	seed_value = seed_value_
	reset()


## Config.PLAYER with a character's stats merged over it.
static func character_stats(id: String) -> Dictionary:
	var out: Dictionary = Config.PLAYER.duplicate()
	out.merge(Config.CHARACTERS[id].get("stats", {}), true)
	return out


## A character's stats with the camp's levels on top (Config.CAMP: vigor adds hearts, haul quickens carrying and
## reaches further for a log, stride quickens walking; Config.CAMP_CHARACTERS: its own items). With no levels it is
## character_stats() itself.
static func run_stats(id: String, levels: Dictionary) -> Dictionary:
	var out := character_stats(id)
	if camp_level(levels, "vigor") > 0:
		out.hp += camp_value(levels, "vigor")
	if camp_level(levels, "haul") > 0:
		out.carry_speed *= camp_value(levels, "haul")
		out.grab += camp_row(levels, "haul").grab_bonus
	if camp_level(levels, "stride") > 0:
		out.speed *= camp_value(levels, "stride")
	for item in Config.CAMP_CHARACTERS.get(id, {}):
		var n := char_level(levels, id, item)
		if n > 0:
			_char_item(out, item, Config.CAMP_CHARACTERS[id][item].levels[n - 1])
	Gear.apply(out, id, levels) # the gear worn (meta's gear: a journey's only), over the camp's
	return out


## What a character's camp item (Config.CAMP_CHARACTERS) does to its stats, at the level whose row is given.
static func _char_item(out: Dictionary, item: String, row: Dictionary) -> void:
	var value = row.value
	match item:
		"sweep": out.finisher_more = value
		"long_arm": out.reach += value
		"ward": out.ward = value
		"dry_wood": out.log_bonus += value
		"wide_chop":
			out.chop = out.chop.duplicate()
			out.chop.radius += value
		"ember_axe": out.kill_fuel = value
		"big_splash":
			out.bolt = out.bolt.duplicate()
			out.bolt.splash += value
		"far_ember":
			out.bolt = out.bolt.duplicate()
			out.bolt.range += value
		"first_pierce": out.first_pierce = true
		"vigil": out.dawn_heal = value
		"bane":
			out.bane = value
			out.bane_damage = row.damage
		"log_guard": out.log_guard = value
		"quick_chop":
			for key in Config.ATTACK_TIMES:
				out[key] *= value
		"hand_lamp": out.lamp = value
		"flare": out.flare = row


## The level of a camp item in levels, from 0, never past its last (a level from a file can be anything).
static func camp_level(levels: Dictionary, id: String) -> int:
	var n = levels.get(id, 0)
	return clampi(int(n), 0, Config.CAMP[id].levels.size()) if typeof(n) == TYPE_INT or typeof(n) == TYPE_FLOAT else 0


## The row of a camp item at its level in levels (call only when that level is above 0), and its value.
static func camp_row(levels: Dictionary, id: String) -> Dictionary:
	return Config.CAMP[id].levels[camp_level(levels, id) - 1]


static func camp_value(levels: Dictionary, id: String):
	return camp_row(levels, id).value if camp_level(levels, id) > 0 else 0


## The level of a character's camp item in levels (under the character's id), from 0, never past its last.
static func char_level(levels: Dictionary, who_: String, item: String) -> int:
	var mine = levels.get(who_, {})
	if typeof(mine) != TYPE_DICTIONARY or not Config.CAMP_CHARACTERS.get(who_, {}).has(item):
		return 0
	var n = mine.get(item, 0)
	return clampi(int(n), 0, Config.CAMP_CHARACTERS[who_][item].levels.size()) if typeof(n) == TYPE_INT or typeof(n) == TYPE_FLOAT else 0


## Every camp item at its last level, the characters' too: the most a profile can hold.
static func max_camp() -> Dictionary:
	var out := {}
	for id in Config.CAMP:
		out[id] = Config.CAMP[id].levels.size()
	for who_ in Config.CAMP_CHARACTERS:
		out[who_] = {}
		for item in Config.CAMP_CHARACTERS[who_]:
			out[who_][item] = Config.CAMP_CHARACTERS[who_][item].levels.size()
	return out


## One of the keeper's numbers this run (stats), as the upgrades have it now: the times of its attack
## (Config.ATTACK_TIMES) shortened by attack_mult, and by haste_attack for a while after a kill (haste_until), and
## stretched or shortened by the combo's blow under way (combo_blow).
func stat(key: String):
	if Config.ATTACK_TIMES.has(key):
		return stats[key] * mod("attack_mult", 1.0) * (mod("haste_attack", 1.0) if time < haste_until else 1.0) * combo_blow().time
	return stats[key]


## The sword's combo blow (Config.COMBO's blows) the swing under way is, or the first while the keeper is not swinging
## (what it would swing next is only known when it swings: Player.blow). Every other attack is always the first,
## which changes nothing.
func combo_blow() -> Dictionary:
	var blows: Array = Config.COMBO.blows
	if stats.attack != "swing" or player == null or player.attack_t < 0.0:
		return blows[0]
	return blows[player.blow]


func reset() -> void:
	rng = SimRng.new(seed_value)
	events = []
	won = false
	night = 1
	time = 0.0
	steps = 0
	schedule = []
	enemies = []
	born = []
	logs = []
	berries = []
	fuel = T.start_fuel
	score = 0
	picks = []
	rerolls = Config.BUILD.rerolls + camp_value(meta, "reroll") # the camp's reroll adds to the run's own
	picks_done = 0
	next_spawn = N.first_spawn
	next_wood = Config.WOOD.first
	next_ember = 0.0
	next_scorch = 0.0
	next_spark = 0.0
	next_thorn = 0.0
	sparks = []
	bolts = []
	blobs = []
	boss_order = []
	blade_kills = 0
	haste_until = 0.0
	next_beacon = 0.0
	omen = ""
	bosses_killed = 0
	puddles = []
	arrows = []
	clung = 0
	finale_won = false
	first_shot = true
	second_winds = 1 if camp_level(meta, "second_wind") > 0 else 0
	boss_blows = 0
	gear_state = {}
	_dusk()
	stats = run_stats(character, meta)
	stats.hurt_hp += mastery_row().get("hurt", 0) # the last mastery levels: every hit costs more
	_light_fuel = NAN # the light is worked out again with these stats (the gear's hungry ring)
	player = Player.new(stats)
	Terrain.lay(self) # endless: nothing, and no draw from rng
	if camp_level(meta, "kindling") > 0:
		fuel = T.start_fuel * (1.0 + camp_value(meta, "kindling"))
	if camp_level(meta, "head_start") > 0: # one small upgrade, drawn like an offer of one, taken up to value levels
		var pool: Array = Config.UPGRADES.keys().filter(func(id): return Config.CAMP.head_start.from.has(id) and can_offer(id))
		if not pool.is_empty():
			var id: String = pool[rng.index(pool.size())]
			for i in mini(camp_value(meta, "head_start"), max_level(id)):
				_take(id)
	_offer()


## Start at the dusk of night n instead of the first, as if every night before it had been kept: the offers those
## nights would have made are drawn and the one in slot is taken each time (the last slot when fewer are offered),
## the keeper is rested and the torch at its start share. For looking at and measuring late nights (the balance tool's
## --late, main.gd's --night=N); a normal run never calls it.
func begin_at(n: int, slot: int) -> void:
	play_offers((n - 1) * (1 + N.picks_at.size()), func(cards: Array) -> int: return mini(slot, cards.size()) - 1)
	_dusk()
	Terrain.settle(self) # at the torch: on the heart's climb, the outpost of night n
	player.invuln_for = keeper_invuln()
	player.hp = max_hp()
	fuel = T.start_fuel * max_fuel() / T.max_fuel


## Answers the offer on the table and the count - 1 after it without playing the nights between them, and leaves the
## next one on the table: each is the offer its dusk or its hour of the night would have made (night and picks_done
## move on as if every night were kept), and choose (the cards on the table -> which one, from 0) takes a card from
## it. Nothing else of a night happens: no omen is drawn, nothing comes, and a filler taken gives nothing (there is
## no night for it to help). For begin_at and the tools that measure builds (tools/variety.gd); a normal run never
## calls it.
func play_offers(count: int, choose: Callable) -> void:
	for i in count:
		if phase == "pick":
			_take(offer[clampi(choose.call(offer), 0, offer.size() - 1)], false)
		picks_done += 1
		if picks_done > N.picks_at.size():
			picks_done = 0
			night += 1
		_offer()


## For measuring crowds (main.gd's --crowd=K): bring the field up to k enemies of tonight's kinds, from the edges,
## heal the keeper and fill the torch, and keep the night from reaching dawn. A normal run never calls it.
func crowd(k: int) -> void:
	if phase != "night":
		return
	while enemies.size() < k:
		enemies.append(Enemy.new(_who(who()), _edge_point(), _tier()))
	player.hp = max_hp()
	fuel = max_fuel()
	if time > N.length * 0.9:
		time = N.length * 0.6


## Run fn after delay night seconds. Never use engine timers in the simulation.
func later(delay: float, fn: Callable) -> void:
	schedule.append({ "at": time + delay, "fn": fn })


## The value an upgrade sets for key, at the level you have it, or tonight's omen does, or fallback when neither
## sets it. Multipliers from different upgrades, and the omen's, stack by product.
func mod(key: String, fallback):
	if not is_same(picks, _mods_for) or picks.size() != _mods_count or omen != _mods_omen:
		_remod()
	var set_by = _mods.get(key)
	if set_by == null:
		return fallback
	if not (key.ends_with("_mult") or key == "glow_slow"):
		return set_by[-1]
	var v = fallback
	for f in set_by:
		v = v * f
	return v


## For every key a picked upgrade or tonight's omen sets: the values it is set to, in the order of Config.UPGRADES,
## the omen's last.
func _remod() -> void:
	_mods_for = picks
	_mods_count = picks.size()
	_mods_omen = omen
	_light_fuel = NAN
	_mods = {}
	var rows := []
	for id in Config.UPGRADES:
		var n := level(id)
		if n > 0:
			rows.append(upgrade(id, n, character))
	if omen != "":
		rows.append(Config.OMENS[omen])
	for u in rows:
		for key in u:
			if not _mods.has(key):
				_mods[key] = []
			_mods[key].append(u[key])


## How many times you have taken this upgrade: its level, 0 when you do not have it.
func level(id: String) -> int:
	return picks.count(id)


## An upgrade's row at a level from 1, as it reads for a character: the row (with the character's as merged over it)
## with its levels merged over it up to that one.
static func upgrade(id: String, at_level: int, who: String = "knight") -> Dictionary:
	var u := upgrade_row(id, who)
	var levels: Array = u.get("levels", [])
	for i in mini(at_level - 1, levels.size()):
		_merge(u, levels[i])
	return u


## An upgrade's row as a character has it: its as for that character merged over it (null takes a key out; levels
## are merged one by one), without the as itself.
static func upgrade_row(id: String, who: String = "knight") -> Dictionary:
	var u: Dictionary = Config.UPGRADES[id].duplicate()
	var over: Dictionary = u.get("as", {}).get(who, {})
	u.erase("as")
	for key in over:
		if key == "levels":
			var levels: Array = u.get("levels", []).duplicate()
			for i in over.levels.size():
				var l: Dictionary = levels[i].duplicate()
				_merge(l, over.levels[i])
				levels[i] = l
			u.levels = levels
		else:
			_merge(u, { key: over[key] })
	return u


## Merges from over into, a key set to null taking it out of into.
static func _merge(into: Dictionary, from: Dictionary) -> void:
	for key in from:
		if from[key] == null:
			into.erase(key)
		else:
			into[key] = from[key]


## Whether the torch may offer this upgrade on night n (its row's from_night, the first night when it has none).
static func offered_on(id: String, n: int) -> bool:
	return n >= Config.UPGRADES[id].get("from_night", 1)


static func max_level(id: String) -> int:
	return 1 + Config.UPGRADES[id].get("levels", []).size()


## How much fuel the torch holds.
func max_fuel() -> float:
	return T.max_fuel + mod("fuel_bonus", 0.0)


## Every enemy asks in_light() every step, so the radius is kept until the fuel, the picks or the omen change.
func light_radius() -> float:
	if fuel != _light_fuel or not is_same(picks, _mods_for) or picks.size() != _mods_count or omen != _mods_omen:
		# A big torch's extra fuel is a reserve: the light is as bright as it gets at the usual full tank.
		_light = lerpf(T.light_min, T.light_max, clampf(fuel / T.max_fuel, 0.0, 1.0)) * mod("light_mult", 1.0)
		if R.has("light_mult"): # a region's fog
			_light *= R.light_mult
		_light *= stats.get("light_mult", 1.0) # the gear's hungry ring
		_light_fuel = fuel
	return _light


## In the finale's dark (dark) the torch lights nothing: what lights is the lantern, a brazier, the lord's core, a
## spilled ember (Realm.dark_lit).
func in_light(p: Vector2) -> bool:
	if dark:
		return Realm.dark_lit(self, p)
	return p.distance_to(torch) <= light_radius()


## Whether a body of radius r at p is lit by the mage's camp hand lamp: its edge within stats.lamp of the keeper.
func lamp_lit(p: Vector2, r: float) -> bool:
	return stats.has("lamp") and p.distance_to(player.pos) - r < stats.lamp


## Whether the keeper's own embers strike a body of radius r at p as one in the light: the torch's, or the hand lamp's.
func lit_for_keeper(p: Vector2, r: float) -> bool:
	return in_light(p) or lamp_lit(p, r)
## What blocks the way (walls): where something of radius r heading from from to to goes next (never round past the
## field's edge), and a body put back outside every wall (src/sim/realm.gd).
func detour(from: Vector2, to: Vector2, r: float, thorough := false) -> Vector2:
	return Realm.detour(walls_near(), from, to, r, field, thorough)


## The walls an arrow breaks on: all but the low ones (Config.TERRAIN.low: water, a fissure), which it flies over.
func high_walls() -> Array:
	if looks.size() != walls.size():
		return walls
	var out := []
	for i in walls.size():
		if not Config.TERRAIN.low.has(looks[i]):
			out.append(walls[i])
	return out


func push_out(p: Vector2, r: float) -> Vector2:
	return Realm.push_out(walls_near(), p, r)


## The walls in or near tonight's arena (Config.TERRAIN.near past its edges): all that what comes tonight can walk
## into, kept until the arena or the walls change. On the heart's long map most walls are far up or down the road,
## and a crowd would otherwise go through every one of them each step. The keeper is pushed out of every wall.
func walls_near() -> Array:
	if arena != _near_arena or walls.size() != _near_count or not is_same(walls, _near_of):
		_near_arena = arena
		_near_count = walls.size()
		_near_of = walls
		var round_it: Rect2 = arena.grow(Config.TERRAIN.near)
		_near = walls.filter(func(r): return r.intersects(round_it))
	return _near


## Seconds between dashes (0: the keeper cannot dash): the dash upgrade's, or the gear's feather's, the sooner. The
## mage blinks instead and the woodcutter throws a log (Config.PLAYER's move), as often.
func dash_every() -> float:
	var picked: float = mod("dash_every", 0.0)
	var worn: float = stats.get("dash_every", 0.0)
	return worn if picked <= 0.0 else (picked if worn <= 0.0 else minf(picked, worn))


func max_hp() -> int:
	return stats.hp + mod("hp_bonus", 0) + hardened_hp()


## How many logs the keeper can hold at once: its character's, and the big pack's.
func carry() -> int:
	return stats.carry + mod("carry_bonus", 0)


## The hp the keeper has gained by tonight (Config.HARDEN): hp_first on night from and hp_step every hp_every nights after.
func hardened_hp() -> int:
	var H: Dictionary = Config.HARDEN
	if night < H.from:
		return 0
	return mini(H.hp_most, H.hp_first + H.hp_step * ((night - H.from) / H.hp_every))


## How long a hit keeps the keeper from the next tonight (Config.HARDEN): longer night by night from from.
func keeper_invuln() -> float:
	var H: Dictionary = Config.HARDEN
	return minf(H.invuln_most, stats.invuln + H.invuln_grow * maxi(0, night - H.from + 1))


## How far the swing reaches, and how wide it is: arc() is the cosine of the angle each side of the facing it sweeps.
## Both as the combo's blow under way has them (combo_blow).
func reach() -> float:
	return stats.reach + mod("reach_bonus", 0.0) + combo_blow().reach + _combo_more("thrust_reach", "finisher_reach")


## A thrust is never narrower than COMBO.thrust_arc_most, whatever the weapon.
func arc() -> float:
	var blow := combo_blow()
	var a: float = stats.arc + mod("arc_bonus", 0.0) + blow.arc
	return minf(a, Config.COMBO.thrust_arc_most) if blow.turn == 0 and stats.attack == "swing" else a


## What the upgrades (and for the finisher's damage, the knight's camp sweep: finisher_more) add to the combo's
## blow under way: the thrust's key's, or the finisher's (Config.UPGRADES' thrust_*, finisher_*); 0 otherwise.
func _combo_more(thrust_key: String, finisher_key: String) -> float:
	if stats.attack != "swing" or player == null or player.attack_t < 0.0:
		return 0.0
	var blow := combo_blow()
	if blow.heavy:
		return mod(finisher_key, 0.0) + (stats.get("finisher_more", 0) if finisher_key == "finisher_damage" else 0.0)
	return mod(thrust_key, 0.0) if blow.turn == 0 else 0.0


## How far the keeper's ember flies (a shooter: Config.CHARACTERS' bolt), and how big it is.
func bolt_range() -> float:
	return stats.bolt.range + mod("range_bonus", 0.0)


func bolt_radius() -> float:
	return stats.bolt.radius + mod("bolt_bonus", 0.0)


## How far an attack reaches, for aiming: the swing's reach, the far edge of a chop's round, or how far the ember flies.
func attack_range() -> float:
	if stats.attack == "chop":
		return chop_ahead() + chop_radius()
	return bolt_range() if stats.attack == "shoot" else reach()


## A chop (attack "chop", Config.CHARACTERS' chop): how far in front of the keeper the middle of the round it comes
## down on is, and the round's radius, with the upgrades (chop_ahead, chop_radius).
func chop_ahead() -> float:
	return stats.chop.ahead + mod("chop_ahead", 0.0)


func chop_radius() -> float:
	return stats.chop.radius + mod("chop_radius", 0.0)


## The middle of the round a chop from from, facing face, comes down on.
func chop_centre(from: Vector2, face: Vector2) -> Vector2:
	return from + face * chop_ahead()


## Whether a chop from from facing face (the keeper's own by default) strikes a body of radius r at at: some of the
## body is inside the round, chop_radius() about chop_centre(). Nothing else counts: what presses against the keeper's
## back or side is not struck. The painter draws the impact inside this round (src/art/painter.gd's chop_marks).
func in_chop(at: Vector2, r: float, from = null, face = null) -> bool:
	var c := chop_centre(player.pos if from == null else from, player.face if face == null else face)
	return at.distance_to(c) < chop_radius() + r


## Whether the blow under way strikes a body of radius r at at: a chop's round (a spin still goes round), or the swing.
func in_blow(at: Vector2, r: float) -> bool:
	if stats.attack == "chop" and not player.spin:
		return in_chop(at, r)
	return in_swing(at, r)


## The arc of the swing under way: all the way round for a spin.
func blow_arc() -> float:
	return -1.01 if player.spin or (combo_blow().heavy and mod("finisher_full", false)) else arc()


## The angle each side of the facing the swing under way sweeps, in radians (PI for a spin).
func swing_half() -> float:
	return acos(clampf(blow_arc(), -1.0, 1.0))


## Whether the swing under way reaches a body of radius r at at: the body touches the keeper's own (what presses
## against you is cut, behind you too), or some of it is inside the swept sector, reach() from the keeper and
## swing_half() each side of the facing, allowing for the body's size. The painter draws the trail inside this
## sector (src/art/painter.gd), so whatever the trail passes over is struck.
func in_swing(at: Vector2, r: float) -> bool:
	var to: Vector2 = at - player.pos
	var d := to.length()
	if d < r + stats.radius:
		return true
	if d >= reach() + r:
		return false
	return absf(to.angle_to(player.face)) <= swing_half() + asin(minf(1.0, r / d))


func step(inp) -> void:
	steps += 1
	events = []
	if phase in ENDINGS:
		if inp.is_pressed("restart"):
			reset()
		return
	if phase == "pick":
		if inp.is_pressed("reroll") and can_reroll(): # a reroll that cannot be taken is ignored: a pick pressed with it still counts
			rerolls -= 1
			_offer(offer)
			return
		for i in offer.size():
			if inp.is_pressed("pick_%d" % (i + 1)):
				_take(offer[i])
				break
		return
	time += Config.STEP
	if not schedule.is_empty():
		var due := schedule.filter(func(s): return s.at <= time)
		schedule = schedule.filter(func(s): return s.at > time)
		for s in due:
			s.fn.call()
	player.step(self, inp)
	_trample()
	_haul()
	_forage()
	var hp_was: int = player.hp
	var guards_was: int = player.log_guards
	for e in enemies:
		if e.dead:
			continue
		e.step(self)
		var wards: int = player.wards + player.last_stands
		if not e.T.get("harmless", false) and e.touches(player) and player.hurt(e.pos):
			if e.T.get("poison", false):
				player.poison_t = maxf(player.poison_t, Config.POISON.time)
			if e.move == "charge" and e.T.get("charge", {}).get("drops_logs", false):
				var across: Vector2 = e.aim.orthogonal() # beside the lane, on the side away from the keeper
				if across.dot(player.pos - e.pos) > 0.0:
					across = -across
				for i in player.held:
					logs.append((e.pos + across * (e.lane_half() + stats.grab)).clamp(field.position, field.end))
				player.held = 0
				player.carrying = false
			var thorns: int = mod("thorns", 0)
			if thorns > 0:
				_damage(e, thorns, player.pos)
		if player.wards + player.last_stands < wards:
			events.append({ "kind": "warded", "pos": player.pos })
	_blobs()
	if player.log_guards < guards_was: # the woodcutter's camp log guard took a hit for a log
		events.append({ "kind": "warded", "pos": player.pos })
	if not arrows.is_empty():
		Realm.step_arrows(self)
	if dark:
		Realm.step_dark(self)
	if player.hp < hp_was:
		_guard()
		_flare()
	_prickle()
	if not puddles.is_empty():
		_puddles()
	if not travel: # carried up the road, the torch burns nothing and fires nothing
		_torch()
	_sparks()
	_bolts()
	_throws()
	_sweep()
	if not travel: # what waits on the road was put there when it set out (src/sim/climb.gd)
		_spawns()
	_end_or_offer()


## Drop the enemies that died or left this step and add the ones born in it, in place: a crowd of hundreds would
## otherwise make two new arrays every step.
func _sweep() -> void:
	var kept := 0
	for e in enemies:
		if not e.dead and not e.gone:
			enemies[kept] = e
			kept += 1
	enemies.resize(kept)
	if not born.is_empty():
		enemies.append_array(born)
		born.clear()


static func side(id: String) -> String:
	return Config.UPGRADES[id].side


## Whether holding this upgrade uses one of its side's slots (Config.BUILD.slots): one the torch offers only from a
## later night (from_night) uses none, nor does a combined one (needs).
static func takes_slot(id: String) -> bool:
	return not (Config.UPGRADES[id].has("from_night") or Config.UPGRADES[id].has("needs"))


## Whether who can ever be offered this upgrade: its row's only, when it has one, names that character.
static func open_to(id: String, who: String) -> bool:
	return Config.UPGRADES[id].get("only", who) == who


## How many slots a side has this run: Config.BUILD's, and the camp's room more.
func slots(side_id: String) -> int:
	return Config.BUILD.slots[side_id] + (camp_row(meta, "room").get(side_id, 0) if camp_level(meta, "room") > 0 else 0)


func slots_used(side_id: String) -> int:
	var used := 0
	for id in Config.UPGRADES:
		if level(id) > 0 and side(id) == side_id and takes_slot(id):
			used += 1
	return used


## Whether the torch is gone tonight: the heart's finale, from its dusk (the night lord swallows the torch a moment
## into the night, Realm.swallow) until the lord falls. What works only through the torch (by_torch) is not offered
## then, and what the torch's numbers would do falls to the lantern and the braziers instead (src/sim/realm.gd).
func torchless() -> bool:
	return Realm.finale_night(self) and not finale_won


## The words of an upgrade's or a filler's row (World.upgrade, Config.FILLERS) as its card says them now: on the
## finale's night its dark_text, what it does there, when it has one.
func card_text(u: Dictionary) -> String:
	return u.get("dark_text", u.text) if torchless() else u.text


## Whether the torch may put this upgrade on the table now: it is this keeper's to have (only), both upgrades it
## combines are held (needs), it has a level left and may come tonight (from_night), it does not need a torch that is
## gone (by_torch, torchless), and it is held already, takes no slot, or its side has a slot free.
func can_offer(id: String) -> bool:
	if not open_to(id, character) or not Config.UPGRADES[id].get("needs", []).all(func(part): return level(part) > 0):
		return false
	if torchless() and Config.UPGRADES[id].get("by_torch", false):
		return false
	if level(id) >= max_level(id) or not offered_on(id, night):
		return false
	return level(id) > 0 or not takes_slot(id) or slots_used(side(id)) < slots(side(id))


## Whether the torch may put this filler on the table now: it would give something (Config.FILLERS). On the
## finale's night fuel goes to the lantern (_fill), so it comes only once the dark has fallen and the lantern is not full.
func can_fill(id: String) -> bool:
	var row: Dictionary = Config.FILLERS[id]
	if row.has("fuel") and torchless():
		return dark and lantern < 1.0
	return row.has("fuel") or row.has("logs") or row.has("score") or player.hp < max_hp()


## Whether this keeper can still come to hold this combined upgrade (a row with needs): it is not held, it and both
## upgrades it needs are this keeper's to have (only), and those of the two not held yet still fit their sides' free
## slots. What an ingredient's card and its line on the pause screen ask before they name it (Ui.combo_hint).
func can_combine(made: String) -> bool:
	var needs: Array = Config.UPGRADES[made].needs
	if level(made) > 0 or not (needs + [made]).all(func(id): return open_to(id, character)):
		return false
	if torchless() and Config.UPGRADES[made].get("by_torch", false): # the finale is a run's last night: never offered now
		return false
	for side_id in Config.BUILD.slots:
		var wanted: int = needs.filter(func(id): return level(id) == 0 and takes_slot(id) and side(id) == side_id).size()
		if wanted > 0 and slots_used(side_id) + wanted > slots(side_id):
			return false
	return true


## A card's chance of being drawn, against 1: Config.BUILD.combo_weight for a combined upgrade, rare_weight for a
## rare one.
static func weight(id: String) -> float:
	var row: Dictionary = Config.UPGRADES.get(id, {})
	if row.has("needs"):
		return Config.BUILD.combo_weight
	return Config.BUILD.rare_weight if row.get("rare", false) else 1.0


## Takes one card out of pool and returns it: one roll over the cards' weights.
func _draw(pool: Array) -> String:
	var total := 0.0
	for id in pool:
		total += weight(id)
	var roll: float = rng.next() * total
	for i in pool.size():
		roll -= weight(pool[i])
		if roll < 0.0:
			return pool.pop_at(i)
	return pool.pop_back()


## Put Config.NIGHT.offer_size cards on the table and stop the clock: upgrades the torch may offer now (can_offer),
## drawn by weight, and where those run short, the fillers that would give something (Config.FILLERS, can_fill).
## shown: the cards of the offer this one replaces (a reroll); they come back only where there are not enough others.
func _offer(shown: Array = []) -> void:
	offer = []
	for table in [Config.UPGRADES.keys().filter(can_offer), Config.FILLERS.keys().filter(can_fill)]:
		for again in [false, true]:
			var pool: Array = table.filter(func(id): return shown.has(id) == again)
			while offer.size() < N.offer_size and not pool.is_empty():
				offer.append(_draw(pool))
	phase = "pick" if not offer.is_empty() else "night"


## Whether a reroll would do anything now: an offer is up, the run has one left, and a new offer would hold a card
## this one does not.
func can_reroll() -> bool:
	if phase != "pick" or rerolls <= 0:
		return false
	var cards: Array = Config.UPGRADES.keys().filter(can_offer)
	if cards.any(func(id): return not offer.has(id)):
		return true
	return cards.size() < N.offer_size and Config.FILLERS.keys().filter(can_fill).any(func(id): return not offer.has(id))


## Take an offered card. An upgrade joins the build: most only change what mod() answers; hp_bonus also heals by as
## much as it grew, now. A filler (Config.FILLERS) does what it says once and is gone (nothing, when not act: an
## offer answered without its night, play_offers).
func _take(id: String, act := true) -> void:
	offer = []
	phase = "night"
	events.append({ "kind": "took", "id": id })
	if Config.FILLERS.has(id):
		if act:
			_fill(Config.FILLERS[id])
		return
	var before: int = upgrade(id, level(id)).get("hp_bonus", 0) if level(id) > 0 else 0
	picks.append(id)
	player.hp += upgrade(id, level(id)).get("hp_bonus", 0) - before


func _fill(row: Dictionary) -> void:
	if dark: # the torch is swallowed: its fuel fills the lantern, a share of it as of the torch's tank
		lantern = minf(1.0, lantern + row.get("fuel", 0.0) / T.max_fuel)
	else:
		fuel = minf(max_fuel(), fuel + row.get("fuel", 0.0))
	player.hp = mini(max_hp(), player.hp + row.get("heal", 0))
	score += row.get("score", 0)
	var count: int = row.get("logs", 0)
	for i in count:
		logs.append(torch + Vector2(row.log_at, 0.0).rotated(TAU * i / count))


func _end_or_offer() -> void:
	if player.dead and second_winds > 0:
		_second_wind()
	if player.dead:
		phase = "dead"
	elif travel: # no clock on the road: the night begins at the next outpost
		Climb.walk(self)
	elif finale_won and endless: # a region's endless: the lord fell, the torch is back and dawn comes at once
		finale_won = false
		_dawn()
	elif finale_won:
		_clear()
	elif fuel <= 0.0 and not dark: # in the finale's dark the torch is gone: only the keeper's fall ends the night
		phase = "out"
	elif time >= N.length and (last_night() or Realm.finale_night(self)):
		if dawn_waits():
			pass
		elif last_night():
			_clear()
		else:
			_dawn()
	elif time >= N.length:
		_dawn()
	elif picks_done < N.picks_at.size() and time >= N.length * N.picks_at[picks_done]:
		picks_done += 1
		_offer()


## The camp's second wind: a keeper that just fell gets up where it lies with the level's hearts, cannot be hurt for
## a while, and throws back what stands round it. Once a run.
func _second_wind() -> void:
	var row: Dictionary = camp_row(meta, "second_wind")
	second_winds -= 1
	player.dead = false
	player.hp = mini(max_hp(), row.value)
	player.invuln = row.invuln
	player.hurt_t = 0.0
	events.append({ "kind": "revived", "pos": player.pos })
	_shove(player.pos, row.reach, row.push, "burst")


## The night whose end the run is played for: endless's goal (the win), or a journey's last night (its clear). What
## the HUD counts toward (Painter.goal_pips, Ui.dusk_words).
func goal_night() -> int:
	return goal if endless else R.nights


## Whether this is the journey's last night (never, endless).
func last_night() -> bool:
	return not endless and night >= R.nights


## Which of the region's nights tonight is, from 1: tonight's, but on a region's endless past its last night the
## nights come round again (its boss calendar, Config.REGION_ENDLESS): the forest's 8th is its 3rd.
func region_night() -> int:
	return ((night - 1) % R.nights) + 1 if endless and not R.is_empty() else night


## How many times a region's endless has come round past its last night: 0 on its first nights, and always 0 else.
func round_of() -> int:
	return (night - 1) / R.nights if endless and not R.is_empty() else 0


## On the journey's last night (or the lord's, on the heart's endless), past its end: whether dawn waits because a boss
## of the night is still to come or still standing. The night goes on (at its end's pace) until the last one falls.
func dawn_waits() -> bool:
	return (last_night() or Realm.finale_night(self)) and (not bosses_due.is_empty() or enemies.any(func(e): return e.T.get("boss", false) and not e.dead and not e.decoy))


## The journey is over: its last night kept, every boss of it dead. Dawn's score, and the run ends there.
func _clear() -> void:
	score += Config.SCORE.dawn
	events.append({ "kind": "dawn", "night": night })
	phase = "clear"


## How many nights this run has kept: all of a cleared region's, else every night before the one it ended on.
func nights_kept() -> int:
	return night if phase == "clear" else night - 1


## The ember shards this run has earned so far (Config.SHARDS): { nights, score, bosses, clear, mastery, camp, total };
## mastery is what the journey's level adds on top of the rest (Config.MASTERY.shards a level, rounded), camp what the
## camp's gleaning adds on top of that (rounded).
func shards() -> Dictionary:
	var S: Dictionary = Config.SHARDS
	var out := { "nights": nights_kept() * S.night, "score": score / S.score_per, "bosses": bosses_killed * S.boss,
		"clear": R.clear_shards if phase == "clear" else 0 }
	var base: int = out.nights + out.score + out.bosses + out.clear
	out.mastery = roundi(base * Config.MASTERY.shards * mastery)
	out.camp = roundi((base + out.mastery) * camp_value(meta, "gleaning")) # the camp's gleaning: a share more of it all
	out.total = base + out.mastery + out.camp
	return out


## The night is over. The sun clears the field, you rest (fully, from Config.HARDEN.from: with the hearts that night
## gives), the torch is topped up, and the next night begins with the torch's offer.
func _dawn() -> void:
	score += Config.SCORE.dawn
	events.append({ "kind": "dawn", "night": night })
	if night == goal and not won and endless: # a journey has no night-goal win: it ends at its own clear
		won = true
		events.append({ "kind": "won", "night": night })
	for e in enemies + born:
		events.append({ "kind": "banished", "pos": e.pos, "dir": Vector2.UP, "enemy": e.kind, "tier": e.tier })
		if e.carrying:
			logs.append(e.pos.clamp(field.position, field.end))
	enemies = []
	born = []
	schedule = []
	night += 1
	fresh_night()
	player.poison_t = 0.0
	player.wards = stats.get("ward", 0)
	player.log_guards = stats.get("log_guard", 0)
	player.last_stands = stats.get("last_stand", 0)
	first_shot = true
	if climb.is_empty(): # on the heart's climb the night is planned once the torch is up at the next outpost
		_dusk()
	player.invuln_for = keeper_invuln()
	var heal: int = max_hp() if night >= Config.HARDEN.from else Config.DAWN.heal + stats.get("dawn_heal", 0)
	player.hp = mini(max_hp(), player.hp + heal)
	fuel = maxf(fuel, T.start_fuel * max_fuel() / T.max_fuel)
	if climb.is_empty():
		_offer()
	else:
		Climb.depart(self) # up the road with the torch (src/sim/climb.gd); its arrival plans and offers the night


## A night's clock and what it had flying, from nothing: at dawn, and on the climb when the torch is set down.
func fresh_night() -> void:
	time = 0.0
	picks_done = 0
	next_spawn = N.first_spawn
	next_wood = Config.WOOD.first
	next_ember = 0.0
	next_scorch = 0.0
	next_spark = 0.0
	next_thorn = 0.0
	haste_until = 0.0
	next_beacon = 0.0
	sparks = []
	bolts = []
	blobs = []
	puddles = []
	arrows = []
	clung = 0


## Dusk and the torch's offer, for the climb's arrival (src/sim/climb.gd).
func dusk() -> void:
	_dusk()


func offer_now() -> void:
	_offer()


func _haul() -> void:
	var p = player
	if p.dead:
		return
	if p.dropped != null and p.pos.distance_to(p.dropped) >= stats.grab:
		p.dropped = null
	if p.carrying and not braziers.is_empty() and Realm.feed_brazier(self):
		pass
	elif p.carrying and not dark and p.pos.distance_to(torch) < T.reach + stats.radius:
		for i in p.held: # every log held goes on the fire, each counted
			_feed_log()
		p.held = 0
		p.carrying = false
		_fed()
	elif p.held < carry():
		for i in logs.size():
			# You pick a log up by walking onto it, so the one you just put down stays down until you step off it.
			# One a step, until the arms are full.
			if logs[i] != p.dropped and p.pos.distance_to(logs[i]) < stats.grab:
				logs.remove_at(i)
				p.take_log(carry())
				break


## One log goes on the fire: its fuel (and the bonuses), its score, its "fed" event.
func _feed_log() -> void:
	var k: float = mod("log_mult", 1.0)
	fuel = minf(max_fuel(), fuel + (T.log_fuel + mod("log_bonus", 0.0) + stats.log_bonus) * k)
	score += Config.SCORE.log
	events.append({ "kind": "fed", "pos": torch })


## Logs just went on the fire: with the blast upgrade (feed_reach) what stands round the torch is thrown back.
func _fed() -> void:
	var blast: float = mod("feed_reach", 0.0)
	if blast > 0.0:
		_shove(torch, blast, mod("feed_push", 1.0), "burst")


## The woodcutter throws one log it holds from at along dir (Config.THROW). The feather's end throws back what
## stands round it, as a dash's end does.
func throw_log(at: Vector2, dir: Vector2) -> void:
	thrown.append({ "pos": at, "dir": dir, "left": Config.THROW.range })
	events.append({ "kind": "threw", "pos": at })
	Gear.dash_ended(self, player)


## Logs in flight (Config.THROW): each flies on, and stops on the first enemy it touches (hurting it, falling
## there), on the fire (fed, while the torch burns), in a wall or at the end of its range (falling there).
func _throws() -> void:
	if thrown.is_empty():
		return
	var R: Dictionary = Config.THROW
	for l in thrown:
		var go: float = minf(R.speed * Config.STEP, l.left)
		var from: Vector2 = l.pos
		l.pos = from + l.dir * go
		l.left -= go
		var struck = null
		for e in enemies:
			if not e.dead and not e.decoy and e.move != "air" and in_bolt(from, l.pos, R.radius, e.pos, e.T.radius):
				struck = e
				break
		if struck != null:
			_damage(struck, R.damage + mod("dash_damage", 0), struck.pos - l.dir, false, R.push)
			l.left = 0.0
		elif not dark and in_bolt(from, l.pos, R.radius, torch, T.reach):
			_feed_log()
			_fed()
			l.left = -1.0 # on the fire: nothing falls
			continue
		elif not walls.is_empty() and walls.any(func(r): return r.has_point(l.pos)):
			l.left = 0.0
		if l.left <= 0.0:
			var at: Vector2 = l.pos.clamp(arena.position, arena.end)
			if not walls.is_empty():
				at = push_out(at, R.radius)
			drop_log(at)
	thrown = thrown.filter(func(l): return l.left > 0.0)


## Throws back every enemy whose body comes within reach of from, as a blow of dmg would (push: share of a blow's
## knockback; one of no damage only throws), and tells the screen (the "wave" event; ring: what it throws out there).
func _shove(from: Vector2, reach: float, push: float, ring: String, dmg := 0) -> void:
	events.append({ "kind": "wave", "pos": from, "radius": reach, "ring": ring })
	for e in enemies:
		if e.dead or e.pos.distance_to(from) >= reach + e.T.radius:
			continue
		if dmg > 0:
			_damage(e, dmg, from, false, push)
		else:
			e.hit(0, from, push)


## The sturdy shield (guard_reach): a hit just taken keeps the keeper from the next one longer and throws back what
## stands round it, hurt.
func _guard() -> void:
	var reach: float = mod("guard_reach", 0.0)
	if reach <= 0.0 or player.dead:
		return
	player.invuln += mod("guard_invuln", 0.0)
	_shove(player.pos, reach, mod("guard_push", 1.0), "dust", mod("guard_damage", 0))


## The mage's camp flare: a hit that cost a heart bursts round the keeper, burning and throwing back what is near.
func _flare() -> void:
	if not stats.has("flare") or player.dead:
		return
	_shove(player.pos, stats.flare.reach, stats.flare.push, "burst", stats.flare.value)


## The thorn dash (dash_damage): while the keeper dashes, each enemy it touches is hurt, once a dash.
func _trample() -> void:
	var dmg: int = mod("dash_damage", 0)
	if dmg <= 0 or player.dash_t <= 0.0:
		return
	for e in enemies:
		if not e.dead and not player.dashed.has(e) and e.touches(player):
			player.dashed.append(e)
			_damage(e, dmg, player.pos - player.dash_dir)


## The mage's blink (move "blink"): the keeper stood at from and now stands at to. With the thorn dash
## (dash_damage) each enemy on the way between is hurt, once; the feather's end throws back what stands round it.
func blinked(from: Vector2, to: Vector2) -> void:
	events.append({ "kind": "blink", "from": from, "to": to })
	var dmg: int = mod("dash_damage", 0)
	if dmg > 0 and from != to:
		for e in enemies:
			if e.dead or e.move == "air" or e.decoy:
				continue
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(e.pos, from, to)
			if e.pos.distance_to(near) < e.T.radius + stats.radius:
				_damage(e, dmg, near - (to - from).normalized())
	Gear.dash_ended(self, player)


func drop_log(at: Vector2) -> void:
	logs.append(at)


## A hurt player who walks over a berry eats it. At full health it stays where it is.
func _forage() -> void:
	var p = player
	if p.dead or p.hp >= max_hp():
		return
	for i in berries.size():
		if p.pos.distance_to(berries[i]) < stats.grab:
			berries.remove_at(i)
			p.hp = mini(max_hp(), p.hp + Config.BERRY.heal + camp_value(meta, "sweet_berry"))
			events.append({ "kind": "healed", "pos": p.pos })
			break


## What the seconds between berries are multiplied by: the camp's sweet berry's every (1 without it), and the
## mastery level's berry (Config.MASTERY: berries come further apart).
func berry_every() -> float:
	var k: float = camp_row(meta, "sweet_berry").every if camp_level(meta, "sweet_berry") > 0 else 1.0
	return k * mastery_row().get("berry", 1.0)


## The run's mastery level's row of Config.MASTERY, {} at none.
func mastery_row() -> Dictionary:
	return Config.MASTERY.levels[mastery - 1] if mastery > 0 else {}


## Fuel the torch uses per second right now: tonight's burn with upgrades (and the camp's banked embers early in the
## night), plus whatever is smothering it (less with the ember ring: an enemy at the torch is always inside the ring).
func burn_rate() -> float:
	var smothering := 0.0
	for e in enemies:
		if e.at_torch and not e.dead:
			smothering += e.T.get("smother", 1.0)
	var banked: float = camp_row(meta, "banked").mult if camp_level(meta, "banked") > 0 and time < camp_value(meta, "banked") else 1.0
	return burn() * mod("burn_mult", 1.0) * stats.get("burn_mult", 1.0) * banked + T.smother * smothering * mod("smother_mult", 1.0)


func _torch() -> void:
	if dark: # swallowed: nothing burns, nothing is fired
		return
	fuel -= burn_rate() * Config.STEP
	var ring: float = mod("ember_radius", 0.0)
	var burn_hp: int = mod("ember_damage", 0)
	if ring > 0.0 and time >= next_ember:
		next_ember = time + mod("ember_every", 1.0)
		for e in enemies:
			# The ring scorches but never kills: the last of it is left for you to strike (or for scorch, below).
			if not e.dead and e.hp > burn_hp and e.pos.distance_to(torch) <= ring:
				_damage(e, burn_hp, torch)
	var finish: float = mod("scorch_every", 0.0)
	if ring > 0.0 and finish > 0.0 and time >= next_scorch:
		next_scorch = time + finish
		for e in enemies:
			if not e.dead and e.hp <= burn_hp and not e.T.get("boss", false) and e.pos.distance_to(torch) <= ring:
				_damage(e, burn_hp, torch)
	var every: float = mod("spark_every", stats.get("spark_every", 0.0)) # the upgrade, or the gear's hungry ring
	if every > 0.0 and time >= next_spark and _spark_at(_nearest(light_radius())):
		next_spark = time + every


## The living enemy nearest the torch, no further from it than within, or null.
func _nearest(within: float):
	var best = null
	for e in enemies:
		if not e.dead and e.pos.distance_to(torch) <= within and (best == null or e.pos.distance_to(torch) < best.pos.distance_to(torch)):
			best = e
	return best


## The torch fires a spark (Config.SPARK) at target. False, and nothing fired, when there is none.
func _spark_at(target) -> bool:
	if target == null:
		return false
	var from: Vector2 = torch + Config.SPARK.mouth
	sparks.append({ "pos": from, "vel": (target.pos - from).normalized() * Config.SPARK.speed, "life": Config.SPARK.life })
	events.append({ "kind": "shot", "pos": from })
	return true


## The beacon (beacon_every): the keeper's own blow has just landed on e in the torch's light, so the torch fires a
## spark at once, at e if it still lives and else at the enemy nearest the torch that a spark flies far enough to
## reach (in the light or not), at most once every beacon_every seconds. The torch's own sparks (spark_every) come as
## they would without it.
func _beacon(e) -> void:
	var every: float = mod("beacon_every", 0.0)
	if every > 0.0 and not dark and time >= next_beacon and in_light(e.pos) and _spark_at(_nearest(Config.SPARK.speed * Config.SPARK.life) if e.dead else e):
		next_beacon = time + every


## The thorn cloak pricks every enemy pressed up against you every so often, besides hurting the ones that hit you.
func _prickle() -> void:
	var every: float = mod("thorn_every", 0.0)
	if every <= 0.0 or time < next_thorn or player.dead:
		return
	next_thorn = time + every
	var reach: float = stats.radius + mod("thorn_reach", 0.0)
	for e in enemies:
		if not e.dead and e.pos.distance_to(player.pos) < e.T.radius + reach:
			_damage(e, mod("prickle", 0), player.pos)


## Sparks fly straight and burn the first enemy they touch.
func _sparks() -> void:
	for sp in sparks:
		sp.pos += sp.vel * Config.STEP
		sp.life -= Config.STEP
		for e in enemies:
			if not e.dead and sp.pos.distance_to(e.pos) < e.T.radius + Config.SPARK.radius:
				_damage(e, Config.SPARK.damage, sp.pos - sp.vel * Config.STEP, false, 1.0, true)
				sp.life = 0.0
				break
	sparks = sparks.filter(func(sp): return sp.life > 0.0)


## Whether a living enemy's body comes within attack_range() of from: what the auto_attack upgrade attacks. A chop
## asks more: that an enemy is inside the round it would come down on, turned as a pressed attack turns (aim).
func foe_in_reach(from: Vector2) -> bool:
	if stats.attack == "chop":
		var face := aim(from, player.face)
		for e in enemies:
			if not e.dead and in_chop(e.pos, e.T.radius, from, face):
				return true
		return false
	var r: float = attack_range()
	for e in enemies:
		if not e.dead and from.distance_to(e.pos) - e.T.radius < r:
			return true
	return false


## The combo's finisher lands (Player): the ground shakes round the keeper out to its reach (a "wave" of dust), and
## with the tremor upgrade it hurts and throws back every enemy within tremor_reach more.
func tremor(from: Vector2) -> void:
	var dmg: int = mod("tremor_damage", 0)
	if dmg <= 0:
		events.append({ "kind": "wave", "pos": from, "radius": reach(), "ring": "dust" })
		return
	_shove(from, reach() + mod("tremor_reach", 0.0), mod("tremor_push", 1.0), "dust", dmg)


## Whether no living enemy's body comes within r of at: where the combo's step into a blow may take the keeper.
func clear_of_foes(at: Vector2, r: float) -> bool:
	for e in enemies:
		if not e.dead and at.distance_to(e.pos) < e.T.radius + r:
			return false
	return true


## A swing turns toward the nearest enemy within aim range, so backing off and swinging works. Otherwise it keeps face.
func aim(from: Vector2, face: Vector2) -> Vector2:
	var best = null
	var aim_range: float = attack_range() + stats.aim_slack
	for e in enemies:
		var d: float = from.distance_to(e.pos) - e.T.radius
		if d < aim_range and (best == null or d < from.distance_to(best.pos) - best.T.radius):
			best = e
	return face if best == null else (best.pos - from).normalized()


## The player's swing lands, on every step from PLAYER.attack_hit_at to attack_hit_until: hit everything in it
## (in_blow: the swing, or a chop's round) that this swing has not hit yet.
func melee(p) -> void:
	var lit: int = mod("lit_damage", 0) if in_light(p.pos) else 0
	for e in enemies:
		if not e.dead and not p.struck.has(e) and in_blow(e.pos, e.T.radius):
			p.struck.append(e)
			var more := 0
			if stats.has("bane") and e.T.get("boss", false) and not e.decoy and (not e.T.get("dark_proof", false) or in_light(e.pos)):
				boss_blows += 1 # the knight's camp bane: every so many blows that land on a boss cut deeper
				more = stats.bane_damage if boss_blows % stats.bane == 0 else 0
			var blow := combo_blow() # the combo's finisher cuts deeper and throws further
			more += lit + Gear.blow_more(self, p, e) + blow.damage + int(_combo_more("thrust_damage", "finisher_damage"))
			_damage(e, stats.damage + more, p.pos, true, stats.push * blow.push, false, more)
	Gear.after_blow(self, p)
	for b in blobs:
		if b.left > 0.0 and in_blow(b.pos, b.radius):
			_pop(b, false)
	if not arrows.is_empty():
		Realm.cut_arrows(self)


## A spitter's blob bursts where it is: on the keeper (hurt), or under a blow or an ember.
func _pop(b: Dictionary, hurt: bool) -> void:
	b.left = 0.0
	events.append({ "kind": "splat", "pos": b.pos, "hurt": hurt })


## What the spitters spat flies straight along its line, slowly, and is gone at the end of it or at the field's edge.
## One that touches the keeper hurts it and bursts (it passes a keeper who cannot be hurt just now); a blow that
## reaches one bursts it (melee, _bolts).
func _blobs() -> void:
	if blobs.is_empty():
		return
	for b in blobs:
		if b.left <= 0.0:
			continue
		var go: float = minf(b.speed * Config.STEP, b.left)
		b.pos += b.dir * go
		b.left -= go
		if not field.has_point(b.pos):
			b.left = 0.0
		elif b.pos.distance_to(player.pos) < b.radius + stats.radius and player.hurt(b.pos - b.dir):
			_pop(b, true)
	blobs = blobs.filter(func(b): return b.left > 0.0)


## A shooter's attack lets go (at PLAYER.attack_hit_at into it): one ember along the facing (World.aim turned it), or
## with the spin upgrade as a shooter has it, every few shots a fan of three, Config.CHARACTERS' bolt.spread apart.
func shoot(p) -> void:
	var every: int = mod("spread_every", 0)
	var fan: Array = [0.0]
	if every > 0 and p.swings % every == 0:
		fan = [-stats.bolt.spread, 0.0, stats.bolt.spread]
	var pierce: int = stats.bolt.pierce + mod("pierce_bonus", 0)
	if first_shot and stats.get("first_pierce", false): # the camp's first ember of the night goes through everything
		pierce = Config.ENEMY.pierce_all
	first_shot = false
	for turn in fan:
		bolts.append({ "pos": p.pos, "dir": p.face.rotated(turn), "left": bolt_range(), "radius": bolt_radius(),
			"pierce": pierce, "hit": [] })
	events.append({ "kind": "cast", "pos": p.pos })


## Whether an ember that flies from a to b this step touches a body of radius r at at: the body comes within the
## ember's radius of the stretch it flew. The painter draws the ember as a disc of that radius (src/art/painter.gd),
## so whatever it is seen to touch, it hits.
static func in_bolt(a: Vector2, b: Vector2, radius: float, at: Vector2, r: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < radius + r


## The keeper's embers fly straight for their range and burn what they touch: more in the light (bolt.lit_bonus,
## and the fire blade as a shooter has it); one goes through pierce enemies (lit_pierce more where the one it burns
## stands in the light), and stops at the next, where it bursts (pierce_burst: on each it goes through as well).
func _bolts() -> void:
	if bolts.is_empty():
		return
	var B: Dictionary = stats.bolt
	for b in bolts:
		var go: float = minf(B.speed * Config.STEP, b.left)
		var from: Vector2 = b.pos
		b.pos = from + b.dir * go
		b.left -= go
		for s in blobs: # bursting a blob does not stop the ember
			if s.left > 0.0 and in_bolt(from, b.pos, b.radius, s.pos, s.radius):
				_pop(s, false)
		for e in enemies:
			if e.dead or b.hit.has(e) or not in_bolt(from, b.pos, b.radius, e.pos, e.T.radius):
				continue
			b.hit.append(e)
			var lit: bool = lit_for_keeper(e.pos, e.T.radius) and not e.T.get("unlit", false) # the night lord drinks the light
			var more: int = (B.lit_bonus + mod("lit_damage", 0)) if lit else 0
			_damage(e, B.damage + more, e.pos - b.dir, true, B.push, true, more)
			if e.dead and stats.has("chain_burst"): # the gear's cinder rod: an ember's kill bursts once more
				_splash(e)
			if b.hit.size() > b.pierce + (B.lit_pierce if lit else 0):
				b.left = 0.0
				_splash(e) # it bursts where it stops: on the last enemy it burns (pierce_burst: on each it goes through too)
				break
			if mod("pierce_burst", false):
				_splash(e)
	bolts = bolts.filter(func(b): return b.left > 0.0)


## Whether a body of radius r at at is inside an ember's burst centred on centre: its edge comes within splash pixels.
## The painter's burst ring ends at that radius (src/art/effects.gd), so what it is seen to cover, it burns.
static func in_splash(centre: Vector2, splash: float, at: Vector2, r: float) -> bool:
	return centre.distance_to(at) < splash + r


## An ember burst on e: splash_damage on every other enemy in it (in_splash), struck from e's middle. Taken before
## any of it lands, so the halves of a big slime it breaks are not burned by the same burst.
func _splash(e) -> void:
	var B: Dictionary = stats.bolt
	var centre: Vector2 = e.pos
	events.append({ "kind": "burst", "pos": centre, "radius": B.splash })
	var caught := enemies.filter(func(o): return o != e and not o.dead and in_splash(centre, B.splash, o.pos, o.T.radius))
	for o in caught:
		_damage(o, B.splash_damage, centre, true, B.splash_push, true)


## A blow of n lands on e, struck from from (by the sword when blade). The dark protects some enemies; a thief drops
## its log when it dies; a big slime breaks into smaller ones, which join the fight at the end of the step; with the
## vampire upgrade enough sword kills heal you (vamp_need(); kills made at full health wait for the next hurt).
## fire: an ember (the keeper's, its burst, the torch's sparks), which a shieldman's shield does not stop. more: the
## share of n that is a bonus on the plain blow (the light's, the bane's, the spear's tip...), which only the screen reads.
func _damage(e, n: int, from: Vector2, blade := false, push := 1.0, fire := false, more := 0) -> void:
	if e.dead:
		return
	var dir: Vector2 = (e.pos - from).normalized()
	if e.T.get("dark_proof", false) and not in_light(e.pos) and not (blade and lamp_lit(e.pos, e.T.radius)):
		events.append({ "kind": "passed", "pos": e.pos, "dir": dir, "enemy": e.kind, "tier": e.tier })
		return
	if e.decoy: # only smoke: it breaks, and is worth nothing
		e.fade(self)
		return
	if e.pattern == "shield" and not fire and Foes.blocks(e, from): # a shieldman's shield up, the blow from its front (embers burn past the wood)
		events.append({ "kind": "blocked", "pos": e.pos + e.guard * e.T.radius, "dir": dir, "enemy": e.kind, "tier": e.tier })
		return
	if e.T.get("final", false): # the night lord: embers spill where it is struck; staggered, it takes more
		if e.move == "stagger":
			more = n * Config.FINALE.stagger_mult - n + more
			n *= Config.FINALE.stagger_mult
		Realm.spill(self, e.pos - dir * e.T.radius)
	e.hit(n, from, push)
	events.append({ "kind": "kill" if e.dead else "hit", "pos": e.pos, "dir": dir, "enemy": e.kind, "tier": e.tier, "dmg": n, "big": more > 0 })
	if blade:
		_beacon(e)
	if not e.dead:
		return
	Foes.unclings(e, self)
	if e.T.get("final", false):
		Realm.relight(self)
	score += e.T.get("score", Config.SCORE.kill)
	if e.T.get("boss", false):
		bosses_killed += 1
	Gear.killed(self, e, blade)
	if blade and stats.has("kill_fuel"): # the woodcutter's camp ember_axe: each kill by its own blow feeds the fire
		if dark: # or, the torch swallowed, the lantern: as large a share of it as of the torch's tank
			lantern = minf(1.0, lantern + stats.kill_fuel / T.max_fuel)
		else:
			fuel = minf(max_fuel(), fuel + stats.kill_fuel)
	if e.T.get("poison", false):
		puddles.append({ "pos": e.pos, "radius": Config.POISON.puddle_radius, "life": Config.POISON.puddle_life })
	if mod("haste_time", 0.0) > 0.0:
		haste_until = time + mod("haste_time", 0.0)
	if blade:
		_spoils(e)
	var thirst := vamp_need()
	if blade and thirst > 0:
		blade_kills = mini(blade_kills + 1, thirst)
		if blade_kills >= thirst and player.hp < max_hp() and not player.dead:
			blade_kills = 0
			player.hp = mini(max_hp(), player.hp + mod("vamp_heal", 0))
			events.append({ "kind": "healed", "pos": player.pos })
	if e.carrying:
		logs.append(e.pos)
	for i in e.splits:
		var side := -1.0 if i % 2 == 0 else 1.0
		var half = Enemy.new(e.T.splits_into, e.pos + Vector2(side * Config.ENEMY.split_spread, 0.0), e.tier)
		half.knock = Vector2(side * Config.ENEMY.split_knock, 0.0)
		born.append(half)
		if player.attack_t >= 0.0:
			player.struck.append(half) # the swing that broke it does not also cut its halves


## What the keeper's own blow leaves where it killed e: now and then a log (log_chance, rolled only by one who has
## it), and a spark thrown at the nearest other enemy within kindle_reach of it (the torch's kind of spark: it burns
## the first enemy it touches, and its kills throw none).
func _spoils(e) -> void:
	var chance: float = mod("log_chance", 0.0)
	if chance > 0.0 and rng.chance(chance):
		logs.append(e.pos.clamp(field.position, field.end))
	var reach: float = mod("kindle_reach", 0.0)
	var target = null
	for o in enemies if reach > 0.0 else []:
		var d: float = o.pos.distance_to(e.pos) - o.T.radius
		if o != e and not o.dead and d < reach and (target == null or d < target.pos.distance_to(e.pos) - target.T.radius):
			target = o
	if target != null:
		sparks.append({ "pos": e.pos, "vel": (target.pos - e.pos).normalized() * Config.SPARK.speed, "life": Config.SPARK.life })
		events.append({ "kind": "shot", "pos": e.pos })


## How many sword kills the vampire blade wants for a heal tonight (0 without it): vamp_kills up to night vamp_from,
## and vamp_grow times as many on each night after it (rounded), so it keeps up with crowds that grow by a share
## every night: they give kills in plenty, and a want that grew by a fixed number would soon heal you every few
## seconds again.
func vamp_need() -> int:
	var first: int = mod("vamp_kills", 0)
	return 0 if first == 0 else roundi(first * pow(mod("vamp_grow", 1.0), maxi(0, night - mod("vamp_from", 0))))


func _spawns() -> void:
	if time >= next_spawn:
		var row := _night_row()
		next_spawn = time + spawn_gap()
		var kind := _who(who())
		var at := _edge_point()
		var tier := _tier()
		enemies.append(Enemy.new(kind, at, tier))
		var company: Array = row.get("with", {}).get(kind, [])
		for i in company.size():
			enemies.append(Enemy.new(company[i], _beside(at, i), tier))
	for b in bosses_due:
		if b.from == null and time >= b.at - Config.BOSS.warn:
			b.from = _edge_point()
			events.append({ "kind": "boss_coming", "enemy": b.kind, "pos": b.from })
	while not bosses_due.is_empty() and bosses_due[0].from != null and time >= bosses_due[0].at:
		var b: Dictionary = bosses_due.pop_front()
		var boss = _boss(b.kind, b.from)
		enemies.append(boss)
		events.append({ "kind": "boss", "enemy": boss.kind, "pos": boss.pos })
	for s in surges_due:
		if s.from == null and time >= s.at - Config.SURGE.warn:
			s.from = _edge_point()
			events.append({ "kind": "pack_coming", "enemy": s.kind, "pos": s.from, "count": s.size })
	while not surges_due.is_empty() and surges_due[0].from != null and time >= surges_due[0].at:
		var s: Dictionary = surges_due.pop_front()
		var tier := _tier()
		var apart: float = Config.SURGE.own.get(s.kind, {}).get("apart", 0.0)
		enemies.append(Enemy.new(s.kind, s.from, tier))
		for i in s.size - 1:
			if apart > 0.0:
				later(apart * (i + 1), func(): enemies.append(Enemy.new(s.kind, s.from, tier)))
			else:
				enemies.append(Enemy.new(s.kind, _beside(s.from, i), tier))
		events.append({ "kind": "pack", "enemy": s.kind, "pos": s.from, "count": s.size })
	if time >= next_wood:
		next_wood = time + Config.WOOD.every * minf(1.0, Config.WOOD.pace / burn()) * mod("wood_mult", 1.0) * R.get("wood_mult", 1.0) # a region whose ground slows the hauling grows wood sooner
		if logs.size() < Config.WOOD.max_on_ground + mod("wood_extra", 0):
			var spot = _free_spot(Config.WOOD.keep_away, grove if grove != null and rng.chance(Config.TERRAIN.grove_share) else null) # the forest's edge grows most of the wood
			if spot != null and camp_level(meta, "near_wood") > 0: # the camp's near wood: pulled toward the torch
				var to: Vector2 = Realm.wood_anchor(self, spot) # (in the finale, toward the brazier nearest it)
				var away: Vector2 = spot - to
				spot = to + away.normalized() * maxf(Config.WOOD.keep_away, away.length() * camp_value(meta, "near_wood"))
			if spot != null:
				logs.append(spot)
	if time >= next_berry:
		next_berry = time + Config.BERRY.every * mod("berry_mult", 1.0) * berry_every()
		if berries.size() < Config.BERRY.max_on_ground and not stats.has("no_berries"): # the gear's fang necklace: none
			var spot = _free_spot(Config.BERRY.keep_away)
			if spot != null:
				berries.append(spot)


## Seconds from one of the trickle's enemies to the next right now: tonight's gap (_gap_at), further apart on a
## night with surges (surge_slow) and as the omen has it (gap_mult).
func spawn_gap() -> float:
	var gap: float = _gap_at(time) * surge_slow * mod("gap_mult", 1.0)
	return gap * Config.MASTERY.levels[mastery - 1].spawn if mastery > 0 else gap


## Tonight's gap at t seconds into the night, before surges and omens: the row's (from dusk to just before dawn),
## shorter on every night past the table, but never under LATER_NIGHTS.min_gap; on a boss night, further apart.
func _gap_at(t: float) -> float:
	var row := _night_row()
	var apart: float = lerpf(row.spawn[0], row.spawn[1], clampf(t / N.length, 0.0, 1.0)) * pow(Config.LATER_NIGHTS.spawn, _nights_past())
	return maxf(apart, Config.LATER_NIGHTS.min_gap) * (Config.BOSS.spawn_mult if _boss_night() else 1.0)


## Dusk: what tonight brings is settled. Its omen is drawn, then the night is planned under it.
func _dusk() -> void:
	omen = _draw_omen()
	_plan_night()
	Realm.dusk(self)


## Tonight under its omen: when the first berry comes, its bosses, its surges. On the run's first boss night the
## order the boss kinds take turns in is drawn first (boss_order): nights before it draw nothing for it.
func _plan_night() -> void:
	next_berry = Config.BERRY.first * mod("berry_mult", 1.0) * berry_every()
	if _boss_night() and boss_order.is_empty():
		boss_order = Config.BOSS.kinds.duplicate()
		for i in range(boss_order.size() - 1, 0, -1): # Fisher-Yates on the run's rng: Array.shuffle() uses Godot's global one
			var j: int = rng.index(i + 1)
			var kind: String = boss_order[i]
			boss_order[i] = boss_order[j]
			boss_order[j] = kind
	bosses_due = _plan_bosses()
	_plan_surges()


## Tonight's omen: one roll over the omens that may come (not last night's, and none before its own from). Before
## Config.OMEN.from there is none, and nothing is rolled.
func _draw_omen() -> String:
	if night < Config.OMEN.from:
		return ""
	var last := omen
	var pool: Array = Config.OMENS.keys().filter(func(id): return id != last and night >= Config.OMENS[id].get("from", 0))
	return pool[rng.index(pool.size())]


## Tonight's share of each enemy kind: its row's who, each kind the omen names multiplied by what it says.
func who() -> Dictionary:
	var shares: Dictionary = _night_row().who
	var bent: Dictionary = mod("kinds", {})
	if bent.is_empty():
		return shares
	var out := {}
	for kind in shares:
		out[kind] = shares[kind] * bent.get(kind, 1.0)
	return out


## How many packs come tonight and the most one holds (Config.SURGE.packs): [count, most], [0, 0] before from.
func surge_packs() -> Array:
	var out := [0, 0]
	for r in Config.SURGE.packs:
		if night >= maxi(r.from, Config.SURGE.from):
			out = [r.count, r.most]
	return out


## Plans tonight's surges (surges_due) and how much further apart the trickle comes for them (surge_slow: it gives
## up Config.SURGE.makes_up of what the packs hold). Each pack's kind and time are rolled here; its edge when it is
## warned of, its tier when it comes.
func _plan_surges() -> void:
	surges_due = []
	surge_slow = 1.0
	var S: Dictionary = Config.SURGE
	var packs := surge_packs()
	var shares := who()
	var kinds := {}
	for kind in shares:
		if S.kinds.has(kind):
			kinds[kind] = shares[kind]
	var count: int = packs[0]
	if count == 0 or kinds.is_empty():
		return
	var bodies := _bodies_tonight()
	var size: int = mini(packs[1], roundi(S.share * bodies / count))
	if size < 2:
		return
	var part: float = N.length * (S.at[1] - S.at[0]) / count
	var held := 0
	for i in count:
		var kind := _who(kinds)
		var at: float = N.length * S.at[0] + part * (i + rng.next())
		surges_due.append({ "kind": kind, "at": at, "size": pack_size(kind, size), "from": null })
		held += pack_size(kind, size)
	surge_slow = bodies / (bodies - held * S.makes_up)


## How many a pack of kind holds on a night whose packs hold size: size, or the kind's own most (Config.SURGE.own)
## where that is fewer.
static func pack_size(kind: String, size: int) -> int:
	return mini(size, Config.SURGE.own.get(kind, {}).get("most", size))


## How many enemies the trickle alone would bring tonight, were there no surges: one every gap from the first,
## each with its company (the row's with) at tonight's shares.
func _bodies_tonight() -> float:
	var spawns := 0
	var t: float = N.first_spawn
	while t < N.length:
		spawns += 1
		t += _gap_at(t) * mod("gap_mult", 1.0)
	var with: Dictionary = _night_row().get("with", {})
	var shares := who()
	var total := 0.0
	var each := 0.0
	for kind in shares:
		total += shares[kind]
		each += shares[kind] * (1 + with.get(kind, []).size())
	return spawns * each / total


## Surges on their way that the screen has been told of: [{ kind, at, size, from }], from where each will come.
func surges_coming() -> Array:
	return surges_due.filter(func(s): return s.from != null)


## Whether bosses come tonight (a region's on its nights, and on its endless on those nights coming round again).
func _boss_night() -> bool:
	if not R.is_empty():
		return R.bosses.has(region_night())
	return night % Config.BOSS.every == 0


## Which bosses come tonight, in the order they come ([] on a night without): Config.BOSS.counts of them, the kinds
## taking turns from boss night to boss night and, on a night with several, from one boss to the next (so they are
## different kinds), in this run's order (boss_order).
func boss_kinds() -> Array:
	if not _boss_night():
		return []
	if not R.is_empty(): # a region's: its own kinds, or the run's boss order at its turn (turn)
		var B: Dictionary = R.bosses[region_night()]
		var order: Array = boss_order if not boss_order.is_empty() else Config.BOSS.kinds # drawn at its first boss night's dusk
		return B.kinds if B.has("kinds") else [order[(B.turn + round_of() * R.bosses.size()) % order.size()]] # on round after round
	var count := 0
	for r in Config.BOSS.counts:
		if night >= r.from:
			count = r.count
	var out := []
	for i in count:
		out.append(boss_order[(night / Config.BOSS.every - 1 + i) % boss_order.size()])
	return out


## Tonight's bosses, each with the night time it comes: BOSS.at into the night, each next one BOSS.apart later.
func _plan_bosses() -> Array:
	var out := []
	var kinds := boss_kinds()
	for i in kinds.size():
		var at: float = R.bosses[region_night()].get("at", Config.BOSS.at) if not R.is_empty() else Config.BOSS.at # a region may bring its boss sooner
		out.append({ "kind": kinds[i], "at": N.length * at + Config.BOSS.apart * i, "from": null })
	return out


## Bosses on their way that the screen has been told of: [{ kind, at, from }], from where each will come.
func bosses_coming() -> Array:
	return bosses_due.filter(func(b): return b.from != null)


## What a boss of kind's hp and summons are multiplied by tonight (Config.BOSS.strength): gentle on the first boss
## night (by its kind's opens as well), stronger on each one after it, up to most. A region's: the strength its night
## names, more at a mastery level, and on its endless more each time its nights come round (Config.REGION_ENDLESS).
func boss_strength(kind: String) -> float:
	if not R.is_empty():
		var E: Dictionary = Config.REGION_ENDLESS
		var on: float = minf(E.boss_most, 1.0 + E.boss_grow * round_of())
		var n := region_night()
		return (R.bosses[n].strength if R.bosses.has(n) else 1.0) * (1.0 + Config.MASTERY.boss_strength * mastery) * on
	var S: Dictionary = Config.BOSS.strength
	var before: int = night / Config.BOSS.every - 1
	return minf(S.most, S.first + S.grow * before) * (S.opens[kind] if before == 0 else 1.0)


## A boss of kind coming out of the dark at at, as strong as tonight makes it (boss_strength): its hp rounded up to a
## whole Config.HEART (Enemy.scaled_hp),
## the enemies it calls and those it breaks into rounded, never under one. Its row, and so its score, stays as it is.
func _boss(kind: String, at: Vector2):
	var boss = Enemy.new(kind, at)
	var k := boss_strength(kind)
	boss.full_hp = Enemy.scaled_hp(boss.T.hp, k)
	boss.hp = boss.full_hp
	if boss.T.has("summon"):
		boss.summons = maxi(1, roundi(boss.T.summon.count * k))
		boss.summon_kind = R.get("summon", {}).get(kind, boss.summon_kind) # a region's twist on what it calls
	if boss.splits > 0:
		boss.splits = maxi(1, roundi(boss.splits * k))
	return boss


## This night's row of the run's table (night_table); nights past it use its last row, but a finale region's endless
## (the heart's) only on the lord's nights: its other nights past the table use the row before it.
func _night_row() -> Dictionary:
	var table := night_table()
	if night > table.size() and R.get("finale", false) and not Realm.finale_night(self):
		return table[table.size() - 2]
	return table[mini(night, table.size()) - 1]


## The nights' rows this run goes through: the region's own (nights_table), or Config.NIGHTS.
func night_table() -> Array:
	return R.get("nights_table", Config.NIGHTS)


## How many nights past the end of the table this one is (night_table: Config.NIGHTS for the classic endless).
func _nights_past() -> int:
	return maxi(0, night - night_table().size())


## Fuel the torch uses per second tonight, before upgrades.
func burn() -> float:
	return _night_row().burn + Config.LATER_NIGHTS.burn * _nights_past()


## Tonight's shares of each tier (Config.TIER_NIGHTS; a journey's mastery level's, Config.MASTERY), or [] before the
## first row: then every enemy is tier 1.
func tier_shares() -> Array:
	if mastery > 0:
		return Config.MASTERY.levels[mastery - 1].tiers
	var shares := []
	for r in Config.TIER_NIGHTS:
		if night >= r.from:
			shares = r.shares
	return shares


## How strong what comes out of the dark is: one roll over tonight's tier_shares(), none on a night without them.
func _tier() -> int:
	var shares := tier_shares()
	if shares.is_empty():
		return 1
	var roll: float = rng.next() * shares.reduce(func(a, b): return a + b, 0.0)
	for i in shares.size():
		roll -= shares[i]
		if roll < 0.0:
			return i + 1
	return shares.size()


## Which kind comes out of the dark: one roll over the shares in a night's row.
func _who(shares: Dictionary) -> String:
	var total := 0.0
	for kind in shares:
		total += shares[kind]
	var roll: float = rng.next() * total
	for kind in shares:
		roll -= shares[kind]
		if roll < 0.0:
			return kind
	return shares.keys()[-1]


## Which way a point from _edge_point() runs along its edge: across on the top and bottom, down on the sides.
func _along_edge(at: Vector2) -> Vector2:
	var f := arena.grow(Config.ENEMY.edge)
	return Vector2.RIGHT if is_equal_approx(at.y, f.position.y) or is_equal_approx(at.y, f.end.y) else Vector2.DOWN


## Where the i-th (from 0) of those that come beside an enemy at at appears: along its edge, Config.ENEMY.with_gap
## apart, one each side in turn.
func _beside(at: Vector2, i: int) -> Vector2:
	return at + _along_edge(at) * Config.ENEMY.with_gap * (i / 2 + 1) * (1.0 if i % 2 == 0 else -1.0)


## A point just outside a random screen edge.
func _edge_point() -> Vector2:
	var f := arena.grow(Config.ENEMY.edge)
	var t: float = rng.next() * 2.0 * (f.size.x + f.size.y)
	if t < f.size.x:
		return Vector2(f.position.x + t, f.position.y)
	t -= f.size.x
	if t < f.size.y:
		return Vector2(f.end.x, f.position.y + t)
	t -= f.size.y
	if t < f.size.x:
		return Vector2(f.end.x - t, f.end.y)
	return Vector2(f.position.x, f.end.y - (t - f.size.x))


## A random spot in tonight's arena (or in within, a part of it) at least keep_away from the torch, off every wall
## and brazier, or null when the tries run out.
func _free_spot(keep_away: float, within = null):
	var f: Rect2 = (arena if within == null else within).grow(-8.0)
	for i in Config.SPOT_TRIES:
		var p := Vector2(rng.range_f(f.position.x, f.end.x), rng.range_f(f.position.y, f.end.y))
		if p.distance_to(torch) >= keep_away and (walls.is_empty() or not Realm.in_wall(walls, p, Config.PLAYER.radius + Config.RUBBLE.around)) and braziers.all(func(b): return p.distance_to(b.pos) >= Config.FINALE.brazier.reach * 2.0): # where the keeper can reach it from any side
			return p
	return null


## Whether a point is in the mud: within a patch's radius of its middle. The painter fills exactly the pixels whose
## middles are (src/art/painter.gd's disc_image), so the mud you see is the mud that slows you.
func in_bog(p: Vector2) -> bool:
	for b in bogs:
		if p.distance_to(b.pos) < b.radius:
			return true
	return false


## How fast the ground lets the keeper walk at p: the region's bog slow in the mud, 1 elsewhere.
func ground_speed(p: Vector2) -> float:
	return R.bog.slow if not bogs.is_empty() and in_bog(p) else 1.0


## And an enemy of row row (one that flies is not slowed).
func enemy_ground_speed(p: Vector2, row: Dictionary) -> float:
	return R.bog.enemy_slow if not bogs.is_empty() and not row.get("flies", false) and in_bog(p) else 1.0


## Whether a point is in a poison puddle.
func in_puddle(p: Vector2) -> bool:
	for pd in puddles:
		if p.distance_to(pd.pos) < pd.radius:
			return true
	return false


## Poison puddles dry up; one the keeper stands in poisons them (Config.POISON.puddle_time, kept up while they stay).
func _puddles() -> void:
	for pd in puddles:
		pd.life -= Config.STEP
	puddles = puddles.filter(func(pd): return pd.life > 0.0)
	if not player.dead and in_puddle(player.pos):
		player.poison_t = maxf(player.poison_t, Config.POISON.puddle_time)
