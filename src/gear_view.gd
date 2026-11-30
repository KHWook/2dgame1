## What the equipment screen (src/gear_screen.gd), the chests (src/chest_screen.gd) and the camp's way to the
## equipment (src/camp.gd's GEAR) look like: src/ui.gd makes one of these over everything it draws and calls frame()
## every frame. It reads the screens' states and the store (src/meta.gd) and changes neither. Words are Labels (C1),
## in src/ui.gd's palette and pixel fonts.
extends Control

const Ui := preload("res://src/ui.gd")
const Config := preload("res://src/sim/config.gd")
const Gear := preload("res://src/sim/gear.gd")
const GearScreen := preload("res://src/gear_screen.gd")
const ChestScreen := preload("res://src/chest_screen.gd")
const Camp := preload("res://src/camp.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const Looks := preload("res://src/art/looks.gd")

const TITLE := "장비"
const KEYS := "← → ↑ ↓ · Enter 입기 · → 강화 · Esc"
const TOUCH := "두 번 눌러 입기"
const WORN := "입음"
const NOTHING := "없음"
const NOTHING_TEXT := "아무것도 입지 않는다"
const NOT_OWNED := "아직 없다"
const FROM_CHESTS := "얻는 곳: 보스를 쓰러뜨리거나 여정을 완료하면 고르는 상자"
const FROM_REGION := "얻는 곳: %s 첫 완료 상자, 그 밖의 상자"
const FACTS := "%s · %s"
const LEVEL := "+%d"
const SPARE := " · 여분 %d"
const SPECIAL := "+%d: %s"
const SPECIAL_ASLEEP := "+%d에서: %s"
const STARTER_FACTS := "처음부터 가진 것 · 강화 없음"
const RAISE := "강화 %s · 조각 %d · 같은 것 %d/%d"
const RAISE_MOST := "최대 강화"
const RAISE_NONE := "강화할 수 없다"
const RAISE_NOT_OWNED := "아직 없다"
const UP := "▲ "
const DOWN := "▼ "
const NOTE_TIME := 1.6
const PUT_ON := "%s 입음"
const TOOK_OFF := "벗었다"
const ALREADY := "이미 쓰는 무기"
const NOT_YET := "아직 없는 장비"
const RAISED := "%s +%d!"
const AT_MOST := "이미 최대"
const SHORT_SHARDS := "불씨 조각이 모자라다"
const SHORT_COPIES := "같은 장비가 모자라다"
const CAMP_GEAR := "장비"
const RARITY_COLOUR := [Color.WHITE, Ui.CARD_TEXT, Color("#86b6f2"), Color("#e2a3ff")]
const LOCKED := Color(0.45, 0.45, 0.5, 1.0)
## The chests
const CHEST_TITLE := "상자를 하나 고르세요"
const CHEST_COUNT := " (%d/%d)"
const CHEST_BOSS := "보스를 쓰러뜨린 상자"
const CHEST_CLEAR := "%s 완료 상자"
const CHEST_FIRST := "첫 완료: %s%s 들어 있다"
const CHEST_NEW := "새 장비!"
const CHEST_COPY := "가진 것: 여분 +1"
const CHEST_KEYS := "← → 고르기 · Enter 가지기"
const CHEST_TOUCH := "눌러서 보고, 한 번 더 눌러 가지기"
const CHEST_TAKE := "가지기"
const PANEL_MARGIN := 6.0
const PANEL_TEXT := GearScreen.PANEL.size.x - 2.0 * PANEL_MARGIN
const CHEST_TEXT := ChestScreen.CARD.x - 10.0

var ui # src/ui.gd, which made this: its screens' states, the store, touch
var screen_box: PanelContainer
var title: Label
var shards: Label
var who_tabs: Array = []
var slot_tabs: Array = []
var rows: Array = [] # per row: { frame, style, icon, name, level, tag }
var panel: PanelContainer
var p_name: Label
var p_facts: Label
var p_up: Label
var p_down: Label
var p_special: Label
var p_from: Label
var raise_button: PanelContainer
var back: PanelContainer
var hint: Label
var note: Label
var note_age := -1.0
var camp_button: PanelContainer # the camp's way here (Camp.GEAR)
var chest_box: PanelContainer
var chest_title: Label
var chest_sub: Label
var chest_cards: Array = [] # per chest: { frame, style, chest, icon, name, facts, news, up, down, focus }
var chest_take: PanelContainer
var chest_hint: Label


func build(the_ui) -> void:
	ui = the_ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Painter.VIEW
	screen_box = _panel(Ui.PAUSE_PANEL, 0.0)
	screen_box.custom_minimum_size = Painter.VIEW
	title = _label(self, Ui.HUGE, Ui.WARM)
	title.text = TITLE
	title.position = Vector2(GearScreen.LEFT, 4.0)
	shards = _label(self, Ui.BIG, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	shards.size = Vector2(150.0, 14.0)
	shards.position = Vector2(GearScreen.PANEL.end.x - 150.0, 7.0)
	for i in GearScreen.characters().size():
		who_tabs.append(_button(GearScreen.who_rect(i), Config.CHARACTERS[GearScreen.characters()[i]].name, Ui.SMALL))
	for i in GearScreen.slots().size():
		slot_tabs.append(_button(GearScreen.slot_rect(i), Config.GEAR_SLOTS[GearScreen.slots()[i]], Ui.SMALL))
	for i in GearScreen.ROWS_MOST:
		rows.append(_row(GearScreen.row_rect(i)))
	panel = _panel(Ui.CARD_BACK, PANEL_MARGIN)
	panel.position = GearScreen.PANEL.position
	panel.size = GearScreen.PANEL.size
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	p_name = _label(col, Ui.BIG, Ui.WARM)
	p_facts = _label(col, Ui.SMALL, Ui.MUTED)
	p_up = _label(col, Ui.SMALL, Ui.FRESH)
	p_down = _label(col, Ui.SMALL, Ui.RED)
	p_special = _label(col, Ui.SMALL, Ui.GOLD)
	p_from = _label(col, Ui.SMALL, Ui.MUTED)
	raise_button = _button(GearScreen.RAISE, "", Ui.SMALL)
	back = _button(GearScreen.BACK, Ui.CAMP_BACK, Ui.BIG)
	hint = _label(self, Ui.SMALL, Ui.MUTED)
	hint.position = Vector2(GearScreen.BACK.end.x + 6.0, GearScreen.BACK.position.y + 6.0)
	note = _label(self, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	note.size = Vector2(GearScreen.PANEL.end.x - GearScreen.PANEL.position.x, 12.0)
	note.position = Vector2(GearScreen.PANEL.position.x, GearScreen.BACK.position.y + 6.0)
	camp_button = _button(Camp.GEAR, CAMP_GEAR, Ui.SMALL)
	_chest_build()
	_show_screen(false)
	_show_chests(false)


func _chest_build() -> void:
	chest_box = _panel(Ui.PAUSE_PANEL, 0.0)
	chest_box.custom_minimum_size = Painter.VIEW
	chest_title = _label(self, Ui.HUGE, Ui.WARM, HORIZONTAL_ALIGNMENT_CENTER)
	chest_title.position = Vector2(0.0, 4.0)
	chest_title.size = Vector2(Painter.VIEW.x, 16.0)
	chest_sub = _label(self, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	chest_sub.position = Vector2(0.0, 23.0)
	chest_sub.size = Vector2(Painter.VIEW.x, 12.0)
	for i in Config.GEAR_CHESTS.size:
		var r := ChestScreen.rect(i)
		var frame := _panel(Ui.CARD_BACK, 5.0)
		frame.position = r.position
		frame.size = r.size
		frame.custom_minimum_size = r.size
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		frame.add_child(col)
		var pics := HBoxContainer.new()
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		pics.add_theme_constant_override("separation", 6)
		col.add_child(pics)
		var chest := _icon(pics)
		chest.texture = Sprites.alone("chest")
		chest.custom_minimum_size = chest.texture.get_size() * 2.0
		var icon := _icon(pics)
		var name := _label(col, Ui.BIG, Ui.WARM, HORIZONTAL_ALIGNMENT_CENTER)
		var facts := _label(col, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		var news := _label(col, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		var up := _label(col, Ui.SMALL, Ui.FRESH)
		var down := _label(col, Ui.SMALL, Ui.RED)
		var special := _label(col, Ui.SMALL, Ui.MUTED)
		chest_cards.append({ "special": special, "frame": frame, "style": frame.get_theme_stylebox("panel"), "chest": chest, "icon": icon, "name": name,
			"facts": facts, "news": news, "up": up, "down": down, "focus": 0.0 })
	chest_take = _button(ChestScreen.TAKE, CHEST_TAKE, Ui.BIG)
	chest_hint = _label(self, Ui.SMALL, Ui.MUTED)
	chest_hint.position = Vector2(ChestScreen.TAKE.end.x + 8.0, ChestScreen.TAKE.position.y + 6.0)


func _show_screen(on: bool) -> void:
	for n in [screen_box, title, shards, panel, raise_button, back, hint, note] + who_tabs + slot_tabs:
		n.visible = on
	for r in rows:
		r.frame.visible = on
	if not on:
		note_age = -1.0


func _show_chests(on: bool) -> void:
	for n in [chest_box, chest_title, chest_sub, chest_take, chest_hint]:
		n.visible = on
	for c in chest_cards:
		c.frame.visible = on


## A word on how a wear or a raise went (main.gd calls it).
func told(words: String, good: bool) -> void:
	note_age = 0.0
	note.text = words
	note.add_theme_color_override("font_color", Ui.FRESH if good else Ui.RED)


func frame(delta: float) -> void:
	ui.gear.frame(delta)
	ui.chests.frame(delta)
	camp_button.visible = ui.camping
	if ui.camping:
		_focus(camp_button, ui.camp.on_gear, ui.camp.listening())
	_show_screen(ui.gearing)
	if ui.gearing:
		_screen_frame(delta)
	_show_chests(ui.chesting)
	if ui.chesting:
		_chest_frame(delta)


func _screen_frame(delta: float) -> void:
	var g = ui.gear
	var store = ui.meta
	var who: String = g.who_id()
	shards.text = "%s %d" % [Ui.SHARD_WORD, store.shards]
	hint.text = TOUCH if ui.touch else KEYS
	if note_age >= 0.0:
		note_age += delta
		note.modulate.a = clampf((NOTE_TIME - note_age) / Ui.FADE, 0.0, 1.0)
		if note_age >= NOTE_TIME:
			note_age = -1.0
	note.visible = note_age >= 0.0
	hint.visible = note_age < 0.0
	for i in who_tabs.size():
		_front(who_tabs[i], g.who == i, g.zone == "who" and g.who == i)
	for i in slot_tabs.size():
		_front(slot_tabs[i], g.slot == i, g.zone == "slot" and g.slot == i)
		slot_tabs[i].get_child(0).text = Config.GEAR_SLOTS[GearScreen.slots()[i]]
	var ids: Array = g.rows()
	for i in rows.size():
		var r: Dictionary = rows[i]
		r.frame.visible = i < ids.size()
		if i >= ids.size():
			continue
		fill_row(r, ids[i], who, g.slot_id(), store)
		r.focus = move_toward(r.focus, 1.0 if g.row == i else 0.0, delta * Ui.FOCUS_RATE)
		var on: bool = g.row == i and g.zone == "row"
		var style: StyleBoxFlat = r.style
		style.border_color = Ui.CARD_EDGE.lerp(Ui.GOLD, r.focus)
		style.set_border_width_all(2 if on else 1)
		style.shadow_color = Color(Ui.GOLD, 0.45 * (r.focus if on else 0.0))
		style.shadow_size = 3 if on else 0
	fill_panel(g.item(), g.slot_id(), store)
	_focus(raise_button, g.zone == "raise", g.listening())
	_focus(back, g.zone == "back", g.listening())


## A row of the equipment screen: an item's icon, name, level and whether who wears it (or nothing, for "").
func fill_row(r: Dictionary, id: String, who: String, slot: String, store) -> void:
	var owned: bool = id == "" or store.owns(id)
	r.icon.texture = Sprites.alone(icon_of(id, slot))
	r.icon.custom_minimum_size = r.icon.texture.get_size() * 2.0
	r.icon.modulate = Color.WHITE if owned else LOCKED
	r.name.text = NOTHING if id == "" else Config.GEAR[id].name
	r.name.add_theme_color_override("font_color", (RARITY_COLOUR[Config.GEAR[id].rarity] if id != "" else Ui.CARD_TEXT) if owned else LOCKED)
	r.level.text = LEVEL % store.gear_level(id) if id != "" and store.gear.has(id) else ""
	r.tag.text = WORN if store.wearing(who, slot) == id else ("" if owned else NOT_OWNED)
	r.tag.add_theme_color_override("font_color", Ui.GOLD if owned else Ui.MUTED)


## The panel: what the item in focus is and does, at its level (an item not owned: at +0), and its raise button.
func fill_panel(id: String, slot: String, store) -> void:
	var w := PANEL_TEXT
	if id == "":
		p_name.text = NOTHING
		p_facts.text = Config.GEAR_SLOTS[slot]
		p_up.text = _wrap(NOTHING_TEXT, w)
		for l in [p_down, p_special, p_from]:
			l.text = ""
		raise_button.get_child(0).text = RAISE_NONE
		return
	var row: Dictionary = Config.GEAR[id]
	var n: int = store.gear_level(id)
	p_name.text = row.name
	p_name.add_theme_color_override("font_color", RARITY_COLOUR[row.rarity])
	if Gear.starter(id):
		p_facts.text = STARTER_FACTS
	else:
		p_facts.text = FACTS % [Config.GEAR_RARITY[row.rarity], Config.GEAR_SLOTS[slot]] + ("  " + (LEVEL % n) + SPARE % store.copies(id) if store.owns(id) else "")
	p_up.text = _wrap(UP + Gear.up_text(id, n), w)
	p_down.text = _wrap(DOWN + row.down, w) if not Gear.starter(id) else ""
	var special: String = row.get("special", "")
	p_special.text = "" if special == "" else _wrap((SPECIAL if Gear.special(n) and store.owns(id) else SPECIAL_ASLEEP) % [Config.GEAR_RAISE.special, special], w)
	p_special.add_theme_color_override("font_color", Ui.GOLD if Gear.special(n) and store.owns(id) else Ui.MUTED)
	p_from.text = "" if store.owns(id) else _wrap(from_text(id), w)
	raise_button.get_child(0).text = raise_text(id, store)


static func from_text(id: String) -> String:
	var region: String = Config.GEAR[id].get("region", "")
	return FROM_REGION % Config.REGIONS[region].name if region != "" else FROM_CHESTS


## What the raise button says for an item: its cost and the copies it has, or why it cannot rise.
static func raise_text(id: String, store) -> String:
	if Gear.starter(id):
		return RAISE_NONE
	if not store.owns(id):
		return RAISE_NOT_OWNED
	var c: Dictionary = store.raise_cost(id)
	if c.is_empty():
		return RAISE_MOST
	return RAISE % [LEVEL % (store.gear_level(id) + 1), c.shards, store.copies(id), c.copies]


## The icon of an item, or of a slot left empty.
static func icon_of(id: String, slot: String) -> String:
	return "icon_gear_none_" + slot if id == "" else "icon_" + id


func _chest_frame(delta: float) -> void:
	var c = ui.chests
	var store = ui.meta
	chest_title.text = CHEST_TITLE + (CHEST_COUNT % [c.number, c.count] if c.count > 1 else "")
	var region_name: String = Config.REGIONS.get(ui.chest_region, {}).get("name", "")
	chest_sub.text = (CHEST_CLEAR % region_name) if c.offer.get("clear", false) else CHEST_BOSS
	if c.offer.get("first", false) and not c.items().is_empty():
		var first_name: String = Config.GEAR[c.items()[0]].name
		chest_sub.text += " · " + CHEST_FIRST % [first_name, Looks.particle(first_name, "가")]
	chest_hint.text = CHEST_TOUCH if ui.touch else CHEST_KEYS
	for i in chest_cards.size():
		var card: Dictionary = chest_cards[i]
		card.frame.visible = i < c.items().size()
		if i >= c.items().size():
			continue
		fill_chest(card, c.items()[i], store)
		card.focus = move_toward(card.focus, 1.0 if c.focus == i else 0.0, delta * Ui.FOCUS_RATE)
		var style: StyleBoxFlat = card.style
		var edge: Color = RARITY_COLOUR[Config.GEAR[c.items()[i]].rarity]
		style.border_color = edge.lerp(Ui.GOLD, card.focus)
		style.set_border_width_all(2 if card.focus > 0.5 else 1)
		style.shadow_color = Color(Ui.GOLD, 0.45 * card.focus)
		style.shadow_size = int(round(4.0 * card.focus))
		card.frame.modulate = Color.WHITE if card.focus > 0.5 else Color(0.82, 0.82, 0.82, 1.0)
	_focus(chest_take, true, c.listening())


## A chest's card: the item in it, its rarity and slot, whether it is new or a copy, its upside and downside at +0.
func fill_chest(card: Dictionary, id: String, store) -> void:
	var row: Dictionary = Config.GEAR[id]
	card.icon.texture = Sprites.alone("icon_" + id)
	card.icon.custom_minimum_size = card.icon.texture.get_size() * 2.0
	card.name.text = row.name
	card.name.add_theme_color_override("font_color", RARITY_COLOUR[row.rarity])
	card.facts.text = FACTS % [Config.GEAR_RARITY[row.rarity], Config.GEAR_SLOTS[row.slot]]
	card.news.text = CHEST_COPY if store.owns(id) else CHEST_NEW
	card.news.add_theme_color_override("font_color", Ui.GOLD if not store.owns(id) else Ui.CARD_TEXT)
	card.up.text = _wrap(UP + Gear.up_text(id, store.gear_level(id)), CHEST_TEXT)
	card.down.text = _wrap(DOWN + row.down, CHEST_TEXT)
	card.special.text = _wrap(SPECIAL_ASLEEP % [Config.GEAR_RAISE.special, row.special], CHEST_TEXT)


func _wrap(words: String, width: float) -> String:
	return Ui.wrapped(Ui.font(Ui.SMALL), words, width)


func _front(b: PanelContainer, front: bool, focused: bool) -> void:
	var style: StyleBoxFlat = b.get_theme_stylebox("panel")
	style.border_color = Ui.GOLD if front else Ui.CARD_EDGE
	style.set_border_width_all(2 if front else 1)
	style.shadow_color = Color(Ui.GOLD, 0.45 if focused else 0.0)
	style.shadow_size = 3 if focused else 0
	b.get_child(0).add_theme_color_override("font_color", Ui.GOLD if front else Ui.MUTED)
	b.modulate.a = 1.0 if ui.gear.listening() else Ui.GUIDE_WAITING


func _focus(b: PanelContainer, focused: bool, listening: bool) -> void:
	var style: StyleBoxFlat = b.get_theme_stylebox("panel")
	style.border_color = Ui.GOLD if focused else Ui.CARD_EDGE
	style.set_border_width_all(2 if focused else 1)
	b.modulate.a = 1.0 if listening else Ui.GUIDE_WAITING


func _row(r: Rect2) -> Dictionary:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Ui.CARD_BACK
	style.border_color = Ui.CARD_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 3.0
	style.content_margin_right = 4.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	frame.add_theme_stylebox_override("panel", style)
	frame.position = r.position
	frame.size = r.size
	frame.custom_minimum_size = r.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	frame.add_child(line)
	var icon := _icon(line)
	var name := _label(line, Ui.SMALL, Ui.WARM)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var level := _label(line, Ui.SMALL, Ui.GOLD)
	level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tag := _label(line, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return { "frame": frame, "style": style, "icon": icon, "name": name, "level": level, "tag": tag, "focus": 0.0 }


func _button(r: Rect2, words: String, font_size: int) -> PanelContainer:
	var b := _panel(Ui.CARD_BACK, 2.0)
	(b.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.CARD_EDGE
	var l := _label(b, font_size, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = words
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	return b


func _label(parent: Node, font_size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	var f := Ui.font(font_size)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Ui.INK)
	l.add_theme_constant_override("outline_size", Ui.OUTLINE_SIZE)
	l.add_theme_constant_override("line_spacing", Ui.LINE_SPACING)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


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
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = Ui.PANEL_EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p
