## The best runs, kept on disk between plays: the top KEEP by score, then by how many nights were reached.
## It reads files and is handed the date, so it lives outside src/sim/ (S1, D2): the simulation only keeps the score.
## main.gd calls step() after every world step; a run is written once, on the step its ending begins.
## Beside them, in a file of its own, whether the start screen's guide has been read (src/guide.gd): once it has, its
## start button shows on every page and the first night's coaching (src/coach.gd) is not shown again; and, in another,
## who kept the torch last (src/chooser.gd opens on that card).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const World := preload("res://src/sim/world.gd")

const KEEP := 10 # runs kept on disk
const SHOWN := 5 # runs listed under an ending
const VERSION := 3 # bump when a run's fields change; a file of another version starts a fresh list
## The versions read: a version 1 run is from before characters, so its keeper was the knight; a version 1 or 2 run
## is from before the journey and the camp, so it was endless, with no camp levels.
const READS := [1, 2, 3]
const FILE := "user://records.json"
const ENDINGS := World.ENDINGS # the world's phases that end a run
const GUIDE_FILE := "user://guide.json"
const GUIDE_VERSION := 1 # bump when the guide changes enough to be worth showing again: a file of another version is unread
const CHARACTER_FILE := "user://character.json"

var path: String
var guide_path: String
var character_path: String
var runs: Array = [] # best first: { "score", "night", "seed", "picks", "date", "char", "region" ("" endless), "meta" (the camp's levels it started with), "mastery" }
var place := 0 # where the run that just ended landed, from 1; 0 if it missed the list or none has ended
var latest = null # that run, so the list can mark it
var _over := false # whether the world was already in an ending on the last step


func _init(file: String = FILE, guide_file: String = GUIDE_FILE, character_file: String = CHARACTER_FILE) -> void:
	path = file
	guide_path = guide_file
	character_path = character_file
	runs = read(path)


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
	var f := FileAccess.open(character_path, FileAccess.WRITE)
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


## Camp levels from a file: each Config.CAMP item's level, if a whole number in its range; the rest left out.
static func camp_levels(value) -> Dictionary:
	var out := {}
	if typeof(value) != TYPE_DICTIONARY:
		return out
	for id in Config.CAMP:
		var n = value.get(id)
		if typeof(n) == TYPE_FLOAT and n == floorf(n) and World.camp_level({ id: n }, id) == int(n) and n > 0:
			out[id] = int(n)
	for who in Config.CAMP_CHARACTERS: # a character's items, under its id
		var mine = value.get(who)
		if typeof(mine) != TYPE_DICTIONARY:
			continue
		for item in Config.CAMP_CHARACTERS[who]:
			var n = mine.get(item)
			if typeof(n) == TYPE_FLOAT and n == floorf(n) and n > 0 and World.char_level({ who: { item: n } }, who, item) == int(n):
				if not out.has(who):
					out[who] = {}
				out[who][item] = int(n)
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
	var f := FileAccess.open(guide_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({ "version": GUIDE_VERSION, "read": true }))


## Call after every world step. Records the run the step it ends; an ending that lasts many steps is one run, and R
## starting a new run arms it again.
func step(w, seed_value: int, date: String) -> void:
	var over: bool = ENDINGS.has(w.phase)
	if over and not _over:
		add({ "score": w.score, "night": w.night, "seed": seed_value, "picks": w.picks.duplicate(), "date": date, "char": w.character,
			"region": w.region, "meta": w.meta.duplicate(), "mastery": w.mastery })
	_over = over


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
	write(path, runs)
	return place


## The best score so far, 0 when there is none.
func best() -> int:
	return runs[0].score if not runs.is_empty() else 0


## Higher score first; on a tie, the later night; then the older run, so a tie never takes a place from it.
static func _better(a: Dictionary, b: Dictionary) -> bool:
	if a.score != b.score:
		return a.score > b.score
	if a.night != b.night:
		return a.night > b.night
	return a.date < b.date


## The runs in a file, best first. A missing, broken or other-version file is an empty list, never an error.
static func read(file: String) -> Array:
	if not FileAccess.file_exists(file):
		return []
	var json := JSON.new() # parse() reports a broken file by its return value; parse_string() also prints an error
	if json.parse(FileAccess.get_file_as_string(file)) != OK:
		return []
	var data = json.data # a mismatched type compared with == or != is a script error, so the type is checked first
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("version")) != TYPE_FLOAT or not READS.has(int(data.version)) \
			or float(int(data.version)) != data.version or typeof(data.get("runs")) != TYPE_ARRAY:
		return []
	var out := []
	for r in data.runs:
		if typeof(r) != TYPE_DICTIONARY or typeof(r.get("score")) != TYPE_FLOAT or typeof(r.get("night")) != TYPE_FLOAT:
			continue
		out.append({
			"score": int(r.score), "night": int(r.night), "seed": int(r.get("seed", 0)),
			"picks": r.get("picks", []) if typeof(r.get("picks")) == TYPE_ARRAY else [], "date": str(r.get("date", "")),
			"char": character_id(r.get("char", "knight")),
			"region": region_id(r.get("region", "")),
			"meta": camp_levels(r.get("meta", {})),
			"mastery": mastery_level(r.get("mastery", 0)),
		})
	out.sort_custom(_better)
	out.resize(mini(out.size(), KEEP))
	return out


static func write(file: String, list: Array) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({ "version": VERSION, "runs": list }, "\t"))
