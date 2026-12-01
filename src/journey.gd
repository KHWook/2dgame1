## The journey's map: where a run goes after the start screen's guide (and after every run that ends), before the
## choosing screen. Its nodes stand along one path, left to right: the camp (src/camp.gd), each region of
## Config.REGIONS in its order, and the endless night. A region not yet open (its after not cleared) is locked: it can
## be looked at but not taken.
## The focus moves with ← → (A D) or a tap on a node; Enter or Space, a tap on the node already in focus, or a tap on
## the go button takes it. A region's mastery level (Config.MASTERY) for its next run is chosen with ↑ ↓ (W S) or the
## two small buttons in the info panel, between 0 and the most its clears allow. Like the choosing screen (src/chooser.gd) it hears nothing for WAIT seconds after it opens,
## and a tap counts only when it is let go where it landed.
## This is the map's state and what its input means; src/ui.gd draws it at node_rect() and GO, src/main.gd feeds it
## the clicks (a touch arrives as a click) and keys, and src/meta.gd says what is open and cleared.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const CAMP := "camp"
const ENDLESS := "endless"
const NODE := Vector2(44.0, 44.0)
const PAD := 4.0 # a node answers this far past its drawn edge
const PATH_Y := [82.0, 52.0] # the nodes' middles go up and down the path in turn
const PATH_X := [62.0, 418.0] # the first node's middle and the last's
const GO := Rect2(318.0, 196.0, 96.0, 24.0) # the go button, in the info panel's corner
const LESS := Rect2(318.0, 164.0, 26.0, 24.0) # the mastery buttons, above it: one level down, one up
const MORE := Rect2(388.0, 164.0, 26.0, 24.0)
## The choosing screen's way back to the map (src/main.gd): the frame's back button (src/frame.gd), or Esc.
const TO_MAP := Frame.BACK
const TO_MAP_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
## The way to the leaderboard (src/board_screen.gd): the last button of the map's line of buttons, where the camp's
## is too (Camp.BOARD), one tap; or → past the endless night (the last node) and Enter (← comes back off it).
const BOARD := Rect2(368.0, 230.0, 96.0, 24.0) # Frame.right_button(0)
const TO_BOARD := "board"
const UP_KEYS := [KEY_UP, KEY_W]
const DOWN_KEYS := [KEY_DOWN, KEY_S]
const START_KEYS := Chooser.START_KEYS
const NEXT_KEYS := Chooser.NEXT_KEYS
const BACK_KEYS := Chooser.BACK_KEYS

var open := false
var focus := 1 # the node in focus, from 0
var quiet := 0.0 # real seconds until it listens
var locked := {} # node id -> true for a region not open yet (set by show())
var refused := 0.0 # real seconds left of the "locked" shake after a locked node was taken
var mastery := {} # region id -> the mastery level chosen for its next run
var mastery_most := {} # region id -> the highest it may be (set by show())
var on_board := false # the focus is on the leaderboard's button (→ past the last node)
var _down := -1 # the node (or GO: -2, LESS -3, MORE -4, BOARD -5) a press that began while it was listening landed on, -1 otherwise


## The nodes along the path, in order.
static func ids() -> Array:
	return [CAMP] + Config.REGIONS.keys() + [ENDLESS]


## Where node i is drawn and answers (before PAD), in game pixels.
static func node_rect(i: int) -> Rect2:
	var n := ids().size()
	var x: float = lerpf(PATH_X[0], PATH_X[1], float(i) / float(n - 1))
	return Rect2(Vector2(x, PATH_Y[i % 2]) - NODE / 2.0, NODE)


static func node_at(pos: Vector2) -> int:
	for i in ids().size():
		if node_rect(i).grow(PAD).has_point(pos):
			return i
	return -1


## Opens with last (a node id) in focus; closed is the set of locked regions; chosen and most the regions' mastery
## levels chosen and the highest each may be.
func show(last: String, closed: Dictionary, chosen: Dictionary = {}, most: Dictionary = {}) -> void:
	open = true
	locked = closed
	mastery = chosen.duplicate()
	mastery_most = most.duplicate()
	focus = maxi(0, ids().find(last))
	quiet = WAIT
	refused = 0.0
	on_board = false
	_down = -1


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)
	refused = maxf(0.0, refused - delta)


func listening() -> bool:
	return open and quiet <= 0.0


func press(pos: Vector2) -> void:
	_down = -1
	if not listening():
		return
	_down = -2 if GO.grow(PAD).has_point(pos) else -3 if LESS.grow(PAD).has_point(pos) else -4 if MORE.grow(PAD).has_point(pos) else -5 if BOARD.grow(PAD).has_point(pos) else node_at(pos)


## The press let go at pos. Returns the node taken (and closes), or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -1
	if not listening():
		return ""
	if was == -2 and GO.grow(PAD).has_point(pos):
		return _take(focus)
	if was == -3 and LESS.grow(PAD).has_point(pos):
		step_mastery(-1)
		return ""
	if was == -4 and MORE.grow(PAD).has_point(pos):
		step_mastery(1)
		return ""
	if was == -5 and BOARD.grow(PAD).has_point(pos):
		return _to_board()
	if was < 0 or node_at(pos) != was:
		return ""
	if was != focus: # the first tap on a node shows what it is
		focus = was
		return ""
	return _take(was)


## A key pressed (not an echo). Returns the node taken (and closes), or "".
func key(keycode: int) -> String:
	if not listening():
		return ""
	if on_board:
		if START_KEYS.has(keycode):
			return _to_board()
		on_board = not BACK_KEYS.has(keycode)
		return ""
	if START_KEYS.has(keycode):
		return _take(focus)
	if NEXT_KEYS.has(keycode) and focus == ids().size() - 1:
		on_board = true
	elif NEXT_KEYS.has(keycode):
		focus = mini(focus + 1, ids().size() - 1)
	elif BACK_KEYS.has(keycode):
		focus = maxi(focus - 1, 0)
	elif UP_KEYS.has(keycode):
		step_mastery(1)
	elif DOWN_KEYS.has(keycode):
		step_mastery(-1)
	return ""


## The focused region's mastery level, by one up or down, within 0 and its most. Whether it changed.
func step_mastery(by: int) -> bool:
	var id: String = ids()[focus]
	if not mastery_most.has(id):
		return false
	var was: int = mastery.get(id, 0)
	mastery[id] = clampi(was + by, 0, mastery_most[id])
	return mastery[id] != was


## The mastery level the focused place would be played at (0 for one that has none).
func chosen() -> int:
	return mastery.get(ids()[focus], 0)


func _to_board() -> String:
	open = false
	on_board = false
	_down = -1
	return TO_BOARD


func _take(i: int) -> String:
	focus = i
	if locked.has(ids()[i]):
		refused = 0.4
		return ""
	open = false
	_down = -1
	return ids()[i]
