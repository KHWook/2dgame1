## The result screen a run ends on (the torch out, the keeper down, a journey's clear, or a won run left from the win
## box): how it ended, what the run was, what it earned, and what to do next. Nothing leads on from an ending but a
## button of this screen, and it hears nothing for WAIT seconds after it opens (or comes back from the chests), so
## a key or a thumb still down from the fight cannot skip it (docs/DECISIONS.md: the jump to the choosing screen).
## While the run's chests wait its only button opens them; once they are taken it shows what was won and the ways on.
## This is the screen's state, what its input means and what it says next (gather, acts_for, steps: pure, read from
## the world and the stores); src/result_view.gd draws it in the menu frame (src/frame.gd), src/main.gd feeds it keys
## and clicks (a touch arrives as a click) and does what it answers.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Frame := preload("res://src/frame.gd")
const Camp := preload("res://src/camp.gd")

const WAIT := 0.8 # seconds after it opens, and after any press or key while it is deaf, before it hears one
const PAD := 2.0 # a button answers this far past its drawn edge
const RESTART := "restart" # a new run: the choosing screen
const RETRY := "retry" # the same seed and keeper again
const TO_CAMP := "to_camp"
const TO_MAP := "to_map"
const NEXT := "next" # the map, on the region this clear opened
const TO_GEAR := "to_gear" # the equipment, on the keeper who won a new item
const CHESTS := "chests" # the run's chests, before anything else
const LEFT_ACTS := [RESTART, RETRY] # the buttons from the left; the ways on stand from the right, the advised one last
const TAKE_KEYS := [KEY_ENTER, KEY_KP_ENTER] # not Space: it swung the sword a moment ago
const PREV_KEYS := [KEY_LEFT, KEY_A]
const NEXT_KEYS := [KEY_RIGHT, KEY_D]
const KEYS := { KEY_R: RESTART, KEY_T: RETRY, KEY_C: TO_CAMP, KEY_ESCAPE: TO_MAP } # each way's own key, where it is open
const WON := "won" # gather's phase for a won run left from the win box (the world's own is still a night)
## What comes next, said in a line (steps): the first two that hold.
const STEP_CHESTS := "상자 %d개 얻음"
const STEP_CHESTS_GO := "하나씩 고르세요"
const Story := preload("res://src/story.gd")
const STEP_FINALE: String = Story.FINALE[0]
const STEP_DAWN: String = Story.FINALE[1] # under it: the story's last line
const STEP_OPENED := "%s 열림"
const STEP_MASTERY := "다음은 숙련 %d"
const STEP_GEAR := "새 장비: %s"
const STEP_CAMP := "불씨 조각 %d · 야영지에서 단련할 수 있음"
const TIP_LORD := "화로에 장작을 넣으면 군주가 휘청임"
const TIP_BOSS := "보스의 예고를 피하고 틈에 베세요"
const TIP_OUT := "장작은 하나씩 듦. 불이 줄기 전에 넣으세요"
const TIP_DEAD := "열매를 밟으면 체력 회복"

var open := false
var quiet := 0.0 # real seconds until it listens
var acts: Array = [] # its buttons' actions, in the order ← → walk them: LEFT_ACTS' first, the advised way on last
var allowed: Array = [] # what a key may ask for (KEYS): its buttons, and the map where the map is the root
var focus := 0
var info := {} # gather(): what the view writes
var _down := -1 # the button a press that began while it was listening landed on, -1 otherwise


## Opens (or comes back from the chests) on what info says, the focus on the advised way on, hearing nothing for WAIT.
func show(info_: Dictionary) -> void:
	open = true
	info = info_
	acts = acts_for(info)
	allowed = acts.duplicate()
	if info.get("maps", false) and info.get("chests", 0) == 0 and not allowed.has(TO_MAP):
		allowed.append(TO_MAP)
	focus = acts.size() - 1
	quiet = WAIT
	_down = -1


func close() -> void:
	open = false
	_down = -1


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)


func listening() -> bool:
	return open and quiet <= 0.0


## Where the button of acts[i] is drawn and answers: LEFT_ACTS from the frame's left, the rest from its right.
static func rect_of(acts_: Array, i: int) -> Rect2:
	var left: Array = acts_.filter(func(a): return LEFT_ACTS.has(a))
	if i < left.size():
		return Rect2(Frame.LEFT + i * (Frame.BUTTON.x + Frame.BUTTON_GAP), Frame.BUTTONS_TOP, Frame.BUTTON.x, Frame.BUTTON.y)
	return Frame.right_button(acts_.size() - 1 - i)


func rect(i: int) -> Rect2:
	return rect_of(acts, i)


func spot_at(pos: Vector2) -> int:
	for i in acts.size():
		if rect(i).grow(PAD).has_point(pos):
			return i
	return -1


## A press (a click, or a tap: Godot makes a touch a click) while it is still deaf starts the wait over, so a thumb
## that keeps hammering the sword button (which the advised way on lies under) is not heard until it has stopped.
func press(pos: Vector2) -> void:
	if open and not listening():
		quiet = WAIT
	_down = spot_at(pos) if listening() else -1


## The press let go at pos: the action of the button it began and ended on, or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -1
	if was < 0 or not listening() or spot_at(pos) != was:
		return ""
	focus = was
	return acts[was]


## A key pressed (not an echo): the action it asks for, or "" (too soon, which starts the wait over, a key that moves
## the focus, or no key of this screen's).
func key(keycode: int) -> String:
	if not listening():
		if open:
			quiet = WAIT # a key still being hammered from the fight keeps it deaf, as a press does
		return ""
	if TAKE_KEYS.has(keycode):
		return acts[focus] if focus >= 0 and focus < acts.size() else ""
	if PREV_KEYS.has(keycode):
		focus = maxi(0, focus - 1)
	elif NEXT_KEYS.has(keycode):
		focus = mini(acts.size() - 1, focus + 1)
	elif KEYS.has(keycode) and allowed.has(KEYS[keycode]):
		return KEYS[keycode]
	return ""


## Everything the screen says, read once when it opens. w: the world as it ended; store: src/meta.gd (the run's
## award, the chests waiting, what its clear opened); recs: src/records.gd (where the run landed, what it opened);
## maps: the map is the root (not with --region=ID or --char=ID); taken: the items taken from the run's chests so
## far, new_gear: those of them not owned before; won: the run was won and left from the win box.
static func gather(w, store, recs, maps: bool, taken: Array = [], new_gear: Array = [], won := false) -> Dictionary:
	var phase: String = WON if won else w.phase
	var cleared: bool = phase == "clear"
	var next := ""
	if cleared and store.last_first:
		for id in Config.REGIONS:
			if Config.REGIONS[id].get("after", "") == w.region:
				next = id
	var boss: bool = w.enemies.any(func(e): return e.T.get("boss", false) and not e.dead and not e.decoy)
	return {
		"phase": phase, "maps": maps, "region": w.region, "endless": w.endless, "mastery": w.mastery, "character": w.character,
		"night": w.night, "score": w.score, "seed": w.seed_value, "place": recs.place, "won_run": w.won,
		"award": store.last_award.duplicate(), "shards": store.shards, "chests": store.last_chests.size(),
		"taken": taken.duplicate(), "new_gear": new_gear.duplicate(), "next": next,
		"finale": cleared and w.R.get("finale", false),
		"mastery_next": store.mastery(w.region) if cleared and w.region != "" and store.mastery(w.region) > w.mastery else 0,
		"affordable": maps and affordable(store, recs),
		"boss": boss and not cleared and not won,
		"lord": w.enemies.any(func(e): return e.kind == "night_lord" and not e.dead),
		"opened": recs.fresh.duplicate(),
	}


## Whether the camp sells anything the shards cover now (an open keeper's own items among them).
static func affordable(store, recs) -> bool:
	for tab in Camp.tabs():
		if tab != Camp.SHARED and not recs.is_open(tab):
			continue
		for key in Camp.items_of(tab):
			var cost: int = store.cost(key)
			if cost >= 0 and cost <= store.shards and store.waits_for(key) == "":
				return true
	return false


## The screen's buttons for what info says. While chests wait, only the way to them. Else a new run and the same
## seed from the left and, where the map is the root, two ways on from the right: the camp or the map, and last the
## advised one (the region this clear opened, the new equipment, the camp when the shards buy something, else the map).
static func acts_for(info_: Dictionary) -> Array:
	if info_.get("chests", 0) > 0:
		return [CHESTS]
	if not info_.get("maps", false):
		return [RESTART, RETRY]
	var advised := TO_MAP
	if info_.get("next", "") != "":
		advised = NEXT
	elif not info_.get("new_gear", []).is_empty():
		advised = TO_GEAR
	elif info_.get("affordable", false):
		advised = TO_CAMP
	return [RESTART, RETRY, TO_MAP if advised == TO_CAMP else TO_CAMP, advised]


## What to do next, at most two short lines, the weightiest first: the chests; what the clear opened; how the boss
## that won is beaten; the new equipment; that the camp sells something; else a word on what ended the run.
static func steps(info_: Dictionary) -> Array:
	if info_.get("chests", 0) > 0:
		return [STEP_CHESTS % info_.chests, STEP_CHESTS_GO]
	var out := []
	var phase: String = info_.get("phase", "")
	if info_.get("finale", false):
		out.append(STEP_FINALE)
		out.append(STEP_DAWN)
	elif info_.get("next", "") != "":
		out.append(STEP_OPENED % with_subject(Config.REGIONS[info_.next].name))
	elif info_.get("mastery_next", 0) > 0:
		out.append(STEP_MASTERY % info_.mastery_next)
	if info_.get("boss", false):
		out.append(TIP_LORD if info_.get("lord", false) else TIP_BOSS)
	if not info_.get("new_gear", []).is_empty():
		out.append(STEP_GEAR % ", ".join(info_.new_gear.map(func(id): return Config.GEAR[id].name)))
	if info_.get("affordable", false):
		out.append(STEP_CAMP % info_.shards)
	if phase == "out":
		out.append(TIP_OUT)
	elif phase == "dead":
		out.append(TIP_DEAD)
	return out.slice(0, 2)


## A name with the particle that marks it as what the sentence is about: "안개 늪이", "무너진 성터가".
static func with_subject(name: String) -> String:
	if name == "":
		return name
	var code := name.unicode_at(name.length() - 1)
	var closed: bool = code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 != 0
	return name + ("이" if closed else "가")
