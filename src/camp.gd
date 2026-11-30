## The camp (야영지): tabs along the top, one for the items every keeper shares (Config.CAMP) and one for each
## character's own (Config.CAMP_CHARACTERS); under the tab in front, a row per item, where the ember shards buy its
## next level; and a back button to the journey's map (src/journey.gd). ← → (A D) or a tap on a tab brings another
## tab to the front; ↑ ↓ (W S) or a tap moves the focus between the rows; Enter or Space, or a tap on the row already
## in focus, buys its next level (the first tap only shows it, so a stray tap spends nothing); Esc or the back button
## goes back. Like the other screens it hears nothing for WAIT seconds after it opens, and a tap counts only when it
## is let go where it landed.
## This is the camp's state and what its input means; src/ui.gd draws it at tab_rect(), row_rect() and BACK,
## src/main.gd feeds it and does the buying (src/meta.gd).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")

const WAIT := Chooser.WAIT
const SHARED := "shared" # the first tab: the items every keeper shares
const ROW := Vector2(372.0, 30.0)
const TOP := 54.0 # the first row's top edge; the heading, the shards and the tabs are above it
const GAP := 5.0
const PAD := 2.0 # a row or a tab answers this far past its drawn edge (less than half the gap, so none overlap)
const TAB_TOP := 26.0
const TAB := Vector2(89.0, 24.0)
const TAB_GAP := 5.0
const BACK := Rect2(192.0, 234.0, 96.0, 24.0)
const BUY_KEYS := Chooser.START_KEYS
const LEAVE_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
const NEXT_TAB_KEYS := [KEY_RIGHT, KEY_D]
const PREV_TAB_KEYS := [KEY_LEFT, KEY_A]
const NEXT_KEYS := [KEY_DOWN, KEY_S]
const PREV_KEYS := [KEY_UP, KEY_W]
const BUY := "buy:" # what an action that buys starts with: "buy:<item id>", or "buy:<character>/<item>"
const LEAVE := "back"

var open := false
var tab := 0 # the tab in front, from 0 (tabs())
var focus := 0 # the row in focus, from 0; items().size() is the back button
var quiet := 0.0
var _down := -1 # what a press began on: a row, items().size() for the back button, -2 - i for tab i; -1 for nothing


## The tabs: the shared items, then each character's.
static func tabs() -> Array:
	return [SHARED] + Config.CAMP_CHARACTERS.keys()


## The items of a tab as the store names them (src/meta.gd): a shared item's id, or "<character>/<item>".
static func items_of(t: String) -> Array:
	if t == SHARED:
		return Config.CAMP.keys()
	return Config.CAMP_CHARACTERS[t].keys().map(func(item): return t + "/" + item)


func items() -> Array:
	return items_of(tabs()[tab])


static func row_rect(i: int) -> Rect2:
	return Rect2(Vector2((Config.VIEW.x - ROW.x) / 2.0, TOP + i * (ROW.y + GAP)), ROW)


static func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2((Config.VIEW.x - ROW.x) / 2.0 + i * (TAB.x + TAB_GAP), TAB_TOP), TAB)


## What is at pos: a row of the tab in front, items().size() for the back button, -2 - i for tab i, or -1.
func spot_at(pos: Vector2) -> int:
	if BACK.grow(PAD).has_point(pos):
		return items().size()
	for i in tabs().size():
		if tab_rect(i).grow(PAD).has_point(pos):
			return -2 - i
	for i in items().size():
		if row_rect(i).grow(PAD).has_point(pos):
			return i
	return -1


## Opens on the tab of who (a character, or SHARED), its first row in focus.
func show(who: String = SHARED) -> void:
	open = true
	tab = maxi(0, tabs().find(who))
	focus = 0
	quiet = WAIT
	_down = -1


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)


func listening() -> bool:
	return open and quiet <= 0.0


func press(pos: Vector2) -> void:
	_down = spot_at(pos) if listening() else -1


## The press let go at pos. Returns "buy:<item>", "back" (and closes), or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -1
	if was == -1 or not listening() or spot_at(pos) != was:
		return ""
	if was <= -2:
		_turn_to(-2 - was)
		return ""
	if was == items().size() or was == focus:
		return _act(was)
	focus = was
	return ""


## A key pressed (not an echo). Returns "buy:<item>", "back" (and closes), or "".
func key(keycode: int) -> String:
	if not listening():
		return ""
	if LEAVE_KEYS.has(keycode):
		return _act(items().size())
	if BUY_KEYS.has(keycode):
		return _act(focus)
	if NEXT_TAB_KEYS.has(keycode):
		_turn_to(mini(tab + 1, tabs().size() - 1))
	elif PREV_TAB_KEYS.has(keycode):
		_turn_to(maxi(tab - 1, 0))
	elif NEXT_KEYS.has(keycode):
		focus = mini(focus + 1, items().size())
	elif PREV_KEYS.has(keycode):
		focus = maxi(focus - 1, 0)
	return ""


func _turn_to(t: int) -> void:
	if t != tab:
		tab = t
		focus = 0


func _act(i: int) -> String:
	focus = i
	if i >= items().size():
		open = false
		return LEAVE
	return BUY + items()[i]
