## Sound effects: short takes generated with ElevenLabs's sound effects model, one Ogg Vorbis file per sound in
## assets/sfx/ (docs/DECISIONS.md: the prompts, how they were trimmed and matched in loudness). Like the fonts, the
## files are read straight from disk (their .import says "keep"), so a fresh clone that never opened the editor
## plays them, and the web export carries them as they are (export_presets.cfg's include_filter).
## View only (D4): main.gd plays what src/art/juice.gd says the last step sounded like, and its own few clicks.
## Rule A4 (problems()): every sound the code names has its file, and every file is a sound the code names.
extends RefCounted

const DIR := "res://assets/sfx/"
## Each sound: voices, how many of it may sound at once (the tenth kill in a crowd takes the place of the oldest one
## still ringing, not a tenth layer); pitch, how far one play may stray in pitch (1.07: up to 7% up or down), so the
## same blow twice in a row is not the same sample twice.
const SOUNDS := {
	# the keeper's blows (Juice.SWING, Juice.BLOW) and the mage's embers
	"swing": { "voices": 2, "pitch": 1.07 },
	"slash": { "voices": 3, "pitch": 1.07 },
	"axe": { "voices": 2, "pitch": 1.06 },
	"chop": { "voices": 3, "pitch": 1.06 },
	"cast": { "voices": 3, "pitch": 1.08 },
	"burst": { "voices": 3, "pitch": 1.07 },
	"fizzle": { "voices": 2, "pitch": 1.08 },
	# blows and deaths
	"hit": { "voices": 3, "pitch": 1.08 },
	"kill": { "voices": 3, "pitch": 1.08 },
	"squelch": { "voices": 3, "pitch": 1.08 },
	"hurt": { "voices": 1, "pitch": 1.05 },
	"dash": { "voices": 1, "pitch": 1.06 },
	# the torch and what is picked up
	"log": { "voices": 2, "pitch": 1.08 },
	"fed": { "voices": 2, "pitch": 1.05 },
	"low": { "voices": 1, "pitch": 1.0 },
	"heal": { "voices": 1, "pitch": 1.05 },
	# bosses and the enemies' own moves
	"boss": { "voices": 1, "pitch": 1.03 },
	"coming": { "voices": 1, "pitch": 1.03 },
	"warn": { "voices": 2, "pitch": 1.05 },
	"landed": { "voices": 1, "pitch": 1.05 },
	"windup": { "voices": 2, "pitch": 1.06 },
	"rush": { "voices": 2, "pitch": 1.06 },
	"sizzle": { "voices": 2, "pitch": 1.08 },
	"spit": { "voices": 2, "pitch": 1.08 },
	"splat": { "voices": 2, "pitch": 1.08 },
	"poison": { "voices": 1, "pitch": 1.06 }, # the keeper is poisoned (a poison slime's touch, a puddle stepped in)
	"puddle": { "voices": 2, "pitch": 1.08 }, # a poison slime dies and leaves its puddle
	"drum": { "voices": 2, "pitch": 1.04 },
	# the night's turns and the screens
	"dawn": { "voices": 1, "pitch": 1.0 },
	"midnight": { "voices": 1, "pitch": 1.0 },
	"deal": { "voices": 1, "pitch": 1.05 },
	"pick": { "voices": 1, "pitch": 1.05 },
	"click": { "voices": 2, "pitch": 1.05 },
	"victory": { "voices": 1, "pitch": 1.0 },
	"over": { "voices": 1, "pitch": 1.0 },
	"journey": { "voices": 1, "pitch": 1.0 }, # the journey's end screen (여정 완료)
}
## Effects that stand in for one of the music's stings (src/audio/music.gd's STINGS): effect -> sting. When the sting
## plays (the music is on, and its sample is made) the effect does not, so the dawn and the win are told once, by
## the music; with the music off (M) the effect tells them. The game over has no sting: its effect always plays.
const STAND_INS := { "dawn": "dawn", "victory": "win" }
## Beds that loop under everything while a run is on (main.gd's AMBIENCE_DB): crossfaded end into start when made.
## One plays at a time: the region's own (BEDS), else the night's.
const LOOPS := ["night", "swamp"]
const BEDS := { "swamp": "swamp" } # region id (Config.REGIONS) -> its bed


## The bed for a run in this region ("" is the endless night).
static func bed(region: String) -> String:
	return BEDS.get(region, "night")


static func path(name: String) -> String:
	return DIR + name + ".ogg"


## The file as it is, or null if it is missing or not Ogg Vorbis. A loop's stream loops.
static func load_file(name: String) -> AudioStreamOggVorbis:
	if not FileAccess.file_exists(path(name)):
		return null
	var s := AudioStreamOggVorbis.load_from_file(path(name))
	if s != null:
		s.loop = LOOPS.has(name)
	return s


## What a player plays for this sound: the file, each play a little higher or lower (SOUNDS' pitch). A loop as it is.
static func make(name: String) -> AudioStream:
	var s := load_file(name)
	if s == null or LOOPS.has(name):
		return s
	var r := AudioStreamRandomizer.new()
	r.add_stream(0, s)
	r.random_pitch = SOUNDS[name].pitch
	r.random_volume_offset_db = 0.0
	return r


## The sound's samples, decoded (mono, AudioServer's mix rate), for the tests that measure how loud it is.
static func samples(name: String) -> PackedFloat32Array:
	var s := load_file(name)
	var out := PackedFloat32Array()
	if s == null:
		return out
	var pb := s.instantiate_playback()
	pb.start(0.0)
	var frames: PackedVector2Array = pb.mix_audio(1.0, int(s.get_length() * AudioServer.get_mix_rate()))
	out.resize(frames.size())
	for i in frames.size():
		out[i] = frames[i].x
	return out


## The .ogg files in DIR, by name.
static func files() -> Array:
	var out := []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".ogg"):
			out.append(f.get_basename())
	return out


## The sound names the code asks for, outside this file: each "name" written in a call to a function whose name ends
## in sound (Juice._sound, main.gd's _sound), to the end of its line (_sound("squelch" if slimy else "kill") names
## both), and each value of Juice's tables of sounds.
static func named(sources: Array, tables: Array) -> Array:
	var out := []
	var call := RegEx.create_from_string("sound\\((.*)$")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	for text in sources:
		for line in text.split("\n"):
			var m := call.search(line)
			if m == null:
				continue
			for w in word.search_all(m.get_string(1)):
				if not out.has(w.get_string(1)):
					out.append(w.get_string(1))
	for t in tables:
		for v in t.values():
			if not out.has(v):
				out.append(v)
	return out


## Pure: what is wrong between the sounds this file lists (sounds, loops), the files there are (have) and the names
## the code asks for (asked). Each line says how to fix it.
static func mismatch(sounds: Array, loops: Array, have: Array, asked: Array) -> Array:
	var out := []
	for n in asked:
		if not sounds.has(n):
			out.append("A4: the code plays \"%s\", which is not in Sfx.SOUNDS. Fix: add its row and assets/sfx/%s.ogg." % [n, n])
	for n in sounds + loops:
		if not have.has(n):
			out.append("A4: \"%s\" has no assets/sfx/%s.ogg. Fix: add the file, or drop its row." % [n, n])
	for n in sounds:
		if not asked.has(n):
			out.append("A4: \"%s\" is in Sfx.SOUNDS but nothing plays it. Fix: play it (Juice) or drop its row and file." % n)
	for n in have:
		if not sounds.has(n) and not loops.has(n):
			out.append("A4: assets/sfx/%s.ogg is no sound in Sfx.SOUNDS or Sfx.LOOPS. Fix: delete it, or give it a row and play it." % n)
	return out


## Rule A4 over the real code and files, plus its own bad/good pair, plus each file loads and is not empty.
static func problems(sources: Array, tables: Array) -> Array:
	var out := []
	var good := mismatch(["a"], ["l"], ["a", "l"], named(["_sound(\"a\")"], []))
	var bad := mismatch(["a", "b"], [], ["a", "c"], named(["_sound(\"a\" if x else \"d\")"], []))
	if not good.is_empty() or bad.size() != 4:
		out.append("A4 selftest: the sound check does not tell a matching set from one with a missing file, an unplayed row, a stray file and an unknown name (%s / %s)." % [good, bad])
	out.append_array(mismatch(SOUNDS.keys(), LOOPS, files(), named(sources, tables)))
	for n in files():
		var s := load_file(n)
		if s == null or s.get_length() <= 0.0:
			out.append("A4: assets/sfx/%s.ogg does not load as Ogg Vorbis. Fix: encode it again (libvorbis, mono)." % n)
	return out
