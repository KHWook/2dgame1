## The camp (야영지): tabs along the top, one for the items every keeper shares (Config.CAMP) and one for each
## character's own (Config.CAMP_CHARACTERS); under the tab in front, its items PER_PAGE rows to a page, where the ember
## shards buy an item's next level; beside the rows, a button up and a button down to turn the pages (a tab of one
## page has none); and a back button to the journey's map (src/journey.gd). ← → (A D) or a tap on a tab brings another
## tab to the front; ↑ ↓ (W S) or a tap moves the focus between the rows, turning the page at its first and last row;
## Page Up and Page Down or the page buttons turn the page (the focus goes to its first row); Enter or Space, or a tap
## on the row already in focus, buys its next level (the first tap only shows it, so a stray tap spends nothing); Esc
## or the back button goes back. On the line of buttons, from the right (src/frame.gd): the way to the leaderboard and
## the device link (src/board_screen.gd), and left of it the way to the equipment (src/gear_screen.gd). Each is one tap;
## by keys, → from the back button goes to the equipment's and → again to the leaderboard's, Enter takes it, ← comes
## back and ↑ goes back to the rows. They are ways to other screens, so they sit with the back button, not with the
## tabs (docs/DECISIONS.md). Like the other screens it hears nothing for WAIT seconds after it opens, and a tap
## counts only when it is let go where it landed.
## This is the camp's state and what its input means; src/ui.gd draws it at tab_rect(), row_rect(), PAGE_UP,
## PAGE_DOWN and BACK, src/main.gd feeds it and does the buying (src/meta.gd).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const SHARED := "shared" # the first tab: the items every keeper shares
const PER_PAGE := 5 # rows on a page: as many as fit, a thumb tall, between the tabs and the back button
const LEFT := Frame.LEFT # the rows' and the tabs' left edge
const ROW := Vector2(394.0, 30.0) # its inside (24) holds an icon at twice its size, today's 9x9 and the 11x11 to come (Frame.ICON_ROOM)
const TOP := Frame.TOP # the first row's top edge; the title, the shards and the tabs are above it
const GAP := 5.0
const PAD := 2.0 # a row or a tab answers this far past its drawn edge (less than half the gap, so none overlap)
const TAB_TOP := Frame.TABS_TOP
const TAB := Vector2(89.0, Frame.TAB_TALL)
const TAB_GAP := 5.0
const PAGE_UP := Rect2(418.0, 54.0, 46.0, 52.0) # beside the rows: the page before, and (PAGE_DOWN) the page after
const PAGE_DOWN := Rect2(418.0, 172.0, 46.0, 52.0)
const RIGHT := Frame.RIGHT # the screen's right edge of what the camp draws (the page buttons' and the shards')
const BACK := Frame.BACK
## The ways to other screens, from the right end of the line of buttons: the leaderboard and the device link
## (src/board_screen.gd; the same place as the map's: Journey.BOARD), and the equipment (src/gear_screen.gd).
const BOARD := Rect2(368.0, 230.0, 96.0, 24.0) # Frame.right_button(0)
const GEAR := Rect2(264.0, 230.0, 96.0, 24.0) # Frame.right_button(1)
const TO_BOARD := "board"
const BOARD_SPOT := -103
const BUY_KEYS := Chooser.START_KEYS
const LEAVE_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
const NEXT_TAB_KEYS := [KEY_RIGHT, KEY_D]
const PREV_TAB_KEYS := [KEY_LEFT, KEY_A]
const NEXT_KEYS := [KEY_DOWN, KEY_S]
const PREV_KEYS := [KEY_UP, KEY_W]
const NEXT_PAGE_KEYS := [KEY_PAGEDOWN]
const PREV_PAGE_KEYS := [KEY_PAGEUP]
const BUY := "buy:" # what an action that buys starts with: "buy:<item id>", or "buy:<character>/<item>"
const LEAVE := "back"
const TO_GEAR := "gear"
const UP_SPOT := -100 # what spot_at() says of the page buttons
const DOWN_SPOT := -101
const GEAR_SPOT := -102 # and of the equipment button

var open := false
var tab := 0 # the tab in front, from 0 (tabs())
var focus := 0 # the item in focus, from 0 (of items(), over all its pages); items().size() is the back button
var page := 0 # the page shown, from 0: the focus's while it is on an item
var on_gear := false # the focus is on the equipment button (→ from the back button)
var on_board := false # the focus is on the leaderboard's button (→ from the equipment's)
var quiet := 0.0
var _down := -1 # what a press began on: an item, items().size() for the back button, -2 - i for tab i, UP_SPOT or
				# DOWN_SPOT for a page button; -1 for nothing


## The tabs: the shared items, then each character's.
static func tabs() -> Array:
	return [SHARED] + Config.CAMP_CHARACTERS.keys()


## The items of a tab as the store names them (src/meta.gd): a shared item's id, or "<character>/<item>".
static func items_of(t: String) -> Array:
	if t == SHARED:
		return Config.CAMP.keys()
	return Config.CAMP_CHARACTERS[t].keys().map(func(item): return t + "/" + item)


## How many pages a tab's items take.
static func pages_of(t: String) -> int:
	return maxi(1, ceili(items_of(t).size() / float(PER_PAGE)))


func items() -> Array:
	return items_of(tabs()[tab])


func pages() -> int:
	return pages_of(tabs()[tab])


## The items on the page shown, in their rows' order.
func shown() -> Array:
	return items().slice(page * PER_PAGE, (page + 1) * PER_PAGE)


## Where the row of slot i (from 0) of a page is.
static func row_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT, TOP + i * (ROW.y + GAP)), ROW)


static func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT + i * (TAB.x + TAB_GAP), TAB_TOP), TAB)


## What is at pos: an item on the page shown (its index in items()), items().size() for the back button, -2 - i for
## tab i, UP_SPOT or DOWN_SPOT for a page button (only on a tab of more than one page), or -1.
func spot_at(pos: Vector2) -> int:
	if BACK.grow(PAD).has_point(pos):
		return items().size()
	if GEAR.grow(PAD).has_point(pos):
		return GEAR_SPOT
	if BOARD.grow(PAD).has_point(pos):
		return BOARD_SPOT
	for i in tabs().size():
		if tab_rect(i).grow(PAD).has_point(pos):
			return -2 - i
	if pages() > 1:
		if PAGE_UP.grow(PAD).has_point(pos):
			return UP_SPOT
		if PAGE_DOWN.grow(PAD).has_point(pos):
			return DOWN_SPOT
	for i in shown().size():
		if row_rect(i).grow(PAD).has_point(pos):
			return page * PER_PAGE + i
	return -1


## Opens on the tab of who (a character, or SHARED), its first row in focus.
func show(who: String = SHARED) -> void:
	open = true
	tab = maxi(0, tabs().find(who))
	focus = 0
	page = 0
	quiet = WAIT
	_down = -1
	on_gear = false
	on_board = false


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
	if was == GEAR_SPOT:
		return TO_GEAR
	if was == BOARD_SPOT:
		return TO_BOARD
	if was == UP_SPOT or was == DOWN_SPOT:
		turn_page(-1 if was == UP_SPOT else 1)
		return ""
	if was <= -2:
		_turn_to(-2 - was)
		return ""
	if was == items().size() or was == focus:
		return _act(was)
	_focus_on(was)
	return ""


## A key pressed (not an echo). Returns "buy:<item>", "back" (and closes), or "".
func key(keycode: int) -> String:
	if not listening():
		return ""
	if LEAVE_KEYS.has(keycode):
		return _act(items().size())
	if on_gear or on_board: # the line of buttons: back, the equipment, the leaderboard
		if BUY_KEYS.has(keycode):
			return TO_GEAR if on_gear else TO_BOARD
		if NEXT_TAB_KEYS.has(keycode): # → from the equipment's to the leaderboard's, where it stops
			on_gear = false
			on_board = true
		elif PREV_TAB_KEYS.has(keycode): # ← from the leaderboard's to the equipment's, and from there to the back button
			on_gear = on_board
			on_board = false
		elif PREV_KEYS.has(keycode): # ↑ back to the back button, the rows above it
			on_gear = false
			on_board = false
		return ""
	if NEXT_TAB_KEYS.has(keycode) and focus == items().size():
		on_gear = true
		return ""
	if BUY_KEYS.has(keycode):
		return _act(focus)
	if NEXT_TAB_KEYS.has(keycode):
		_turn_to(mini(tab + 1, tabs().size() - 1))
	elif PREV_TAB_KEYS.has(keycode):
		_turn_to(maxi(tab - 1, 0))
	elif NEXT_KEYS.has(keycode):
		_focus_on(mini(focus + 1, items().size()))
	elif PREV_KEYS.has(keycode):
		_focus_on(maxi(focus - 1, 0))
	elif NEXT_PAGE_KEYS.has(keycode):
		turn_page(1)
	elif PREV_PAGE_KEYS.has(keycode):
		turn_page(-1)
	return ""


## Shows the page by pages before (-1) or after (1) the one shown, within the first and the last, its first row in
## focus.
func turn_page(by: int) -> void:
	var to := clampi(page + by, 0, pages() - 1)
	if to != page:
		page = to
		focus = page * PER_PAGE


## Moves the focus to item i (or the back button), and the page with it to the item's.
func _focus_on(i: int) -> void:
	focus = i
	if i < items().size():
		page = i / PER_PAGE


func _turn_to(t: int) -> void:
	if t != tab:
		tab = t
		focus = 0
		page = 0


func _act(i: int) -> String:
	_focus_on(i)
	if i >= items().size():
		open = false
		return LEAVE
	return BUY + items()[i]
