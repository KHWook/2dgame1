## The camp (야영지): a row for each of Config.CAMP's items, where the ember shards buy its next level, and a back
## button to the journey's map (src/journey.gd). The focus moves with ← → ↑ ↓ (A D W S) or a tap; Enter or Space,
## or a tap on the row already in focus, buys its next level (the first tap only shows it, so a stray tap spends
## nothing); Esc or the back button goes back. Like the other screens it hears nothing for WAIT seconds after it
## opens, and a tap counts only when it is let go where it landed.
## This is the camp's state and what its input means; src/ui.gd draws it at row_rect() and BACK, src/main.gd feeds it
## and does the buying (src/meta.gd).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")

const WAIT := Chooser.WAIT
const ROW := Vector2(372.0, 32.0)
const TOP := 42.0 # the first row's top edge; the heading, the shards and what to press are above it
const GAP := 5.0
const PAD := 2.0 # a row answers this far past its drawn edge (less than half the gap, so rows never overlap)
const BACK := Rect2(192.0, 234.0, 96.0, 24.0)
const BUY_KEYS := Chooser.START_KEYS
const LEAVE_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
const NEXT_KEYS := [KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]
const PREV_KEYS := [KEY_LEFT, KEY_A, KEY_UP, KEY_W]
const BUY := "buy:" # what an action that buys starts with: "buy:<item id>"
const LEAVE := "back"

var open := false
var focus := 0 # the row in focus, from 0; rows().size() is the back button
var quiet := 0.0
var _down := -1 # the row (or the back button) a press began on, -1 otherwise


static func ids() -> Array:
	return Config.CAMP.keys()


static func row_rect(i: int) -> Rect2:
	return Rect2(Vector2((Config.VIEW.x - ROW.x) / 2.0, TOP + i * (ROW.y + GAP)), ROW)


## The row at pos, ids().size() for the back button, or -1.
static func row_at(pos: Vector2) -> int:
	if BACK.grow(PAD).has_point(pos):
		return ids().size()
	for i in ids().size():
		if row_rect(i).grow(PAD).has_point(pos):
			return i
	return -1


func show() -> void:
	open = true
	focus = 0
	quiet = WAIT
	_down = -1


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)


func listening() -> bool:
	return open and quiet <= 0.0


func press(pos: Vector2) -> void:
	_down = row_at(pos) if listening() else -1


## The press let go at pos. Returns "buy:<id>", "back" (and closes), or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -1
	if was < 0 or not listening() or row_at(pos) != was:
		return ""
	if was == ids().size():
		return _act(was)
	if was != focus:
		focus = was
		return ""
	return _act(was)


## A key pressed (not an echo). Returns "buy:<id>", "back" (and closes), or "".
func key(keycode: int) -> String:
	if not listening():
		return ""
	if LEAVE_KEYS.has(keycode):
		return _act(ids().size())
	if BUY_KEYS.has(keycode):
		return _act(focus)
	if NEXT_KEYS.has(keycode):
		focus = mini(focus + 1, ids().size())
	elif PREV_KEYS.has(keycode):
		focus = maxi(focus - 1, 0)
	return ""


func _act(i: int) -> String:
	focus = i
	if i >= ids().size():
		open = false
		return LEAVE
	return BUY + ids()[i]
