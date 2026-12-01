## The first run's step guide (따라 하기): one short line at a time along the bottom, each going when the player has
## done it: take one of the torch's first offer, move, pick a log up, put it in the torch, cut down the first enemy
## that comes close, and keep the torch until dawn. An arrow (a sprite, in the field) points at the log, the torch or
## the enemy. The first dawn ends it for good (src/records.gd keeps "tutorial" among what was told); Q, or a tap on
## the line, skips it, and the guide's last page starts it again.
## It reads the world and never writes to it (D4): the run is the same steps with or without it. src/ui.gd draws it
## and turns it on for a player who has not finished it, never for the demo bot.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const TOLD := "tutorial" # what src/records.gd keeps once it is finished or skipped
const SKIP_KEY := KEY_Q
const NEAR := 60.0 # pixels from the keeper an enemy comes before "cut it" shows
const FIGHT_STEPS := 60 * 5 # simulation steps "cut it" stays at most, if nothing is cut down
const MOVE_FAR := 24.0 # pixels walked before "move" is done
const STEPS := ["pick", "move", "log", "feed", "fight", "dawn"] # in the order a first night asks for them
const WORDS := { "pick": "힘을 하나 골라라", "move": "움직여라", "log": "장작을 주워라", "feed": "횃불에 넣어라", "fight": "적을 베어라",
	"dawn": "새벽까지 버텨라" }
## How each is done, under its line: with keys, and on a phone.
const HOW_KEYS := { "pick": "← → Enter", "move": "← ↑ ↓ → · W A S D", "log": "닿으면 든다", "feed": "닿으면 넣는다", "fight": "X · Space",
	"dawn": "불이 꺼지면 끝난다" }
const HOW_TOUCH := { "pick": "카드를 눌러라", "move": "왼쪽을 끌어라", "log": "닿으면 든다", "feed": "닿으면 넣는다", "fight": "오른쪽을 눌러라",
	"dawn": "불이 꺼지면 끝난다" }
const SKIP_KEYS := "Q 건너뛰기"
const SKIP_TOUCH := "눌러서 건너뛰기"
const COUNT := "%d/%d"

var on := false
var done := {} # step id -> true
var finished := false # the first dawn came, or it was skipped: src/ui.gd has the records keep it, once
var fight_steps := 0
var walked := 0.0
var _last_pos = null # the keeper's place on the step before, while a night goes on


## Starts it over (the guide's "again" button, or a player who has not finished it).
func start() -> void:
	on = true
	done = {}
	finished = false
	fight_steps = 0
	walked = 0.0
	_last_pos = null


## Skipped: gone at once, and for good.
func skip() -> void:
	if on:
		on = false
		finished = true


## Call after every world step.
func step(w) -> void:
	if not on:
		return
	var kinds: Array = w.events.map(func(ev): return ev.kind)
	if kinds.has("took"):
		done["pick"] = true
	if w.phase != "night":
		_last_pos = null
		if kinds.has("dawn"): # the step the dawn comes, the night is already over
			_finish()
		return
	if _last_pos != null:
		walked += w.player.pos.distance_to(_last_pos)
	_last_pos = w.player.pos
	if walked >= MOVE_FAR:
		done["move"] = true
	if w.player.carrying:
		done["log"] = true
	if kinds.has("fed"):
		done["log"] = true
		done["feed"] = true
	if not done.has("fight") and (fight_steps > 0 or _nearest(w) != null):
		fight_steps += 1
		if kinds.has("kill") or fight_steps >= FIGHT_STEPS:
			done["fight"] = true
	if kinds.has("dawn"):
		_finish()


func _finish() -> void:
	done["dawn"] = true
	on = false
	finished = true


## What to show now: { id, words, how (keys), how_touch, count ("2/6"), at (the world point the arrow points at, or
## null) }, or {} for nothing. An offer comes first, then moving; an enemy that has come close comes before hauling.
func now(w) -> Dictionary:
	if not on:
		return {}
	if w.phase == "pick":
		return _line("pick", null) if not done.has("pick") else {}
	if w.phase != "night":
		return {}
	if not done.has("move"):
		return _line("move", null)
	if not done.has("fight") and fight_steps > 0:
		var e = _nearest(w)
		return _line("fight", e.pos if e != null else null)
	if not done.has("feed"):
		if w.player.carrying:
			return _line("feed", w.torch)
		var best = null
		for l in w.logs:
			if best == null or l.distance_to(w.player.pos) < best.distance_to(w.player.pos):
				best = l
		return _line("log", best)
	if not done.has("fight"):
		return {} # nothing to cut yet: the line waits for the first enemy
	return _line("dawn", null)


func _line(id: String, at) -> Dictionary:
	return { "id": id, "words": WORDS[id], "how": HOW_KEYS[id], "how_touch": HOW_TOUCH[id], "count": COUNT % [mini(done.size() + 1, STEPS.size()), STEPS.size()], "at": at }


## The nearest living enemy within NEAR of the keeper, or null.
static func _nearest(w):
	var best = null
	for e in w.enemies:
		if not e.dead and e.pos.distance_to(w.player.pos) < NEAR and (best == null or e.pos.distance_to(w.player.pos) < best.pos.distance_to(w.player.pos)):
			best = e
	return best
