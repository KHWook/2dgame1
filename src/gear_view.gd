## What the equipment screen (src/gear_screen.gd), the chests (src/chest_screen.gd) and the camp's way to the
## equipment (src/camp.gd's GEAR) look like: src/ui.gd makes one of these over everything it draws and calls frame()
## every frame. It reads the screens' states and the store (src/meta.gd) and changes neither. Words are Labels (C1),
## in src/ui.gd's palette and pixel fonts; both screens are laid out in the frame every menu screen has
## (src/frame.gd), with src/ui.gd's buttons and tabs.
## The words (docs/DECISIONS.md, the wording table): an item is worn ("착용") whatever its slot; raising it is
## "강화" and its level "+N", the only place either word is used; a second one of an item is "여분".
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
const Frame := preload("res://src/frame.gd")

const TITLE := "장비"
const KEYS := "↑ ↓ ← → 고르기 · Enter 착용 · → 강화 · Esc 돌아가기"
const TOUCH := "눌러서 고르기 · 한 번 더 눌러 착용"
const WORN := "착용"
const NOTHING := "없음"
const NOTHING_TEXT := "이 칸을 비움"
const NOT_OWNED := "아직 없음"
const FROM_CHESTS := "얻는 곳: 보스와 여정 완료의 상자"
const FROM_REGION := "얻는 곳: %s 첫 완료 상자, 그 밖의 상자"
const FACTS := "%s · %s"
const LEVEL := "+%d"
const SPARE := " · 여분 %d"
const SPECIAL := "+%d 특별: %s" # an item's special, awake from that raise on (gold) or still asleep (muted)
const STARTER_FACTS := "처음부터 가진 것"
const RAISE := "강화 %s" # the raise button: the level it raises to
const RAISE_WORD := "강화" # and when there is none to raise to: the button is faint, RAISE_COST's place says why
const RAISE_COST := "%s %d\n여분 %d/%d" # left of the button: the shards and the spares the raise takes (and has)
const RAISE_MOST := "최대 강화"
const RAISE_NONE := "강화 없음"
const RAISE_NOT_OWNED := "아직 없음"
const UP := "▲ "
const DOWN := "▼ "
const NOTE_TIME := 1.6
const PUT_ON := "%s 착용"
const TOOK_OFF := "착용 해제"
const ALREADY := "이미 착용한 무기"
const NOT_YET := "아직 없는 장비"
const RAISED := "%s +%d!"
const AT_MOST := Ui.AT_MOST
const SPARE_WORD := "여분"
const RARITY_COLOUR := [Color.WHITE, Ui.CARD_TEXT, Color("#86b6f2"), Color("#e2a3ff")]
const LOCKED := Color(0.45, 0.45, 0.5, 1.0)
## The chests
const CHEST_TITLE := "상자를 하나 고르세요"
const CHEST_COUNT := " (%d/%d)"
const CHEST_BOSS := "보스의 상자"
const CHEST_CLEAR := "%s 완료 상자"
const CHEST_FIRST := "첫 완료: %s 포함"
const CHEST_NEW := "새 장비!"
const CHEST_COPY := "여분 +1"
const CHEST_KEYS := "← → 고르기 · Enter 가지기"
const CHEST_TOUCH := "눌러서 고르기 · 한 번 더 눌러 가지기"
const CHEST_TAKE := "가지기"
const CHEST_ICON := 3.0 # the item in a chest, this many times its size: the prize, in its well
const CHEST_WELL := Color(0.09, 0.07, 0.12, 1.0) # the well a chest's pictures stand in
const CHEST_WELL_TALL := 40.0 # its inside holds an 11x11 icon at CHEST_ICON
const PANEL_MARGIN := 6.0
const PANEL_TEXT := GearScreen.PANEL.size.x - 2.0 * PANEL_MARGIN
const CHEST_TEXT := ChestScreen.CARD.x - 12.0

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
var p_cost: Label # left of the raise button: what the raise takes, or why there is none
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
	screen_box = Ui.frame_ground(self)
	title = Ui.frame_title(self, TITLE)
	shards = Ui.frame_counter(self)
	for i in GearScreen.characters().size():
		who_tabs.append(Ui.make_button(self, GearScreen.who_rect(i), Config.CHARACTERS[GearScreen.characters()[i]].name, true))
	for i in GearScreen.slots().size():
		slot_tabs.append(Ui.make_button(self, GearScreen.slot_rect(i), Config.GEAR_SLOTS[GearScreen.slots()[i]], true))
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
	raise_button = Ui.make_button(self, GearScreen.RAISE, "")
	p_cost = _label(self, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	p_cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p_cost.position = Vector2(GearScreen.PANEL.position.x + PANEL_MARGIN, GearScreen.RAISE.position.y)
	p_cost.size = Vector2(GearScreen.RAISE.position.x - 6.0 - p_cost.position.x, GearScreen.RAISE.size.y)
	back = Ui.make_button(self, GearScreen.BACK, Ui.BACK_WORD)
	hint = Ui.frame_hint(self)
	note = Ui.frame_hint(self, Ui.GOLD) # in the hint's place while it shows
	camp_button = Ui.make_button(self, Camp.GEAR, Ui.NAV % TITLE)
	_chest_build()
	_show_screen(false)
	_show_chests(false)


func _chest_build() -> void:
	chest_box = Ui.frame_ground(self)
	chest_title = Ui.frame_title(self, CHEST_TITLE)
	chest_sub = _label(self, Ui.SMALL, Ui.GOLD) # on the frame's line of tabs: which chest this is
	chest_sub.position = Vector2(Frame.LEFT, Frame.TABS_TOP + 6.0)
	for i in Config.GEAR_CHESTS.size:
		var r := ChestScreen.rect(i)
		var frame := _panel(Ui.CARD_BACK, 6.0)
		(frame.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.CARD_EDGE
		frame.position = r.position
		frame.size = r.size
		frame.custom_minimum_size = r.size
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		frame.add_child(col)
		var well := PanelContainer.new() # the prize: the chest and, big, what is in it
		var well_style := StyleBoxFlat.new()
		well_style.bg_color = CHEST_WELL
		well_style.set_corner_radius_all(2)
		well_style.set_content_margin_all(2.0)
		well.add_theme_stylebox_override("panel", well_style)
		well.custom_minimum_size = Vector2(0.0, CHEST_WELL_TALL)
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(well)
		var pics := HBoxContainer.new()
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		pics.add_theme_constant_override("separation", 10)
		well.add_child(pics)
		var chest := _icon(pics)
		chest.texture = Sprites.alone("chest")
		chest.custom_minimum_size = chest.texture.get_size() * 2.0
		var icon := _icon(pics)
		var name := _label(col, Ui.BIG, Ui.WARM, HORIZONTAL_ALIGNMENT_CENTER)
		var facts := _label(col, Ui.SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		var rule := ColorRect.new() # between what it is and what it does
		rule.color = Ui.PANEL_EDGE
		rule.custom_minimum_size = Vector2(0.0, 1.0)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(rule)
		var up := _label(col, Ui.SMALL, Ui.FRESH)
		var down := _label(col, Ui.SMALL, Ui.RED)
		var special := _label(col, Ui.SMALL, Ui.MUTED)
		var news := _label(col, Ui.SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER) # along the card's foot: new, or one more spare
		news.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		chest_cards.append({ "special": special, "frame": frame, "style": frame.get_theme_stylebox("panel"), "chest": chest, "icon": icon, "name": name,
			"facts": facts, "news": news, "up": up, "down": down, "focus": 0.0 })
	chest_take = Ui.make_button(self, ChestScreen.TAKE, CHEST_TAKE)
	chest_hint = Ui.frame_hint(self)


func _show_screen(on: bool) -> void:
	for n in [screen_box, title, shards, panel, raise_button, p_cost, back, hint, note] + who_tabs + slot_tabs:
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
		Ui.style_button(camp_button, ui.camp.on_gear, ui.camp.listening())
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
	shards.text = Ui.SHARDS % [Ui.SHARD_WORD, store.shards]
	hint.text = TOUCH if ui.touch else KEYS
	if note_age >= 0.0:
		note_age += delta
		note.modulate.a = clampf((NOTE_TIME - note_age) / Ui.FADE, 0.0, 1.0)
		if note_age >= NOTE_TIME:
			note_age = -1.0
	note.visible = note_age >= 0.0
	hint.visible = note_age < 0.0
	for i in who_tabs.size():
		Ui.style_tab(who_tabs[i], g.who == i, g.zone == "who" and g.who == i, g.listening())
	for i in slot_tabs.size():
		Ui.style_tab(slot_tabs[i], g.slot == i, g.zone == "slot" and g.slot == i, g.listening())
	var ids: Array = g.rows()
	for i in rows.size():
		var r: Dictionary = rows[i]
		r.frame.visible = i < ids.size()
		if i >= ids.size():
			continue
		fill_row(r, ids[i], who, g.slot_id(), store)
		r.focus = move_toward(r.focus, 1.0 if g.row == i else 0.0, delta * Ui.FOCUS_RATE)
		var on: bool = g.row == i and g.zone == "row" # the keys are on this row: gold; the row the panel shows, while they are elsewhere, is only lit
		Ui.style_focus(r.style, r.focus if on else 0.0)
		r.frame.modulate = Color.WHITE if g.row == i else Color(0.85, 0.85, 0.85, 1.0)
	fill_panel(g.item(), g.slot_id(), store)
	Ui.style_button(raise_button, g.zone == "raise", g.listening() and can_raise(g.item(), store))
	Ui.style_button(back, g.zone == "back", g.listening())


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
		raise_button.get_child(0).text = RAISE_WORD
		p_cost.text = ""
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
	p_special.text = "" if special == "" else _wrap(SPECIAL % [Config.GEAR_RAISE.special, special], w)
	p_special.add_theme_color_override("font_color", Ui.GOLD if Gear.special(n) and store.owns(id) else Ui.MUTED)
	p_from.text = "" if store.owns(id) else _wrap(from_text(id), w)
	raise_button.get_child(0).text = raise_text(id, store)
	p_cost.text = cost_text(id, store)
	var costs: bool = store.owns(id) and not Gear.starter(id) and not store.raise_cost(id).is_empty() # there is a raise to pay for
	p_cost.add_theme_color_override("font_color", (Ui.GOLD if can_raise(id, store) else Ui.RED) if costs else Ui.MUTED)


static func from_text(id: String) -> String:
	var region: String = Config.GEAR[id].get("region", "")
	return FROM_REGION % Config.REGIONS[region].name if region != "" else FROM_CHESTS


## What the raise button says for an item: the level it raises to, or only the word when there is none.
static func raise_text(id: String, store) -> String:
	if id == "" or Gear.starter(id) or not store.owns(id) or store.raise_cost(id).is_empty():
		return RAISE_WORD
	return RAISE % (LEVEL % (store.gear_level(id) + 1))


## What stands left of the raise button: the shards and the spares the raise takes with the spares there are, or
## why the item cannot rise.
static func cost_text(id: String, store) -> String:
	if Gear.starter(id):
		return RAISE_NONE
	if not store.owns(id):
		return RAISE_NOT_OWNED
	var c: Dictionary = store.raise_cost(id)
	if c.is_empty():
		return RAISE_MOST
	return RAISE_COST % [Ui.SHARD_WORD, c.shards, store.copies(id), c.copies]


## Whether the raise button would raise the item now: owned, not at its most, and the shards and spares are there.
static func can_raise(id: String, store) -> bool:
	if id == "" or Gear.starter(id) or not store.owns(id):
		return false
	var c: Dictionary = store.raise_cost(id)
	return not c.is_empty() and store.shards >= c.shards and store.copies(id) >= c.copies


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
		chest_sub.text += Ui.HINT_GAP + CHEST_FIRST % Config.GEAR[c.items()[0]].name
	chest_hint.text = CHEST_TOUCH if ui.touch else CHEST_KEYS
	for i in chest_cards.size():
		var card: Dictionary = chest_cards[i]
		card.frame.visible = i < c.items().size()
		if i >= c.items().size():
			continue
		fill_chest(card, c.items()[i], store)
		card.focus = move_toward(card.focus, 1.0 if c.focus == i else 0.0, delta * Ui.FOCUS_RATE)
		Ui.style_focus(card.style, card.focus, 4.0) # the cards' own edge, as every card has: the rarity is the name's colour
		card.frame.modulate = Color.WHITE if card.focus > 0.5 else Color(0.85, 0.85, 0.85, 1.0)
	Ui.style_button(chest_take, false, c.listening())


## A chest's card: the item in it, its rarity and slot, whether it is new or a copy, its upside and downside at +0.
func fill_chest(card: Dictionary, id: String, store) -> void:
	var row: Dictionary = Config.GEAR[id]
	card.icon.texture = Sprites.alone("icon_" + id)
	card.icon.custom_minimum_size = card.icon.texture.get_size() * CHEST_ICON
	card.name.text = row.name
	card.name.add_theme_color_override("font_color", RARITY_COLOUR[row.rarity])
	card.facts.text = FACTS % [Config.GEAR_RARITY[row.rarity], Config.GEAR_SLOTS[row.slot]]
	card.news.text = CHEST_COPY if store.owns(id) else CHEST_NEW
	card.news.add_theme_color_override("font_color", Ui.GOLD if not store.owns(id) else Ui.MUTED)
	card.up.text = _wrap(UP + Gear.up_text(id, store.gear_level(id)), CHEST_TEXT)
	card.down.text = _wrap(DOWN + row.down, CHEST_TEXT)
	card.special.text = _wrap(SPECIAL % [Config.GEAR_RAISE.special, row.special], CHEST_TEXT)


func _wrap(words: String, width: float) -> String:
	return Ui.wrapped(Ui.font(Ui.SMALL), words, width)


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
