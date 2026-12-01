## What the leaderboard (src/board_screen.gd) looks like, with its boxes (the name, the device link) and the ways to it
## on the journey's map (src/journey.gd's BOARD) and in the camp (src/camp.gd's BOARD): src/ui.gd makes one of these
## over everything it draws and calls frame() every frame. It reads the screen's state and changes only what is typed.
## Words are Labels (C1) in src/ui.gd's palette and pixel fonts, laid out in the frame every menu screen has
## (src/frame.gd) with src/ui.gd's buttons and tabs: the title, beside it the two modes (여정, 끝없는 밤) and, in the
## counter's place, how the connection is; the region tabs; the list; the line of buttons (back, then the screen's own from the right); the line of keys. The list's
## rows are lines to read, not things to press: they have no edge, every other one a shade lighter, mine gold-edged.
## A box over the board is the frame again, small (BoardScreen.BOX).
## The field is a LineEdit (the IME on a desktop and in a desktop browser, the keyboard on a phone app); on the web with
## touch the browser's own prompt asks for the text instead (ask_keyboard): a canvas game cannot raise a phone's
## keyboard by itself. What is typed is kept to what the pixel font has (keep): no character the game writes falls
## back to another font (rule A3). A name from the server that has one anyway shows it as "?" (shown_name).
extends Control

const Ui := preload("res://src/ui.gd")
const Config := preload("res://src/sim/config.gd")
const BoardScreen := preload("res://src/board_screen.gd")
const Online := preload("res://src/online.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const Looks := preload("res://src/art/looks.gd")
const Frame := preload("res://src/frame.gd")

signal asked(did: String) # Enter or Esc in the field: what the screen made of it (submit, cancel), for src/main.gd

const TITLE := "순위표"
const MODE_NAMES := { "journey": "여정", "endless": "끝없는 밤" }
const KEYS := "← → 탭 · ↑ ↓ 옮기기 · PgUp PgDn 쪽 · Enter 누르기 · Esc 돌아가기"
const TOUCH := "탭을 눌러 고르기 · ▲ ▼ 쪽"
const LOADING := "불러오는 중"
const OFFLINE := "오프라인: 순위표를 불러올 수 없다"
const EMPTY := "아직 기록이 없다. 첫 기록을 남겨 보자"
const NIGHTS := "%d밤"
const CLEARED := "완료"
const NO_NAME := "이름 없음"
const UNKNOWN := "?" # a character of a name from the server that the pixel font does not have
const PAGE := "%d/%d"
const UP := "▲"
const DOWN := "▼"
const BACK := Ui.BACK_WORD
const NAME_BUTTON := "이름 바꾸기"
const LINK_BUTTON := "기기 옮기기"
const UPLOAD := "기록 올리기: %s" # the setting's button: Ui.ON or Ui.OFF
const STATUS_NO_NAME := "%s · 이름을 정해 보자"
const NAME_TITLE := "순위표에 보일 이름"
const NAME_TEXT := "1~12자. 이 게임의 글꼴에 있는 글자만 쓸 수 있다"
const NAME_HOLD := "이름"
const NAME_KEYS := "Enter 저장 · Esc 취소"
const CODE_KEYS := "Enter 옮기기 · Esc 취소"
const LINK_KEYS := "← → 고르기 · Enter 누르기 · Esc 돌아가기"
const CONFIRM_KEYS := "← → 고르기 · Enter 누르기 · Esc 취소"
const NAME_TOUCH := "칸을 눌러 입력"
const SAVE := "저장"
const CANCEL := "취소" # a box that would do something says "취소"; one that only shows says BACK
const LINK_TITLE := "기기 옮기기"
const LINK_TEXT := "이 기기의 진행과 순위표 기록을 다른 기기로 옮긴다. 여기서 코드를 만들어 새 기기에서 10분 안에 입력한다"
const CODE_LEFT := "남은 시간 %d:%02d · 새 기기에서 '코드 입력'"
const CODE_GONE := "코드가 끝났다. 다시 만들 수 있다"
const MAKE := "코드 만들기"
const ENTER := "코드 입력"
const CLOSE := Ui.BACK_WORD
const CODE_TITLE := "코드 입력"
const CODE_TEXT := "원래 기기에서 만든 6자 코드"
const CODE_HOLD := "코드 6자"
const MOVE := "옮기기"
const CONFIRM_TITLE := "이 기기의 진행을 바꿀까?"
const CONFIRM_TEXT := "이 기기의 진행이 코드를 만든 기기의 것으로 바뀐다. 지금 진행은 이 기기에 한 벌 남겨 둔다"
const REPLACE := "바꾸기"
## What src/main.gd tells the screen (BoardScreen.tell) as things go.
const NAME_EMPTY := "이름을 1자 이상 적어라"
const SAVING := "저장하는 중"
const NAME_SAVED := "이름을 저장했다"
const NO_ANSWER := "연결할 수 없다. 나중에 다시 해 보자"
const MAKING := "코드를 만드는 중"
const MOVING := "옮기는 중"
const MOVED := "진행을 옮겨 왔다"
const NOTHING_TO_MOVE := "그 코드의 기기에는 옮길 진행이 없다"
const BAD_CODE := "맞지 않거나 끝난 코드"
const SAME_DEVICE := "이 기기에서 만든 코드"
const UPLOAD_NOW_ON := "이제 판 기록과 진행이 올라간다"
const UPLOAD_NOW_OFF := "이제 아무것도 올리지 않는다"
const BOX_MARGIN := 6.0
const BOX_TEXT := BoardScreen.BOX.size.x - 2.0 * BOX_MARGIN
const NOTE_TIME := 2.4
const SCRIM := Color(0.0, 0.0, 0.0, 0.55)
const MINE_BACK := Color(0.3, 0.22, 0.2, 0.97) # my row: the fill of a first button (src/ui.gd's BUTTON_FIRST)
const ROW_BACKS := [Color(0.18, 0.14, 0.23, 1.0), Color(0.11, 0.085, 0.145, 1.0)] # the list's lines, in turn
const FACE := Rect2(0.0, 0.0, 16.0, 13.0) # the part of a keeper's picture a line shows: the head, whole pixels

var ui # src/ui.gd, which made this
var screen_box: PanelContainer
var title: Label
var hint: Label
var status: Label
var tabs: Array = []
var modes: Array = [] # the journey's and the endless night's, on the title's line
var rows: Array = [] # per row: { frame, style, rank, icon, name, hero, nights, score }
var mine: Dictionary # the row under the list: this player's best when it is not among them
var message: Label # loading, offline, nothing yet: over the rows
var page_up: PanelContainer
var page_down: PanelContainer
var page_label: Label
var buttons := {} # BoardScreen.BUTTONS id -> its button
var scrim: ColorRect
var box: PanelContainer
var box_title: Label
var box_text: Label
var box_code: Label
var box_line: Label
var box_note: Label
var _faces := {} # character -> its face (_face)
var box_hint: Label # the box's line of keys, under its buttons
var note: Label # a short word on how something went, in the hint's place
var box_buttons := {} # "yes", "no", "make", "enter", "close" -> button
var field: LineEdit
var map_button: PanelContainer # the map's way here (Journey.BOARD)
var camp_button: PanelContainer # the camp's (Camp.BOARD)
var _want_keyboard := false # the field asks for the keyboard once it shows


func build(the_ui) -> void:
	ui = the_ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Painter.VIEW
	screen_box = Ui.frame_ground(self)
	title = Ui.frame_title(self, TITLE)
	hint = Ui.frame_hint(self)
	note = Ui.frame_hint(self, Ui.GOLD)
	status = _label(self, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT) # in the counter's place
	status.size = Vector2(220.0, 12.0)
	status.position = Vector2(Frame.RIGHT - 220.0, Frame.COUNTER_TOP + 2.0)
	for i in BoardScreen.MODES.size():
		modes.append(Ui.make_button(self, BoardScreen.mode_rect(i), MODE_NAMES[BoardScreen.MODES[i]], true))
	for i in BoardScreen.tabs().size():
		tabs.append(Ui.make_button(self, BoardScreen.tab_rect(i), tab_name(BoardScreen.tabs()[i]), true))
	for i in BoardScreen.PER_PAGE:
		rows.append(_row(BoardScreen.row_rect(i), ROW_BACKS[i % 2]))
	mine = _row(BoardScreen.MINE, MINE_BACK, true)
	message = _label(self, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	message.size = Vector2(BoardScreen.ROW.x, 12.0)
	message.position = Vector2(BoardScreen.LEFT, BoardScreen.row_rect(4).position.y)
	page_up = Ui.make_button(self, BoardScreen.PAGE_UP, UP)
	page_down = Ui.make_button(self, BoardScreen.PAGE_DOWN, DOWN)
	page_label = _label(self, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	page_label.size = Vector2(BoardScreen.PAGE_UP.size.x, 12.0)
	page_label.position = Vector2(BoardScreen.PAGE_UP.position.x, (BoardScreen.PAGE_UP.end.y + BoardScreen.PAGE_DOWN.position.y) / 2.0 - 7.0)
	buttons["back"] = Ui.make_button(self, BoardScreen.BACK, BACK)
	buttons["name"] = Ui.make_button(self, BoardScreen.NAME, NAME_BUTTON)
	buttons["link"] = Ui.make_button(self, BoardScreen.LINK, LINK_BUTTON)
	buttons["upload"] = Ui.make_button(self, BoardScreen.UPLOAD, UPLOAD % Ui.ON)
	scrim = ColorRect.new()
	scrim.color = SCRIM
	scrim.size = Painter.VIEW
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	box = _panel(Ui.PAUSE_PANEL, BOX_MARGIN)
	box.position = BoardScreen.BOX.position
	box.size = BoardScreen.BOX.size
	box.custom_minimum_size = BoardScreen.BOX.size
	(box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.CARD_EDGE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	box.add_child(col)
	box_title = _label(col, Ui.BIG, Ui.WARM)
	box_text = _label(col, Ui.SMALL, Ui.CREAM)
	box_code = _label(col, Ui.HUGE, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	box_line = _label(col, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	box_note = _label(self, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	box_note.size = Vector2(BoardScreen.BOX.size.x, 12.0)
	box_note.position = Vector2(BoardScreen.BOX.position.x, BoardScreen.FIELD.end.y + 8.0)
	box_hint = _label(self, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	box_hint.position = BoardScreen.BOX_HINT.position
	box_hint.size = BoardScreen.BOX_HINT.size
	field = LineEdit.new()
	field.position = BoardScreen.FIELD.position
	field.size = BoardScreen.FIELD.size
	field.custom_minimum_size = BoardScreen.FIELD.size
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE # a tap on it goes through src/main.gd (FIELD_ACT): the field or the browser's prompt
	field.context_menu_enabled = false
	field.virtual_keyboard_enabled = true
	field.add_theme_font_override("font", Ui.font(Ui.BIG))
	field.add_theme_font_size_override("font_size", Ui.BIG)
	field.add_theme_color_override("font_color", Ui.CREAM)
	field.add_theme_color_override("font_placeholder_color", Ui.MUTED)
	field.add_theme_color_override("caret_color", Ui.GOLD)
	for state in ["normal", "focus", "read_only"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Ui.CARD_BACK
		style.border_color = Ui.GOLD if state == "focus" else Ui.CARD_EDGE
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(3)
		style.content_margin_left = 6.0
		style.content_margin_right = 6.0
		field.add_theme_stylebox_override(state, style)
	field.text_changed.connect(_typed)
	field.text_submitted.connect(func(_t: String): asked.emit(ui.board_screen.submit()))
	field.gui_input.connect(func(event: InputEvent):
		var k := event as InputEventKey
		if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			field.accept_event()
			field.release_focus()
			asked.emit(ui.board_screen.cancel()))
	add_child(field)
	for id in ["yes", "no", "make", "enter", "close"]:
		box_buttons[id] = Ui.make_button(self, BoardScreen.box_rect(id), "")
	box_buttons["make"].get_child(0).text = MAKE
	box_buttons["enter"].get_child(0).text = ENTER
	box_buttons["close"].get_child(0).text = CLOSE
	map_button = Ui.make_button(self, Journey.BOARD, Ui.NAV % TITLE) # the same words in the same place on both screens
	camp_button = Ui.make_button(self, Camp.BOARD, Ui.NAV % TITLE)
	_show_board(false)
	_show_box("")


## A tab's word: a region's short name (Config.REGIONS' short; its full name for a region without one).
static func tab_name(id: String) -> String:
	var row: Dictionary = Config.REGIONS.get(id, {})
	return row.get("short", row.get("name", id))


## A name from the server as the pixel font can draw it: every character it lacks becomes UNKNOWN, at most NAME_MOST
## characters; none at all is NO_NAME.
static func shown_name(name_: String) -> String:
	var out := ""
	for i in mini(name_.length(), 12):
		var c := name_.substr(i, 1)
		out += UNKNOWN if c.unicode_at(0) < 0x20 or not Ui.missing(c).is_empty() else c
	return out if out.strip_edges() != "" else NO_NAME


## What may be typed: for a name, the characters the pixel font has (no control characters), at most 12; for a code,
## letters and digits in upper case, at most 6.
static func keep(typed: String, code: bool) -> String:
	var out := ""
	for i in typed.length():
		var c := typed.substr(i, 1)
		var u := c.unicode_at(0)
		if code:
			c = c.to_upper()
			u = c.unicode_at(0)
			if (u >= 0x41 and u <= 0x5a) or (u >= 0x30 and u <= 0x39):
				out += c
		elif u >= 0x20 and u != 0x7f and Ui.missing(c).is_empty():
			out += c
	return out.left(BoardScreen.CODE_LENGTH if code else 12)


## The field's text changed (typed, pasted, an IME's word committed): kept to what keep() allows.
func _typed(new_text: String) -> void:
	var s = ui.board_screen
	var kept := keep(new_text, s.panel == "code")
	if kept != new_text:
		var at := field.caret_column
		field.text = kept
		field.caret_column = mini(at, kept.length())
	s.text = kept


## Gives the field the keyboard: on the web with touch the browser's prompt asks for the text (a phone's keyboard does
## not rise for a canvas), elsewhere the field takes the focus once it shows.
func ask_keyboard() -> void:
	var s = ui.board_screen
	if ui.touch and OS.has_feature("web"):
		var words: String = NAME_HOLD if s.panel == "name" else CODE_TEXT
		var got = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(words), JSON.stringify(s.text)], true)
		if typeof(got) == TYPE_STRING:
			s.text = keep(got, s.panel == "code")
		return
	_want_keyboard = true


func frame(delta: float) -> void:
	var s = ui.board_screen
	s.frame(delta)
	map_button.visible = ui.mapping
	if ui.mapping:
		Ui.style_button(map_button, ui.journey.on_board, ui.journey.listening())
	camp_button.visible = ui.camping
	if ui.camping:
		Ui.style_button(camp_button, ui.camp.on_board, ui.camp.listening())
	_show_board(ui.boarding)
	_show_box(s.panel if ui.boarding else "")
	if not ui.boarding:
		if field.has_focus():
			field.release_focus()
		return
	_board_frame(s)
	if s.panel != "":
		_box_frame(s)
	s.typing = field.visible and field.has_focus()


func _board_frame(s) -> void:
	hint.text = TOUCH if ui.touch else KEYS
	var shown: Dictionary = s.shown()
	var noted: bool = s.panel == "" and s.note_age >= 0.0 and s.note_age < NOTE_TIME
	var on: bool = s.status == Online.ONLINE
	note.visible = noted # how something went, in the hint's place as on every screen
	hint.visible = not noted
	note.text = s.note
	note.add_theme_color_override("font_color", Ui.FRESH if s.note_good else Ui.RED)
	status.text = STATUS_NO_NAME % s.status if s.my_name == "" and on else s.status
	status.add_theme_color_override("font_color", Ui.GOLD if on else Ui.MUTED)
	for i in modes.size():
		Ui.style_tab(modes[i], s.mode == i, s.zone == "modes" and s.mode == i and s.panel == "", s.listening())
	for i in tabs.size():
		Ui.style_tab(tabs[i], s.tab == i, s.zone == "tabs" and s.tab == i and s.panel == "", s.listening())
	var list: Array = s.rows()
	var state: String = shown.get("state", "loading")
	message.visible = state != "ok" or list.is_empty()
	message.text = LOADING if state == "loading" else OFFLINE if state == "offline" else EMPTY
	message.add_theme_color_override("font_color", Ui.RED if state == "offline" else Ui.MUTED)
	var me: String = s.me
	for i in rows.size():
		var at: int = s.page * BoardScreen.PER_PAGE + i
		rows[i].frame.visible = state == "ok" and at < list.size()
		if rows[i].frame.visible:
			fill_row(rows[i], at + 1, list[at], me != "" and list[at].user_id == me)
	var best: Dictionary = shown.get("mine", {})
	mine.frame.visible = state == "ok" and not best.is_empty() and shown.get("rank", 0) > 0
	if mine.frame.visible:
		fill_row(mine, shown.rank, best, true)
	var paged: bool = s.pages() > 1
	page_up.visible = paged
	page_down.visible = paged
	page_label.visible = paged
	page_label.text = PAGE % [s.page + 1, s.pages()]
	var on_list: bool = s.zone == "list" and s.panel == ""
	Ui.style_button(page_up, on_list and s.page > 0, s.listening() and s.page > 0)
	Ui.style_button(page_down, on_list and s.page < s.pages() - 1, s.listening() and s.page < s.pages() - 1)
	buttons["upload"].get_child(0).text = UPLOAD % (Ui.ON if s.upload else Ui.OFF)
	buttons["upload"].get_child(0).add_theme_color_override("font_color", Ui.GOLD if s.upload else Ui.MUTED)
	for i in BoardScreen.BUTTONS.size():
		Ui.style_button(buttons[BoardScreen.BUTTONS[i]], s.zone == "buttons" and s.button == i and s.panel == "", s.listening())


## A row: its rank, the keeper's face, the name, the keeper's name, how many nights (or CLEARED for a cleared
## journey) and the score. Mine is edged in gold.
func fill_row(r: Dictionary, rank: int, row: Dictionary, is_mine: bool) -> void:
	r.rank.text = str(rank)
	r.rank.add_theme_color_override("font_color", Ui.GOLD if rank <= 3 else Ui.CREAM)
	var who: String = row.get("hero", "knight")
	r.icon.texture = _face(who)
	r.icon.custom_minimum_size = FACE.size
	r.name.text = shown_name(row.get("name", ""))
	r.name.add_theme_color_override("font_color", Ui.GOLD if is_mine else Ui.WARM)
	r.hero.text = Config.CHARACTERS[who].name
	r.nights.text = CLEARED if row.get("cleared", false) else NIGHTS % row.get("nights", 0)
	r.nights.add_theme_color_override("font_color", Ui.FRESH if row.get("cleared", false) else Ui.CARD_TEXT)
	r.score.text = str(row.get("score", 0))
	var style: StyleBoxFlat = r.style
	style.bg_color = MINE_BACK if is_mine else r.back # mine among the list's lines is lit; under the list it is edged too (_row)


func _box_frame(s) -> void:
	var which: String = s.panel
	var typed: bool = which == "name" or which == "code"
	match which:
		"name":
			box_title.text = NAME_TITLE
			box_text.text = _wrap(NAME_TEXT)
			box_line.text = NAME_TOUCH if ui.touch else ""
			box_hint.text = NAME_KEYS
			_set_field(NAME_HOLD, 12)
			box_buttons["yes"].get_child(0).text = SAVE
		"code":
			box_title.text = CODE_TITLE
			box_text.text = _wrap(CODE_TEXT)
			box_line.text = NAME_TOUCH if ui.touch else ""
			box_hint.text = CODE_KEYS
			_set_field(CODE_HOLD, BoardScreen.CODE_LENGTH)
			box_buttons["yes"].get_child(0).text = MOVE
		"link":
			box_title.text = LINK_TITLE
			box_text.text = _wrap(LINK_TEXT)
			var left: int = s.code_left(Time.get_unix_time_from_system())
			box_code.text = s.code if left > 0 else ""
			box_line.text = (CODE_LEFT % [left / 60, left % 60]) if left > 0 else (CODE_GONE if s.code != "" else "")
			box_hint.text = LINK_KEYS
		"confirm":
			box_title.text = CONFIRM_TITLE
			box_text.text = _wrap(CONFIRM_TEXT)
			box_code.text = s.text
			box_line.text = ""
			box_hint.text = CONFIRM_KEYS
			box_buttons["yes"].get_child(0).text = REPLACE
	box_code.visible = which == "link" or which == "confirm"
	box_buttons["no"].get_child(0).text = CANCEL
	if typed:
		if field.text != s.text:
			field.text = s.text
			field.caret_column = s.text.length()
		if _want_keyboard:
			field.grab_focus()
			_want_keyboard = false
	elif field.has_focus():
		field.release_focus()
	var noted: bool = s.note_age >= 0.0 and s.note_age < NOTE_TIME
	box_note.visible = noted
	box_note.text = s.note
	box_note.add_theme_color_override("font_color", Ui.FRESH if s.note_good else Ui.RED)
	box_note.position.y = (BoardScreen.FIELD.end.y + 8.0) if typed else (BoardScreen.YES.position.y - 16.0)
	box_hint.visible = not ui.touch
	var ids: Array = BoardScreen.box_buttons(which)
	for i in ids.size():
		Ui.style_button(box_buttons[ids[i]], s.pick == i and not s.typing, s.listening())


## The field's placeholder and length, set only when they change: setting a LineEdit's max_length sets its text
## again, which puts the caret back at the start, and every letter typed would go in front of the last (seen in the
## web build: "Ab1" came out "1bA").
func _set_field(hold: String, most: int) -> void:
	if field.placeholder_text != hold:
		field.placeholder_text = hold
	if field.max_length != most:
		field.max_length = most


func _show_board(on: bool) -> void:
	for n in [screen_box, title, hint, note, status, message, page_up, page_down, page_label] + modes + tabs + buttons.values():
		n.visible = on
	for r in rows:
		r.frame.visible = on
	mine.frame.visible = on


func _show_box(which: String) -> void:
	scrim.visible = which != ""
	box.visible = which != ""
	field.visible = which == "name" or which == "code"
	if not field.visible and field.has_focus():
		field.release_focus()
	box_note.visible = which != ""
	box_hint.visible = which != ""
	var ids: Array = BoardScreen.box_buttons(which) if which != "" else []
	for id in box_buttons:
		box_buttons[id].visible = ids.has(id)


func _wrap(words: String) -> String:
	return Ui.wrapped(Ui.font(Ui.SMALL), words, BOX_TEXT)


## A line of the list at r, on back; edged (mine, under the list) it has a gold edge and a corner.
func _row(r: Rect2, back: Color, edged := false) -> Dictionary:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = back
	style.border_color = Ui.GOLD
	style.set_border_width_all(1 if edged else 0)
	style.set_corner_radius_all(2 if edged else 0)
	style.content_margin_left = 3.0
	style.content_margin_right = 5.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	frame.add_theme_stylebox_override("panel", style)
	frame.position = r.position
	frame.size = r.size
	frame.custom_minimum_size = r.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	frame.add_child(line)
	var rank := _label(line, Ui.BIG, Ui.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	rank.custom_minimum_size = Vector2(24.0, 0.0)
	rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon := _icon(line)
	var name := _label(line, Ui.SMALL, Ui.WARM)
	name.custom_minimum_size = Vector2(124.0, 0.0)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hero := _label(line, Ui.SMALL, Ui.MUTED)
	hero.custom_minimum_size = Vector2(56.0, 0.0)
	hero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nights := _label(line, Ui.SMALL, Ui.CARD_TEXT)
	nights.custom_minimum_size = Vector2(40.0, 0.0)
	nights.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var score := _label(line, Ui.BIG, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return { "frame": frame, "style": style, "back": back, "rank": rank, "icon": icon, "name": name, "hero": hero, "nights": nights, "score": score }


## A keeper's face: the head of its picture (FACE), cut out, not scaled; made once for each.
func _face(who: String) -> Texture2D:
	if not _faces.has(who):
		var face := AtlasTexture.new()
		face.atlas = Sprites.alone(Looks.character(who).sprite + "_down_a")
		face.region = FACE
		_faces[who] = face
	return _faces[who]


func _label(parent: Node, font_size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return Ui.make_label(parent, font_size, colour, align)


func _icon(parent: Node) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon


func _panel(colour: Color, margin: float) -> PanelContainer:
	var p := PanelContainer.new()
	var b := StyleBoxFlat.new()
	b.bg_color = colour
	b.border_color = Ui.PANEL_EDGE
	b.set_border_width_all(1)
	b.set_corner_radius_all(3)
	b.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p
