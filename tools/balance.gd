## Plays the bot over many seeds and each offer slot, and prints how far it gets. A tuning aid, not a gate:
## ./verify --balance          from the first night, for at most STEPS (about the tenth night)
## ./verify --balance --late   from the dusk of night LATE_FROM (World.begin_at: the offers of the nights before it
##                             drawn and taken by the same slot), for at most LATE_STEPS, to see the late nights
## --char=ID                   with that character (Config.CHARACTERS; the knight by default), --char=all for each
## --region=ID                 a journey through that region (Config.REGIONS), --region=all for each: how often the
##                             bot clears it, and the night it falls on when it does not
## --endless                   with --region=ID (or all): that region's endless (Config.REGION_ENDLESS) instead, for
##                             at most STEPS (LONG_STEPS with --long), counted as the classic endless is
## --long                      for at most LONG_STEPS (about the twentieth night) instead of STEPS, so a strong run
##                             is not counted where the shorter run leaves it standing (with --meta=max: the camp's gain)
## --mastery=N                 a journey at that mastery level (Config.MASTERY)
## --meta=typical              with what a player has bought after clearing the forest once or twice (TYPICAL)
## --meta=max                  with every camp item at its last level (Config.CAMP); --meta=vigor:2,haul:1 with those;
##                             without it, none: the bot never reads the player's saved camp (src/meta.gd), so a
##                             balance run is a clean profile
## --gear=best                 a journey worn with each character's BEST gear (src/sim/gear.gd; endless wears none);
##                             --gear=spear:3,bog_boots with those (a level not given is +0); without it, none
extends RefCounted

const Replay := preload("res://tools/replay_test.gd")
const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const Gear := preload("res://src/sim/gear.gd")
const SEEDS := 20
const STEPS := 60 * 600 # a bot still standing after this long is counted where it stands
const LONG_STEPS := 60 * 60 * 20
## About 105 shards spent with sense after one or two forest clears (a clear pays some 125): a heart, a little fuel at
## the start, a little quicker hauling (the three that do the most for their price since the merge with main, where
## the head start's small upgrade takes a slot a later card wanted). What the swamp is tuned for.
const TYPICAL := { "vigor": 1, "kindling": 1, "haul": 1 }
## A sensible set of gear for each character, raised to +3 (its special awake): what --gear=best wears. Chosen from
## each item measured alone at +3 (docs/DECISIONS.md): the weapon, clothes and trinket that did each keeper most good.
const BEST := {
	"knight": "rapier:3,shadow_cloak:3,glass_charm:3",
	"woodcutter": "heavy_axe:3,iron_mail:3,fang_necklace:3",
	"mage": "cinder_rod:3,shadow_cloak:3,glass_charm:3",
}
const LATE_FROM := 10
const CLIMB_LEG := 45.0 # seconds a journey run is given for each walk up the heart's road on top of its nights
const LATE_STEPS := 60 * 60 * 12 # twelve nights: past the twentieth


## The camp levels --meta= asks for: "max", or "id:level,id:level"; none without it. With --gear=, its gear too.
static func meta_flag(args: Array) -> Dictionary:
	var out := _camp_flag(args)
	for a in args:
		if a.begins_with("--gear="):
			var worn := best_gear() if a == "--gear=best" else Gear.from_flag(a.substr(7))
			if not worn.is_empty():
				out.gear = worn
	return out


## BEST as a run wears it: each character its own set.
static func best_gear() -> Dictionary:
	var out := {}
	for who in BEST:
		out[who] = Gear.from_flag(BEST[who]).get(who, {})
	return out


static func _camp_flag(args: Array) -> Dictionary:
	for a in args:
		if a == "--meta=max":
			return max_meta()
		if a == "--meta=typical":
			return TYPICAL.duplicate()
		if a.begins_with("--meta="):
			var out := {}
			for pair in a.substr(7).split(","):
				if Config.CAMP.has(pair.get_slice(":", 0)):
					out[pair.get_slice(":", 0)] = int(pair.get_slice(":", 1))
			return out
	return {}


## Every camp item at its last level.
static func max_meta() -> Dictionary:
	return World.max_camp()


static func run(late := false, character := "knight", region := "", meta := {}, long := false, mastery := 0, endless := false) -> String:
	if character == "all":
		var each := []
		for id in Config.CHARACTERS:
			each.append(run(late, id, region, meta, long, mastery, endless))
		return "\n".join(each)
	if region == "all":
		var each := []
		for id in Config.REGIONS:
			each.append(run(late, character, id, meta, long, mastery, endless))
		return "\n".join(each)
	if region != "" and not endless:
		return _journey(character, region, meta, mastery)
	var lines := []
	var tag := "%s%s%s%s%s" % [" " + region + " endless" if region != "" else "", " (late)" if late else "", " (long)" if long else "", "" if character == "knight" else " " + character, _meta_tag(meta)]
	var all_fell := {}
	for slot in [1, 2, 3]:
		var fell := {} # night -> how many runs ended on it
		var ends := {}
		var nights := 0
		var score := 0
		for seed_value in range(1, SEEDS + 1):
			var m: Dictionary = _late(seed_value, slot, character, meta, region) if late else Replay.play(seed_value, slot, LONG_STEPS if long else STEPS, character, region, meta, 0, region != "").summary
			fell[m.night] = fell.get(m.night, 0) + 1
			all_fell[m.night] = all_fell.get(m.night, 0) + 1
			ends[m.phase] = ends.get(m.phase, 0) + 1
			nights += m.night
			score += m.score
		var by_night := []
		for night in range(LATE_FROM if late else 1, fell.keys().max() + 1):
			by_night.append("%d: %d" % [night, fell.get(night, 0)])
		lines.append("balance%s: bot taking slot %d over %d seeds: fell on night { %s }, mean night %.2f, ends %s, mean score %d" % [tag, slot, SEEDS, ", ".join(by_night), float(nights) / SEEDS, ends, score / SEEDS])
	var total := 0
	var count := 0
	for night in all_fell:
		total += night * all_fell[night]
		count += all_fell[night]
	var all_nights := []
	for night in range(LATE_FROM if late else 1, all_fell.keys().max() + 1):
		all_nights.append("%d: %d" % [night, all_fell.get(night, 0)])
	lines.append("balance%s: all slots: fell on night { %s }, mean night %.2f" % [tag, ", ".join(all_nights), float(total) / count])
	return "\n".join(lines)


## A region's journey over the seeds and slots: how many cleared it, and on which night the others fell.
static func _journey(character: String, region: String, meta: Dictionary, mastery := 0) -> String:
	var reg: Dictionary = Config.REGIONS[region]
	var steps: int = roundi(reg.nights * (Config.NIGHT.length + 30.0) * 60.0) # every night, and time for its last boss
	if reg.get("climb", false): # and the walks up the road between the heart's outposts
		steps += roundi((reg.nights - 1) * CLIMB_LEG * 60.0)
	var tag := "%s%s %s%s" % [region, " mastery %d" % mastery if mastery > 0 else "", character, _meta_tag(meta, character)]
	var lines := []
	var cleared_all := 0
	var fell_all := {}
	for slot in [1, 2, 3]:
		var cleared := 0
		var fell := {}
		for seed_value in range(1, SEEDS + 1):
			var m: Dictionary = Replay.play(seed_value, slot, steps, character, region, meta, mastery).summary
			if m.phase == "clear":
				cleared += 1
			else:
				fell[m.night] = fell.get(m.night, 0) + 1
				fell_all[m.night] = fell_all.get(m.night, 0) + 1
		cleared_all += cleared
		lines.append("balance %s: bot taking slot %d over %d seeds: cleared %d (%d%%), fell on night %s" % [tag, slot, SEEDS, cleared, 100 * cleared / SEEDS, _nights(fell, reg.nights)])
	lines.append("balance %s: all slots: cleared %d of %d (%d%%), fell on night %s" % [tag, cleared_all, 3 * SEEDS, 100 * cleared_all / (3 * SEEDS), _nights(fell_all, reg.nights)])
	return "\n".join(lines)


static func _nights(fell: Dictionary, last: int) -> String:
	var out := []
	for night in range(1, last + 1):
		out.append("%d: %d" % [night, fell.get(night, 0)])
	return "{ %s }" % ", ".join(out)


## One run from the dusk of night LATE_FROM: how it ended.
static func _late(seed_value: int, slot: int, character: String, meta := {}, region := "") -> Dictionary:
	var w = World.new(seed_value, character, region, meta, 0, region != "")
	w.begin_at(LATE_FROM, slot)
	var bot = Bot.new(slot)
	for s in LATE_STEPS:
		w.step(bot.frame(w))
		if World.ENDINGS.has(w.phase):
			break
	return { "phase": w.phase, "night": w.night, "score": w.score }


static func _meta_tag(meta: Dictionary, who := "knight") -> String:
	if meta.has("gear"):
		var camp := meta.duplicate()
		camp.erase("gear")
		var mine: Dictionary = meta.gear.get(who, {})
		return _meta_tag(camp) + " gear=" + (",".join(mine.keys().map(func(k): return "%s:%d" % [k, mine[k]])) if not mine.is_empty() else "none")
	if meta.is_empty():
		return ""
	if meta == TYPICAL:
		return " meta=typical"
	return " meta=max" if meta == max_meta() else " meta=" + ",".join(meta.keys().map(func(k): return "%s:%s" % [k, meta[k]]))
