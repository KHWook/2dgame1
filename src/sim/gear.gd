## Equipment (장비, Config.GEAR): what a keeper wears into a journey. A run is handed it with the camp's levels (World's
## meta, under "gear": character id -> { item -> level }), and from it the character's stats change once at the start
## (apply, through World.run_stats) and a few rules ask it as they act (the blow_more, after_blow, killed, walk,
## dash_ended hooks). Only a journey wears gear: World drops it from an endless run's meta. Pure data (S1).
## It also draws the chests a journey run ends with (chests): from the run's seed and the chest's number alone, never
## from the run's rng, so whether chests are drawn or not changes nothing in the run.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")


## Whether who can wear id: an item of Config.GEAR whose weapon is who's (clothes and trinkets fit everyone).
static func fits(id: String, who: String) -> bool:
	return Config.GEAR.has(id) and Config.GEAR[id].get("who", who) == who


static func slot(id: String) -> String:
	return Config.GEAR[id].slot


static func starter(id: String) -> bool:
	return Config.GEAR.get(id, {}).get("starter", false)


## The items a run's levels put on who, { item -> level }: what levels.gear[who] names that who can wear, the first of
## each slot, each level a whole number held within 0 and GEAR_RAISE.most. A starter does nothing and is left out.
## Anything else in a file or a flag (an odd type, an item of another keeper, a second weapon) is not worn.
static func worn(levels: Dictionary, who: String) -> Dictionary:
	var all = levels.get("gear", {})
	if typeof(all) != TYPE_DICTIONARY or typeof(all.get(who, {})) != TYPE_DICTIONARY:
		return {}
	var out := {}
	var taken := {}
	var mine: Dictionary = all.get(who, {})
	for id in mine:
		var n = mine[id]
		if typeof(id) != TYPE_STRING or not fits(id, who) or starter(id) or taken.has(slot(id)):
			continue
		if typeof(n) != TYPE_INT and typeof(n) != TYPE_FLOAT:
			continue
		taken[slot(id)] = true
		out[id] = clampi(int(n), 0, Config.GEAR_RAISE.most)
	return out


## An item's upside at a level (its row's values), and whether its special is awake there.
static func value(id: String, level: int):
	var values: Array = Config.GEAR[id].get("values", [0])
	return values[clampi(level, 0, values.size() - 1)]


static func special(level: int) -> bool:
	return level >= Config.GEAR_RAISE.special


## What the screen says an item does at a level: its upside with that level's number, its downside, its special.
static func up_text(id: String, level: int) -> String:
	var row: Dictionary = Config.GEAR[id]
	if not row.has("shown"):
		return row.up
	var shown: Array = row.shown
	return row.up % str(shown[clampi(level, 0, shown.size() - 1)])


## What the items worn by who do to its stats (out: Config.PLAYER with the character's and the camp's over it): the
## numbers each changes, and the keys its rules read (out.gear keeps what is worn, for the screen and the hooks).
static func apply(out: Dictionary, who: String, levels: Dictionary) -> void:
	var on := worn(levels, who)
	if on.is_empty():
		return
	out.gear = on.duplicate()
	var base: Dictionary = Config.PLAYER.duplicate()
	base.merge(Config.CHARACTERS[who].get("stats", {}), true)
	for id in on:
		_apply(out, id, on[id], base)
	out.hp = maxi(Config.HEART, out.hp)


## A share of the keeper's own hp (its character's, before the camp and the gear) as whole hearts (Config.HEART), at
## least one either way: what a "최대 체력 ±N%" item adds, so every keeper's hp stays whole hearts and the item always
## does something (docs/DECISIONS.md).
static func hp_share(base_hp: int, share: float) -> int:
	var hearts := maxi(1, roundi(absf(base_hp * share) / Config.HEART))
	return hearts * Config.HEART * (1 if share > 0.0 else -1)


## A share of a number of hp, rounded to a whole hp: a blow's "피해 +N%" of the keeper's own, a hit's "받는 피해 +N%".
static func share_of(hp: int, share: float) -> int:
	return roundi(hp * share)


static func _times(out: Dictionary, mult: float) -> void:
	for key in Config.ATTACK_TIMES:
		out[key] *= mult


static func _bolt(out: Dictionary) -> Dictionary:
	out.bolt = out.bolt.duplicate() # the table's own row stays as it is
	return out.bolt


static func _apply(out: Dictionary, id: String, n: int, base: Dictionary) -> void:
	var row: Dictionary = Config.GEAR[id]
	var v = value(id, n)
	var awake := special(n)
	match id:
		"spear":
			out.reach += v
			out.arc = row.arc
			if awake:
				out.tip = row.tip
				out.tip_damage = row.tip_damage
		"rapier":
			_times(out, v)
			out.reach += row.reach
			out.push *= row.push
			if awake:
				out.kill_charge = true
				out.charge_damage = row.charge_damage
		"heavy_axe":
			out.damage += share_of(base.damage, row.damage_share)
			out.chop = out.chop.duplicate()
			out.chop.radius += v
			_times(out, row.slow)
			if awake:
				out.quake = row.quake
		"hatchet":
			_times(out, v)
			out.chop = out.chop.duplicate()
			out.chop.radius += row.radius
			if awake:
				out.spin_every = mini(out.get("spin_every", row.spin_every), row.spin_every)
		"long_staff":
			_bolt(out).range += v
			out.bolt.lit_pierce = row.lit_pierce
			if awake:
				out.bolt.pierce += 1
		"cinder_rod":
			_bolt(out).splash += v
			out.bolt.range += row.range
			if awake:
				out.chain_burst = true
		"bog_boots":
			out.mud_proof = true
			out.speed *= v
			out.carry_speed *= v
			if out.carry > 1:
				out.carry -= 1
			else:
				out.carry_speed *= row.carry_slow
			if awake:
				out.poison_proof = true
		"wind_cloak":
			out.speed *= v
			out.carry_speed *= v
			out.hp += hp_share(base.hp, row.hp_share)
			if awake:
				out.hurt_haste = row.hurt_haste
		"iron_mail":
			out.hp += hp_share(base.hp, row.hp_share)
			out.invuln *= v
			out.speed *= row.slow
			out.carry_speed *= row.slow
			if awake:
				out.steady = true
		"shadow_cloak":
			out.dark_walk = v
			out.lit_walk = row.lit
			if awake:
				out.dark_carry = true
		"carrier_vest":
			out.carry_speed *= v
			out.speed *= row.slow
			if awake:
				out.log_bonus += row.log_bonus
		"hungry_ring":
			out.light_mult = v
			out.burn_mult = row.burn
			if awake:
				out.spark_every = row.spark_every
		"fang_necklace":
			out.fang = v
			out.fang_heal = row.heal_share
			out.fang_most = row.most
			out.no_berries = true
			if awake:
				out.boss_heal = true
		"feather":
			var had: float = out.get("dash_every", 0.0) # 0: none; the woodcutter throws from the first: the sooner
			out.dash_every = v if had <= 0.0 else minf(v, had)
			out.invuln *= row.invuln
			if awake:
				out.dash_shove = row.shove
		"glass_charm":
			out.damage += share_of(base.damage, row.damage_share)
			if out.has("bolt"):
				_bolt(out).damage += share_of(base.bolt.damage, row.damage_share)
			_times(out, v)
			out.hurt_more = share_of(base.hurt_hp, row.hurt_share)
			if awake:
				out.last_stand = 1


## The weapon sprite who swings this run (Config.GEAR's look): its worn weapon's, else "" (its own: src/art/looks.gd).
static func look(stats: Dictionary) -> String:
	for id in stats.get("gear", {}):
		if slot(id) == "weapon":
			return Config.GEAR[id].get("look", "")
	return ""


## Rule hooks (World calls them where the rules act; each does nothing without the item that asks for it).

## What more a blow of the keeper's (p) does to e: the spear's tip (its special: e's middle at least tip pixels
## inside the far end of the reach, Config.COMBO's thrust_tip more on the combo's thrust), and the rapier's charge
## (its special: the swing after one that killed).
static func blow_more(w, p, e) -> int:
	var more := 0
	var tip: float = w.stats.get("tip", 0.0) + (Config.COMBO.thrust_tip if w.combo_blow().turn == 0 else 0.0)
	if w.stats.has("tip") and not p.spin and e.pos.distance_to(p.pos) >= w.reach() - tip:
		more += w.stats.tip_damage
	if w.stats.has("kill_charge") and w.gear_state.get("charge", -1) == p.swings:
		more += w.stats.charge_damage
	return more


## After the blow of this step landed: the heavy axe's quake (its special), once a chop, the step it first lands: every
## enemy whose body comes within reach of the chop's round's middle and that the chop did not strike takes damage.
static func after_blow(w, p) -> void:
	if not w.stats.has("quake") or p.spin or w.stats.attack != "chop" or w.gear_state.get("quaked", -1) == p.swings:
		return
	w.gear_state.quaked = p.swings
	var q: Dictionary = w.stats.quake
	var at: Vector2 = w.chop_centre(p.pos, p.face)
	w.events.append({ "kind": "wave", "pos": at, "radius": q.reach, "ring": "dust" })
	for e in w.enemies:
		if not e.dead and not p.struck.has(e) and e.pos.distance_to(at) < q.reach + e.T.radius:
			w._damage(e, q.damage, at, false, q.push)


## An enemy just died (blade: by the keeper's own blow or ember): the rapier's charge for the next swing, the fang
## necklace's count toward a heal (kills made at full health wait for the next hurt; at most fang_most heals a
## night), its special's heal at a boss.
static func killed(w, e, blade: bool) -> void:
	var s: Dictionary = w.stats
	if s.has("kill_charge") and blade and s.attack != "shoot":
		w.gear_state.charge = w.player.swings + 1
	if s.has("fang"):
		w.gear_state.fang = mini(w.gear_state.get("fang", 0) + 1, s.fang)
		var night_key := "fang_%d" % w.night
		if w.gear_state.fang >= s.fang and w.player.hp < w.max_hp() and not w.player.dead and w.gear_state.get(night_key, 0) < s.fang_most:
			w.gear_state.fang = 0
			w.gear_state[night_key] = w.gear_state.get(night_key, 0) + 1
			w.player.hp = mini(w.max_hp(), w.player.hp + fang_heal(w))
			w.events.append({ "kind": "healed", "pos": w.player.pos })
	if s.has("boss_heal") and e.T.get("boss", false) and not w.player.dead and w.player.hp < w.max_hp():
		w.player.hp = w.max_hp()
		w.events.append({ "kind": "healed", "pos": w.player.pos })


## What the fang necklace heals: its share of the keeper's most hp right now, a whole hp.
static func fang_heal(w) -> int:
	return share_of(w.max_hp(), w.stats.fang_heal)


## How much faster or slower the keeper walks for what it wears, where it stands now: the shadow cloak's (lit_walk in
## the light, dark_walk out of it), the wind cloak's special while it cannot be hurt after a hit.
static func walk(w, p) -> float:
	var s: Dictionary = w.stats
	var k := 1.0
	if s.has("dark_walk"):
		k *= s.lit_walk if w.in_light(p.pos) else s.dark_walk
	if s.has("hurt_haste") and p.invuln > 0.0:
		k *= s.hurt_haste
	return k


## Whether a keeper carrying logs walks at its empty-handed speed: the shadow cloak's special, out of the light.
static func carries_free(w, p) -> bool:
	return w.stats.has("dark_carry") and not w.in_light(p.pos)


## A dash just ended: the feather's special throws back what stands round the keeper.
static func dash_ended(w, p) -> void:
	if w.stats.has("dash_shove"):
		w._shove(p.pos, w.stats.dash_shove.reach, w.stats.dash_shove.push, "dust")


## The chests a journey run ended with, one offer each: [{ items (GEAR_CHESTS.size ids), clear (the clear's offer),
## first (its first chest is the region's guaranteed item) }]. One for each boss killed (most GEAR_CHESTS.most), the
## last the clear's when cleared; none for an endless run (a region's too). first_clear: the region was not cleared
## before this run.
static func chests(w, first_clear: bool) -> Array:
	if w.endless:
		return []
	var count: int = mini(w.bosses_killed, Config.GEAR_CHESTS.most)
	var cleared: bool = w.phase == "clear"
	if cleared:
		count = maxi(count, 1)
	var out := []
	for i in count:
		var clear: bool = cleared and i == count - 1
		out.append(offer(w.seed_value, w.region, w.character, w.mastery, i, clear, clear and first_clear))
	return out


## One chest offer: GEAR_CHESTS.size items who can wear, none twice, none a starter. Each chest's rarity is drawn by
## the weights at mastery (one row up for the clear's), then an item of that rarity (any when none of it is left).
## first: the first chest is the region's own item (GEAR's region) instead.
static func offer(seed_value: int, region: String, who: String, mastery: int, index: int, clear: bool, first: bool) -> Dictionary:
	var C: Dictionary = Config.GEAR_CHESTS
	var rng := SimRng.new(hash([seed_value, region, who, mastery, index, clear]))
	var pool: Array = Config.GEAR.keys().filter(func(id): return fits(id, who) and not starter(id))
	var items := []
	if first:
		for id in pool:
			if Config.GEAR[id].get("region", "") == region:
				items.append(id)
				pool.erase(id)
				break
	var weights: Array = C.weights[clampi(mastery + (C.clear_lift if clear else 0), 0, C.weights.size() - 1)]
	while items.size() < C.size and not pool.is_empty():
		var roll: float = rng.next() * weights.reduce(func(a, b): return a + b, 0.0)
		var rarity := weights.size()
		for r in weights.size():
			roll -= weights[r]
			if roll < 0.0:
				rarity = r + 1
				break
		var of: Array = pool.filter(func(id): return Config.GEAR[id].rarity == rarity)
		if of.is_empty():
			of = pool
		var id: String = of[rng.index(of.size())]
		items.append(id)
		pool.erase(id)
	return { "items": items, "clear": clear, "first": first }


## Gear from a flag (main.gd's and the balance tool's --gear=): "id:level,id,..." (a level not given is 0), on every
## character that fits each item, the first of each slot: { character -> { item -> level } }. Unknown ids are left out.
static func from_flag(text: String) -> Dictionary:
	var out := {}
	for who in Config.CHARACTERS:
		var mine := {}
		var taken := {}
		for part in text.split(",", false):
			var id := part.get_slice(":", 0)
			if not fits(id, who) or starter(id) or taken.has(slot(id)):
				continue
			taken[slot(id)] = true
			mine[id] = clampi(int(part.get_slice(":", 1)) if ":" in part else 0, 0, Config.GEAR_RAISE.most)
		if not mine.is_empty():
			out[who] = mine
	return out
