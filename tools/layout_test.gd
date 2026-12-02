## The real Ui laid out (as tools/gear_test.gd's _words does): nothing on the screen covers anything else.
## - The map: the lines about a place stay left of the mastery buttons and the go button, and the panel holds them.
## - The HUD along the top (its three panels, the night lord's name, bar and hp, the line naming what was taken) and
##   along the bottom (every boss's bar, name and hp, stacked as many as come; the line for what is on its way; the
##   first-sight hint), with the touch buttons on a phone: no two overlap, for every boss, the longest name, every
##   toast (each upgrade at each level for each keeper, each filler, said as on the finale's night too) and every
##   hint. The finale's clock says LORD_GOAL inside the clock's panel.
## - The screens (Ui.front_screen): the one in front alone is drawn; the HUD, the offer, an ending and the pause under
##   it are hidden, and the field is dimmed at one strength.
## - An ending's ways on: the camp and the map beside the two again buttons, all thumb-sized, apart and in the box,
##   each handed to the touch controls.
## - The frame (src/frame.gd): every menu screen (the map, the camp, the equipment, the chests, the leaderboard, the
##   choosing screen) has its title, its counter, its way back and its line of keys in the frame's places, in one
##   look; the ways on are the frame's buttons from the right; every button's words are in one style and name no
##   key; the tab in front and the thing in focus are marked differently.
## The view is the same 480x270 at every scale (desktop's whole-pixel one, a phone's: Touch.stretch_for), so these
## hold at all of them.
extends RefCounted

const Ui := preload("res://src/ui.gd")
const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Painter := preload("res://src/art/painter.gd")
const BossPainter := preload("res://src/art/boss_painter.gd")
const Touch := preload("res://src/touch.gd")
const Journey := preload("res://src/journey.gd")
const Records := preload("res://src/records.gd")
const Meta := preload("res://src/meta.gd")
const Looks := preload("res://src/art/looks.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Realm := preload("res://src/sim/realm.gd")
const Climb := preload("res://src/sim/climb.gd")
const ClimbGuide := preload("res://src/art/climb_guide.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Main := preload("res://src/main.gd")
const Frame := preload("res://src/frame.gd")
const Camp := preload("res://src/camp.gd")
const Chooser := preload("res://src/chooser.gd")
const GearScreen := preload("res://src/gear_screen.gd")
const ChestScreen := preload("res://src/chest_screen.gd")
const BoardScreen := preload("res://src/board_screen.gd")

const RECORDS := "user://layout_test_records.json"
const META := "user://layout_test_meta.json"
const VIEW := Rect2(Vector2.ZERO, Config.VIEW)


static func run() -> Array:
	var out := []
	DirAccess.remove_absolute(RECORDS)
	DirAccess.remove_absolute(META)
	var records = Records.new(RECORDS)
	records.saves = false
	var store = Meta.new(META)
	store.saves = false
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var w = World.new(1, "knight", "forest")
	ui.setup(Painter.new(1), records, Node2D.new(), 0, w)
	ui.meta = store
	out.append_array(_map(ui, w))
	out.append_array(_hud(ui))
	out.append_array(_screens(ui))
	out.append_array(_frame(ui))
	out.append_array(_hints_once(ui))
	out.append_array(_climb_words(ui))
	out.append_array(_flow())
	ui.free()
	return out


## Where a label's words are on the screen: as wide as its widest line, placed by its alignment.
static func text_rect(l: Label) -> Rect2:
	var f: Font = l.get_theme_font("font")
	var size: int = l.get_theme_font_size("font_size")
	var widest := 0.0
	for line in l.text.split("\n"):
		widest = maxf(widest, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var r := l.get_global_rect()
	var x := r.position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (r.size.x - widest) / 2.0
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += r.size.x - widest
	return Rect2(x, r.position.y, widest, r.size.y)


static func _settle(node: Node) -> void:
	if node is Container:
		node.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in node.get_children():
		_settle(c)


## Every pair of named rects that overlap, as messages.
static func overlaps(what: String, rects: Array) -> Array:
	var out := []
	for i in rects.size():
		if not VIEW.encloses(rects[i][1]):
			out.append("%s: %s is off the screen: %s" % [what, rects[i][0], rects[i][1]])
		for j in range(i + 1, rects.size()):
			if rects[i][1].intersects(rects[j][1]):
				out.append("%s: %s %s and %s %s overlap" % [what, rects[i][0], rects[i][1], rects[j][0], rects[j][1]])
	return out


## A touch button's drawn rect: its sprite round its middle.
static func _button(name: String, at: Vector2) -> Rect2:
	var size: Vector2 = Sprites.texture(name).get_size()
	return Rect2(at - size / 2.0, size)


## The map's info panel for every place, open or locked, at every mastery state, its endless open or not: its lines
## left of the mastery buttons, the go button and the endless button (and the endless button's line above it), the
## panel big enough for them, the endless button's words in it and its line within its width.
static func _map(ui, w) -> Array:
	var out := []
	ui.mapping = true
	var ids: Array = Journey.ids()
	for id in ids:
		var states: int = Config.MASTERY.most + 1
		for case in 4 * states: # locked or not, every mastery level, the endless open or not
			var locked: bool = case >= 2 * states
			var most: int = (case / 2) % states
			var forever: bool = case % 2 == 1
			var closed := { id: true } if locked else {}
			var chosen := {}
			var mosts := {}
			for r in Config.REGIONS:
				chosen[r] = most
				mosts[r] = most
			ui.journey.show(id, closed, chosen, mosts, { id: true } if forever else {})
			ui.journey.quiet = 0.0 # listening: a faint button is faint for what it is, not for the wait
			ui.frame(w, 0.1)
			_settle(ui.map_info)
			var what := "map %s%s, mastery %d%s" % [id, " locked" if locked else "", most, ", endless open" if forever else ""]
			var region: bool = Config.REGIONS.has(id)
			if ui.map_endless.visible != region or ui.map_endless_note.visible != region:
				out.append("%s: the endless button shows on the camp, or not on a region" % what)
			if region:
				var need_e: Vector2 = ui.map_endless.get_combined_minimum_size()
				if need_e.x > Journey.ENDLESS_GO.size.x or need_e.y > Journey.ENDLESS_GO.size.y:
					out.append("%s: the endless button needs %s of %s" % [what, need_e, Journey.ENDLESS_GO.size])
				var note_w: float = text_rect(ui.map_endless_note).size.x
				if note_w > Journey.ENDLESS_GO.size.x or (not forever and ui.map_endless_note.text != Ui.MAP_ENDLESS_SHUT):
					out.append("%s: the endless button's line is wider than it (%s), or a locked one does not say why: \"%s\"" % [what, note_w, ui.map_endless_note.text])
				if is_equal_approx(ui.map_endless.modulate.a, 1.0) != forever:
					out.append("%s: the endless button is faint when open, or not faint when locked" % what)
			var need: Vector2 = ui.map_info.get_combined_minimum_size()
			if need.x > Ui.MAP_INFO.size.x or need.y > Ui.MAP_INFO.size.y:
				out.append("%s: the info panel needs %s of %s" % [what, need, Ui.MAP_INFO.size])
			var buttons := [["go", Journey.GO]]
			if region:
				buttons += [["endless", Journey.ENDLESS_GO], ["endless line", text_rect(ui.map_endless_note) if ui.map_endless_note.text != "" else Rect2()]]
			if ui.map_less.visible:
				buttons += [["less", Journey.LESS], ["more", Journey.MORE], ["mastery", text_rect(ui.map_mastery)]]
			for l in [ui.map_info_name, ui.map_info_facts, ui.map_info_text, ui.map_info_best, ui.map_info_note]:
				if l.text == "":
					continue
				var r := text_rect(l)
				for b in buttons:
					if r.intersects(b[1].grow(2.0)):
						out.append("%s: the line \"%s\" runs under the %s button" % [what, l.text.replace("\n", " "), b[0]])
	ui.mapping = false
	return out


## The finale's night: the night lord in, the torch swallowed, the widest left panel this night can have (the
## longest fuel words, the most tiles: the camp's room and every torch upgrade that takes no slot).
static func _finale_world():
	var w = World.new(1, "knight", "heart", { "room": Config.CAMP.room.levels.size() })
	w.night = Config.REGIONS.heart.nights
	Climb.settle(w, w.night)
	w.phase = "night"
	w.bosses_due = []
	w.surges_due = []
	w.omen = ""
	var torch: Array = Config.UPGRADES.keys().filter(func(id): return World.side(id) == "torch" and World.takes_slot(id) and id != "big_torch").slice(0, w.slots("torch") - 1)
	var free: Array = Config.UPGRADES.keys().filter(func(id): return World.side(id) == "torch" and not World.takes_slot(id))
	w.picks = torch + ["big_torch", "big_torch"] + free + ["sturdy", "sturdy", "sturdy"]
	w.player.hp = w.max_hp()
	var lord = w._boss("night_lord", w.torch + Vector2(0.0, -60.0))
	lord.move = ""
	w.enemies.append(lord)
	Realm.dusk(w)
	Realm.swallow(w)
	return w


## Every toast the game can raise: [world, id] for each upgrade at each level and each filler, for every keeper, on
## an ordinary night and the finale's.
static func _toasts() -> Array:
	var out := []
	for who in Config.CHARACTERS:
		var plain = World.new(1, who, "forest")
		var fin = _finale_world()
		fin.character = who
		for w in [plain, fin]:
			for id in Config.UPGRADES.keys() + Config.FILLERS.keys():
				out.append([w, id])
	return out


static func _hud(ui) -> Array:
	var out := []
	var lord_w = _finale_world()
	ui.touch = false
	ui.frame(lord_w, 0.1)
	ui.frame(lord_w, 0.1)
	var clock_r := text_rect(ui.clock)
	var across: bool = clock_r.position.x >= Painter.CLOCK_PANEL.position.x and clock_r.end.x <= Painter.CLOCK_PANEL.end.x
	if ui.clock.text != Ui.LORD_GOAL or ui.clock_word.visible or not across:
		out.append("the finale's clock does not say \"%s\" alone inside its panel: \"%s\" %s, its word %s" % [Ui.LORD_GOAL, ui.clock.text, clock_r, ui.clock_word.visible])
	var name_w: float = text_rect(ui.lord_name).size.x
	if name_w > BossPainter.BAR.size.x:
		out.append("the night lord's name is wider than its bar")
	# the boss kinds that take a bar along the bottom, and how many come at most
	var kinds: Array = Config.ENEMY_TYPES.keys().filter(func(k): return Config.ENEMY_TYPES[k].get("boss", false) and not Config.ENEMY_TYPES[k].get("final", false))
	var most: int = Config.BOSS.counts.map(func(r): return r.count).max()
	for k in kinds:
		ui.boss_names[0].text = Config.ENEMY_TYPES[k].name
		if text_rect(ui.boss_names[0]).size.x > Ui.BOSS_NAME_WIDTH:
			out.append("boss %s's name is wider than the room left of its bar" % k)
	# the tallest toast and the tallest hint, each laid where it goes
	var tallest_told := Vector2.ZERO
	var told_of := []
	for t in _toasts():
		ui._fill_told(t[0], t[1])
		ui.told_box.reset_size()
		var size: Vector2 = ui.told_box.get_combined_minimum_size()
		if size.x > Ui.TOLD_WIDTH + 60.0:
			out.append("the toast for %s (%s) is %s wide" % [t[1], t[0].character, size.x])
		if size.y > tallest_told.y or (size.y == tallest_told.y and size.x > tallest_told.x):
			tallest_told = size
			told_of = t
	var things := ["berry"]
	for kind in Looks.HINTS:
		things.append(kind)
	for kind in Looks.TIER_NAMES:
		for t in range(2, Looks.TIER_NAMES[kind].size() + 2):
			things.append("%s~%d" % [kind, t])
	var tallest_hint := Vector2.ZERO
	var hint_of := ["", ""]
	for who in Config.CHARACTERS:
		var hw = World.new(1, who)
		for thing in things:
			ui.show_hint(hw, thing)
			ui.hint_box.reset_size()
			var size: Vector2 = ui.hint_box.get_combined_minimum_size()
			if size.x > Ui.HINT_WIDTH:
				out.append("the hint about %s (%s) is %s wide, more than %s" % [thing, who, size.x, Ui.HINT_WIDTH])
			if size.y > tallest_hint.y or (size.y == tallest_hint.y and size.x > tallest_hint.x):
				tallest_hint = size
				hint_of = [who, thing]
	# the scenes: the finale; an ordinary night with 0 to most bosses, with and without one more on its way
	var scenes := [["the finale", lord_w, 0, false]]
	for n in range(0, most + 1):
		for coming in [false, true]:
			for k in kinds:
				scenes.append(["%d %s%s" % [n, k, " and one coming" if coming else ""], null, n, coming, k])
	for touching in [false, true]:
		for s in scenes:
			var w = s[1]
			if w == null:
				w = World.new(1, "knight")
				w.phase = "night"
				w.night = 21
				w.surges_due = []
				w.bosses_due = []
				for i in s[2]:
					w.enemies.append(w._boss(s[4], Vector2(100.0 + 40.0 * i, 100.0)))
				if s[3]:
					w.bosses_due = [{ "kind": s[4], "at": w.time + 1.0, "from": Vector2(0.0, 135.0) }]
					w.surges_due = [{ "kind": "boar", "at": w.time + 1.0, "from": Vector2(480.0, 135.0), "size": 5 }]
			ui.touch = touching
			ui.hints_waiting = []
			ui._fill_told(told_of[0], told_of[1])
			ui.told_age = Ui.FADE
			ui.show_hint(World.new(1, hint_of[0]), hint_of[1])
			ui.frame(w, 0.3)
			ui.frame(w, 0.3)
			var rects := []
			var panels: Array = ui.painter.hud_rects(w)
			for i in panels.size():
				rects.append(["the HUD panel %d" % i, panels[i]])
			if ui.lord_name.visible:
				rects += [["the lord's name", text_rect(ui.lord_name)], ["the lord's bar", BossPainter.BAR.grow(2.0)], ["the lord's hp", text_rect(ui.lord_hp)]]
			for i in ui.boss_names.size():
				if ui.boss_names[i].visible:
					rects += [["boss %d's name" % i, text_rect(ui.boss_names[i])], ["boss %d's bar" % i, Painter.boss_bar(i).grow(2.0)], ["boss %d's hp" % i, text_rect(ui.boss_hps[i])]]
			if ui.coming_label.visible:
				rects.append(["the line for what is coming", text_rect(ui.coming_label)])
			if ui.told_box.visible:
				rects.append(["the toast", Rect2(ui.told_box.position, ui.told_box.size)])
			else:
				out.append("%s: the toast is not up" % s[0])
			if ui.hint_box.visible:
				rects.append(["the hint", Rect2(ui.hint_box.position, ui.hint_box.size)])
			else:
				out.append("%s: the hint is not up" % s[0])
			if touching:
				rects += [["the pause button", _button("button_small", Touch.PAUSE)], ["the ? button", _button("button_small", Touch.HELP)],
					["the music button", _button("button_small", Touch.MUSIC)], ["the sword button", _button("button", Touch.ATTACK)], ["the dash button", _button("button_mid", Touch.DASH)]]
			out.append_array(overlaps("%s%s" % [s[0], " on a phone" if touching else ""], rects))
	ui.touch = false
	return out


## One rule for every screen (Ui.front_screen): under each, nothing of the HUD shows, the offer and the pause are
## hidden, and the field is dimmed at SCREEN_SCRIM; with none up the HUD shows again.
static func _screens(ui) -> Array:
	var out := []
	var w = World.new(1, "knight", "forest")
	w.phase = "pick"
	w._offer()
	var flags := ["intro", "choosing", "paused", "mapping", "camping", "gearing", "boarding"]
	var cases := [["paused"], ["intro"], ["intro", "paused"], ["choosing"], ["mapping"], ["camping"], ["gearing"], ["boarding"]]
	ui.frame(w, 0.1)
	if not ui.box.visible or not ui.painter.hud_shown:
		out.append("with no screen up the offer and the HUD do not show")
	for c in cases:
		for f in flags:
			ui.set(f, c.has(f))
		if c.has("paused"):
			ui.set_paused(true, w)
		ui.frame(w, 0.1)
		var what := "under %s" % " over ".join(c)
		var front: String = ui.front_screen()
		var shown := [ui.box.visible, ui.painter.hud_shown, ui.score_label.visible, ui.hp_label.visible, ui.night_label.visible, ui.pause_box.visible]
		_expect(out, what + ": the offer, the HUD and its words, the pause (shown only alone in front)", shown, [false, false, false, false, false, front == "pause"])
		_expect(out, what + ": the guide comes over the pause", front == "guide", c.has("intro"))
		for i in 30:
			ui.frame(w, 0.1)
		_expect(out, what + ": the field is dimmed at one strength", snappedf(ui.painter.scrim, 0.01), snappedf(Ui.SCREEN_SCRIM, 0.01))
	for f in flags:
		ui.set(f, false)
	ui.frame(w, 0.1)
	_expect(out, "with the screens gone the offer and the HUD show again", [ui.box.visible, ui.painter.hud_shown, ui.score_label.visible], [true, true, true])
	return out


## One frame for every menu screen (src/frame.gd, docs/DECISIONS.md): each screen's title, counter, way back and line
## of keys are where the frame puts them and look as the frame says; the ways on are the frame's buttons from the
## right; the line of keys fits its line with keys and on a phone, names Esc exactly where there is a way back, and
## joins no keys with "/"; every button's words are BIG and gold (a setting switched off: muted) and name no key; the
## tab in front is filled, and only what the keys are on has the gold edge.
static func _frame(ui) -> Array:
	var out := []
	var w = World.new(1, "knight", "forest")
	var gv = ui.gear_view
	var bv = ui.board_view
	ui.maps_back = true
	ui.chest_region = "forest"
	_expect(out, "the ways on that the state files place by hand are the frame's buttons from the right",
		[Journey.BOARD, Camp.BOARD, Camp.GEAR, ChestScreen.TAKE, Chooser.LONG, Journey.TO_MAP, Camp.BACK, GearScreen.BACK, BoardScreen.BACK],
		[Frame.right_button(0), Frame.right_button(0), Frame.right_button(1), Frame.right_button(0), Frame.right_button(0), Frame.BACK, Frame.BACK, Frame.BACK, Frame.BACK])
	# screen -> [the flag, its title, its counter or null, its way back or null, its line of keys, its ways on: [button, place]]
	var screens := {
		"the map": ["mapping", ui.map_title, ui.map_shards, null, ui.map_hint, [[bv.map_button, Frame.right_button(0)]]],
		"the camp": ["camping", ui.camp_title, ui.camp_shards, ui.camp_leave, ui.camp_hint, [[bv.camp_button, Frame.right_button(0)], [gv.camp_button, Frame.right_button(1)]]],
		"the equipment": ["gearing", gv.title, gv.shards, gv.back, gv.hint, []],
		"the chests": ["chesting", gv.chest_title, null, null, gv.chest_hint, [[gv.chest_take, Frame.right_button(0)]]],
		"the leaderboard": ["boarding", bv.title, null, bv.buttons["back"], bv.hint, [[bv.buttons["upload"], BoardScreen.UPLOAD]]],
		"the choosing screen": ["choosing", ui.choose_title, null, ui.to_map, ui.choose_hint, [[ui.choose_long, Frame.right_button(0)]]],
	}
	for what in screens:
		var s: Array = screens[what]
		ui.journey.show("forest", {})
		ui.camp.show()
		ui.gear.show("knight")
		ui.chests.show({ "items": ["wind_cloak", "spear", "feather"], "clear": true, "first": true }, 1, 2)
		ui.board_screen.show()
		ui.chooser.show("knight", [], true)
		for touching in [false, true]:
			ui.touch = touching
			ui.set(s[0], true)
			for i in 8: # past every screen's wait: its buttons listen
				ui.frame(w, 0.1)
			var where: String = what + (" on a phone" if touching else "")
			var title: Label = s[1]
			_expect(out, where + ": its title is the frame's (place, size, colour)", [title.visible, title.position, title.get_theme_font_size("font_size"), title.get_theme_color("font_color")], [true, Frame.TITLE, Ui.HUGE, Ui.WARM])
			if s[2] != null:
				var counter: Label = s[2]
				_expect(out, where + ": its counter is the frame's (the shards, written one way, BIG and gold, ending at the right edge)",
					[counter.visible, counter.text, counter.position.y, counter.position.x + counter.size.x, counter.get_theme_font_size("font_size"), counter.get_theme_color("font_color")],
					[true, Ui.SHARDS % [Ui.SHARD_WORD, ui.meta.shards], Frame.COUNTER_TOP, Frame.RIGHT, Ui.BIG, Ui.GOLD])
			if s[3] != null:
				var back: PanelContainer = s[3]
				_expect(out, where + ": its way back is the frame's first button, by its one name", [back.visible, Rect2(back.position, back.size), (back.get_child(0) as Label).text], [true, Frame.BACK, Ui.BACK_WORD])
			var hint: Label = s[4]
			var keys: Rect2 = text_rect(hint)
			_expect(out, where + ": its line of keys is on the frame's last line, muted", [hint.visible, hint.position, hint.get_theme_color("font_color")], [true, Frame.HINT.position, Ui.MUTED])
			if hint.text == "" or keys.end.x > Frame.HINT.end.x or " / " in hint.text:
				out.append("%s: its line of keys is empty, wider than the frame's line, or joins keys with \"/\": \"%s\" (%s wide of %s)" % [where, hint.text, keys.size.x, Frame.HINT.size.x])
			if not touching:
				_expect(out, where + ": Esc is in its line of keys exactly when it has a way back (\"%s\")" % hint.text, hint.text.ends_with("Esc " + Ui.BACK_WORD), s[3] != null)
			for way in s[5]:
				var b: PanelContainer = way[0]
				_expect(out, where + ": a way on is one of the frame's buttons, from the right (\"%s\")" % (b.get_child(0) as Label).text, [b.visible, Rect2(b.position, b.size)], [true, way[1]])
			ui.set(s[0], false)
			ui.frame(w, 0.1)
	ui.touch = false
	# one look for every button: its words BIG, gold (a setting switched off: muted), and no key in them
	ui.winning = false
	w.phase = "dead"
	ui.frame(w, 0.1)
	var buttons: Array = [ui.camp_leave, ui.camp_up, ui.camp_down, ui.map_go, ui.map_less, ui.map_more, ui.to_map, ui.choose_long, ui.reroll,
		ui.first_box, ui.second_box, ui.guide_left, ui.guide_right, ui.guide_replay,
		gv.back, gv.raise_button, gv.camp_button, gv.chest_take, bv.map_button, bv.camp_button, bv.page_up, bv.page_down] + bv.buttons.values() + bv.box_buttons.values()
	var key_first := RegEx.create_from_string("^(Esc|Enter|[A-Z]) ")
	for b in buttons:
		var l: Label = b.get_child(0)
		if l.get_theme_font_size("font_size") != Ui.BIG or not (l.get_theme_color("font_color") in [Ui.GOLD, Ui.MUTED]) or key_first.search(l.text) != null:
			out.append("the button \"%s\" is not in the one look of a button (BIG, gold, no key in its words): size %d, %s" % [l.text, l.get_theme_font_size("font_size"), l.get_theme_color("font_color")])
	w.phase = "night"
	# chosen and in focus are two marks: the tab in front is filled; only what the keys are on is gold-edged
	ui.gearing = true
	ui.gear.show("knight")
	for zone in ["row", "who", "slot"]:
		ui.gear.zone = zone
		for i in 8:
			ui.frame(w, 0.1)
		var who_style: StyleBoxFlat = gv.who_tabs[0].get_theme_stylebox("panel")
		var other_style: StyleBoxFlat = gv.who_tabs[1].get_theme_stylebox("panel")
		var slot_style: StyleBoxFlat = gv.slot_tabs[0].get_theme_stylebox("panel")
		var row_style: StyleBoxFlat = gv.rows[ui.gear.row].style
		_expect(out, "the equipment, the keys on %s: the tabs in front are filled, the others not" % zone, [who_style.bg_color, slot_style.bg_color, other_style.bg_color], [Ui.TAB_ON, Ui.TAB_ON, Ui.CARD_BACK])
		_expect(out, "the equipment, the keys on %s: only that has the gold edge (the character's tab, the slot's, the row)" % zone,
			[who_style.border_color == Ui.GOLD, slot_style.border_color == Ui.GOLD, row_style.border_color == Ui.GOLD], [zone == "who", zone == "slot", zone == "row"])
	ui.gearing = false
	ui.maps_back = false
	ui.frame(w, 0.1)
	return out


## A first-sight hint is shown once on this device: shown, it is told in the records, and a new session (a new Ui
## over the same records) does not show it again.
static func _hints_once(ui) -> Array:
	var out := []
	var w = World.new(1, "knight")
	w.phase = "night"
	w.enemies.append(w._boss("slime", Vector2(100.0, 100.0)))
	ui.hints_told = {}
	ui.hints_waiting = []
	ui.hint_steps = 0
	ui._hints(w)
	_expect(out, "a thing seen for the first time: its line is shown and told", [ui.hint_steps > 0, ui.records.was_told("slime")], [true, true])
	ui.hints_told = {} # a new session
	ui.hint_steps = 0
	ui._hints(w)
	_expect(out, "a thing told in an earlier session: its line is not shown again", [ui.hint_steps, ui.hints_waiting], [0, []])
	return out


## The ways between the screens: a new player's very first run goes straight in (Main.first_run), and an ended run's
## result screen goes up once its field has been seen for a beat (Main.result_due), at once for a won run left.
static func _flow() -> Array:
	var out := []
	_expect(out, "first run: only with no run, no journey, no flag", [Main.first_run(true, true, false), Main.first_run(false, true, false), Main.first_run(true, false, false), Main.first_run(true, true, true)], [true, false, false, false])
	_expect(out, "a result is due: not while the run goes on, not in the beat after its end, then; at once for a won run left; never twice",
		[Main.result_due(false, false, false, 999), Main.result_due(true, false, false, Main.END_BEAT - 1), Main.result_due(true, false, false, Main.END_BEAT), Main.result_due(false, true, false, 0), Main.result_due(true, true, true, 999)],
		[false, false, true, true, false])
	_expect(out, "no key of the field asks for a new run, the same seed, the camp or the map: only the result screen's do",
		Main.KEYS.values().filter(func(a): return a in ["restart", "retry", "to_camp", "to_map"]), [])
	return out


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])


## The climb's words on the road at dawn (src/art/climb_guide.gd), wherever the keeper walks up the first leg and
## whichever words they are: on the view, clear of the HUD's panels, over (or, under the HUD, below) the stand or
## the keeper they are about; up whenever the stand is well in view. The clock's line sits in a panel one line high.
static func _climb_words(ui) -> Array:
	var out := []
	var w = World.new(3, "knight", "heart")
	w.offer = []
	w.phase = "night"
	w.next_spawn = 1.0e9
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	w.player.invuln = 1.0e9
	w.step(InputFrame.new())
	w.enemies = []
	var a: Vector2 = w.climb.stands[0]
	var b: Vector2 = w.climb.stands[1]
	var said := {}
	var y: float = a.y
	while y > b.y + Config.CLIMB.reach:
		for dx in [-150.0, 0.0, 150.0]:
			w.player.pos = Vector2(clampf(b.x + dx, 20.0, 460.0), y)
			ui.painter.cam = Painter.camera(w)
			ui.frame(w, 0.1)
			var l: Label = ui.climb_words
			var line: Rect2 = text_rect(ui.clock).merge(text_rect(ui.clock_word))
			if not ui.painter.hud_rects(w).any(func(h): return h.size.y <= Painter.CLIMB_PANEL_HEIGHT and h.grow(1.0).encloses(line)):
				out.append("climb: the clock's line %s is not inside its one-line panel %s" % [line, ui.painter.hud_rects(w)])
			var stand_in := Rect2(Vector2(20.0, 40.0), Painter.VIEW - Vector2(40.0, 60.0)).has_point(ClimbGuide.stand(w) - ui.painter.cam)
			if stand_in and not l.visible:
				out.append("climb: the keeper at %s sees the stand but no words over it" % w.player.pos)
			if not l.visible:
				continue
			said[l.text] = true
			var r := text_rect(l)
			out.append_array(overlaps("climb at %s" % w.player.pos, [["the words", r]] + ui.painter.hud_rects(w).map(func(h): return ["a HUD panel", h])).filter(func(m): return "the words" in m))
		y -= 23.0
	_expect(out, "climb: the words said on the way", said.keys().size() == 3, true)
	ui.climb_words.visible = false
	return out
