## The score records (src/records.gd) hold to what they claim: best first, only the top ten, one entry per run
## however long its ending lasts, the same list after a save and a load, and a broken file is an empty list.
## Works on a file of its own under user://, never the player's.
extends RefCounted

const Records := preload("res://src/records.gd")
const World := preload("res://src/sim/world.gd")
const Meta := preload("res://src/meta.gd")
const Config := preload("res://src/sim/config.gd")

const FILE := "user://records_test.json"
const GUIDE_FILE := "user://guide_test.json"
const CHARACTER_FILE := "user://character_test.json"
const META_FILE := "user://meta_test.json"


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_order())
	out.append_array(_once_per_run())
	out.append_array(_files())
	out.append_array(_guide())
	out.append_array(_characters())
	out.append_array(_journeys())
	out.append_array(_meta())
	out.append_array(_mastery())
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(META_FILE)
	DirAccess.remove_absolute(GUIDE_FILE)
	DirAccess.remove_absolute(CHARACTER_FILE)
	return out


static func _run(score: int, night: int, date: String) -> Dictionary:
	return { "score": score, "night": night, "seed": 1, "picks": [], "date": date, "char": "knight", "region": "", "meta": {}, "mastery": 0 }


static func _fresh():
	DirAccess.remove_absolute(FILE)
	return Records.new(FILE)


static func _order() -> Array:
	var out := []
	var r = _fresh()
	if r.add(_run(100, 2, "2026-01-01")) != 1:
		out.append("the first run is not first")
	if r.add(_run(300, 3, "2026-01-02")) != 1:
		out.append("a higher score does not go first")
	if r.add(_run(300, 4, "2026-01-03")) != 1:
		out.append("on a tie of score, the later night does not go first")
	if r.add(_run(300, 4, "2026-01-04")) != 2:
		out.append("an exact tie takes the place of the older run")
	if r.best() != 300:
		out.append("best is %d, not 300" % r.best())
	for i in 10:
		r.add(_run(1000 + i, 1, "2026-02-01"))
	if r.runs.size() != Records.KEEP:
		out.append("%d runs kept, not %d" % [r.runs.size(), Records.KEEP])
	if r.add(_run(5, 1, "2026-03-01")) != 0 or r.latest != null:
		out.append("a run below the list is given a place")
	if r.runs.size() != Records.KEEP:
		out.append("a run below the list grew it")
	for i in r.runs.size() - 1:
		if r.runs[i].score < r.runs[i + 1].score:
			out.append("the list is not best first")
			break
	return out


static func _once_per_run() -> Array:
	var out := []
	var r = _fresh()
	var w = World.new(1)
	for phase in ["pick", "night", "night", "dead", "dead", "dead", "pick", "night", "out", "out"]:
		w.phase = phase
		r.step(w, 7, "2026-01-01")
	if r.runs.size() != 2:
		out.append("two runs ended but %d were recorded" % r.runs.size())
	elif r.runs[0].seed != 7 or r.runs[0].night != w.night or r.runs[0].score != w.score:
		out.append("the recorded run is not the world's: %s" % r.runs[0])
	return out


static func _files() -> Array:
	var out := []
	var r = _fresh()
	r.add({ "score": 420, "night": 3, "seed": 9, "picks": ["spark", "dash"], "date": "2026-01-01 10:00:00", "char": "mage", "region": "swamp", "meta": { "vigor": 2, "reroll": 1 }, "mastery": 2 })
	r.add(_run(90, 1, "2026-01-02"))
	var back = Records.new(FILE)
	if str(back.runs) != str(r.runs):
		out.append("the list read back is not the list saved: %s vs %s" % [back.runs, r.runs])
	for broken in ["", "not json {", "[1, 2]", "{\"version\": 99, \"runs\": []}", "{\"version\": 1, \"runs\": [{\"score\": \"x\"}]}",
			"{\"version\": \"2\", \"runs\": [{\"score\": 5, \"night\": 1}]}", "{\"version\": 1.5, \"runs\": [{\"score\": 5, \"night\": 1}]}",
			"{\"version\": null, \"runs\": [{\"score\": 5, \"night\": 1}]}"]:
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		f.store_string(broken)
		f.close()
		if not Records.new(FILE).runs.is_empty():
			out.append("a broken file is not an empty list: %s" % broken)
	return out


## Each run keeps who kept the torch (a version 2 field): written from the world, read back as saved; a version 1 file
## (before characters) still loads, its runs the knight's; a character the game does not have, or none, reads as the
## knight. The last pick is remembered in its own file, and a missing or odd file is the knight.
static func _characters() -> Array:
	var out := []
	var r = _fresh()
	var w = World.new(1, "woodcutter")
	w.phase = "dead"
	r.step(w, 3, "2026-01-01")
	if r.runs.size() != 1 or r.runs[0].char != "woodcutter":
		out.append("a woodcutter's run is not recorded as the woodcutter's: %s" % [r.runs])
	if Records.new(FILE).runs[0].char != "woodcutter":
		out.append("the character is not read back as saved")
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"runs\": [{\"score\": 70, \"night\": 2, \"seed\": 4, \"picks\": [], \"date\": \"2026-01-01\"}]}")
	f.close()
	var old: Array = Records.new(FILE).runs
	if old.size() != 1 or old[0].score != 70 or old[0].char != "knight":
		out.append("a version 1 file does not load as the knight's runs: %s" % [old])
	for odd in ["\"dragon\"", "7", "null"]:
		f = FileAccess.open(FILE, FileAccess.WRITE)
		f.store_string("{\"version\": 2, \"runs\": [{\"score\": 70, \"night\": 2, \"char\": %s}]}" % odd)
		f.close()
		var got: Array = Records.new(FILE).runs
		if got.size() != 1 or got[0].char != "knight":
			out.append("a run whose character is %s does not read as the knight's: %s" % [odd, got])
	DirAccess.remove_absolute(CHARACTER_FILE)
	var c = Records.new(FILE, GUIDE_FILE, CHARACTER_FILE)
	if c.last_character() != "knight":
		out.append("with no file the last character is %s, not the knight" % c.last_character())
	c.remember_character("mage")
	if Records.new(FILE, GUIDE_FILE, CHARACTER_FILE).last_character() != "mage":
		out.append("the last character picked is not remembered")
	for text in ["{", "[]", "{\"char\": 3}", "{\"char\": \"dragon\"}"]:
		f = FileAccess.open(CHARACTER_FILE, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		if Records.new(FILE, GUIDE_FILE, CHARACTER_FILE).last_character() != "knight":
			out.append("a character file %s is not read as the knight" % text)
	return out


## The guide read once stays read, in its own file; missing, broken, other-version or odd files count as unread.
static func _guide() -> Array:
	var out := []
	DirAccess.remove_absolute(GUIDE_FILE)
	var r = Records.new(FILE, GUIDE_FILE)
	if r.guide_read():
		out.append("with no file the guide counts as read")
	r.read_guide()
	if not Records.new(FILE, GUIDE_FILE).guide_read():
		out.append("the guide read is not remembered")
	for text in ["{", "[]", "{\"version\": 2, \"read\": true}", "{\"version\": \"1\", \"read\": true}", "{\"version\": 1, \"read\": \"yes\"}"]:
		var f := FileAccess.open(GUIDE_FILE, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		if Records.new(FILE, GUIDE_FILE).guide_read():
			out.append("a guide file %s counts as read" % text)
	return out


static func _write(file: String, text: String) -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## Each run keeps where it was played and the camp's levels it began with (version 3): from the world, read back as
## saved; a version 2 file loads as endless runs with no levels; a region or levels the game does not know, or of
## the wrong type, read as endless and none.
static func _journeys() -> Array:
	var out := []
	var r = _fresh()
	var w = World.new(2, "knight", "forest", { "kindling": 1 })
	w.phase = "clear"
	r.step(w, 2, "2026-01-01")
	if r.runs.size() != 1 or r.runs[0].region != "forest" or r.runs[0].meta != { "kindling": 1 }:
		out.append("a forest run with kindling 1 is not recorded as such: %s" % [r.runs])
	var back: Array = Records.new(FILE).runs
	if back.size() != 1 or back[0].region != "forest" or back[0].meta != { "kindling": 1 }:
		out.append("the region and the levels are not read back as saved: %s" % [back])
	_write(FILE, "{\"version\": 2, \"runs\": [{\"score\": 70, \"night\": 2, \"char\": \"mage\"}]}")
	var old: Array = Records.new(FILE).runs
	if old.size() != 1 or old[0].region != "" or old[0].meta != {}:
		out.append("a version 2 run does not read as endless with no levels: %s" % [old])
	for odd in ["\"moon\"", "3", "null", "[]"]:
		_write(FILE, "{\"version\": 3, \"runs\": [{\"score\": 70, \"night\": 2, \"region\": %s, \"meta\": %s}]}" % [odd, odd])
		var got: Array = Records.new(FILE).runs
		if got.size() != 1 or got[0].region != "" or got[0].meta != {}:
			out.append("a run whose region and levels are %s does not read as endless with none: %s" % [odd, got])
	_write(FILE, "{\"version\": 3, \"runs\": [{\"score\": 70, \"night\": 2, \"meta\": {\"vigor\": 9, \"haul\": 1.5, \"reroll\": \"2\", \"kindling\": 2, \"wings\": 1}}]}")
	var some: Array = Records.new(FILE).runs
	if some.size() != 1 or some[0].meta != { "kindling": 2 }:
		out.append("levels out of range, not whole, of the wrong type or unknown are not left out: %s" % [some])
	return out


static func _fresh_meta():
	DirAccess.remove_absolute(META_FILE)
	return Meta.new(META_FILE)


## The camp's store (src/meta.gd): shards added once per run from the world's own count, kept after a load; buying
## takes the cost, levels up, refuses past the last level or without the shards; the journey's progress unlocks the
## next region only once the one before is cleared; a missing, broken, other-version or odd file is a fresh profile,
## and odd fields are fresh fields.
static func _meta() -> Array:
	var out := []
	var m = _fresh_meta()
	if m.shards != 0 or not m.levels.is_empty() or m.unlocked("swamp") or not m.unlocked("forest"):
		out.append("a fresh profile is not empty with only the first region open: %s %s" % [m.shards, m.levels])
	var w = World.new(3, "knight", "forest")
	w.night = 4
	w.score = 950
	w.bosses_killed = 1
	for phase in ["night", "dead", "dead", "dead"]:
		w.phase = phase
		m.step(w)
	var want: int = 3 * Config.SHARDS.night + 9 + Config.SHARDS.boss
	if m.shards != want or m.last_award.total != want:
		out.append("a forest run that fell on night 4 with 950 points and a boss earned %d (award %s), not %d" % [m.shards, m.last_award, want])
	if m.cleared("forest") or m.unlocked("swamp") or m.best("forest").night != 3:
		out.append("a forest run that fell counts as a clear, or its best is not 3 nights: %s" % [m.best("forest")])
	w.night = 5
	for phase in ["night", "clear", "clear"]:
		w.phase = phase
		m.step(w)
	var cleared_want: int = want + 5 * Config.SHARDS.night + 9 + Config.SHARDS.boss + Config.REGIONS.forest.clear_shards
	if m.shards != cleared_want:
		out.append("after a forest clear the shards are %d, not %d" % [m.shards, cleared_want])
	if not m.cleared("forest") or not m.unlocked("swamp") or m.best("forest").night != 5:
		out.append("a forest clear does not open the swamp: %s" % [m.best("forest")])
	var back = Meta.new(META_FILE)
	if back.shards != m.shards or not back.cleared("forest") or back.best("forest") != m.best("forest"):
		out.append("the store read back is not the store saved: %s %s" % [back.shards, back.regions])
	m.shards = 100
	var cost: int = Config.CAMP.vigor.levels[0].cost
	if not m.buy("vigor") or m.shards != 100 - cost or m.level("vigor") != 1:
		out.append("buying vigor does not cost %d and give level 1: %d shards, level %d" % [cost, m.shards, m.level("vigor")])
	m.shards = Config.CAMP.vigor.levels[1].cost - 1
	if m.buy("vigor") or m.level("vigor") != 1:
		out.append("a level is bought without the shards for it")
	m.shards = 100000
	m.buy("vigor")
	if m.buy("vigor") or m.level("vigor") != Config.CAMP.vigor.levels.size() or m.cost("vigor") != -1:
		out.append("a level is bought past the last")
	if Meta.new(META_FILE).level("vigor") != Config.CAMP.vigor.levels.size():
		out.append("a bought level is not saved")
	for broken in ["", "not json {", "[1, 2]", "{\"version\": 2, \"shards\": 50}", "{\"version\": \"1\", \"shards\": 50}",
			"{\"version\": null, \"shards\": 50}"]:
		_write(META_FILE, broken)
		var b = Meta.new(META_FILE)
		if b.shards != 0 or not b.levels.is_empty() or not b.regions.is_empty():
			out.append("a broken meta file is not a fresh profile: %s" % broken)
	_write(META_FILE, "{\"version\": 1, \"shards\": -5, \"levels\": {\"vigor\": 7, \"haul\": 1.5, \"reroll\": \"1\", \"kindling\": 2, \"wings\": 3}, \"regions\": {\"forest\": {\"cleared\": \"yes\", \"night\": 99}, \"swamp\": 4, \"moon\": {\"cleared\": true}}}")
	var odd = Meta.new(META_FILE)
	if odd.shards != 0 or odd.levels != { "kindling": 2 } or odd.cleared("forest") or odd.best("forest").night != 0 or odd.regions.has("swamp") or odd.regions.has("moon"):
		out.append("odd fields are not read as fresh ones: %s %s %s" % [odd.shards, odd.levels, odd.regions])
	_write(META_FILE, "{\"version\": 1, \"shards\": 2.5}")
	if Meta.new(META_FILE).shards != 0:
		out.append("a count of shards that is not whole is read")
	m = _fresh_meta()
	m.shards = 1000
	var key := "woodcutter/big_back"
	if not m.buy(key) or m.level(key) != 1 or m.shards != 1000 - Config.CAMP_CHARACTERS.woodcutter.big_back.levels[0].cost:
		out.append("a character's camp item is not bought: level %d, %d shards" % [m.level(key), m.shards])
	if m.all_levels() != { "woodcutter": { "big_back": 1 } } or Meta.new(META_FILE).all_levels() != m.all_levels():
		out.append("a character's item is not kept under its id, or not read back: %s" % [Meta.new(META_FILE).all_levels()])
	_write(META_FILE, "{\"version\": 1, \"chars\": {\"knight\": {\"ward\": 5, \"sweep\": \"1\", \"long_arm\": 2, \"fly\": 1}, \"mage\": 3, \"dragon\": {\"x\": 1}}}")
	if Meta.new(META_FILE).chars != { "knight": { "long_arm": 2 } }:
		out.append("odd character items are not left out: %s" % [Meta.new(META_FILE).chars])
	if not Meta.run_levels(true, { "vigor": 2 }).is_empty() or Meta.run_levels(false, { "vigor": 2 }) != { "vigor": 2 }:
		out.append("the bot's runs are not a clean profile, or the player's do not get their levels")
	return out


## Mastery (Config.MASTERY) in the store: each clear raises the most a region can be played at by one, up to most,
## and the level chosen to one above the cleared run's; a fall raises nothing; the level chosen stays within 0 and the
## most; all of it is read back as saved; odd values in the file read as 0. A run keeps its level in the records.
static func _mastery() -> Array:
	var out := []
	var m = _fresh_meta()
	var most: int = Config.MASTERY.most
	if m.mastery_most("forest") != 0 or m.mastery("forest") != 0:
		out.append("a fresh profile has mastery in the forest")
	var w = World.new(1, "knight", "forest")
	w.night = 5
	for i in most + 2:
		w.mastery = m.mastery("forest")
		for phase in ["night", "clear"]:
			w.phase = phase
			m.step(w)
		var want := mini(i + 1, most)
		if m.mastery_most("forest") != want or m.mastery("forest") != want:
			out.append("after %d clears the forest's mastery is %d (most %d), not %d" % [i + 1, m.mastery("forest"), m.mastery_most("forest"), want])
	m.choose_mastery("forest", 1)
	if m.mastery("forest") != 1:
		out.append("a lower mastery level chosen is not kept")
	m.choose_mastery("forest", 99)
	if m.mastery("forest") != most:
		out.append("a mastery level past the most is not held to it")
	m.choose_mastery("forest", 0)
	for phase in ["night", "dead"]:
		w.phase = phase
		w.mastery = 0
		m.step(w)
	if m.mastery("forest") != 0:
		out.append("a fall raises the level chosen")
	if Meta.new(META_FILE).best("forest") != m.best("forest"):
		out.append("mastery is not read back as saved: %s" % [Meta.new(META_FILE).best("forest")])
	_write(META_FILE, "{\"version\": 1, \"regions\": {\"forest\": {\"clears\": \"3\", \"mastery\": 9}, \"swamp\": {\"clears\": 1.5, \"mastery\": -1}}}")
	var odd = Meta.new(META_FILE)
	if odd.mastery_most("forest") != 0 or odd.mastery("forest") != 0 or odd.mastery("swamp") != 0:
		out.append("odd mastery fields are not read as 0: %s" % [odd.regions])
	var r = _fresh()
	var run = World.new(2, "knight", "swamp", {}, 2)
	run.phase = "dead"
	r.step(run, 2, "2026-01-01")
	if Records.new(FILE).runs[0].mastery != 2:
		out.append("a run's mastery level is not recorded")
	for odd_level in ["\"2\"", "1.5", "9", "-1"]:
		_write(FILE, "{\"version\": 3, \"runs\": [{\"score\": 70, \"night\": 2, \"mastery\": %s}]}" % odd_level)
		if Records.new(FILE).runs[0].mastery != 0:
			out.append("a run whose mastery is %s does not read as 0" % odd_level)
	return out
