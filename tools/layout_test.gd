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
const Main := preload("res://src/main.gd")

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
	out.append_array(_end_ways(ui))
	out.append_array(_hints_once(ui))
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


## The map's info panel for every place, open or locked, at every mastery state: its lines left of the mastery
## buttons and the go button, and the panel big enough for them.
static func _map(ui, w) -> Array:
	var out := []
	ui.mapping = true
	var ids: Array = Journey.ids()
	for id in ids:
		for locked in [false, true]:
			for most in [0, 1, Config.MASTERY.most]:
				var closed := { id: true } if locked else {}
				var chosen := {}
				var mosts := {}
				for r in Config.REGIONS:
					chosen[r] = most
					mosts[r] = most
				ui.journey.show(id, closed, chosen, mosts)
				ui.frame(w, 0.1)
				_settle(ui.map_info)
				var what := "map %s%s, mastery %d" % [id, " locked" if locked else "", most]
				var need: Vector2 = ui.map_info.get_combined_minimum_size()
				if need.x > Ui.MAP_INFO.size.x or need.y > Ui.MAP_INFO.size.y:
					out.append("%s: the info panel needs %s of %s" % [what, need, Ui.MAP_INFO.size])
				var buttons := [["go", Journey.GO]]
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


## An ending where the map is the root: its four buttons (again, the same seed, the camp, the map) fit the box and
## the view, are thumb-sized and apart, say their keys (or not, on a phone), and go to the touch controls.
static func _end_ways(ui) -> Array:
	var out := []
	var w = World.new(1, "knight", "forest")
	w.phase = "dead"
	ui.maps_back = true
	for touching in [false, true]:
		ui.touch = touching
		for i in 3:
			ui.frame(w, 0.1)
		_settle(ui.box)
		var t: Dictionary = ui.targets(w)
		var what := "an ending's buttons%s" % (" on a phone" if touching else "")
		_expect(out, what + ": the four ways", t.keys(), ["restart", "retry", "to_camp", "to_map"])
		var inside: Rect2 = ui.box.get_global_rect()
		var keys: Array = t.keys()
		for i in keys.size():
			var a: Rect2 = t[keys[i]]
			if not inside.encloses(a) or not VIEW.encloses(a.grow(Touch.TARGET_PAD)) or a.size.x < Ui.BUTTON.x or a.size.y < Ui.BUTTON.y:
				out.append("%s: %s is outside the box or the view, or smaller than a thumb: %s in %s" % [what, keys[i], a, inside])
			for j in range(i + 1, keys.size()):
				if a.grow(Touch.TARGET_PAD).intersects(t[keys[j]].grow(Touch.TARGET_PAD)):
					out.append("%s: %s and %s touch" % [what, keys[i], keys[j]])
		_expect(out, what + ": their words", [ui.camp_end_words.text, ui.map_end_words.text],
			[Ui.END_CAMP_TOUCH, Ui.END_MAP_TOUCH] if touching else [Ui.END_CAMP_KEYS, Ui.END_MAP_KEYS])
		var style_a: StyleBoxFlat = ui.second_box.get_theme_stylebox("panel")
		var style_b: StyleBoxFlat = ui.camp_end_box.get_theme_stylebox("panel")
		_expect(out, what + ": the new ones look like the second button", [style_b.bg_color, style_b.border_color], [style_a.bg_color, style_a.border_color])
	ui.maps_back = false
	ui.frame(w, 0.1)
	_expect(out, "without the map (--region, --char) an ending has only its two buttons", ui.targets(w).keys(), ["restart", "retry"])
	ui.touch = false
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


## The ways between the screens: a new player's very first run goes straight in (Main.first_run), and an ending
## answers the camp's and the map's buttons (Main.asks_again) as it answers the again buttons, never the bot's.
static func _flow() -> Array:
	var out := []
	_expect(out, "first run: only with no run, no journey, no flag", [Main.first_run(true, true, false), Main.first_run(false, true, false), Main.first_run(true, false, false), Main.first_run(true, true, true)], [true, false, false, false])
	for asked in ["to_camp", "to_map", "restart", "retry"]:
		_expect(out, "an ending asked %s" % asked, [Main.asks_again({ asked: true }, true, false), Main.asks_again({ asked: true }, false, false), Main.asks_again({ asked: true }, true, true)], [asked, "", ""])
	_expect(out, "the camp's key is C", Main.KEYS.get(KEY_C, ""), "to_camp")
	return out


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])
