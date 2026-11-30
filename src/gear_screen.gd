## The equipment screen (장비), opened from the camp (src/camp.gd's gear button): along the top a tab for each
## character (what each wears is its own); under it a tab for each slot (Config.GEAR_SLOTS); under that a row for each
## item that slot can hold for that character, owned or not (the weapon slot starts with the starting weapon, the
## others with "nothing"); beside the rows what the row in focus does (src/ui.gd's gear view draws it) and a button
## that raises it a level; under the rows a back button to the camp.
## Keys: ← → change the character (on its tabs) or the slot (on the slot tabs); ↑ ↓ go from the character tabs to the
## slot tabs, to the rows, to the back button; → from a row goes to the raise button, ← back; Enter on a row wears it
## (or takes it off: a row of what is worn already, or "nothing"), on the raise button raises the row's item, on the
## back button goes back; Esc goes back from anywhere. Taps: a tab or the back button at once; a row's first tap shows
## it and its second wears it; the raise button's first tap shows it and its second raises (a stray tap spends nothing).
## Like the other screens it hears nothing for WAIT seconds after it opens, and a tap counts only where it is let go.
## This is the screen's state and what its input means; src/gear_view.gd draws it, src/main.gd does what it returns
## (src/meta.gd).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Gear := preload("res://src/sim/gear.gd")
const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const WHO_TOP := 2.0 # the character tabs: on the title's line, right of it (the slot tabs have the frame's line of tabs)
const WHO_LEFT := 64.0
const WHO := Vector2(76.0, 22.0)
const SLOT_TOP := Frame.TABS_TOP
const SLOT := Vector2(66.0, Frame.TAB_TALL)
const TAB_GAP := 4.0
const LEFT := Frame.LEFT
const TOP := Frame.TOP # the first row's top edge
const ROW := Vector2(206.0, 26.0) # its inside (24) holds an icon at twice its size (Frame.ICON_ROOM)
const GAP := 3.0
const PAD := 1.0 # a row, tab or button answers this far past its drawn edge (less than half of every gap)
const PANEL := Rect2(230.0, 26.0, 234.0, 200.0) # what the row in focus does
const RAISE := Rect2(356.0, 196.0, 102.0, 24.0) # in the panel's foot, what it costs on the line above it
const BACK := Frame.BACK
const ROWS_MOST := 6 # the most rows a slot has (nothing + every shared item of a slot), so they all fit without pages
const ACT_KEYS := Chooser.START_KEYS
const LEAVE_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
const LEFT_KEYS := [KEY_LEFT, KEY_A]
const RIGHT_KEYS := [KEY_RIGHT, KEY_D]
const UP_KEYS := [KEY_UP, KEY_W]
const DOWN_KEYS := [KEY_DOWN, KEY_S]
const WEAR := "wear:" # "wear:<character>/<item>", "wear:<character>/" + slot after a "-" for nothing: "wear:knight/-clothes"
const RAISE_ACT := "raise:" # "raise:<item>"
const LEAVE := "back"
## Where the focus is: the character tabs, the slot tabs, a row, the raise button, the back button.
const ZONES := ["who", "slot", "row", "raise", "back"]

var open := false
var who := 0 # the character tab in front (Config.CHARACTERS' order)
var slot := 0 # the slot tab in front (Config.GEAR_SLOTS' order)
var row := 0 # the row whose item the panel shows
var zone := "row"
var quiet := 0.0
var _down := "" # what a press began on (spot_at), "" for nothing


static func characters() -> Array:
	return Config.CHARACTERS.keys()


static func slots() -> Array:
	return Config.GEAR_SLOTS.keys()


## The rows of a slot for a character: item ids, "" for nothing (a slot other than the weapon's). The weapon's start
## with its starter.
static func rows_of(who_id: String, slot_id: String) -> Array:
	var out: Array = [] if slot_id == "weapon" else [""]
	for id in Config.GEAR:
		if Gear.slot(id) == slot_id and Gear.fits(id, who_id) and (slot_id != "weapon" or Config.GEAR[id].get("who", "") == who_id):
			if Gear.starter(id):
				out.push_front(id)
			else:
				out.append(id)
	return out


func who_id() -> String:
	return characters()[who]


func slot_id() -> String:
	return slots()[slot]


func rows() -> Array:
	return rows_of(who_id(), slot_id())


## The item of the row in focus ("" for nothing).
func item() -> String:
	return rows()[clampi(row, 0, rows().size() - 1)]


static func who_rect(i: int) -> Rect2:
	return Rect2(Vector2(WHO_LEFT + i * (WHO.x + TAB_GAP), WHO_TOP), WHO)


static func slot_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT + i * (SLOT.x + TAB_GAP), SLOT_TOP), SLOT)


static func row_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT, TOP + i * (ROW.y + GAP)), ROW)


## What is at pos: "who:i", "slot:i", "row:i", "raise", "back", or "".
func spot_at(pos: Vector2) -> String:
	if BACK.grow(PAD).has_point(pos):
		return "back"
	if RAISE.grow(PAD).has_point(pos):
		return "raise"
	for i in characters().size():
		if who_rect(i).grow(PAD).has_point(pos):
			return "who:%d" % i
	for i in slots().size():
		if slot_rect(i).grow(PAD).has_point(pos):
			return "slot:%d" % i
	for i in rows().size():
		if row_rect(i).grow(PAD).has_point(pos):
			return "row:%d" % i
	return ""


## Opens on who's tab (a character id), the weapon slot, the row of what it wears there in focus.
func show(who_: String = "knight", worn_id: String = "") -> void:
	open = true
	who = maxi(0, characters().find(who_))
	slot = 0
	row = maxi(0, rows().find(worn_id))
	zone = "row"
	quiet = WAIT
	_down = ""


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)


func listening() -> bool:
	return open and quiet <= 0.0


func press(pos: Vector2) -> void:
	_down = spot_at(pos) if listening() else ""


## The press let go at pos. Returns what to do ("wear:...", "raise:...", "back", and the screen closes on back) or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = ""
	if was == "" or not listening() or spot_at(pos) != was:
		return ""
	if was == "back":
		return _act("back")
	if was.begins_with("who:"):
		_who_to(int(was.get_slice(":", 1)))
		zone = "who"
		return ""
	if was.begins_with("slot:"):
		_slot_to(int(was.get_slice(":", 1)))
		zone = "slot"
		return ""
	if was == "raise":
		if zone == "raise":
			return _act("raise")
		zone = "raise"
		return ""
	var i := int(was.get_slice(":", 1))
	if zone == "row" and row == i:
		return _act("row")
	row = i
	zone = "row"
	return ""


## A key pressed (not an echo). Returns what to do, as release().
func key(keycode: int) -> String:
	if not listening():
		return ""
	if LEAVE_KEYS.has(keycode):
		return _act("back")
	var step := 0
	if LEFT_KEYS.has(keycode):
		step = -1
	elif RIGHT_KEYS.has(keycode):
		step = 1
	var up := UP_KEYS.has(keycode)
	var down := DOWN_KEYS.has(keycode)
	match zone:
		"who":
			if step != 0:
				_who_to(clampi(who + step, 0, characters().size() - 1))
			elif down or ACT_KEYS.has(keycode):
				zone = "slot"
		"slot":
			if step != 0:
				_slot_to(clampi(slot + step, 0, slots().size() - 1))
			elif up:
				zone = "who"
			elif down or ACT_KEYS.has(keycode):
				zone = "row"
		"row":
			if ACT_KEYS.has(keycode):
				return _act("row")
			if step > 0:
				zone = "raise"
			elif up:
				if row == 0:
					zone = "slot"
				else:
					row -= 1
			elif down:
				if row >= rows().size() - 1:
					zone = "back"
				else:
					row += 1
		"raise":
			if ACT_KEYS.has(keycode):
				return _act("raise")
			if step < 0 or up:
				zone = "row"
			elif down:
				zone = "back"
		"back":
			if ACT_KEYS.has(keycode):
				return _act("back")
			if up:
				zone = "row"
			elif step > 0:
				zone = "raise"
	return ""


func _who_to(i: int) -> void:
	if i != who:
		who = i
		row = 0


func _slot_to(i: int) -> void:
	if i != slot:
		slot = i
		row = 0


func _act(what: String) -> String:
	match what:
		"back":
			open = false
			return LEAVE
		"raise":
			return RAISE_ACT + item() if item() != "" and not Gear.starter(item()) else ""
	var id := item()
	return WEAR + who_id() + "/" + (id if id != "" else "-" + slot_id())
