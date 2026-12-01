## The leaderboard (순위표), opened from the journey's map (src/journey.gd's BOARD) and the camp (src/camp.gd's BOARD):
## on the title's line the two modes, the journey (여정) and the endless night (끝없는 밤: each region has its own,
## Config.REGION_ENDLESS); along the top a tab for each region (Config.REGIONS); under them the top 20 of the mode and
## tab in front (src/online.gd's board), PER_PAGE rows to a page with a page button up and down beside them, and this
## player's own best under the rows when it is not among them; along the bottom the back button, the name, the device
## link (기기 옮기기) and the setting that lets the runs go up (온라인 기록 올리기).
## The name and the link open a box over the board (panel): the name's has a field and save and cancel; the link's
## makes a code or takes one (a field, then a box that asks before this device's progress is replaced).
## Keys: ← → change the mode (on the modes), the tab (on the tabs and the list) or the button (along the bottom, in a
## box); ↓ goes from the modes to the tabs, on to the list (its pages, one by one) and on to the buttons, ↑ back; Page Up and Page Down turn the page; Enter or
## Space acts; Esc goes back (closes a box). In a box with a field the keys type while the field has the keyboard
## (typing, set by src/board_view.gd); Enter there is submit(), Esc cancel(). Taps: a tab, a page button, a button act
## at once; the field asks for the keyboard (src/main.gd: the field, or the browser's own prompt on a phone).
## Like the other screens it hears nothing for WAIT seconds after it opens, and a tap counts only where it is let go.
## This is the screen's state and what its input means; src/board_view.gd draws it, src/main.gd does what it returns
## (src/online.gd).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const ENDLESS := "endless"
const JOURNEY := "journey"
const MODES := [JOURNEY, ENDLESS] # the server's modes, left to right on the title's line
const MODE_TOP := 1.0 # the modes: on the title's line, right of it (as the equipment's keepers, src/gear_screen.gd)
const MODE_LEFT := 72.0
const MODE := Vector2(76.0, 22.0)
const LEFT := Frame.LEFT
const TAB_TOP := Frame.TABS_TOP
const TAB := Vector2(84.0, Frame.TAB_TALL)
const TAB_GAP := 4.0
const TOP := 53.0 # the first row's top edge
const ROW := Vector2(394.0, 15.0) # a line of a list, not a thing to press: no edge, one after another (ROW_GAP 0)
const ROW_GAP := 0.0
const PER_PAGE := 10
const MINE := Rect2(16.0, 206.0, 394.0, 18.0) # this player's best, under the rows, when it is not among them
const PAGE_UP := Rect2(418.0, 53.0, 46.0, 52.0)
const PAGE_DOWN := Rect2(418.0, 151.0, 46.0, 52.0)
const BACK := Frame.BACK
const NAME := Rect2(144.0, 230.0, 96.0, 24.0) # the screen's own acts, from the right end of the line of buttons
const LINK := Rect2(248.0, 230.0, 96.0, 24.0)
const UPLOAD := Rect2(352.0, 230.0, 112.0, 24.0)
const BUTTONS := ["back", "name", "link", "upload"] # along the bottom, left to right
## A box over the board (the name, the link, the code, the question) is the frame again, small: its title on top,
## what it holds, its line of buttons, and the line of keys under them.
const BOX := Rect2(72.0, 48.0, 336.0, 176.0)
const FIELD := Rect2(96.0, 110.0, 288.0, 26.0)
const YES := Rect2(144.0, 176.0, 92.0, 24.0) # a box's two buttons: save / move / replace, and cancel
const NO := Rect2(244.0, 176.0, 92.0, 24.0)
const MAKE := Rect2(88.0, 176.0, 100.0, 24.0) # the link's three
const ENTER := Rect2(192.0, 176.0, 100.0, 24.0)
const CLOSE := Rect2(296.0, 176.0, 96.0, 24.0)
const BOX_HINT := Rect2(78.0, 205.0, 324.0, 12.0) # the box's line of keys
const PAD := 1.0 # a tab, a button or the field answers this far past its drawn edge (less than half of every gap: the modes stand 3 above the tabs)
const CODE_LENGTH := 6
const CODE_FORM := "코드는 영문과 숫자 6자"
const ACT_KEYS := Chooser.START_KEYS
const LEAVE_KEYS := [KEY_ESCAPE, KEY_BACKSPACE]
const LEFT_KEYS := [KEY_LEFT, KEY_A]
const RIGHT_KEYS := [KEY_RIGHT, KEY_D]
const UP_KEYS := [KEY_UP, KEY_W]
const DOWN_KEYS := [KEY_DOWN, KEY_S]
## What the screen asks src/main.gd to do.
const LEAVE := "back"
const LOAD := "load" # read the board of the tab in front (tab_id)
const TOGGLE := "toggle" # the setting "온라인 기록 올리기" on or off
const SAVE_NAME := "save_name" # the name in text
const MAKE_CODE := "make_code"
const USE_CODE := "use_code" # the code in text, the player has said yes
const FIELD_ACT := "field" # give the field the keyboard (or the browser's prompt)

var open := false
var quiet := 0.0
var mode := 0 # the mode in front (MODES)
var tab := 0
var page := 0
var zone := "tabs" # on the board: "modes", "tabs", "list" or "buttons"
var button := 0 # the button in focus along the bottom (BUTTONS)
var panel := "" # the box up: "", "name", "link", "code" (typing a code) or "confirm" (before a code is used)
var pick := 0 # the button in focus in the box: YES, NO (name, code, confirm) or MAKE, ENTER, CLOSE (link)
var text := "" # the field's text (the view keeps it to what the pixel font has)
var typing := false # the field has the keyboard (set by src/board_view.gd): keys type, they do not move the focus
var boards := {} # board id (key_of) -> { "state": "loading" | "ok" | "offline", "rows", "rank", "mine" } (src/online.gd's board)
var upload := true # the setting, as src/main.gd shows it
var my_name := "" # the name on the board, "" for none yet
var me := "" # this player's user id, so its row is marked ("" before it has one)
var status := "" # how the connection is going (src/online.gd's status_text)
var code := "" # the link code made here, while it lasts
var code_until := 0.0 # the unix time it runs out
var note := "" # a short word on how something went, under the box or the board
var note_good := true
var note_age := -1.0 # real seconds it has shown, -1 for none
var _down := "" # what a press began on (spot_at), "" for nothing


static func tabs() -> Array:
	return Config.REGIONS.keys()


## The board in front: its mode and region, as one id ("journey:forest", "endless:heart").
func tab_id() -> String:
	return key_of(MODES[mode], tabs()[tab])


static func key_of(mode_id: String, region: String) -> String:
	return "%s:%s" % [mode_id, region]


## The server's mode and region of a board id.
static func mode_of(id: String) -> String:
	return id.get_slice(":", 0)


static func region_of(id: String) -> String:
	return id.get_slice(":", 1)


static func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT + i * (TAB.x + TAB_GAP), TAB_TOP), TAB)


static func mode_rect(i: int) -> Rect2:
	return Rect2(Vector2(MODE_LEFT + i * (MODE.x + TAB_GAP), MODE_TOP), MODE)


static func row_rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT, TOP + i * (ROW.y + ROW_GAP)), ROW)


static func button_rect(id: String) -> Rect2:
	return { "back": BACK, "name": NAME, "link": LINK, "upload": UPLOAD }[id]


## The buttons of a box, left to right, and where each is.
static func box_buttons(which: String) -> Array:
	return ["make", "enter", "close"] if which == "link" else ["yes", "no"]


static func box_rect(id: String) -> Rect2:
	return { "yes": YES, "no": NO, "make": MAKE, "enter": ENTER, "close": CLOSE }[id]


## The board of the tab in front, as loaded ({} before it is asked for).
func shown() -> Dictionary:
	return boards.get(tab_id(), {})


func rows() -> Array:
	return shown().get("rows", [])


func pages() -> int:
	return maxi(1, ceili(rows().size() / float(PER_PAGE)))


## What is at pos: "mode:i", "tab:i", "up", "down", a button of BUTTONS, or with a box up "field" and its buttons; "" for nothing.
func spot_at(pos: Vector2) -> String:
	if panel != "":
		if (panel == "name" or panel == "code") and FIELD.grow(PAD).has_point(pos):
			return "field"
		for id in box_buttons(panel):
			if box_rect(id).grow(PAD).has_point(pos):
				return id
		return ""
	for i in MODES.size():
		if mode_rect(i).grow(PAD).has_point(pos):
			return "mode:%d" % i
	for i in tabs().size():
		if tab_rect(i).grow(PAD).has_point(pos):
			return "tab:%d" % i
	if pages() > 1:
		if PAGE_UP.grow(PAD).has_point(pos):
			return "up"
		if PAGE_DOWN.grow(PAD).has_point(pos):
			return "down"
	for id in BUTTONS:
		if button_rect(id).grow(PAD).has_point(pos):
			return id
	return ""


## Opens on a board (a board id, key_of; the first region's journey by default), its first page, the tabs in focus.
## Returns LOAD.
func show(id := "") -> String:
	open = true
	mode = maxi(0, MODES.find(mode_of(id)))
	tab = maxi(0, tabs().find(region_of(id)))
	page = 0
	zone = "tabs"
	button = 0
	panel = ""
	typing = false
	quiet = WAIT
	_down = ""
	note_age = -1.0
	return LOAD


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)
	if note_age >= 0.0:
		note_age += delta


func listening() -> bool:
	return open and quiet <= 0.0


## A short word under the box or the board (src/main.gd: how a save, a code or a link went).
func tell(words: String, good: bool) -> void:
	note = words
	note_good = good
	note_age = 0.0


## The board of a tab is being read, or was (src/online.gd's board result).
func loading(id: String) -> void:
	boards[id] = { "state": "loading", "rows": [], "rank": 0, "mine": {} }


func loaded(id: String, got: Dictionary) -> void:
	if not got.get("ok", false):
		boards[id] = { "state": "offline", "rows": [], "rank": 0, "mine": {} }
	else:
		boards[id] = { "state": "ok", "rows": got.get("rows", []), "rank": got.get("rank", 0), "mine": got.get("mine", {}) }
	if id == tab_id():
		page = clampi(page, 0, pages() - 1)


func press(pos: Vector2) -> void:
	_down = spot_at(pos) if listening() else ""


## The press let go at pos. Returns what to do (LEAVE and the screen closes, LOAD, ...) or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = ""
	if was == "" or not listening() or spot_at(pos) != was:
		return ""
	if panel != "":
		if was == "field":
			return FIELD_ACT
		pick = box_buttons(panel).find(was)
		return _box_act()
	if was.begins_with("mode:"):
		zone = "modes"
		return _mode_to(int(was.get_slice(":", 1)))
	if was.begins_with("tab:"):
		zone = "tabs"
		return _tab_to(int(was.get_slice(":", 1)))
	if was == "up" or was == "down":
		turn_page(-1 if was == "up" else 1)
		return ""
	zone = "buttons"
	button = BUTTONS.find(was)
	return _button_act()


## A key pressed (not an echo). Returns what to do, as release().
func key(keycode: int) -> String:
	if not listening():
		return ""
	if panel != "":
		return _box_key(keycode)
	if LEAVE_KEYS.has(keycode):
		return _leave()
	if keycode == KEY_PAGEDOWN or keycode == KEY_PAGEUP:
		turn_page(1 if keycode == KEY_PAGEDOWN else -1)
		return ""
	var step := -1 if LEFT_KEYS.has(keycode) else 1 if RIGHT_KEYS.has(keycode) else 0
	match zone:
		"modes":
			if step != 0:
				return _mode_to(clampi(mode + step, 0, MODES.size() - 1))
			if DOWN_KEYS.has(keycode) or ACT_KEYS.has(keycode):
				zone = "tabs"
		"tabs", "list":
			if step != 0:
				return _tab_to(clampi(tab + step, 0, tabs().size() - 1))
			if zone == "tabs" and UP_KEYS.has(keycode):
				zone = "modes"
			elif zone == "tabs" and (DOWN_KEYS.has(keycode) or ACT_KEYS.has(keycode)):
				zone = "list"
			elif zone == "list" and UP_KEYS.has(keycode):
				if page > 0:
					page -= 1
				else:
					zone = "tabs"
			elif zone == "list" and DOWN_KEYS.has(keycode):
				if page < pages() - 1:
					page += 1
				else:
					zone = "buttons"
		"buttons":
			if step != 0:
				button = clampi(button + step, 0, BUTTONS.size() - 1)
			elif UP_KEYS.has(keycode):
				zone = "list"
				page = pages() - 1
			elif ACT_KEYS.has(keycode):
				return _button_act()
	return ""


## Shows the page by pages before (-1) or after (1) the one shown, within the first and the last.
func turn_page(by: int) -> void:
	page = clampi(page + by, 0, pages() - 1)


## Enter in the field (src/board_view.gd's field): the name is saved, or the code goes on to the question.
func submit() -> String:
	if panel == "name" or panel == "code":
		pick = 0
		return _box_act()
	return ""


## Esc in the field, or the cancel button: the box closes (the code's goes back to the link's).
func cancel() -> String:
	typing = false
	if panel == "code" or panel == "confirm":
		_open_box("link")
	else:
		panel = ""
	return ""


## The code typed, as the server takes it: upper case, letters and digits, CODE_LENGTH of them; "" when it is not one.
static func code_of(typed: String) -> String:
	var c := typed.strip_edges().to_upper()
	if c.length() != CODE_LENGTH:
		return ""
	for i in c.length():
		var u := c.unicode_at(i)
		if not ((u >= 0x41 and u <= 0x5a) or (u >= 0x30 and u <= 0x39)):
			return ""
	return c


## How many whole seconds the code made here has left (0 when none or run out).
func code_left(now: float) -> int:
	return maxi(0, ceili(code_until - now)) if code != "" else 0


func _leave() -> String:
	open = false
	panel = ""
	typing = false
	return LEAVE


func _tab_to(i: int) -> String:
	if i == tab:
		return ""
	tab = i
	page = 0
	return LOAD if shown().is_empty() or shown().state != "loading" else ""


## The journey's boards or the endless night's, on the same region's tab.
func _mode_to(i: int) -> String:
	if i == mode:
		return ""
	mode = i
	page = 0
	return LOAD if shown().is_empty() or shown().state != "loading" else ""


func _button_act() -> String:
	match BUTTONS[button]:
		"back":
			return _leave()
		"name":
			_open_box("name")
			text = my_name
			return FIELD_ACT
		"link":
			_open_box("link")
			return ""
	return TOGGLE


func _open_box(which: String) -> void:
	panel = which
	pick = 0
	typing = false
	note_age = -1.0


func _box_key(keycode: int) -> String:
	if LEAVE_KEYS.has(keycode) and not (typing and keycode == KEY_BACKSPACE):
		return cancel()
	if typing:
		return ""
	var n := box_buttons(panel).size()
	if LEFT_KEYS.has(keycode):
		pick = maxi(0, pick - 1)
	elif RIGHT_KEYS.has(keycode):
		pick = mini(n - 1, pick + 1)
	elif UP_KEYS.has(keycode) and (panel == "name" or panel == "code"):
		return FIELD_ACT
	elif ACT_KEYS.has(keycode):
		return _box_act()
	return ""


func _box_act() -> String:
	var id: String = box_buttons(panel)[clampi(pick, 0, box_buttons(panel).size() - 1)]
	match panel:
		"link":
			if id == "make":
				return MAKE_CODE
			if id == "enter":
				_open_box("code")
				text = ""
				return FIELD_ACT
			panel = ""
			return ""
		"confirm":
			if id == "yes":
				return USE_CODE
			return cancel()
	if id == "no":
		return cancel()
	if panel == "name":
		return SAVE_NAME
	if code_of(text) == "":
		tell(CODE_FORM, false)
		return ""
	text = code_of(text)
	_open_box("confirm")
	pick = 1 # the question starts on "cancel": replacing this device's progress takes a deliberate move
	return ""
