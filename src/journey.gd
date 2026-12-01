## The journey's map: where a run goes after the start screen's guide (and after every run that ends), before the
## choosing screen. Its nodes stand along one path, left to right: the camp (src/camp.gd) and each region of
## Config.REGIONS in its order. A region not yet open (its after not cleared) is locked: it can be looked at but not
## taken. Under the nodes the info panel says what the focused place is, with its buttons: "가기 ▶" (the journey) and,
## for a region, "끝없는 밤 ▶" beside it (that region's own endless, Config.REGION_ENDLESS), faint with the reason
## beside it until the region's first clear opens it (src/meta.gd's endless_open).
## The focus moves with ← → (A D) or a tap on a node; Enter or Space, a tap on the node already in focus, or a tap on
## the go button takes it. ↓ (S) goes down into the info panel, a row at a time, and ↑ (W) back up: first the mastery
## row (Config.MASTERY: the level of the region's next run, between 0 and the most its clears allow; ← → or the two
## small buttons change it; only where there is a level to choose), then the buttons, where ← → choose between them
## and Enter presses one. Like the choosing screen (src/chooser.gd) it hears nothing for WAIT seconds after it
## opens, and a tap counts only when it is let go where it landed.
## This is the map's state and what its input means; src/ui.gd draws it at node_rect(), GO and ENDLESS_GO, src/main.gd
## feeds it the clicks (a touch arrives as a click) and keys, and src/meta.gd says what is open and cleared.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const CAMP := "camp"
const ENDLESS := "endless" # --region=endless: the classic endless, which the map no longer offers (a dev flag)
const ENDLESS_OF := "endless:%s" # what taking a region's endless returns: its region after the colon
const NODE := Vector2(44.0, 44.0)
const PAD := 4.0 # a node answers this far past its drawn edge
const PATH_Y := [82.0, 52.0] # the nodes' middles go up and down the path in turn
const PATH_X := [62.0, 418.0] # the first node's middle and the last's
const GO := Rect2(362.0, 196.0, 96.0, 24.0) # the go button, in the info panel's corner
const ENDLESS_GO := Rect2(250.0, 196.0, 102.0, 24.0) # the region's endless, beside it
const LESS := Rect2(362.0, 164.0, 26.0, 24.0) # the mastery buttons, above it: one level down, one up
const MORE := Rect2(432.0, 164.0, 26.0, 24.0)
## The choosing screen's way back to the map (src/main.gd): the frame's back button (src/frame.gd), or Esc.
const TO_MAP := Frame.BACK
const TO_MAP_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
## The way to the leaderboard (src/board_screen.gd): the last button of the map's line of buttons, where the camp's
## is too (Camp.BOARD), one tap; or → past the last node and Enter (← comes back off it).
const BOARD := Rect2(368.0, 230.0, 96.0, 24.0) # Frame.right_button(0)
const TO_BOARD := "board"
const UP_KEYS := [KEY_UP, KEY_W]
const DOWN_KEYS := [KEY_DOWN, KEY_S]
const START_KEYS := Chooser.START_KEYS
const NEXT_KEYS := Chooser.NEXT_KEYS
const BACK_KEYS := Chooser.BACK_KEYS
const GO_ID := "go"
const ENDLESS_ID := "endless"

var open := false
var focus := 1 # the node in focus, from 0
var quiet := 0.0 # real seconds until it listens
var locked := {} # node id -> true for a region not open yet (set by show())
var forever := {} # region id -> true for a region whose own endless is open (set by show())
var refused := 0.0 # real seconds left of the "locked" shake after a locked node (or a locked endless) was taken
var refused_endless := false # that shake is the endless button's
var mastery := {} # region id -> the mastery level chosen for its next run
var mastery_most := {} # region id -> the highest it may be (set by show())
var on_board := false # the focus is on the leaderboard's button (→ past the last node)
var zone := "nodes" # where the keys are: "nodes" (the path), "mastery" or "buttons" (the info panel's rows)
var button := 0 # the panel button in focus (buttons()), in the buttons zone
var _down := -1 # the node (or GO: -2, LESS -3, MORE -4, BOARD -5, ENDLESS_GO -6) a press that began while it was listening landed on, -1 otherwise


## The nodes along the path, in order.
static func ids() -> Array:
	return [CAMP] + Config.REGIONS.keys()


## The region a taken place names as its endless (ENDLESS_OF), "" for any other.
static func endless_of(taken: String) -> String:
	var head := ENDLESS_OF % ""
	return taken.substr(head.length()) if taken.begins_with(head) else ""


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


## The info panel's buttons for the focused place, left to right: a region's endless and the go button; the camp's
## go button alone.
func buttons() -> Array:
	return [ENDLESS_ID, GO_ID] if Config.REGIONS.has(ids()[focus]) else [GO_ID]


## Whether the focused region's endless is open.
func endless_open() -> bool:
	return forever.has(ids()[focus])


## Opens with last (a node id) in focus; closed is the set of locked regions; chosen and most the regions' mastery
## levels chosen and the highest each may be; open_endless the regions whose own endless is open.
func show(last: String, closed: Dictionary, chosen: Dictionary = {}, most: Dictionary = {}, open_endless: Dictionary = {}) -> void:
	open = true
	locked = closed
	forever = open_endless.duplicate()
	mastery = chosen.duplicate()
	mastery_most = most.duplicate()
	focus = maxi(0, ids().find(last))
	quiet = WAIT
	refused = 0.0
	on_board = false
	zone = "nodes"
	button = 0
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
	if GO.grow(PAD).has_point(pos):
		_down = -2
	elif buttons().has(ENDLESS_ID) and ENDLESS_GO.grow(PAD).has_point(pos):
		_down = -6
	elif LESS.grow(PAD).has_point(pos):
		_down = -3
	elif MORE.grow(PAD).has_point(pos):
		_down = -4
	elif BOARD.grow(PAD).has_point(pos):
		_down = -5
	else:
		_down = node_at(pos)


## The press let go at pos. Returns the node taken (and closes), or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -1
	if not listening():
		return ""
	if was == -2 and GO.grow(PAD).has_point(pos):
		return _take(focus)
	if was == -6 and ENDLESS_GO.grow(PAD).has_point(pos):
		return _take_endless()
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
	zone = "nodes"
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
	if zone == "buttons":
		var ids_: Array = buttons()
		button = clampi(button, 0, ids_.size() - 1)
		if START_KEYS.has(keycode):
			return _take_endless() if ids_[button] == ENDLESS_ID else _take(focus)
		if NEXT_KEYS.has(keycode):
			button = mini(button + 1, ids_.size() - 1)
		elif BACK_KEYS.has(keycode):
			button = maxi(button - 1, 0)
		elif UP_KEYS.has(keycode):
			zone = "mastery" if has_mastery() else "nodes"
		return ""
	if zone == "mastery":
		if START_KEYS.has(keycode):
			return _take(focus)
		if NEXT_KEYS.has(keycode) or BACK_KEYS.has(keycode):
			step_mastery(1 if NEXT_KEYS.has(keycode) else -1)
		elif UP_KEYS.has(keycode):
			zone = "nodes"
		elif DOWN_KEYS.has(keycode):
			_to_buttons()
		return ""
	if START_KEYS.has(keycode):
		return _take(focus)
	if NEXT_KEYS.has(keycode) and focus == ids().size() - 1:
		on_board = true
	elif NEXT_KEYS.has(keycode):
		focus = mini(focus + 1, ids().size() - 1)
	elif BACK_KEYS.has(keycode):
		focus = maxi(focus - 1, 0)
	elif DOWN_KEYS.has(keycode) and has_mastery():
		zone = "mastery"
	elif DOWN_KEYS.has(keycode):
		_to_buttons()
	return ""


## Whether the focused place has a mastery level to choose (an open region cleared at least once).
func has_mastery() -> bool:
	var id: String = ids()[focus]
	return mastery_most.get(id, 0) > 0 and not locked.has(id)


## Down to the panel's buttons, on the go button (where Enter on the node would have gone).
func _to_buttons() -> void:
	zone = "buttons"
	button = buttons().size() - 1


## The focused region's mastery level, by one up or down, within 0 and its most. Whether it changed.
func step_mastery(by: int) -> bool:
	var id: String = ids()[focus]
	if not mastery_most.has(id) or locked.has(id):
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
		refused_endless = false
		return ""
	open = false
	_down = -1
	return ids()[i]


## The focused region's endless: taken (ENDLESS_OF its region) if open, else the button shakes.
func _take_endless() -> String:
	if not endless_open():
		refused = 0.4
		refused_endless = true
		return ""
	open = false
	_down = -1
	return ENDLESS_OF % ids()[focus]
