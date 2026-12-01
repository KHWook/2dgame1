## What the result screen (src/result.gd) looks like: src/ui.gd makes one of these over what it draws and calls
## frame() every frame. In the menu frame (src/frame.gd): how the run ended as the title, the shards owned as the
## counter; on the line of tabs the run in one line (where, who, how far, the score, a new record) and its seed; then
## the run's box (the 힘 picked as icons, the shards earned and from what, the chests' items), the best runs beside
## it, a box that says what to do next (Result.steps), the line of buttons and the line of keys.
## It reads the screen's state and the records and changes neither. Words are Labels (C1).
extends Control

const Ui := preload("res://src/ui.gd")
const Config := preload("res://src/sim/config.gd")
const Result := preload("res://src/result.gd")
const Records := preload("res://src/records.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const Looks := preload("res://src/art/looks.gd")
const Frame := preload("res://src/frame.gd")

const TITLE_COLOURS := { "clear": Ui.GOLD, "out": Color("#ff9a3c"), "dead": Ui.RED, "won": Ui.GOLD }
const WORDS := { "restart": "다시 하기", "retry": "같은 판", "to_camp": "야영지 ▶", "to_map": "지도 ▶", "next": "다음 지역 ▶",
	"to_gear": "장비 ▶", "chests": "상자 열기 ▶" }
const LINE := "%s · %d번째 밤 · 점수 %d"
const RECORD := "새 기록!"
const PLACE := "%d위"
const WON_RUN := "%d번째 새벽을 지켜 냈다"
const PICKS := "고른 힘"
const NO_PICKS := "고른 힘 없음"
const EARNED := "%s +%d"
const CHEST_WORD := "상자"
const CHESTS_WAIT := "상자 %d개"
const NEXT_WORD := "다음"
const BOARD_HEAD := "최고 기록"
const BOARD_ROW := "%d위  %d점%s"
const BOARD_WHERE := "%s · %s · 밤 %d"
const BOARD_NOW := "  ◀ 이번"
const KEYS_CHESTS := "Enter 상자 열기"
const KEYS := "← → 고르기 · Enter 누르기 · R 다시 하기 · T 같은 판"
const KEYS_MAP := " · C 야영지 · Esc 지도"
const TOUCH := "눌러서 고르기"
const RUN := Rect2(Frame.LEFT, Frame.TOP, 268.0, 128.0) # the run's box: two lines of a full build's icons at twice their size, the shards, their parts, the chests
const BOARD := Rect2(292.0, Frame.TOP, 172.0, 128.0) # the best runs, beside it, as tall
const NEXT := Rect2(Frame.LEFT, 186.0, 448.0, 40.0) # what to do next, two lines, down to the frame's bottom
const NEXT_BACK := Color(0.2, 0.15, 0.1, 1.0)
const INSIDE := 8.0 # from a box's edge to what it holds
const ICON := Painter.ICON_SIZE * 2.0 # an upgrade's icon at twice its size
const ICON_GAP := 1.0 # each icon wears its own outline, so one pixel keeps two apart
const CHEST_ICON := Painter.ICON_SIZE # an item's icon
const CHEST_TALL := 22.0 # the line of the chests' items: an 11x11 icon at twice its size (Frame.ICON_ROOM)
const ICONS_WIDE := 11 # icons on a line of the run's box at twice their size: as many as its inside holds
const BOARD_SHOWN := 3 # the best runs listed: two lines each
const LINE_TOP := Frame.TABS_TOP + 1.0

var ui # src/ui.gd, which made this
var ground: PanelContainer
var title: Label
var counter: Label
var line: Label
var mark: Label
var seed_label: Label
var second: Label # under the line: what the run opened, or that it was won
var run_box: PanelContainer
var picks_head: Label
var icons: Array = [] # TextureRects, reused
var earned: Label
var parts: Label
var chest_head: Label
var chest_icons: Array = []
var chest_names: Array = []
var board_box: PanelContainer
var board_head: Label
var board_rows: Array = [] # per run listed: [its score's line, where it was]
var next_box: PanelContainer
var next_head: Label
var next_first: Label
var next_second: Label
var buttons: Array = []
var hint: Label
var _filled := {} # the info the labels were last written from


func build(the_ui) -> void:
	ui = the_ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Painter.VIEW
	ground = Ui.frame_ground(self)
	title = Ui.frame_title(self, "")
	counter = Ui.frame_counter(self)
	line = Ui.make_label(self, Ui.SMALL, Ui.CREAM)
	mark = Ui.make_label(self, Ui.SMALL, Ui.GOLD)
	seed_label = Ui.make_label(self, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	seed_label.size = Vector2(100.0, 12.0)
	seed_label.position = Vector2(Frame.RIGHT - 100.0, LINE_TOP)
	second = Ui.make_label(self, Ui.SMALL, Ui.FRESH)
	second.position = Vector2(Frame.LEFT, LINE_TOP + 12.0)
	run_box = _box(RUN, Ui.CARD_BACK, Ui.PANEL_EDGE)
	picks_head = Ui.make_label(self, Ui.SMALL, Ui.MUTED)
	earned = Ui.make_label(self, Ui.BIG, Ui.GOLD)
	parts = Ui.make_label(self, Ui.SMALL, Ui.MUTED)
	chest_head = Ui.make_label(self, Ui.SMALL, Ui.MUTED)
	for i in Config.GEAR_CHESTS.most:
		chest_icons.append(_icon())
		chest_names.append(Ui.make_label(self, Ui.SMALL, Ui.CREAM))
	board_box = _box(BOARD, Ui.CARD_BACK, Ui.PANEL_EDGE)
	board_head = Ui.make_label(self, Ui.SMALL, Ui.MUTED)
	board_head.text = BOARD_HEAD
	board_head.position = BOARD.position + Vector2(INSIDE, 4.0)
	for i in BOARD_SHOWN:
		var top := BOARD.position + Vector2(INSIDE, 20.0 + i * 31.0)
		var a := Ui.make_label(self, Ui.SMALL, Ui.CREAM)
		a.position = top
		var b := Ui.make_label(self, Ui.SMALL, Ui.MUTED)
		b.position = top + Vector2(0.0, 12.0)
		board_rows.append([a, b])
	next_box = _box(NEXT, NEXT_BACK, Ui.GOLD)
	next_head = Ui.make_label(self, Ui.SMALL, Ui.MUTED)
	next_head.text = NEXT_WORD
	next_head.position = NEXT.position + Vector2(INSIDE, 6.0)
	next_first = Ui.make_label(self, Ui.BIG, Ui.GOLD)
	next_first.position = NEXT.position + Vector2(40.0, 5.0)
	next_second = Ui.make_label(self, Ui.SMALL, Ui.CREAM)
	next_second.position = NEXT.position + Vector2(40.0, 24.0)
	for i in 4:
		buttons.append(Ui.make_button(self, Frame.right_button(i), ""))
	hint = Ui.frame_hint(self)
	visible = false


func frame(delta: float) -> void:
	var r = ui.result
	r.frame(delta)
	visible = ui.resulting and ui.front_screen() == "result"
	if not visible:
		return
	if not is_same(_filled, r.info):
		_filled = r.info
		_fill(r.info)
	for i in buttons.size():
		var b: PanelContainer = buttons[i]
		b.visible = i < r.acts.size()
		if not b.visible:
			continue
		var at: Rect2 = r.rect(i)
		b.position = at.position
		b.size = at.size
		(b.get_child(0) as Label).text = WORDS[r.acts[i]]
		Ui.style_button(b, r.focus == i and not ui.touch, r.listening())
	hint.text = TOUCH if ui.touch else keys(r.info)


## How the run ended, as the screen's title: an ending's (Ui.ENDINGS), or the win's for a won run left from its box.
static func title_of(phase: String) -> String:
	return Ui.ENDINGS.get(phase, Ui.WIN_TITLE)


## The line of keys for what the screen offers.
static func keys(info: Dictionary) -> String:
	if info.get("chests", 0) > 0:
		return KEYS_CHESTS
	return KEYS + (KEYS_MAP if info.get("maps", false) else "")


## The run in one line: where (and at which mastery), who, the night it ended on, the score.
static func line_of(info: Dictionary) -> String:
	var where: String = Ui.place_name(info.region if info.region != "" else "endless")
	if info.get("mastery", 0) > 0:
		where += Ui.MASTERY_AFTER % info.mastery
	return where + Ui.HINT_GAP + LINE % [Config.CHARACTERS[info.character].name, info.night, info.score]


## Where the run landed among the best, "" when it missed the list.
static func mark_of(info: Dictionary) -> String:
	return RECORD if info.place == 1 else (PLACE % info.place if info.place > 1 else "")


## What the run opened (a keeper, the long night), else that it was won before it ended; "" for neither.
static func second_of(info: Dictionary, goal: int) -> String:
	var opened: Array = info.get("opened", []).map(func(id): return Ui.LONG_NAME if id == Records.LONG else Config.CHARACTERS[id].name)
	if not opened.is_empty():
		return Ui.OPENED % ", ".join(opened)
	return WON_RUN % goal if info.get("won_run", false) and info.phase != "won" else ""


## The shards the run earned by what gave them: "밤 25 · 점수 30 · 보스 10", on a second line from the part that would
## pass width.
static func parts_of(award: Dictionary, width := INF) -> String:
	var out := ["밤 %d" % award.get("nights", 0), "점수 %d" % award.get("score", 0)]
	if award.get("bosses", 0) > 0:
		out.append("보스 %d" % award.bosses)
	if award.get("clear", 0) > 0:
		out.append("여정 완료 %d" % award.clear)
	if award.get("mastery", 0) > 0:
		out.append(Ui.MASTERY % award.mastery)
	if award.get("camp", 0) > 0:
		out.append("%s %d" % [Config.CAMP.gleaning.name, award.camp])
	var font: Font = Ui.font(Ui.SMALL)
	var lines := [""]
	for part in out:
		var longer: String = part if lines[-1] == "" else lines[-1] + Ui.HINT_GAP + part
		if lines[-1] != "" and font != null and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.SMALL).x > width:
			lines.append(part)
		else:
			lines[-1] = longer
	return "\n".join(lines)


func _fill(info: Dictionary) -> void:
	var w = ui.result_world
	title.text = title_of(info.phase)
	title.add_theme_color_override("font_color", TITLE_COLOURS[info.phase])
	counter.text = Ui.SHARDS % [Ui.SHARD_WORD, info.shards]
	line.text = line_of(info)
	line.position = Vector2(Frame.LEFT, LINE_TOP)
	mark.text = mark_of(info)
	mark.position = Vector2(Frame.LEFT + _wide(line) + 8.0, LINE_TOP)
	seed_label.text = "" # the seed is not shown to players
	second.text = second_of(info, w.goal if w != null else Config.GOAL.night)
	second.add_theme_color_override("font_color", Ui.FRESH if not info.get("opened", []).is_empty() else Ui.GOLD)
	var at := RUN.position + Vector2(INSIDE, 4.0)
	var held: Array = Painter.held(w) if w != null else []
	picks_head.text = PICKS if not held.is_empty() else NO_PICKS
	picks_head.position = at
	at.y += 13.0
	while icons.size() < held.size():
		icons.append(_icon())
	var sorted := []
	for side in Looks.SIDES:
		sorted.append_array(held.filter(func(id): return Looks.side(id) == side))
	var small: bool = sorted.size() > ICONS_WIDE * 2 # more than two lines' worth: at their own size, as many a line as fit
	var step := (ICON / 2.0 if small else ICON) + ICON_GAP
	var wide := floori((RUN.size.x - 2.0 * INSIDE + ICON_GAP) / step) if small else ICONS_WIDE
	for i in icons.size():
		var icon: TextureRect = icons[i]
		icon.visible = i < sorted.size()
		if not icon.visible:
			continue
		icon.texture = ui.painter.icon(sorted[i], true, info.character)
		icon.size = Vector2.ONE * (ICON / 2.0 if small else ICON)
		icon.position = at + Vector2((i % wide) * step, (i / wide) * step)
	if not sorted.is_empty():
		at.y += ceili(sorted.size() / float(wide)) * step
	var award: Dictionary = info.get("award", {})
	earned.text = EARNED % [Ui.SHARD_WORD, award.get("total", 0)]
	earned.position = at
	at.y += 14.0
	parts.text = parts_of(award, RUN.size.x - 2.0 * INSIDE)
	parts.position = at
	at.y += 13.0 * (parts.text.count("\n") + 1) + 1.0
	var taken: Array = info.get("taken", [])
	var waiting: int = info.get("chests", 0)
	chest_head.visible = waiting > 0 or not taken.is_empty()
	chest_head.text = CHESTS_WAIT % waiting if waiting > 0 else CHEST_WORD
	chest_head.position = at + Vector2(0.0, roundf((CHEST_TALL - 12.0) / 2.0))
	var x := at.x + _wide(chest_head) + 6.0
	var names_wide := 0.0
	for id in taken:
		names_wide += Ui.font(Ui.SMALL).get_string_size(Config.GEAR[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.SMALL).x + CHEST_ICON * 2.0 + 2.0 + 6.0
	var big: bool = x + names_wide <= RUN.end.x - INSIDE # room for the icons at twice their size, as in the equipment's rows
	for i in chest_icons.size():
		var shown: bool = waiting == 0 and i < taken.size()
		chest_icons[i].visible = shown
		chest_names[i].visible = shown
		if not shown:
			continue
		var tex: Texture2D = Sprites.alone("icon_" + taken[i])
		chest_icons[i].texture = tex
		chest_icons[i].size = tex.get_size() * (2.0 if big else 1.0)
		chest_icons[i].position = Vector2(x, at.y + roundf((CHEST_TALL - chest_icons[i].size.y) / 2.0))
		x += chest_icons[i].size.x + 2.0
		chest_names[i].text = Config.GEAR[taken[i]].name
		chest_names[i].add_theme_color_override("font_color", Ui.GOLD if info.get("new_gear", []).has(taken[i]) else Ui.CREAM)
		chest_names[i].position = Vector2(x, at.y + roundf((CHEST_TALL - 12.0) / 2.0))
		x += _wide(chest_names[i]) + 6.0
	var recs = ui.records
	board_box.visible = not recs.runs.is_empty()
	board_head.visible = board_box.visible
	for i in board_rows.size():
		var shown: bool = i < recs.runs.size()
		board_rows[i][0].visible = shown
		board_rows[i][1].visible = shown
		if not shown:
			continue
		var run: Dictionary = recs.runs[i]
		var now: bool = is_same(run, recs.latest)
		var how: String = Ui.BOARD_WON if run.get("won", false) else Ui.BOARD_LONG if run.get("mode", "") == "long" else ""
		board_rows[i][0].text = BOARD_ROW % [i + 1, run.score, how] + (BOARD_NOW if now else "")
		board_rows[i][0].add_theme_color_override("font_color", Ui.GOLD if now else Ui.CREAM)
		board_rows[i][1].text = BOARD_WHERE % [Ui.place_name(run.region if run.get("region", "") != "" else "endless"), Config.CHARACTERS[run.char].name, run.night]
	var steps: Array = Result.steps(info)
	next_box.visible = not steps.is_empty()
	next_head.visible = next_box.visible
	next_first.visible = next_box.visible
	next_second.visible = steps.size() > 1
	if not steps.is_empty():
		next_first.text = steps[0]
	if steps.size() > 1:
		next_second.text = steps[1]


static func _wide(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x


func _box(r: Rect2, fill: Color, edge: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = r.position
	p.size = r.size
	p.custom_minimum_size = r.size
	add_child(p)
	return p


func _icon() -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	return icon
