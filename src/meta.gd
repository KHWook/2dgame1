## The camp's store (야영지) and the journey's progress, kept on disk between runs (user://meta.json): the ember shards
## (불씨 조각) the runs earned, the camp's levels they bought (Config.CAMP), and for each region (Config.REGIONS)
## whether it was cleared and the best it went; and the equipment (src/sim/gear.gd): what is owned, at what level and
## with how many spare copies, and what each character wears (a file from before it has none: nothing owned, nothing
## worn). A journey run's end leaves its chests (last_chests) to choose from; those not chosen yet are saved with the
## file ("chests", each with the region it came from), so a tab closed before choosing loses none: the next start offers
## them (src/main.gd). They stay out of the online save (to_data): a pending chest is this device's, and would come
## twice if another device took it too. Like src/records.gd it reads files, so it lives outside src/sim/ (S1):
## a run is handed the levels it starts with (World's meta) and they stay as they are for the whole run.
## A missing, broken or other-version file, or a field of the wrong type, is a fresh profile (or a fresh field), never
## an error: every value is checked by its type before it is compared or counted (a mismatched == is a script error).
## main.gd calls step() after every world step; the shards of a run are added once, on the step its ending begins.
## The demo bot, the replay and the balance tool never read this: their runs are a clean profile (run_levels).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const World := preload("res://src/sim/world.gd")
const Gear := preload("res://src/sim/gear.gd")

const VERSION := 1 # bump when the fields change; a file of another version is a fresh profile
const FILE := "user://meta.json"
const MOST_SHARDS := 1000000 # a count past this in a file is not one this game wrote
const MOST_CHESTS := 12 # chest offers kept waiting at most (a few runs' worth, never chosen); a file with more is not one this game wrote
const PART := "%s.part" # a save's own name until it is whole (as src/records.gd's)
const OLD_ENDLESS := "forest" # the region whose endless the endless played before regions had their own became (src/records.gd)

var path: String
var shards := 0
var levels := {} # Config.CAMP id -> level bought, from 1 (an item not bought is not here)
var chars := {} # character id -> { Config.CAMP_CHARACTERS item -> level bought }
var regions := {} # region id -> { "cleared", "night" (best nights kept), "score" (best), "clears" (how many), "mastery" (the level chosen for the next run) }
var last_award := {} # what the run that just ended earned (World.shards()), {} until one has
var last_first := false # that run cleared its region for the first time (so it opened the next): for the result screen
var gear := {} # the equipment owned (Config.GEAR, src/sim/gear.gd): item id -> { "level" (0 to GEAR_RAISE.most), "copies" (spare ones, toward raising it) }; a starter is always owned and not here
var worn := {} # what each character wears into a journey: character id -> { slot -> item id }; a slot not here: the starting weapon, or nothing
var last_chests: Array = [] # the chest offers runs left that are not chosen yet (Gear.chests, each with its "region"), first first; saved as "chests"
var saves := true # false for a run that may not write the player's files (Main.keeps): nothing is added or written
var writes := 0 # how many times the store has been written whole: src/online.gd uploads the save after it changes
var _over := false # whether the world was already in an ending on the last step


func _init(file: String = FILE) -> void:
	path = file
	var data := read(path)
	shards = data.shards
	levels = data.levels
	chars = data.chars
	regions = data.regions
	gear = data.gear
	worn = data.worn
	last_chests = data.chests


## The levels a run starts with: none for the demo bot (and so for every bot run: the replay and the balance tool make
## their worlds with none), the bought ones otherwise.
static func run_levels(bot_playing: bool, bought: Dictionary) -> Dictionary:
	return {} if bot_playing else bought.duplicate()


## Every level bought, as a run takes them (World's meta): the shared items, and each character's under its id.
func all_levels() -> Dictionary:
	var out := levels.duplicate()
	for who in chars:
		out[who] = chars[who].duplicate()
	return out


## A camp item's row (Config.CAMP, or for "<character>/<item>" Config.CAMP_CHARACTERS) and its level bought, from 0.
static func row(key: String) -> Dictionary:
	if "/" in key:
		return Config.CAMP_CHARACTERS[key.get_slice("/", 0)][key.get_slice("/", 1)]
	return Config.CAMP[key]


func level(key: String) -> int:
	if "/" in key:
		return World.char_level(chars, key.get_slice("/", 0), key.get_slice("/", 1))
	return World.camp_level(levels, key)


## What the next level of a camp item costs, or -1 when it is at its last.
func cost(key: String) -> int:
	var n := level(key)
	var rows: Array = row(key).levels
	return rows[n].cost if n < rows.size() else -1


## The region that must be cleared before a camp item can be bought (its row's after), "" when it needs none or that
## region is cleared.
func waits_for(key: String) -> String:
	var after: String = row(key).get("after", "")
	return after if after != "" and not cleared(after) else ""


## Buys the next level of a camp item if there is one, nothing it waits for (waits_for) and the shards cover it; saves.
## Whether it was bought.
func buy(key: String) -> bool:
	var c := cost(key)
	if c < 0 or shards < c or waits_for(key) != "":
		return false
	shards -= c
	var n := level(key) + 1
	if "/" in key:
		var who := key.get_slice("/", 0)
		if not chars.has(who):
			chars[who] = {}
		chars[who][key.get_slice("/", 1)] = n
	else:
		levels[key] = n
	write()
	return true


func cleared(region: String) -> bool:
	return regions.get(region, {}).get("cleared", false)


## Whether a region's endless (Config.REGION_ENDLESS) can be played: from its first clear; and the forest's for a
## player who played endless before every region had its own (played: src/records.gd's played_endless), so no one
## loses the endless they had.
func endless_open(region: String, played: bool) -> bool:
	return cleared(region) or (played and region == OLD_ENDLESS)


## Whether a region can be played: it comes after none, or after one that is cleared.
func unlocked(region: String) -> bool:
	var after: String = Config.REGIONS[region].after
	return after == "" or cleared(after)


## The best a region went: { cleared, night (nights kept), score, clears, mastery }, all zero before it was played.
func best(region: String) -> Dictionary:
	var b: Dictionary = { "cleared": false, "night": 0, "score": 0, "clears": 0, "mastery": 0 }
	b.merge(regions.get(region, {}), true)
	return b


## The highest mastery level a region can be played at (Config.MASTERY): one for each time it was cleared, up to most.
func mastery_most(region: String) -> int:
	return mini(best(region).clears, Config.MASTERY.most)


## The mastery level the next run of a region is played at: the one chosen, never past mastery_most.
func mastery(region: String) -> int:
	return clampi(best(region).mastery, 0, mastery_most(region))


## Chooses the mastery level for a region's next runs (kept within 0 and mastery_most); saves.
func choose_mastery(region: String, level: int) -> void:
	var b := best(region)
	b.mastery = clampi(level, 0, mastery_most(region))
	regions[region] = b
	write()


## Call after every world step. The step a run's ending begins, its shards are added and a journey's best kept.
func step(w) -> void:
	var over: bool = World.ENDINGS.has(w.phase)
	if over and not _over and saves:
		add_run(w)
	_over = over


## The player leaves a won run that has not ended (the win box's new run): it earns its shards as it stands, once.
func close(w) -> void:
	if not _over and saves:
		add_run(w)
	_over = true


## A run that ended: its shards (World.shards()) added, the region's best kept, saved. Returns the award.
func add_run(w) -> Dictionary:
	last_award = w.shards()
	last_first = not w.endless and w.phase == "clear" and not cleared(w.region)
	for o in Gear.chests(w, not w.endless and not cleared(w.region)): # before this run's clear is kept; after any still waiting
		o.region = w.region
		last_chests.append(o)
	last_chests = last_chests.slice(maxi(0, last_chests.size() - MOST_CHESTS))
	shards = mini(MOST_SHARDS, shards + last_award.total)
	if not w.endless: # a region's endless keeps no journey best (its best runs are the records')
		var b := best(w.region)
		b.cleared = b.cleared or w.phase == "clear"
		b.night = maxi(b.night, w.nights_kept())
		b.score = maxi(b.score, w.score)
		if w.phase == "clear": # a clear raises the level the next runs are played at, one above this one's
			b.clears = mini(b.clears + 1, MOST_SHARDS)
			b.mastery = mini(w.mastery + 1, mini(b.clears, Config.MASTERY.most))
		regions[w.region] = b
	write()
	return last_award


## Saves the store as src/records.gd saves its file: whole under another name beside it (PART), then renamed over it,
## so a save cut short never leaves half a file. Returns what went wrong, "" when it is written.
func write() -> String:
	if not saves:
		return ""
	var part := PART % path
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return "meta: %s cannot be written: nothing is saved" % part
	var data := to_data()
	if not last_chests.is_empty(): # this device's own, beside the save (not in the online one)
		data.chests = last_chests
	var whole := f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not whole:
		return "meta: %s was not written whole: nothing is saved" % part
	var moved := DirAccess.rename_absolute(part, path)
	if moved != OK:
		return "meta: %s could not be renamed to %s (error %d)" % [part, path, moved]
	writes += 1
	return ""


## What the file holds, as a dictionary: what write() stores and src/online.gd uploads as the online save.
func to_data() -> Dictionary:
	return { "version": VERSION, "shards": shards, "levels": levels, "chars": chars, "regions": regions, "gear": gear, "worn": worn }


## Whether a save from elsewhere (the online save, a device link) is one this version reads: a dictionary of this
## VERSION. Anything else is not progress and never replaces the store.
static func readable(data) -> bool:
	if typeof(data) != TYPE_DICTIONARY or not [TYPE_FLOAT, TYPE_INT].has(typeof(data.get("version"))):
		return false
	return float(data.version) == float(VERSION)


## The store becomes a save from elsewhere (src/online.gd: the online save chosen at start, or a device link), each
## field read as from a file (from_data), and is written. A save this version does not read changes nothing. Whether
## it was taken.
func take(data) -> bool:
	if not readable(data):
		return false
	var d := from_data(data)
	shards = d.shards
	levels = d.levels
	chars = d.chars
	regions = d.regions
	gear = d.gear
	worn = d.worn
	write()
	return true


## A whole number in a JSON file (a float with no fraction there), between 0 and most; else fallback.
static func _count(value, most: int, fallback := 0) -> int:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return fallback
	if float(value) != floorf(float(value)) or value < 0 or value > most:
		return fallback
	return int(value)


## What a file holds: { shards, levels, chars, regions }, each field read only if it is of the right type and shape; the
## rest fresh. A file of another version, or not a JSON object, is all fresh.
static func read(file: String) -> Dictionary:
	var out := { "shards": 0, "levels": {}, "chars": {}, "regions": {}, "gear": {}, "worn": {}, "chests": [] }
	if not FileAccess.file_exists(file): # stopped inside a save's rename: the whole part is beside it
		file = PART % file
	if not FileAccess.file_exists(file):
		return out
	var json := JSON.new() # parse() reports a broken file by its return value; parse_string() also prints an error
	if json.parse(FileAccess.get_file_as_string(file)) != OK:
		return out
	var got := from_data(json.data)
	got.chests = read_chests(json.data) if readable(json.data) else []
	return got


## The chests a file says are still to choose ("chests"; a file from before them has none): kept only if each offer
## is as Gear.offer makes it (items that are items, no starter, none twice, at most GEAR_CHESTS.size; clear and first
## true or false) and names a region, at most MOST_CHESTS of them. Anything else is none.
static func read_chests(data: Dictionary) -> Array:
	var offers := []
	if typeof(data.get("chests")) != TYPE_ARRAY or data.chests.size() > MOST_CHESTS:
		return offers
	for o in data.chests:
		if typeof(o) != TYPE_DICTIONARY or typeof(o.get("items")) != TYPE_ARRAY or o.items.is_empty() or o.items.size() > Config.GEAR_CHESTS.size:
			return []
		var items := []
		for id in o.items:
			if typeof(id) != TYPE_STRING or not Config.GEAR.has(id) or Gear.starter(id) or items.has(id):
				return []
			items.append(id)
		if typeof(o.get("clear")) != TYPE_BOOL or typeof(o.get("first")) != TYPE_BOOL or typeof(o.get("region")) != TYPE_STRING or not Config.REGIONS.has(o.region):
			return []
		offers.append({ "items": items, "clear": o.clear, "first": o.first, "region": o.region })
	return offers


## What a save holds (a file's JSON, or the online save's data), each field read as read() says; a save of another
## version, or not a dictionary, is all fresh.
static func from_data(data) -> Dictionary:
	var out := { "shards": 0, "levels": {}, "chars": {}, "regions": {}, "gear": {}, "worn": {} }
	if not readable(data):
		return out
	out.shards = _count(data.get("shards"), MOST_SHARDS)
	if typeof(data.get("levels")) == TYPE_DICTIONARY:
		for id in Config.CAMP:
			var n := _count(data.levels.get(id), Config.CAMP[id].levels.size())
			if n > 0:
				out.levels[id] = n
	if typeof(data.get("chars")) == TYPE_DICTIONARY:
		for who in Config.CAMP_CHARACTERS:
			var mine = data.chars.get(who)
			if typeof(mine) != TYPE_DICTIONARY:
				continue
			for item in Config.CAMP_CHARACTERS[who]:
				var n := _count(mine.get(item), Config.CAMP_CHARACTERS[who][item].levels.size())
				if n > 0:
					if not out.chars.has(who):
						out.chars[who] = {}
					out.chars[who][item] = n
	if typeof(data.get("regions")) == TYPE_DICTIONARY:
		for id in Config.REGIONS:
			var r = data.regions.get(id)
			if typeof(r) != TYPE_DICTIONARY:
				continue
			out.regions[id] = {
				"cleared": is_same(r.get("cleared"), true),
				"night": _count(r.get("night"), Config.REGIONS[id].nights),
				"score": _count(r.get("score"), MOST_SHARDS * 100),
				"clears": _count(r.get("clears"), MOST_SHARDS),
				"mastery": _count(r.get("mastery"), Config.MASTERY.most),
			}
	_read_gear(data, out)
	return out


## The gear part of a file (missing in a file from before it: nothing owned, nothing worn): each item owned, if it is
## an item and not a starter, at a level and with copies in range; each character's worn items, if it owns them and
## they fit that character and that slot.
static func _read_gear(data: Dictionary, out: Dictionary) -> void:
	if typeof(data.get("gear")) == TYPE_DICTIONARY:
		for id in Config.GEAR:
			var g = data.gear.get(id)
			if typeof(g) == TYPE_DICTIONARY and not Gear.starter(id):
				out.gear[id] = { "level": _count(g.get("level"), Config.GEAR_RAISE.most), "copies": _count(g.get("copies"), MOST_SHARDS) }
	if typeof(data.get("worn")) == TYPE_DICTIONARY:
		for who in Config.CHARACTERS:
			var mine = data.worn.get(who)
			if typeof(mine) != TYPE_DICTIONARY:
				continue
			for s in Config.GEAR_SLOTS:
				var id = mine.get(s)
				if typeof(id) == TYPE_STRING and out.gear.has(id) and Gear.fits(id, who) and Gear.slot(id) == s:
					if not out.worn.has(who):
						out.worn[who] = {}
					out.worn[who][s] = id


## Gear (src/sim/gear.gd): what is owned, worn, raised, found in chests.

func owns(id: String) -> bool:
	return Gear.starter(id) or gear.has(id)


## The level of an item owned (a starter's, or one not owned: 0) and its spare copies.
func gear_level(id: String) -> int:
	return gear.get(id, {}).get("level", 0)


func copies(id: String) -> int:
	return gear.get(id, {}).get("copies", 0)


## What who wears in a slot: the item there, else its starting weapon (the weapon slot) or "" (nothing).
func wearing(who: String, slot: String) -> String:
	var id: String = worn.get(who, {}).get(slot, "")
	if id != "" and owns(id) and Gear.fits(id, who):
		return id
	return Config.GEAR_STARTERS[who] if slot == "weapon" else ""


## Puts on who an item it owns and can wear, in that item's slot (a starter: back to it). Saves. Whether it is worn.
func equip(who: String, id: String) -> bool:
	if not owns(id) or not Gear.fits(id, who):
		return false
	if not worn.has(who):
		worn[who] = {}
	if Gear.starter(id):
		worn[who].erase(Gear.slot(id))
	else:
		worn[who][Gear.slot(id)] = id
	write()
	return true


## Takes off what who wears in a slot (the weapon slot goes back to its starter). Saves.
func unequip(who: String, slot: String) -> void:
	if worn.has(who):
		worn[who].erase(slot)
	write()


## What raising an item one level takes, { shards, copies }, or {} when it cannot be raised (not owned, a starter, at
## its most).
func raise_cost(id: String) -> Dictionary:
	if not gear.has(id) or gear_level(id) >= Config.GEAR_RAISE.most:
		return {}
	var n := gear_level(id)
	return { "shards": Config.GEAR_RAISE.shards[n], "copies": Config.GEAR_RAISE.copies[n] }


## Raises an item one level if its cost is covered: its shards and its spare copies are spent. Saves. Whether it rose.
func raise(id: String) -> bool:
	var c := raise_cost(id)
	if c.is_empty() or shards < c.shards or copies(id) < c.copies:
		return false
	shards -= c.shards
	gear[id] = { "level": gear_level(id) + 1, "copies": copies(id) - c.copies }
	write()
	return true


## An item found (a chest taken): a new one at +0, or one more copy of one owned. Saves.
func add_gear(id: String) -> void:
	if not Config.GEAR.has(id) or Gear.starter(id):
		return
	if gear.has(id):
		gear[id] = { "level": gear_level(id), "copies": mini(copies(id) + 1, MOST_SHARDS) }
	else:
		gear[id] = { "level": 0, "copies": 0 }
	write()


## The chest taken from the first offer still waiting (last_chests): its item is added, the offer gone.
func take_chest(id: String) -> void:
	if last_chests.is_empty():
		return
	last_chests.pop_front()
	add_gear(id)


## What every character wears, as a run takes it (World's meta under "gear"): character -> { item -> level }, the
## starters left out.
func run_gear() -> Dictionary:
	var out := {}
	for who in Config.CHARACTERS:
		var mine := {}
		for s in Config.GEAR_SLOTS:
			var id := wearing(who, s)
			if id != "" and not Gear.starter(id):
				mine[id] = gear_level(id)
		if not mine.is_empty():
			out[who] = mine
	return out
