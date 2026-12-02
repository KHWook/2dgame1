## The score records (src/records.gd) hold to what they claim: best first, only the top ten, one entry per run
## however long its ending lasts, the same list after a save and a load, and a broken file is an empty list; a save
## never leaves half a file, and says so when it cannot be made.
## Works on a file of its own under user://, never the player's.
extends RefCounted

const GearTest := preload("res://tools/gear_test.gd")
const Records := preload("res://src/records.gd")
const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Meta := preload("res://src/meta.gd")
const Ui := preload("res://src/ui.gd")

const FILE := "user://records_test.json"
const GUIDE_FILE := "user://guide_test.json"
const CHARACTER_FILE := "user://character_test.json"
const PART := "user://records_test.json.part" # Records.PART of FILE: where a save is written before it is whole
const META_FILE := "user://meta_test.json"


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_order())
	out.append_array(_once_per_run())
	out.append_array(_files())
	out.append_array(_guide())
	out.append_array(_characters())
	out.append_array(_unlocks())
	out.append_array(_grandfather())
	out.append_array(_won())
	out.append_array(_never_lost())
	out.append_array(_unknown_kept())
	out.append_array(_whole_saves())
	out.append_array(_settings())
	out.append_array(_hints_told())
	out.append_array(_no_writes())
	out.append_array(_journeys())
	out.append_array(_region_endless())
	out.append_array(_meta())
	out.append_array(_mastery())
	DirAccess.remove_absolute(META_FILE)
	DirAccess.remove_absolute(META_FILE + ".part")
	_wipe()
	DirAccess.remove_absolute(GUIDE_FILE)
	DirAccess.remove_absolute(CHARACTER_FILE)
	return out


## Where a file that could not be read is set aside: the first name, the second.
static func _aside(n := 1) -> String:
	return Records.ASIDE % [FILE.get_basename(), "" if n == 1 else str(n), FILE.get_extension()]


## Removes the test's records file and everything set aside from it.
static func _wipe() -> void:
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(PART)
	for n in range(1, 6):
		DirAccess.remove_absolute(_aside(n))


static func _put(text: String) -> void:
	_wipe()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## The test's records file as it is on disk now ({} when it is not there or not a dictionary).
static func _on_disk() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	return data if typeof(data) == TYPE_DICTIONARY else {}


## A world that tells these events on a step, for a store to read.
static func _told(w, events: Array):
	w.events = events
	return w


## Characters open on a dawn: the knight from the start, the woodcutter on the first dawn that ends night 4 or a
## later one, the mage on night 7's, with anyone; each once, told to the screen (fresh) for that run only, and kept.
static func _unlocks() -> Array:
	var out := []
	if Config.UNLOCKS.opens != { "woodcutter": 4, "mage": 7 } or Records.starters() != ["knight"]:
		out.append("the rows are not the knight from the start, the woodcutter at dawn 4 and the mage at dawn 7: %s, %s" % [Records.starters(), Config.UNLOCKS.opens])
	var r = _fresh()
	var w = World.new(1)
	if r.opened != ["knight"] or r.is_open("woodcutter") or r.is_open("mage") or not r.is_open("knight"):
		out.append("a first play does not open the knight alone: %s" % [r.opened])
	for night in [1, 2, 3]:
		r.step(_told(w, [{ "kind": "dawn", "night": night }]), 1, "2026-01-01")
	if r.opened != ["knight"]:
		out.append("a dawn before night 4's opens someone: %s" % [r.opened])
	r.step(_told(w, [{ "kind": "dawn", "night": 4 }]), 1, "2026-01-01")
	if r.opened != ["knight", "woodcutter"] or r.fresh != ["woodcutter"]:
		out.append("the dawn that ends night 4 does not open the woodcutter (and only it): open %s, new %s" % [r.opened, r.fresh])
	if Records.new(FILE).opened != ["knight", "woodcutter"]:
		out.append("the woodcutter opened is not kept on disk: %s" % [Records.new(FILE).opened])
	for night in [5, 6]:
		r.step(_told(w, [{ "kind": "dawn", "night": night }]), 1, "2026-01-01")
	if r.opened != ["knight", "woodcutter"] or r.fresh != ["woodcutter"]:
		out.append("a dawn before night 7's opens the mage, or the woodcutter twice: open %s, new %s" % [r.opened, r.fresh])
	r.step(_told(w, [{ "kind": "dawn", "night": 7 }]), 1, "2026-01-01")
	if r.opened != ["knight", "woodcutter", "mage"] or r.fresh != ["woodcutter", "mage"] or Records.new(FILE).opened != r.opened:
		out.append("the dawn that ends night 7 does not open the mage and keep it: open %s, new %s" % [r.opened, r.fresh])
	w.phase = "dead"
	r.step(_told(w, []), 1, "2026-01-01")
	w.phase = "pick"
	r.step(_told(w, []), 1, "2026-01-01")
	if not r.fresh.is_empty():
		out.append("the next run still says what the last one opened: %s" % [r.fresh])
	r = _fresh()
	r.step(_told(World.new(1, "knight"), [{ "kind": "dawn", "night": 9 }]), 1, "2026-01-01")
	if r.opened != ["knight", "woodcutter", "mage"]:
		out.append("a first dawn seen past night 7 (a late start) does not open both: %s" % [r.opened])
	return out


## A player with any saved record from before characters could be locked (a version 1 or 2 file) has played them
## all: everyone is open, decided from that file once and stored (settle). With no record (no file, an empty one,
## an old one without runs) only the knight is. Once stored it is not decided again, whatever the runs say.
static func _grandfather() -> Array:
	var out := []
	var everyone: Array = Config.CHARACTERS.keys()
	var old := {
		"version 1 with a run": "{\"version\": 1, \"runs\": [{\"score\": 70, \"night\": 2, \"seed\": 4, \"picks\": [], \"date\": \"2026-01-01\"}]}",
		"version 2 with runs": "{\"version\": 2, \"runs\": [{\"score\": 70, \"night\": 2, \"seed\": 4, \"picks\": [\"spark\"], \"date\": \"2026-01-01\", \"char\": \"mage\"}, {\"score\": 5, \"night\": 1, \"char\": \"knight\"}]}",
	}
	for what in old:
		_put(old[what])
		var r = Records.new(FILE)
		if r.opened != everyone:
			out.append("a %s does not open everyone: %s" % [what, r.opened])
		var runs: Array = r.runs.duplicate(true)
		r.settle()
		var disk := _on_disk()
		if disk.get("version") != float(Records.VERSION) or disk.get("open") != everyone or disk.get("runs", []).size() != r.runs.size():
			out.append("a %s is not stored as this version with everyone open and its runs: %s" % [what, disk])
		var back = Records.new(FILE)
		if back.opened != everyone or back.runs != runs:
			out.append("a %s reads back otherwise once stored: open %s, runs %s (were %s)" % [what, back.opened, back.runs, runs])
	_wipe()
	var none = Records.new(FILE)
	none.settle()
	if none.opened != ["knight"] or FileAccess.file_exists(FILE):
		out.append("with no file the knight alone is not open, or a file was made before anything was earned: %s" % [none.opened])
	for empty in ["", "{\"version\": 2, \"runs\": []}", "{\"version\": 1, \"runs\": []}"]:
		_put(empty)
		var r = Records.new(FILE)
		r.settle()
		if r.opened != ["knight"] or Records.new(FILE).opened != ["knight"]:
			out.append("a file without a record (%s) opens more than the knight: %s" % [empty, r.opened])
	_put("{\"version\": 3, \"open\": [\"knight\"], \"runs\": [{\"score\": 70, \"night\": 2, \"char\": \"knight\"}]}")
	if Records.new(FILE).opened != ["knight"]:
		out.append("a file of this version with a run and only the knight open is decided again: %s" % [Records.new(FILE).opened])
	_put("{\"version\": 3, \"open\": [\"knight\", \"mage\", \"dragon\", 7], \"runs\": []}")
	if Records.new(FILE).opened != ["knight", "mage"]:
		out.append("the open list is not read as the characters it names: %s" % [Records.new(FILE).opened])
	_put("{\"version\": 3, \"open\": [\"mage\"], \"runs\": []}")
	if Records.new(FILE).opened != ["knight", "mage"]:
		out.append("the knight is not open whatever the file says: %s" % [Records.new(FILE).opened])
	return out


## A win is counted for its character on the step the world tells it, once, and kept; the run that won and then
## ended is recorded as won, once; a run left from the win box for a new one (close) is recorded as it stands, once;
## a run that never won is not marked. The first win opens the long night, and a run's mode is kept with it.
static func _won() -> Array:
	var out := []
	var r = _fresh()
	var w = World.new(142)
	w.goal = 1
	var bot = Bot.new(1)
	for s in 60 * 70:
		w.step(bot.frame(w))
		r.step(w, 142, "2026-01-01")
		if w.won:
			break
	if not w.won or r.wins != { "knight": 1 } or not r.runs.is_empty() or Records.new(FILE).wins != { "knight": 1 } or not r.long_open():
		out.append("the dawn that wins does not count one win for the knight, kept, with no run recorded yet and the long night open: won %s, wins %s, runs %s" % [w.won, r.wins, r.runs])
	if r.fresh != [Records.LONG]:
		out.append("the first win does not tell the screen that the long night opened, once: %s" % [r.fresh])
	var later = Records.new(FILE)
	later.step(_told(World.new(1), [{ "kind": "won", "night": 10 }]), 1, "2026-01-01")
	if later.wins != { "knight": 2 } or not later.fresh.is_empty():
		out.append("a win after the first is not counted, or says again that the long night opened: wins %s, fresh %s" % [later.wins, later.fresh])
	for s in 30: # the player keeps going; its store writes over the other one's count
		w.step(bot.frame(w))
		r.step(w, 142, "2026-01-01")
	w.fuel = 0.0
	w.phase = "night"
	for s in 5: # and the torch goes out
		w.step(InputFrame.new())
		r.step(w, 142, "2026-01-02")
	var back = Records.new(FILE)
	if w.phase != "out" or r.runs.size() != 1 or r.runs[0].get("won") != true or r.wins != { "knight": 1 } or back.runs.size() != 1 or back.runs[0].won != true or back.wins != { "knight": 1 }:
		out.append("a run that won, went on and ended is not one won run and one win: %s, runs %s, wins %s; on disk %s, %s" % [w.phase, r.runs, r.wins, back.runs, back.wins])
	r = _fresh()
	r.mode = "long"
	w = World.new(1, "mage")
	w.won = true
	w.score = 900
	r.step(_told(w, [{ "kind": "dawn", "night": 10 }, { "kind": "won", "night": 10 }]), 9, "2026-01-01")
	r.close(w, 9, "2026-01-01")
	r.close(w, 9, "2026-01-01")
	var fresh_world = World.new(2, "mage")
	for s in 3:
		r.step(_told(fresh_world, []), 2, "2026-01-01")
	back = Records.new(FILE)
	if r.runs.size() != 1 or r.runs[0].won != true or r.runs[0].score != 900 or r.runs[0].get("mode") != "long" or back.runs.size() != 1 or back.runs[0].get("mode") != "long" or back.wins != { "mage": 1 }:
		out.append("a won run left for a new one is not recorded once, as won, with its mode: %s; on disk %s, wins %s" % [r.runs, back.runs, back.wins])
	r = _fresh()
	w = World.new(1)
	w.phase = "dead"
	r.step(_told(w, []), 1, "2026-01-01")
	if r.runs[0].won != false or r.runs[0].has("mode") or Records.new(FILE).runs[0].won != false or r.long_open():
		out.append("a run that never won is marked as won, or as played some other way, or opens the long night: %s" % [r.runs])
	return out


## Nothing in a file is lost for not being understood. A file that cannot be read (broken, or of a later version) is
## set aside whole under another name before the first save, a second one under the next name. In a file that can,
## a runs entry that is no run, a key this version does not know and a run's unknown field are all still there after
## a save; a file of an older version keeps every run it had.
static func _never_lost() -> Array:
	var out := []
	var broken := ["not json { \"runs\": [1, 2, 3]", "{\"version\": 99, \"runs\": [{\"score\": 5, \"night\": 1}], \"later\": true}", "[1, 2]"]
	for i in broken.size():
		_put(broken[0])
		for n in i: # earlier asides are already there: the next name is used, none is written over
			var r = Records.new(FILE)
			r.add(_run(1, 1, "2026-01-01"))
			var f := FileAccess.open(FILE, FileAccess.WRITE)
			f.store_string(broken[n + 1])
			f.close()
		var r = Records.new(FILE)
		if not r.runs.is_empty():
			out.append("a file that cannot be read is not an empty list: %s" % broken[i])
		r.add(_run(300, 3, "2026-01-02"))
		var kept: Array = range(1, i + 2).map(func(n): return FileAccess.get_file_as_string(_aside(n)) if FileAccess.file_exists(_aside(n)) else "(none)")
		if kept != broken.slice(0, i + 1):
			out.append("%d unreadable files in a row are not each set aside whole before a save: %s" % [i + 1, kept])
		if Records.new(FILE).runs.size() != 1 or Records.new(FILE).runs[0].score != 300:
			out.append("after an unreadable file was set aside, the new run is not what the file holds: %s" % [Records.new(FILE).runs])
	_put("{\"version\": 2, \"note\": \"mine\", \"runs\": [{\"score\": 70, \"night\": 2, \"seed\": 4, \"picks\": [\"spark\"], \"date\": \"2026-01-01\", \"char\": \"mage\", \"extra\": 7}, {\"score\": \"x\", \"what\": \"not a run\"}, {\"score\": 50, \"night\": 1, \"char\": \"woodcutter\"}, 12]}")
	var r = Records.new(FILE)
	if r.runs.size() != 2:
		out.append("the two runs of a version 2 file with two odd entries are not read: %s" % [r.runs])
	r.add(_run(60, 1, "2026-01-03"))
	var disk := _on_disk()
	var runs: Array = disk.get("runs", [])
	var mage: Array = runs.filter(func(e): return typeof(e) == TYPE_DICTIONARY and e.get("char") == "mage")
	if disk.get("note") != "mine" or disk.get("version") != float(Records.VERSION):
		out.append("a key this version does not know is lost on a save, or the version is not this one: %s" % [disk.keys()])
	if not runs.has(12.0) or runs.filter(func(e): return typeof(e) == TYPE_DICTIONARY and e.get("what") == "not a run").size() != 1:
		out.append("the entries that are no runs are lost on a save: %s" % [runs])
	if mage.size() != 1 or mage[0].get("extra") != 7.0 or mage[0].get("score") != 70.0 or mage[0].get("picks") != ["spark"] or mage[0].get("seed") != 4.0:
		out.append("a run of an older file, or its unknown field, is lost on a save: %s" % [mage])
	if runs.filter(func(e): return typeof(e) == TYPE_DICTIONARY and typeof(e.get("score")) == TYPE_FLOAT).size() != 3:
		out.append("the older file's two runs and the new one are not all on disk: %s" % [runs])
	var again = Records.new(FILE)
	again.add(_run(61, 1, "2026-01-04"))
	if _on_disk().get("runs", []).size() != 6 or FileAccess.file_exists(_aside()):
		out.append("a second save loses or doubles the entries that are no runs, or sets a readable file aside: %s" % [_on_disk().get("runs")])
	return out


## What a file names that this version does not have stays in it through a save: an entry of "open" or of "wins"
## that is no character here (or no count), and the keeper of a run, which is shown as the knight's and written back
## as it was read. What this version does know is read and counted as ever beside them.
static func _unknown_kept() -> Array:
	var out := []
	_put('{"version": 3, "runs": [{"score": 50, "night": 2, "char": "archer", "note": "hi", "won": true}, {"score": 40, "night": 1, "char": "mage"}], "open": ["knight", "archer", 7, "mage"], "wins": {"archer": 2, "mage": 1, "knight": "x"}}')
	var r = Records.new(FILE)
	if r.opened != ["knight", "mage"] or r.wins != { "mage": 1 } or r.runs.map(func(run): return run.char) != ["knight", "mage"]:
		out.append("a file naming a character this version does not have is not read as what it does have: open %s, wins %s, runs %s" % [r.opened, r.wins, r.runs])
	r.step(_told(World.new(1, "mage"), [{ "kind": "won", "night": 10 }]), 1, "2026-01-01")
	r.add(_run(60, 3, "2026-01-02"))
	for pass_ in 2: # after a save, and after a load and another save
		var disk := _on_disk()
		var runs: Array = disk.get("runs", [])
		if disk.get("open") != ["knight", "mage", "archer", 7.0]:
			out.append("an entry of open that is no character here is lost on save %d: %s" % [pass_ + 1, disk.get("open")])
		if disk.get("wins") != { "archer": 2.0, "mage": 2.0, "knight": "x" }:
			out.append("an entry of wins that is no character here, or no count, is lost on save %d (the mage's two are counted): %s" % [pass_ + 1, disk.get("wins")])
		if runs.map(func(run): return run.get("char")) != ["knight", "archer", "mage"] or runs[1].get("note") != "hi" or runs.any(func(run): return run.has(Records.AS_READ)):
			out.append("the run of a keeper this version does not have is not written back as it was read on save %d: %s" % [pass_ + 1, runs])
		r = Records.new(FILE)
		r.set_music(not r.music)
	return out


## A save never leaves half a file: it is written under another name beside the file and renamed over it, also where
## the file is already there. A part cut short beside a whole file is passed over and written over by the next save;
## with no file (the game stopped inside the rename) a whole part is read, and a half one is a first play. Where the
## part cannot be written, or a file that cannot be read cannot be set aside (every name taken), write says so and
## the file is byte for byte as it was.
static func _whole_saves() -> Array:
	var out := []
	var good := '{"version": 3, "runs": [], "open": ["knight", "mage"], "wins": {"mage": 2}, "music": true}'
	var put_part := func(text: String) -> void:
		var f := FileAccess.open(PART, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	for part in ["", good.substr(0, 40)]:
		_put(good)
		if part != "":
			put_part.call(part)
		var r = Records.new(FILE)
		if r.opened != ["knight", "mage"] or r.wins != { "mage": 2 }:
			out.append("a whole file beside %s is not what is read: open %s, wins %s" % ["half a part" if part != "" else "no part", r.opened, r.wins])
		r.set_music(false)
		if _on_disk().get("music") != false or _on_disk().get("wins") != { "mage": 2.0 } or FileAccess.file_exists(PART) or FileAccess.file_exists(_aside()):
			out.append("a save over a file that is there (beside %s) does not put the new one whole in its place and leave nothing else: %s" % ["half a part" if part != "" else "no part", _on_disk()])
	_wipe()
	put_part.call(good)
	var stopped = Records.new(FILE)
	if stopped.opened != ["knight", "mage"] or stopped.wins != { "mage": 2 }:
		out.append("with no file and a whole part beside it (a save stopped inside its rename), the part is not read: open %s, wins %s" % [stopped.opened, stopped.wins])
	stopped.set_music(false)
	if _on_disk().get("wins") != { "mage": 2.0 } or _on_disk().get("music") != false or FileAccess.file_exists(PART):
		out.append("the save after a part was read does not put the file in its place: %s" % [_on_disk()])
	_wipe()
	put_part.call(good.substr(0, 40))
	var first = Records.new(FILE)
	first.set_music(false)
	if first.opened != ["knight"] or not first.wins.is_empty() or _on_disk().get("music") != false or FileAccess.file_exists(PART) or FileAccess.file_exists(_aside()):
		out.append("with no file and half a part, the game does not start as a first play and save over the part: open %s, on disk %s" % [first.opened, _on_disk()])
	_put(good)
	DirAccess.make_dir_absolute(PART) # a folder of the part's name: the part cannot be written
	var blocked = Records.new(FILE)
	blocked.music = false
	var said: String = blocked.write()
	if said == "" or FileAccess.get_file_as_string(FILE) != good:
		out.append("a save whose part cannot be written does not say so (%s) and leave the file as it was: %s" % [said, FileAccess.get_file_as_string(FILE)])
	DirAccess.remove_absolute(PART)
	if blocked.write() != "" or _on_disk().get("music") != false:
		out.append("the save after one that could not be made is not made")
	_put("broken {")
	for n in range(1, Records.ASIDE_MOST + 1):
		FileAccess.open(_aside(n), FileAccess.WRITE).store_string("taken")
	var stuck = Records.new(FILE)
	stuck.music = false
	said = stuck.write()
	if said == "" or FileAccess.get_file_as_string(FILE) != "broken {" or FileAccess.file_exists(PART):
		out.append("a file that cannot be read or set aside is written over, or the save does not say that it was not made (%s)" % said)
	DirAccess.remove_absolute(_aside(40))
	if stuck.write() != "" or FileAccess.get_file_as_string(_aside(40)) != "broken {" or _on_disk().get("music") != false:
		out.append("once a name is free, the file that cannot be read is not set aside under it and the save made")
	for n in range(1, Records.ASIDE_MOST + 1):
		DirAccess.remove_absolute(_aside(n))
	return out


## The first-sight hints shown are kept on this device (told), as the music setting is: a thing told once is told
## again after no restart; a file from before it (none in it) has told nothing, and reads as it was; entries that are
## not words are dropped, and a thing this version has no hint for is kept. The Ui shows a thing's line once ever,
## and while a boss is on the field only a boss's own line (Ui.next_hint), the rest waiting until it is gone.
static func _hints_told() -> Array:
	var out := []
	var r = _fresh()
	if not r.told.is_empty() or r.was_told("bat"):
		out.append("a fresh file has told something: %s" % [r.told])
	r.tell("bat")
	r.tell("bat")
	r.tell("slime~2")
	var back = Records.new(FILE)
	if back.told != ["bat", "slime~2"] or not back.was_told("bat") or back.was_told("slime"):
		out.append("what was told is not read back as told, once each: %s" % [back.told])
	_put("{\"version\": 4, \"runs\": [], \"music\": false}")
	r = Records.new(FILE)
	if not r.told.is_empty() or r.music:
		out.append("a file from before told does not read as nothing told, music as it was")
	_put("{\"version\": 4, \"runs\": [], \"told\": [\"bat\", 3, null, \"moon_beast\", \"bat\"]}")
	r = Records.new(FILE)
	if r.told != ["bat", "moon_beast"]:
		out.append("odd entries of told are not dropped, or an unknown thing is not kept: %s" % [r.told])
	r.set_music(false)
	if _on_disk().get("told") != ["bat", "moon_beast"]:
		out.append("what was told is not written back with another setting: %s" % [_on_disk().get("told")])
	var w = World.new(1, "knight")
	var boss = w._boss("slime_king", Vector2(100.0, 100.0))
	if Ui.next_hint(w, ["bat", "slime"]) != 0:
		out.append("with no boss on the field the first waiting line does not come next")
	w.enemies.append(boss)
	if Ui.next_hint(w, ["bat", "slime"]) != -1 or Ui.next_hint(w, ["bat", "slime_king"]) != 1:
		out.append("with a boss on the field a line other than a boss's comes up, or the boss's does not")
	boss.dead = true
	if Ui.next_hint(w, ["bat"]) != 0:
		out.append("once the boss is dead the waiting lines do not come up")
	return out


## The music setting is kept: on at first, off once turned off, on again once turned on; anything but false is on.
## So is the numbers setting, beside it and apart from it; a file from before it (none in it) reads as on.
static func _settings() -> Array:
	var out := []
	var r = _fresh()
	if not r.music:
		out.append("the music is not on at first")
	r.set_music(false)
	if Records.new(FILE).music:
		out.append("the music turned off is on again after a restart")
	r = Records.new(FILE)
	r.add(_run(10, 1, "2026-01-01"))
	if Records.new(FILE).music or Records.new(FILE).runs.size() != 1:
		out.append("a run recorded turns the music back on, or is lost with the setting")
	r.set_music(true)
	if not Records.new(FILE).music:
		out.append("the music turned on again is off after a restart")
	for odd in ["\"no\"", "0", "null"]:
		_put("{\"version\": 3, \"runs\": [], \"music\": %s}" % odd)
		if not Records.new(FILE).music:
			out.append("a music setting of %s is read as off" % odd)
	_put("{\"version\": 4, \"runs\": [], \"music\": false}")
	r = Records.new(FILE)
	if not r.numbers or r.music:
		out.append("a file from before the numbers setting does not read as numbers on, music as it was")
	r.set_numbers(false)
	if Records.new(FILE).numbers or Records.new(FILE).music or _on_disk().get("numbers") != false:
		out.append("the numbers turned off are on again after a restart, or touch the music")
	r.set_music(true)
	if Records.new(FILE).numbers or not Records.new(FILE).music:
		out.append("turning the music on turns the numbers back on, or is lost")
	r.set_numbers(true)
	if not Records.new(FILE).numbers:
		out.append("the numbers turned on again are off after a restart")
	return out


## A store told not to save (Main.keeps) writes nothing: no file where there
## was none, and a file there byte for byte as it was, whatever is recorded, opened, won, set or settled.
static func _no_writes() -> Array:
	var out := []
	for before in ["", "{\"version\": 2, \"runs\": [{\"score\": 70, \"night\": 2, \"char\": \"mage\"}]}", "broken {"]:
		_wipe()
		DirAccess.remove_absolute(GUIDE_FILE)
		DirAccess.remove_absolute(CHARACTER_FILE)
		if before != "":
			_put(before)
		var r = Records.new(FILE, GUIDE_FILE, CHARACTER_FILE)
		r.saves = false
		r.settle()
		var w = World.new(1)
		r.step(_told(w, [{ "kind": "dawn", "night": 7 }, { "kind": "won", "night": 7 }]), 1, "2026-01-01")
		w.phase = "dead"
		r.step(_told(w, []), 1, "2026-01-01")
		r.set_music(false)
		r.read_guide()
		r.remember_character("mage")
		if r.runs.is_empty() or r.opened.size() != 3 or r.music:
			out.append("a store that does not save does not keep in memory what happened")
		var now: String = FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else ""
		if now != before or FileAccess.file_exists(_aside()) or FileAccess.file_exists(GUIDE_FILE) or FileAccess.file_exists(CHARACTER_FILE):
			out.append("a store told not to save wrote to disk (the file was %s, is %s)" % [before, now])
	return out


static func _run(score: int, night: int, date: String) -> Dictionary:
	return { "score": score, "night": night, "seed": 1, "picks": [], "date": date, "char": "knight" }


static func _fresh():
	_wipe()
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
	var same: bool = back.runs.size() == r.runs.size()
	for i in back.runs.size() if same else 0: # a run saved without saying it won reads back as not won; the rest as saved
		var saved: Dictionary = r.runs[i].duplicate()
		saved["won"] = false
		if not saved.has("region"): # one without a region was the one endless there was: the forest's endless
			saved.merge({ "region": "forest", "endless": true })
		same = same and back.runs[i] == saved
	if not same:
		out.append("the list read back is not the list saved: %s vs %s" % [back.runs, r.runs])
	for broken in ["", "not json {", "[1, 2]", "{\"version\": 99, \"runs\": []}", "{\"version\": 1, \"runs\": [{\"score\": \"x\"}]}",
			"{\"version\": \"2\", \"runs\": [{\"score\": 5, \"night\": 1}]}", "{\"version\": 1.5, \"runs\": [{\"score\": 5, \"night\": 1}]}",
			"{\"version\": null, \"runs\": [{\"score\": 5, \"night\": 1}]}", "{\"version\": \"1\", \"runs\": [{\"score\": 5, \"night\": 1}]}",
			"{\"version\": true, \"runs\": [{\"score\": 5, \"night\": 1}]}"]:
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


## A journey's run keeps its region and mastery, and a run begun with camp levels its levels (version 4): from the
## world, read back as saved; a version 2 or 3 file loads as endless runs (the forest's endless, version 5) with no
## levels; a region or levels the game does not know, or of the wrong type, read as the forest's endless and none.
static func _journeys() -> Array:
	var out := []
	var r = _fresh()
	var w = World.new(2, "knight", "forest", { "kindling": 1 })
	w.phase = "clear"
	r.step(w, 2, "2026-01-01")
	if r.runs.size() != 1 or r.runs[0].get("region", "") != "forest" or r.runs[0].get("meta", {}) != { "kindling": 1 }:
		out.append("a forest run with kindling 1 is not recorded as such: %s" % [r.runs])
	var back: Array = Records.new(FILE).runs
	if back.size() != 1 or back[0].get("region", "") != "forest" or back[0].get("meta", {}) != { "kindling": 1 }:
		out.append("the region and the levels are not read back as saved: %s" % [back])
	_write(FILE, "{\"version\": 2, \"runs\": [{\"score\": 70, \"night\": 2, \"char\": \"mage\"}]}")
	var old: Array = Records.new(FILE).runs
	if old.size() != 1 or old[0].get("region") != "forest" or not old[0].get("endless", false) or old[0].has("meta") or old[0].has("mastery"):
		out.append("a version 2 run does not read as the forest's endless with no levels: %s" % [old])
	for odd in ["\"moon\"", "3", "null", "[]"]:
		_write(FILE, "{\"version\": 4, \"runs\": [{\"score\": 70, \"night\": 2, \"region\": %s, \"meta\": %s}]}" % [odd, odd])
		var got: Array = Records.new(FILE).runs
		if got.size() != 1 or got[0].get("region") != "forest" or not got[0].get("endless", false) or got[0].has("meta"):
			out.append("a run whose region and levels are %s does not read as the forest's endless with none: %s" % [odd, got])
	_write(FILE, "{\"version\": 4, \"runs\": [{\"score\": 70, \"night\": 2, \"meta\": {\"vigor\": 9, \"haul\": 1.5, \"reroll\": \"2\", \"kindling\": 2, \"wings\": 1}}]}")
	var some: Array = Records.new(FILE).runs
	if some.size() != 1 or some[0].get("meta", {}) != { "kindling": 2 }:
		out.append("levels out of range, not whole, of the wrong type or unknown are not left out: %s" % [some])
	return out


## Every region has its own endless (records version 5): a region's endless run is kept as endless with its region
## (no mastery), read back so, and listed as that region's best; the classic endless's runs and an older file's endless
## runs are the forest's endless; whoever played endless before keeps the forest's endless open though the forest is
## not cleared (played_endless, kept in the file even once no endless run is left in the list), everyone else opens a
## region's endless with its first clear; a region's endless keeps no journey best, opens nothing and earns no chest.
static func _region_endless() -> Array:
	var out := []
	var r = _fresh()
	var meta = _fresh_meta()
	meta.saves = true
	_expect_r(out, "a fresh player has no endless open", [r.played_endless, meta.endless_open("forest", r.played_endless), meta.endless_open("swamp", r.played_endless)], [false, false, false])
	var w = World.new(4, "mage", "ruins", { "vigor": 1, "gear": { "mage": { "weapon": "cinder_rod" } } }, 2, true)
	_expect_r(out, "a region's endless wears no gear and has no mastery", [w.endless, w.mastery, w.meta.has("gear")], [true, 0, false])
	w.night = 12
	w.score = 7000
	w.bosses_killed = 3
	w.phase = "out"
	r.step(w, 4, "2026-02-01")
	meta.step(w)
	_expect_r(out, "it is kept as the region's endless", [r.runs[0].get("region"), r.runs[0].get("endless"), r.runs[0].has("mastery"), r.played_endless], ["ruins", true, false, true])
	_expect_r(out, "it keeps no journey best, opens nothing and earns no chest", [meta.best("ruins").night, meta.best("ruins").score, meta.cleared("ruins"), meta.last_first, meta.last_chests.size(), meta.last_award.total > 0], [0, 0, false, false, 0, true])
	var back = Records.new(FILE)
	_expect_r(out, "it reads back as saved, the region's best endless", [back.runs[0].get("region"), back.runs[0].get("endless"), back.best_endless("ruins").get("score"), back.best_endless("swamp"), back.played_endless], ["ruins", true, 7000, {}, true])
	var c = World.new(4, "knight")
	c.phase = "night"
	r.step(c, 5, "2026-02-02") # a new run: the record arms again
	c.phase = "dead"
	r.step(c, 5, "2026-02-02")
	_expect_r(out, "a classic endless run is counted as the forest's endless", [r.latest.get("region"), r.latest.get("endless")], ["forest", true])
	# an older file: its endless runs (no region) become the forest's, and the forest's endless stays open for its player
	_write(FILE, "{\"version\": 4, \"runs\": [{\"score\": 3000, \"night\": 9, \"char\": \"knight\"}, {\"score\": 900, \"night\": 5, \"region\": \"forest\", \"mastery\": 0}]}")
	var old = Records.new(FILE)
	_expect_r(out, "an older file's endless run is the forest's endless, its journey run a journey", [old.runs[0].get("region"), old.runs[0].get("endless"), old.runs[1].get("region"), old.runs[1].get("endless", false)], ["forest", true, "forest", false])
	var fresh_meta = _fresh_meta()
	_expect_r(out, "who played endless keeps the forest's endless though the forest is not cleared, and only the forest's", [old.played_endless, fresh_meta.cleared("forest"), fresh_meta.endless_open("forest", old.played_endless), fresh_meta.endless_open("swamp", old.played_endless)], [true, false, true, false])
	old.save()
	var raw = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_expect_r(out, "the file is written as version 5, the endless run with its region and the mark beside the runs", [raw.version, raw.runs[0].region, raw.runs[0].endless, raw.played_endless], [5.0, "forest", true, true])
	_write(FILE, "{\"version\": 5, \"runs\": [{\"score\": 900, \"night\": 5, \"region\": \"forest\", \"mastery\": 0}], \"played_endless\": true}")
	_expect_r(out, "the mark keeps the forest's endless open once no endless run is left in the list", Records.new(FILE).played_endless, true)
	_write(FILE, "{\"version\": 5, \"runs\": [{\"score\": 900, \"night\": 5, \"region\": \"forest\", \"mastery\": 0}], \"played_endless\": \"yes\"}")
	_expect_r(out, "a mark that is not true is not one", Records.new(FILE).played_endless, false)
	# the unlock rule: a region's first clear opens its endless
	var m = _fresh_meta()
	m.saves = true
	var j = World.new(2, "knight", "forest")
	j.phase = "clear"
	m.step(j)
	_expect_r(out, "the forest's first clear opens the forest's endless and no other", [m.endless_open("forest", false), m.endless_open("swamp", false)], [true, false])
	var sw = World.new(2, "knight", "swamp")
	sw.phase = "dead"
	m._over = false
	m.step(sw)
	_expect_r(out, "a swamp run that fell does not open the swamp's endless", m.endless_open("swamp", false), false)
	return out


static func _expect_r(out: Array, what: String, got, want) -> void:
	if str(got) != str(want):
		out.append("%s: got %s, want %s" % [what, got, want])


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
	var key := "woodcutter/wide_chop"
	if not m.buy(key) or m.level(key) != 1 or m.shards != 1000 - Config.CAMP_CHARACTERS.woodcutter.wide_chop.levels[0].cost:
		out.append("a character's camp item is not bought: level %d, %d shards" % [m.level(key), m.shards])
	if m.all_levels() != { "woodcutter": { "wide_chop": 1 } } or Meta.new(META_FILE).all_levels() != m.all_levels():
		out.append("a character's item is not kept under its id, or not read back: %s" % [Meta.new(META_FILE).all_levels()])
	_write(META_FILE, "{\"version\": 1, \"chars\": {\"knight\": {\"ward\": 5, \"sweep\": \"1\", \"long_arm\": 2, \"fly\": 1}, \"mage\": 3, \"dragon\": {\"x\": 1}}}")
	if Meta.new(META_FILE).chars != { "knight": { "long_arm": 2 } }:
		out.append("odd character items are not left out: %s" % [Meta.new(META_FILE).chars])
	if not Meta.run_levels(true, { "vigor": 2 }).is_empty() or Meta.run_levels(false, { "vigor": 2 }) != { "vigor": 2 }:
		out.append("the bot's runs are not a clean profile, or the player's do not get their levels")
	out.append_array(_meta_more())
	out.append_array(GearTest.store()) # the equipment in the store (tools/gear_test.gd)
	return out


## The camp's later items in the store: every one of them, shared and each character's, bought to its last level and
## read back as bought; an item whose row waits for a region (Config.CAMP's after) is refused, shards kept, until that
## region is cleared; a file saved before these items existed loads with its levels as they were and the new items
## not bought, and the level an older item has gained since (the reroll's third) reads.
static func _meta_more() -> Array:
	var out := []
	var m = _fresh_meta()
	m.shards = Meta.MOST_SHARDS
	var waiting: Array = Config.CAMP.keys().filter(func(id): return Config.CAMP[id].has("after"))
	if waiting.is_empty():
		out.append("no camp item waits for a region, so nothing here shows one refused")
	for id in waiting:
		if m.buy(id) or m.level(id) != 0 or m.shards != Meta.MOST_SHARDS or m.waits_for(id) != Config.CAMP[id].after:
			out.append("%s is bought before %s is cleared" % [id, Config.CAMP[id].after])
	for id in waiting:
		m.regions[Config.CAMP[id].after] = { "cleared": true }
	var keys: Array = Config.CAMP.keys()
	for who in Config.CAMP_CHARACTERS:
		for item in Config.CAMP_CHARACTERS[who]:
			keys.append(who + "/" + item)
	for key in keys:
		while m.cost(key) >= 0:
			if not m.buy(key):
				out.append("%s cannot be bought at level %d with %d shards" % [key, m.level(key) + 1, m.shards])
				break
	var back = Meta.new(META_FILE)
	if back.all_levels() != World.max_camp() or m.all_levels() != World.max_camp():
		out.append("every camp item bought to its last is not read back as such: %s" % [back.all_levels()])
	_write(META_FILE, "{\"version\": 1, \"shards\": 40, \"levels\": {\"vigor\": 2, \"reroll\": 3, \"kindling\": 1}, \"chars\": {\"knight\": {\"ward\": 1}}}")
	var old = Meta.new(META_FILE)
	if old.shards != 40 or old.levels != { "vigor": 2, "reroll": 3, "kindling": 1 } or old.chars != { "knight": { "ward": 1 } } or old.level("stride") != 0 or old.level("knight/vigil") != 0:
		out.append("a file from before the later items does not load as it was: %s %s %s" % [old.shards, old.levels, old.chars])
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
	if Records.new(FILE).runs[0].get("mastery", 0) != 2:
		out.append("a run's mastery level is not recorded")
	for odd_level in ["\"2\"", "1.5", "9", "-1"]:
		_write(FILE, "{\"version\": 4, \"runs\": [{\"score\": 70, \"night\": 2, \"region\": \"forest\", \"mastery\": %s}]}" % odd_level)
		if Records.new(FILE).runs[0].get("mastery", -1) != 0:
			out.append("a run whose mastery is %s does not read as 0" % odd_level)
	return out
