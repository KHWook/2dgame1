## What is kept on disk between plays, in one file (user://records.json) with one writer (save): the best runs (the
## top KEEP by score, then by how many nights were reached), which characters are open, how often each has won,
## whether the music plays, whether the numbers of a blow rise in the field (src/art/numbers.gd), and whether the runs
## and the save go up online (src/online.gd).
## It reads files and is handed the date, so it lives outside src/sim/ (S1, D2): the simulation only keeps the score.
## main.gd calls step() after every world step: a run is written once, on the step its ending begins (or when the
## player leaves a won run for a new one: close), a character opens on the dawn its row names (Config.UNLOCKS) and a
## win is counted on the step the world tells it ("won").
## Nothing a file holds is ever dropped for not being understood: a file that cannot be read (broken, or written by a
## later version) is set aside under another name before the first save, and where it cannot be, nothing is saved and
## a warning says so; a run without a score stays in the file as it was, and so do every key and field this version
## does not know, the entries of "open" and "wins" that name no character of this version, and the "char" of a run
## whose keeper it does not have (shown as the knight's, written back as read).
## A save never leaves half a file: it is written whole under another name beside the file (PART) and then renamed
## over it. Where the rename is not one step (Godot on Windows removes the old file, then moves the new one), a game
## stopped between the two leaves only the whole new file under its other name, and _load reads that.
## Beside them, in a file of its own, whether the start screen's guide has been read (src/guide.gd): once it has, its
## start button shows on every page and the first night's coaching (src/coach.gd) is not shown again; and, in another,
## who kept the torch last (src/chooser.gd opens on that card).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Gear := preload("res://src/sim/gear.gd")
const World := preload("res://src/sim/world.gd")

const KEEP := 10 # runs kept on disk
const SHOWN := 5 # runs listed under an ending
## Bump when the file's shape changes. 1: runs only, before characters (every run the knight's). 2: each run names
## its character. 3: beside the runs, "open" (character ids), "wins" (per character), "music"; a run may say "won"
## and its "mode". 4: a run of a journey says its "region" and "mastery", and a run begun with camp levels its "meta"
## (src/meta.gd; a run without them was endless with none, as every run of an older version was). Beside "music",
## "numbers" came later without a bump: a file without it reads as on, and an older version keeps it as it was; so
## did "told" (the things whose first-sight hint has been shown, Looks.HINTS: each is told once on this device, not
## once a session): a file without it has told nothing yet, and an entry this version has no hint for is kept.
## 5: every region has its own endless (Config.REGION_ENDLESS): an endless run says "endless" and its "region"; a
## run of an older file without a region was the one endless there was, and reads as the forest's endless. Beside the
## runs, "played_endless": this player has played endless (an endless run was ever kept), which keeps the forest's
## endless open for them though the forest is not cleared (src/meta.gd's endless_open), whatever the list keeps.
const VERSION := 5
const READS := [1, 2, 3, 4, 5]
const OLD_ENDLESS := "forest" # the region the endless runs of an older file (and of the classic endless) are counted under
const FILE := "user://records.json"
const ENDINGS := World.ENDINGS # the world's phases that end a run (a journey's "clear" too)
const GUIDE_FILE := "user://guide.json"
const GUIDE_VERSION := 1 # bump when the guide changes enough to be worth showing again: a file of another version is unread
const CHARACTER_FILE := "user://character.json"
const ASIDE := "%s.unread%s.%s" # where a file that could not be read goes: its name, a number from the second on, its extension
const ASIDE_MOST := 99
const PART := "%s.part" # a save's own name until it is whole: the file's, with this after it
const TUTORIAL := "tutorial" # in told: the first night's step guide (src/coach.gd) was finished or skipped
const LONG := "long" # in fresh: the long night (Config.UNLOCKS.long), which a first win opens
const AS_READ := "char as read" # in a run in memory only: its "char" in the file, when that is no character here

var path: String
var guide_path: String
var character_path: String
var runs: Array = [] # best first: { "score", "night", "seed", "picks", "date", "char", "won", "mode", "region", "endless", "mastery", "meta" }
var played_endless := false # an endless run was ever kept here (the forest's endless stays open: src/meta.gd)
var opened: Array = [] # the characters that can be chosen
var wins := {} # character id -> runs won with it
var music := true
var numbers := true # the blows' numbers rise in the field (the N key, the touch button while paused)
var told: Array = [] # the things (Looks.thing ids, "berry") whose first-sight hint has been shown (src/ui.gd)
var online := true # whether the runs and the save go up to the online leaderboard (src/online.gd); a setting of this device, like the music
var mode := "" # set by main.gd when a run starts: "" as usual or "long", kept in its record
var fresh: Array = [] # what this run opened, for the screen to say so: character ids, and LONG; emptied when the next run starts
var place := 0 # where the run that just ended landed, from 1; 0 if it missed the list or none has ended
var latest = null # that run, so the list can mark it
var saves := true # false when Main.keeps says this run may not write: nothing is written
var _over := false # whether the run was already recorded on the last step
var _raw := {} # the file as it was read, so that what this version does not know is written back
var _odd: Array = [] # the entries of its runs that are not runs to this version, written back as they were
var _unread := false # the file is there but could not be read: it is set aside before the first save
var _odd_open: Array = [] # the entries of its "open" that are no character of this version, written back as they were


func _init(file: String = FILE, guide_file: String = GUIDE_FILE, character_file: String = CHARACTER_FILE) -> void:
	path = file
	guide_path = guide_file
	character_path = character_file
	_load()


## The characters open before anything has been earned: those Config.UNLOCKS.opens does not name.
static func starters() -> Array:
	return Config.CHARACTERS.keys().filter(func(id): return not Config.UNLOCKS.opens.has(id))


func is_open(id: String) -> bool:
	return opened.has(id)


## Whether the long night (Config.UNLOCKS.long) can be chosen: after a first win with anyone.
func long_open() -> bool:
	return wins.values().any(func(n): return n > 0)


## Who kept the torch last time ("knight" when nothing, or nothing sound, is on disk).
func last_character() -> String:
	if not FileAccess.file_exists(character_path):
		return "knight"
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(character_path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return "knight"
	return character_id(json.data.get("char"))


## Remembers who keeps the torch now.
func remember_character(id: String) -> void:
	var f := FileAccess.open(character_path, FileAccess.WRITE) if saves else null
	if f != null:
		f.store_string(JSON.stringify({ "char": id }))


## A character id from a file: itself if it is one of Config.CHARACTERS, else the knight.
static func character_id(value) -> String:
	return value if typeof(value) == TYPE_STRING and Config.CHARACTERS.has(value) else "knight"


## A region id from a file: itself if it is one of Config.REGIONS, else "" (endless).
static func region_id(value) -> String:
	return value if typeof(value) == TYPE_STRING and Config.REGIONS.has(value) else ""


## A mastery level from a file: a whole number within Config.MASTERY's levels, else 0.
static func mastery_level(value) -> int:
	if typeof(value) != TYPE_FLOAT or value != floorf(value) or value < 0 or value > Config.MASTERY.most:
		return 0
	return int(value)


## Camp levels from a file: each Config.CAMP item's level, if a whole number in its range, and each character's own
## (Config.CAMP_CHARACTERS) under its id the same way, and the gear each wore (Gear.worn); the rest left out.
static func camp_levels(value) -> Dictionary:
	var out := {}
	if typeof(value) != TYPE_DICTIONARY:
		return out
	for id in Config.CAMP:
		var n = value.get(id)
		if typeof(n) == TYPE_FLOAT and n == floorf(n) and n > 0 and World.camp_level({ id: n }, id) == int(n):
			out[id] = int(n)
	for who in Config.CAMP_CHARACTERS:
		var mine = value.get(who)
		if typeof(mine) != TYPE_DICTIONARY:
			continue
		for item in Config.CAMP_CHARACTERS[who]:
			var n = mine.get(item)
			if typeof(n) == TYPE_FLOAT and n == floorf(n) and n > 0 and World.char_level({ who: { item: n } }, who, item) == int(n):
				if not out.has(who):
					out[who] = {}
				out[who][item] = int(n)
	var worn := {} # a journey's gear (src/sim/gear.gd), as far as each character can wear it
	for who in Config.CHARACTERS:
		var mine := Gear.worn(value, who)
		if not mine.is_empty():
			worn[who] = mine
	if not worn.is_empty():
		out["gear"] = worn
	return out


## Whether the guide has been read before. A missing, broken or other-version file is not read, never an error.
func guide_read() -> bool:
	if not FileAccess.file_exists(guide_path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(guide_path)) != OK:
		return false
	var data = json.data # a mismatched type compared with == is a script error, so each is compared by type first
	return typeof(data) == TYPE_DICTIONARY and is_same(data.get("version"), float(GUIDE_VERSION)) and is_same(data.get("read"), true)


## Remembers that the guide has been read.
func read_guide() -> void:
	var f := FileAccess.open(guide_path, FileAccess.WRITE) if saves else null
	if f != null:
		f.store_string(JSON.stringify({ "version": GUIDE_VERSION, "read": true }))


## Call after every world step. Opens what the step's dawn opens and counts its win; records the run the step it
## ends: an ending that lasts many steps is one run, and a new run arms it again.
func step(w, seed_value: int, date: String) -> void:
	var over: bool = ENDINGS.has(w.phase)
	if _over and not over:
		fresh = []
	var changed := false
	for ev in w.events:
		if ev.kind == "dawn":
			for id in Config.UNLOCKS.opens:
				if ev.night >= Config.UNLOCKS.opens[id] and not opened.has(id):
					opened.append(id)
					fresh.append(id)
					changed = true
		elif ev.kind == "won":
			if not long_open():
				fresh.append(LONG)
			wins[w.character] = wins.get(w.character, 0) + 1
			changed = true
	if over and not _over:
		add(_run(w, seed_value, date))
	elif changed:
		save()
	_over = over


## The player leaves a run that has not ended (from the win box, for a new one): it is recorded as it stands, once.
func close(w, seed_value: int, date: String) -> void:
	if not _over:
		add(_run(w, seed_value, date))
	_over = true


func _run(w, seed_value: int, date: String) -> Dictionary:
	var run := { "score": w.score, "night": w.night, "seed": seed_value, "picks": w.picks.duplicate(), "date": date, "char": w.character, "won": w.won }
	if mode != "":
		run["mode"] = mode
	if w.endless: # a region's endless, or the classic one counted as the forest's
		run["region"] = w.region if w.region != "" else OLD_ENDLESS
		run["endless"] = true
		played_endless = true
	else:
		run["region"] = w.region
		run["mastery"] = w.mastery
	if not w.meta.is_empty():
		run["meta"] = w.meta.duplicate(true)
	return run


## Adds a finished run, keeps the best KEEP, saves them, and returns where the run landed (from 1; 0 if it missed).
func add(run: Dictionary) -> int:
	runs.append(run)
	runs.sort_custom(_better)
	place = 0
	latest = null
	for i in mini(runs.size(), KEEP):
		if is_same(runs[i], run):
			place = i + 1
			latest = run
	runs.resize(mini(runs.size(), KEEP))
	save()
	return place


## Stores what _load decided from a file of an older version (which characters are open), so that it is decided once.
## main.gd calls it when a person starts the game.
func settle() -> void:
	if not _raw.is_empty() and int(_raw.version) != VERSION:
		save()
		_raw["version"] = float(VERSION)


## Turns the numbers of the blows on or off, and remembers it.
func set_numbers(on: bool) -> void:
	numbers = on
	save()


## Turns the music on or off, and remembers it.
func set_music(on: bool) -> void:
	music = on
	save()


## Remembers that a thing's first-sight hint has been shown, so that it is not shown again on this device.
func tell(thing: String) -> void:
	if not told.has(thing):
		told.append(thing)
		save()


## Forgets that a thing was told, so that it is told again (the step guide, started again from the guide).
func untell(thing: String) -> void:
	if told.has(thing):
		told.erase(thing)
		save()


## Whether a thing's first-sight hint has been shown on this device.
func was_told(thing: String) -> bool:
	return told.has(thing)


## Turns the online upload (src/online.gd) on or off, and remembers it.
func set_online(on: bool) -> void:
	online = on
	save()


## What is open and the wins, as the online save carries them beside the store (src/online.gd).
func progress() -> Dictionary:
	return { "open": opened.duplicate(), "wins": wins.duplicate() }


## Takes in what another device opened and won (the online save's "records", or a device link): every character
## either opened stays open, and each count of wins is the larger. Nothing here is ever taken away. Saves if anything
## changed; whether it did.
func merge_progress(other) -> bool:
	if typeof(other) != TYPE_DICTIONARY:
		return false
	var changed := false
	if typeof(other.get("open")) == TYPE_ARRAY:
		for id in other.open:
			if typeof(id) == TYPE_STRING and Config.CHARACTERS.has(id) and not opened.has(id):
				opened.append(id)
				changed = true
	if typeof(other.get("wins")) == TYPE_DICTIONARY:
		for id in other.wins:
			var n = other.wins[id]
			if Config.CHARACTERS.has(id) and [TYPE_FLOAT, TYPE_INT].has(typeof(n)) and n == floorf(n) and n > wins.get(id, 0) and n < 1000000:
				wins[id] = int(n)
				changed = true
	if changed:
		save()
	return changed


## The best score so far, 0 when there is none.
func best() -> int:
	return runs[0].score if not runs.is_empty() else 0


## The best kept run of a region's endless ({} when none is kept).
func best_endless(region: String) -> Dictionary:
	for run in runs:
		if run.get("endless", false) and run.get("region", "") == region:
			return run
	return {}


## Higher score first; on a tie, the later night; then the older run, so a tie never takes a place from it.
static func _better(a: Dictionary, b: Dictionary) -> bool:
	if a.score != b.score:
		return a.score > b.score
	if a.night != b.night:
		return a.night > b.night
	return a.date < b.date


## Reads the file. A missing one is a first play: no runs, the starters open. One that cannot be read (broken, not
## this shape, a version this one does not read) is the same, and is marked to be set aside before anything is saved.
## A file from before characters could be locked (no "open" list: versions 1 and 2) opens every character if it
## holds a run, since its player has played them all already; the next save stores that.
## With no file but a save's part beside it (the game stopped inside a save's rename), the part is read: it is whole.
## A part that cannot be read was cut short while it was written: a first play, and the next save writes over it.
func _load() -> void:
	opened = starters()
	var from: String = path if FileAccess.file_exists(path) else PART % path
	if not FileAccess.file_exists(from):
		return
	var text := FileAccess.get_file_as_string(from)
	var json := JSON.new() # parse() reports a broken file by its return value; parse_string() also prints an error
	var data = json.data if json.parse(text) == OK else null
	# a mismatched type compared with == or != is a script error, so the type is checked first
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("version")) != TYPE_FLOAT or not READS.has(int(data.version)) \
			or float(int(data.version)) != data.version or typeof(data.get("runs")) != TYPE_ARRAY:
		_unread = from == path and text.strip_edges() != ""
		return
	_raw = data
	for r in data.runs:
		if typeof(r) != TYPE_DICTIONARY or typeof(r.get("score")) != TYPE_FLOAT or typeof(r.get("night")) != TYPE_FLOAT:
			_odd.append(r)
			continue
		var run: Dictionary = r.duplicate()
		run.merge({
			"score": int(r.score), "night": int(r.night), "seed": int(r.get("seed", 0)) if typeof(r.get("seed", 0)) == TYPE_FLOAT else 0,
			"picks": r.get("picks", []) if typeof(r.get("picks")) == TYPE_ARRAY else [], "date": str(r.get("date", "")),
			"char": character_id(r.get("char", "knight")), "won": is_same(r.get("won"), true),
		}, true)
		if r.has("char") and not is_same(r.char, run.char):
			run[AS_READ] = r.char
		for key in ["region", "mastery", "meta", "endless"]: # a journey's, read only as far as they make sense here
			if run.has(key):
				run.erase(key)
		if region_id(r.get("region")) == "" or is_same(r.get("endless"), true): # endless: before version 5, the forest's
			run["region"] = region_id(r.get("region")) if region_id(r.get("region")) != "" else OLD_ENDLESS
			run["endless"] = true
			played_endless = true
		else:
			run["region"] = region_id(r.region)
			run["mastery"] = mastery_level(r.get("mastery", 0))
		if not camp_levels(r.get("meta")).is_empty():
			run["meta"] = camp_levels(r.meta)
		runs.append(run)
	runs.sort_custom(_better)
	runs.resize(mini(runs.size(), KEEP))
	if typeof(data.get("open")) == TYPE_ARRAY:
		for id in data.open:
			if typeof(id) != TYPE_STRING or not Config.CHARACTERS.has(id):
				_odd_open.append(id)
			elif not opened.has(id):
				opened.append(id)
	elif not runs.is_empty():
		opened = Config.CHARACTERS.keys()
	if typeof(data.get("wins")) == TYPE_DICTIONARY:
		for id in data.wins:
			if Config.CHARACTERS.has(id) and typeof(data.wins[id]) == TYPE_FLOAT and data.wins[id] >= 1.0:
				wins[id] = int(data.wins[id])
	music = not is_same(data.get("music"), false)
	told = []
	if typeof(data.get("told")) == TYPE_ARRAY:
		for thing in data.told:
			if typeof(thing) == TYPE_STRING and not told.has(thing):
				told.append(thing)
	if not runs.is_empty() and not told.has(TUTORIAL): # a file from before the step guide, or of a player who has
		told.append(TUTORIAL) # ended a run: it is not started for them (the guide's last page starts it again)
	numbers = not is_same(data.get("numbers"), false)
	online = not is_same(data.get("online"), false)
	played_endless = played_endless or is_same(data.get("played_endless"), true)


## Saves everything kept (write), and warns when it could not be.
func save() -> void:
	var trouble := write()
	if trouble != "":
		push_warning(trouble)


## Writes everything kept, in this version's shape, over what the file held that this version does not know. A file
## that could not be read is first moved to a name of its own (ASIDE), so nothing in it is lost. The new file is
## written whole beside the old one (PART) and renamed over it, so the old one is there until the new one is whole.
## Returns what went wrong, "" when it is written (or this store does not save).
func write() -> String:
	if not saves:
		return ""
	if _unread:
		var trouble := _set_aside()
		if trouble != "":
			return trouble
		_unread = false
	var all_wins: Dictionary = _raw.wins.duplicate() if typeof(_raw.get("wins")) == TYPE_DICTIONARY else {}
	all_wins.merge(wins, true)
	var data: Dictionary = _raw.duplicate()
	data.merge({ "version": VERSION, "runs": runs.map(_as_read) + _odd, "open": opened + _odd_open, "wins": all_wins, "music": music, "numbers": numbers, "online": online, "told": told, "played_endless": played_endless }, true)
	var part := PART % path
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return "records: %s cannot be written (error %d): nothing is saved, and %s is as it was" % [part, FileAccess.get_open_error(), path]
	var whole := f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not whole:
		return "records: %s was not written whole: nothing is saved, and %s is as it was" % [part, path]
	var moved := DirAccess.rename_absolute(part, path)
	return "" if moved == OK else "records: %s could not be renamed to %s (error %d): the save is in the first, and is read from there while the second is missing" % [part, path, moved]


## Moves the file that could not be read to the first name of its own that is free. Returns what went wrong: then it
## is still where it was, and must not be written over.
func _set_aside() -> String:
	for i in range(1, ASIDE_MOST + 1):
		var aside := ASIDE % [path.get_basename(), "" if i == 1 else str(i), path.get_extension()]
		if not FileAccess.file_exists(aside):
			var moved := DirAccess.rename_absolute(path, aside)
			return "" if moved == OK else "records: %s cannot be read and could not be set aside as %s (error %d): nothing is saved, so that it is not written over" % [path, aside, moved]
	return "records: %s cannot be read and every name to set it aside under is taken (%d of them): nothing is saved, so that it is not written over" % [path, ASIDE_MOST]


## A run as it is written: as in memory, but for a keeper this version does not have, which is written back as read.
static func _as_read(run: Dictionary) -> Dictionary:
	if not run.has(AS_READ):
		return run
	var out := run.duplicate()
	out["char"] = out[AS_READ]
	out.erase(AS_READ)
	return out
