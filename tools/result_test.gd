## A run's result screen (src/result.gd, src/result_view.gd), the step guide's line (src/coach.gd, src/ui.gd) and
## what is kept of them (src/records.gd), tested without a screen: nothing leads on from an ended run but the result
## screen's buttons, and not for Result.WAIT after it opens (a key held from the fight, R at once, Space, a tap on
## the field all do nothing); the chests come from the result and lead back to it; a won run left from the win box
## shows its result too; what the screen says next for each state; every word of it fits its place; the step guide's
## line keeps clear of the offer, the hint and the touch buttons, is skipped by Q or a tap, is kept once finished,
## and is started again from the guide. tools/touch_test.gd runs it.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Ui := preload("res://src/ui.gd")
const Main := preload("res://src/main.gd")
const Touch := preload("res://src/touch.gd")
const Result := preload("res://src/result.gd")
const ResultView := preload("res://src/result_view.gd")
const Coach := preload("res://src/coach.gd")
const Guide := preload("res://src/guide.gd")
const Records := preload("res://src/records.gd")
const Meta := preload("res://src/meta.gd")
const Painter := preload("res://src/art/painter.gd")
const Frame := preload("res://src/frame.gd")
const Camp := preload("res://src/camp.gd")
const ChestScreen := preload("res://src/chest_screen.gd")

const RECORDS := "user://result_test_records.json"
const GUIDE := "user://result_test_guide.json"
const CHARACTER := "user://result_test_character.json"
const META := "user://result_test_meta.json"
const VIEW := Rect2(Vector2.ZERO, Config.VIEW)


static func run() -> Array:
	var out := []
	out.append_array(_state())
	out.append_array(_says())
	out.append_array(_kept())
	out.append_array(_guide_again())
	var records = _records()
	records.saves = false
	DirAccess.remove_absolute(META)
	var store = Meta.new(META)
	store.saves = false
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var w = World.new(7, "mage", "ruins", {}, 3)
	ui.setup(Painter.new(1), records, Node2D.new(), 0, w)
	ui.meta = store
	out.append_array(_flow(ui, records, store))
	out.append_array(_view(ui, records, store))
	out.append_array(_coach_line(ui))
	ui.free()
	for f in [RECORDS, GUIDE, CHARACTER, META]:
		DirAccess.remove_absolute(f)
	return out


static func _records():
	for f in [RECORDS, GUIDE, CHARACTER]:
		DirAccess.remove_absolute(f)
	return Records.new(RECORDS, GUIDE, CHARACTER)


static func _info(more := {}) -> Dictionary:
	var info := { "phase": "out", "maps": true, "region": "forest", "mastery": 0, "character": "knight", "night": 2, "score": 240, "seed": 118411,
		"place": 2, "won_run": false, "award": { "nights": 5, "score": 2, "bosses": 0, "clear": 0, "total": 7 }, "shards": 7, "chests": 0,
		"taken": [], "new_gear": [], "next": "", "finale": false, "mastery_next": 0, "affordable": false, "boss": false, "lord": false, "opened": [] }
	info.merge(more, true)
	return info


## The screen's state: deaf for WAIT, and WAIT again after any press or key while deaf; then each way's own key where it is open, Enter for the button in focus
## (the advised way on, last), never Space; a tap counts on the button it began and ended on; while chests wait,
## nothing but the chests.
static func _state() -> Array:
	var out := []
	var r = Result.new()
	r.show(_info())
	_expect(out, "it opens on the advised way on, its last button", [r.acts, r.focus], [[Result.RESTART, Result.RETRY, Result.TO_CAMP, Result.TO_MAP], 3])
	r.frame(Result.WAIT * 0.9)
	var mid: Vector2 = r.rect(0).get_center()
	r.press(mid)
	_expect(out, "for WAIT seconds it hears no key and no tap", [r.key(KEY_R), r.key(KEY_ENTER), r.key(KEY_T), r.key(KEY_ESCAPE), r.release(mid)], ["", "", "", "", ""])
	r.frame(Result.WAIT * 0.9)
	r.press(mid)
	r.release(mid)
	r.frame(Result.WAIT * 0.9)
	_expect(out, "a press while it is deaf starts the wait over: a thumb still hammering the sword is not heard", [r.listening(), r.key(KEY_ENTER)], [false, ""])
	r.frame(Result.WAIT * 0.9)
	_expect(out, "a key while it is deaf starts the wait over too", r.listening(), false)
	r.frame(Result.WAIT * 0.2)
	_expect(out, "then each way has its key", [r.key(KEY_R), r.key(KEY_T), r.key(KEY_C), r.key(KEY_ESCAPE), r.key(KEY_ENTER), r.key(KEY_KP_ENTER)],
		[Result.RESTART, Result.RETRY, Result.TO_CAMP, Result.TO_MAP, Result.TO_MAP, Result.TO_MAP])
	_expect(out, "Space, the sword's key, and the keys that walk ask for nothing", [r.key(KEY_SPACE), r.key(KEY_X), r.key(KEY_J), r.key(KEY_W), r.key(KEY_SHIFT)], ["", "", "", "", ""])
	_expect(out, "← moves the focus and asks for nothing", [r.key(KEY_LEFT), r.focus, r.key(KEY_ENTER)], ["", 2, Result.TO_CAMP])
	for i in 5:
		r.key(KEY_LEFT)
	_expect(out, "the focus stops at the first button", [r.focus, r.key(KEY_ENTER)], [0, Result.RESTART])
	for i in r.acts.size():
		var at: Vector2 = r.rect(i).get_center()
		r.press(at)
		_expect(out, "a tap on button %d asks for its action" % i, r.release(at), r.acts[i])
		r.press(at)
		_expect(out, "a press that slides off button %d asks for nothing" % i, r.release(at + Vector2(0.0, -40.0)), "")
	r.press(Vector2(240.0, 120.0))
	_expect(out, "a tap beside the buttons asks for nothing", r.release(Vector2(240.0, 120.0)), "")
	r.show(_info({ "chests": 2 }))
	r.frame(Result.WAIT)
	_expect(out, "while chests wait: only the way to them, by Enter or its button",
		[r.acts, r.key(KEY_R), r.key(KEY_T), r.key(KEY_C), r.key(KEY_ESCAPE), r.key(KEY_ENTER)], [[Result.CHESTS], "", "", "", "", Result.CHESTS])
	r.show(_info({ "maps": false }))
	r.frame(Result.WAIT)
	_expect(out, "without the map (--region, --char): a new run and the same seed only",
		[r.acts, r.key(KEY_C), r.key(KEY_ESCAPE), r.key(KEY_R), r.key(KEY_T)], [[Result.RESTART, Result.RETRY], "", "", Result.RESTART, Result.RETRY])
	# the buttons: thumb-sized, apart, on the frame's line, whatever the screen offers
	for info in [_info(), _info({ "chests": 1 }), _info({ "maps": false }), _info({ "next": "swamp" })]:
		var acts: Array = Result.acts_for(info)
		for i in acts.size():
			var a: Rect2 = Result.rect_of(acts, i)
			if not VIEW.encloses(a) or a.size != Frame.BUTTON or a.position.y != Frame.BUTTONS_TOP or a.position.x < Frame.LEFT or a.end.x > Frame.RIGHT:
				out.append("the result's button %s is not one of the frame's: %s" % [acts[i], a])
			for j in range(i + 1, acts.size()):
				if a.grow(Result.PAD).intersects(Result.rect_of(acts, j).grow(Result.PAD)):
					out.append("the result's buttons %s and %s touch" % [acts[i], acts[j]])
		if acts.size() != 2: # with no map there is no way on: a new run and the same seed, from the left
			_expect(out, "the advised way on is the frame's last button (%s)" % [acts], Result.rect_of(acts, acts.size() - 1), Frame.right_button(0))
	return out


## What it advises and says next, by state.
static func _says() -> Array:
	var out := []
	_expect(out, "a first clear: the region it opened is the advised way on, and is named", [Result.acts_for(_info({ "phase": "clear", "next": "swamp" })).back(), Result.steps(_info({ "phase": "clear", "next": "swamp" }))[0]],
		[Result.NEXT, Result.STEP_OPENED % (Config.REGIONS.swamp.name + "이")])
	_expect(out, "names take the particle their last sound asks for", [Result.with_subject("안개 늪"), Result.with_subject("무너진 성터"), Result.with_subject("어둠의 심장")], ["안개 늪이", "무너진 성터가", "어둠의 심장이"])
	_expect(out, "a new item from a chest: the equipment, and its name", [Result.acts_for(_info({ "new_gear": ["spear"] })).back(), Result.steps(_info({ "phase": "clear", "new_gear": ["spear"] }))[0]],
		[Result.TO_GEAR, Result.STEP_GEAR % Config.GEAR.spear.name])
	_expect(out, "shards that buy something: the camp, and the map beside it", [Result.acts_for(_info({ "affordable": true })).slice(2), Result.steps(_info({ "affordable": true, "shards": 120 }))],
		[[Result.TO_MAP, Result.TO_CAMP], [Result.STEP_CAMP % 120, Result.TIP_OUT]])
	_expect(out, "nothing to spend or wear: the map, the camp beside it", Result.acts_for(_info()).slice(2), [Result.TO_CAMP, Result.TO_MAP])
	_expect(out, "the torch out: how the torch is kept", Result.steps(_info()), [Result.TIP_OUT])
	_expect(out, "the keeper down: how hp comes back", Result.steps(_info({ "phase": "dead" })), [Result.TIP_DEAD])
	_expect(out, "down under a boss: how a boss is fought, first", Result.steps(_info({ "phase": "dead", "boss": true })), [Result.TIP_BOSS, Result.TIP_DEAD])
	_expect(out, "down under the night lord: the braziers", Result.steps(_info({ "phase": "dead", "boss": true, "lord": true }))[0], Result.TIP_LORD)
	_expect(out, "the journey's end", Result.steps(_info({ "phase": "clear", "finale": true }))[0], Result.STEP_FINALE)
	_expect(out, "a clear again: the mastery it raised", Result.steps(_info({ "phase": "clear", "mastery_next": 2 })), [Result.STEP_MASTERY % 2])
	_expect(out, "chests waiting: nothing else is said", Result.steps(_info({ "phase": "clear", "chests": 2, "next": "swamp", "affordable": true })), [Result.STEP_CHESTS % 2, Result.STEP_CHESTS_GO])
	_expect(out, "a won run left: no tip, the map", [Result.steps(_info({ "phase": Result.WON })), Result.acts_for(_info({ "phase": Result.WON })).back()], [[], Result.TO_MAP])
	# gathered from a world and the stores
	DirAccess.remove_absolute(META)
	var store = Meta.new(META)
	store.saves = false
	var recs = _records()
	recs.saves = false
	var w = World.new(3, "knight", "forest")
	w.night = w.R.nights
	w.bosses_killed = 1
	w.phase = "clear"
	store.saves = true
	store.add_run(w)
	var info: Dictionary = Result.gather(w, store, recs, true)
	_expect(out, "a first clear gathered: what it opened, its chests, its award", [info.phase, info.next, info.chests, info.award.total == store.shards, store.last_first], ["clear", "swamp", 1, true, true])
	store.last_chests = []
	store.add_run(w)
	info = Result.gather(w, store, recs, true, ["spear"], ["spear"])
	_expect(out, "a second clear opens nothing new, and raises the mastery", [info.next, store.last_first, info.mastery_next, info.new_gear], ["", false, 1, ["spear"]])
	_expect(out, "the shards buy something at the camp once there are enough", [Result.affordable(store, recs), info.affordable], [true, true])
	store.shards = 0
	_expect(out, "and nothing with none", Result.affordable(store, recs), false)
	var lost = World.new(3, "knight", "forest")
	lost.phase = "dead"
	lost.enemies.append(lost._boss("slime_king", Vector2(100.0, 100.0)))
	_expect(out, "down with a boss on the field: gathered as a boss's", [Result.gather(lost, store, recs, true).boss, Result.gather(lost, store, recs, true).lord], [true, false])
	var won = World.new(3, "knight")
	won.won = true
	won.night = 11
	var before: int = store.shards
	store._over = false
	store.close(won)
	store.close(won)
	_expect(out, "a won run left from the win box earns its shards, once", [store.shards - before, Result.gather(won, store, recs, true, [], [], true).phase], [won.shards().total, Result.WON])
	# a region's endless: never a clear, nothing opened, no chests; its line says which endless; the ways on as any run's
	var e = World.new(3, "mage", "heart", {}, 0, true)
	e.night = 11
	e.score = 5400
	e.bosses_killed = 2
	e.phase = "dead"
	e.enemies.append(e._boss("night_lord", Vector2(200.0, 100.0)))
	store.saves = true
	store._over = false
	store.last_chests = [] # the journey's above, taken
	store.add_run(e)
	store.shards = 0 # nothing to buy: the map is the advised way on
	var ei: Dictionary = Result.gather(e, store, recs, true)
	_expect(out, "a region's endless gathered: endless, no clear, nothing opened, no chests, the lord's tip", [ei.endless, ei.phase, ei.next, ei.chests, ei.finale, ei.mastery_next, Result.steps(ei)[0]], [true, "dead", "", 0, false, 0, Result.TIP_LORD])
	_expect(out, "its ways on: again, the same run, the camp, the map", Result.acts_for(ei), [Result.RESTART, Result.RETRY, Result.TO_CAMP, Result.TO_MAP])
	_expect(out, "its line names the region's endless", ResultView.line_of(ei).begins_with(Ui.ENDLESS_IN % "심장" + Ui.HINT_GAP), true)
	_expect(out, "a journey's line names the region, the classic endless's the endless", [ResultView.line_of(_info()).begins_with(Config.REGIONS.forest.name + Ui.HINT_GAP), ResultView.line_of(_info({ "region": "", "endless": true })).begins_with(Ui.MAP_NAMES.endless + Ui.HINT_GAP)], [true, true])
	DirAccess.remove_absolute(META)
	return out


## What is kept: the step guide finished or skipped, and the map's and the camp's first lines, among what was told
## (records.json); a file from before any of it loads, and a player who has ended a run is not started on the guide.
static func _kept() -> Array:
	var out := []
	var recs = _records()
	_expect(out, "a new player: the step guide is due, the map and the camp untold", [recs.was_told(Coach.TOLD), recs.was_told("map"), recs.was_told("camp")], [false, false, false])
	_expect(out, "the records and the step guide name it alike", Records.TUTORIAL, Coach.TOLD)
	recs.tell(Coach.TOLD)
	recs.tell("map")
	var again = Records.new(RECORDS, GUIDE, CHARACTER)
	_expect(out, "finished, it is kept on disk with the map's first line", [again.was_told(Coach.TOLD), again.was_told("map"), again.was_told("camp")], [true, true, false])
	again.untell(Coach.TOLD)
	_expect(out, "started again from the guide, it is due again, on disk too", [Records.new(RECORDS, GUIDE, CHARACTER).was_told(Coach.TOLD), Records.new(RECORDS, GUIDE, CHARACTER).was_told("map")], [false, true])
	var f := FileAccess.open(RECORDS, FileAccess.WRITE) # a file from before the step guide: runs, and nothing told
	f.store_string(JSON.stringify({ "version": 3, "runs": [{ "score": 300, "night": 3, "seed": 5, "picks": [], "date": "2026-11-01 10:00:00", "char": "knight", "won": false }], "open": ["knight"], "music": false }))
	f.close()
	var old = Records.new(RECORDS, GUIDE, CHARACTER)
	_expect(out, "an older file loads: its runs and settings, and no step guide for a player who has ended a run", [old.runs.size(), old.music, old.was_told(Coach.TOLD), old.was_told("map")], [1, false, true, false])
	return out


## The guide's last page offers the step guide again once it is over: its button and G close the guide as "replay".
static func _guide_again() -> Array:
	var out := []
	var g = Guide.new()
	g.show(true, true, false)
	g.frame(Guide.WAIT)
	g.page = Guide.PAGES - 1
	_expect(out, "while the step guide is still due, the guide does not offer it again", [g.replay_shown(), g.key(KEY_G)], [false, ""])
	g.show(true, true, true)
	g.frame(Guide.WAIT)
	_expect(out, "not on its first page", [g.replay_shown(), g.key(KEY_G)], [false, ""])
	g.page = Guide.PAGES - 1
	_expect(out, "on its last page G starts it again and closes the guide", [g.replay_shown(), g.key(KEY_G), g.open], [true, "replay", false])
	g.show(true, true, true)
	g.frame(Guide.WAIT)
	g.page = Guide.PAGES - 1
	g.press(Guide.REPLAY.get_center())
	_expect(out, "and so does a tap on its button", g.release(Guide.REPLAY.get_center()), "replay")
	if Guide.REPLAY.grow(Guide.PAD).intersects(Guide.LEFT.grow(Guide.PAD)) or Guide.REPLAY.grow(Guide.PAD).intersects(Guide.RIGHT.grow(Guide.PAD)) or not Ui.GUIDE_BOX.encloses(Guide.REPLAY) or Guide.REPLAY.size.y < Frame.BUTTON.y:
		out.append("the guide's again button is outside its page, on its other buttons, or smaller than a thumb: %s" % Guide.REPLAY)
	return out


static func _key(main, code: int, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.echo = echo
	main._unhandled_input(e)


static func _click(main, at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		main._unhandled_input(e)


## Through main.gd's own input function: an ended run leads nowhere but through its result screen.
static func _flow(ui, records, store) -> Array:
	var out := []
	var main = Main.new()
	main.ui = ui
	main.records = records
	main.meta = store
	main.touch = Touch.new()
	var w = World.new(5, "knight", "forest")
	w.phase = "dead"
	main.world = w
	main.region = "forest"
	var state := func() -> Array:
		return [main.resulting, main.choosing, main.mapping, main.camping, main.chesting, main.pending.keys()]
	# a key held from the fight, and keys pressed at once
	main.held = { "attack": true }
	main._set_resulting(true)
	ui.frame(w, Result.WAIT * 0.5)
	_key(main, KEY_SPACE, true) # the held key's repeats
	for code in [KEY_R, KEY_T, KEY_C, KEY_ESCAPE, KEY_ENTER, KEY_SPACE, KEY_X]:
		_key(main, code)
	_click(main, ui.result.rect(0).get_center())
	_expect(out, "in its first %.1f s a result hears no key and no click (a key held from the fight, R at once)" % Result.WAIT, state.call(), [true, false, false, false, false, []])
	ui.frame(w, Result.WAIT)
	_key(main, KEY_SPACE, true)
	for code in [KEY_SPACE, KEY_X, KEY_J, KEY_W, KEY_P, KEY_H, KEY_1]:
		_key(main, code)
	_key(main, KEY_R, true) # a key's repeat is no press
	_click(main, Vector2(240.0, 120.0))
	_expect(out, "after it, Space, the field's keys, a held key's repeats and a click beside the buttons still do nothing", state.call() + [main.paused, main.intro], [true, false, false, false, false, [], false, false])
	_key(main, KEY_R)
	_expect(out, "R on the result: the choosing screen, and the result is gone", state.call(), [false, true, false, false, false, []])
	main._set_choosing(false)
	main._set_resulting(true)
	ui.frame(w, Result.WAIT)
	_click(main, ui.result.rect(ui.result.acts.find(Result.TO_CAMP)).get_center())
	_expect(out, "a click on its camp button: the camp", state.call(), [false, false, false, true, false, []])
	main._set_camping(false)
	main._set_resulting(true)
	ui.frame(w, Result.WAIT)
	_key(main, KEY_ESCAPE)
	_expect(out, "Esc on the result: the map", state.call(), [false, false, true, false, false, []])
	main._set_mapping(false)
	# a clear with chests: the result first, the chests from it, the result again
	w.phase = "clear"
	store.last_chests = [{ "items": ["wind_cloak", "spear", "feather"], "clear": true, "first": true, "region": "forest" }]
	store.last_first = true
	main._set_resulting(true)
	ui.frame(w, Result.WAIT)
	_expect(out, "a clear with a chest: the result is up first, with the way to the chests alone", [state.call(), ui.result.acts], [[true, false, false, false, false, []], [Result.CHESTS]])
	for code in [KEY_R, KEY_T, KEY_C, KEY_ESCAPE]:
		_key(main, code)
	_expect(out, "while the chest waits, no key leaves the result", state.call(), [true, false, false, false, false, []])
	_key(main, KEY_ENTER)
	_expect(out, "Enter opens the chests over the result", [state.call(), ui.front_screen()], [[true, false, false, false, true, []], "chests"])
	ui.frame(w, ChestScreen.WAIT)
	_key(main, KEY_ENTER)
	_expect(out, "the chest taken: the result is shown again, deaf again, naming what was won and the region that opened",
		[state.call(), ui.result.quiet, ui.result.info.taken, ui.result.info.new_gear, ui.result.acts.back(), ui.front_screen()],
		[[true, false, false, false, false, []], Result.WAIT, ["wind_cloak"], ["wind_cloak"], Result.NEXT, "result"])
	_key(main, KEY_ENTER)
	_expect(out, "Enter at once does not leave it", state.call(), [true, false, false, false, false, []])
	ui.frame(w, Result.WAIT)
	_key(main, KEY_ENTER)
	_expect(out, "then Enter takes the advised way: the map, on the region the clear opened", [state.call(), main.region, ui.journey.focus], [[false, false, true, false, false, []], "swamp", ui.journey.ids().find("swamp")])
	main._set_mapping(false)
	# the win box's new run
	var won = World.new(5, "knight")
	won.won = true
	won.night = 11
	main.world = won
	main.region = ""
	main.winning = true
	ui.winning = true
	main._win_answer("restart")
	ui.winning = false
	_expect(out, "the win box's new run: the won run's result, not the choosing screen", [state.call(), ui.result.info.phase, main.won_left], [[true, false, false, false, false, []], Result.WON, true])
	main._set_resulting(false)
	# the first-visit lines: once each
	var firsts := []
	records.untell("map")
	records.untell("camp")
	for i in 2:
		main._set_mapping(true)
		firsts.append(ui.map_first)
		main._set_mapping(false)
		main._set_camping(true)
		firsts.append(ui.camp_first)
		main._set_camping(false)
	_expect(out, "the map and the camp say what they are for on the first visit only", firsts + [ui.map_first, ui.camp_first], [true, true, false, false, false, false])
	# Q skips the step guide
	main.world = World.new(5, "knight", "forest")
	ui.coach.start()
	_key(main, KEY_Q)
	ui.frame(main.world, 0.1)
	_expect(out, "Q skips the step guide, and the records keep that it is over", [ui.coach.on, records.was_told(Coach.TOLD)], [false, true])
	main.touch.free()
	main.free()
	return out


## How wide a label's words are: its widest line's.
static func _wide(label: Label) -> float:
	var most := 0.0
	for line in label.text.split("\n"):
		most = maxf(most, label.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)
	return most


## Where a label's words are: from its place, as wide as its widest line, a line's height for each.
static func _rect(label: Label) -> Rect2:
	var lines := label.text.count("\n") + 1
	return Rect2(label.position, Vector2(_wide(label), lines * (label.get_theme_font_size("font_size") + 2.0) + (lines - 1) * Ui.LINE_SPACING))


## The screen as it is drawn, for every ending and the fullest run: all of it in its place.
static func _view(ui, records, store) -> Array:
	var out := []
	var v = ui.result_view
	var w = World.new(999999, "mage", "ruins", {}, 3)
	var slotted := func(side: String) -> Array:
		return Config.UPGRADES.keys().filter(func(id): return World.side(id) == side and World.takes_slot(id) and World.open_to(id, "mage") and not Config.UPGRADES[id].has("needs")).slice(0, Config.BUILD.slots[side])
	w.picks = slotted.call("torch") + slotted.call("keeper") + Config.UPGRADES.keys().filter(func(id): return not World.takes_slot(id) and World.open_to(id, "mage"))
	w.night = 14
	w.score = 123456
	for i in Records.KEEP:
		records.add({ "score": 123456 - i, "night": 14, "seed": 999999, "picks": [], "date": "2026-11-%02d 10:00:00" % (i + 1), "char": "mage", "won": i % 2 == 0, "mode": "long", "region": "ruins" })
	var longest: Array = Config.GEAR.keys()
	longest.sort_custom(func(a, b): return Config.GEAR[a].name.length() > Config.GEAR[b].name.length())
	var taken: Array = longest.slice(0, Config.GEAR_CHESTS.most)
	var award := { "nights": 999, "score": 999, "bosses": 999, "clear": 250, "mastery": 999, "camp": 999, "total": 99999 }
	var texts := {}
	for phase in ["out", "dead", "clear", Result.WON]:
		for touching in [false, true]:
			w.phase = "pick" if phase == Result.WON else phase
			var info := _info({ "phase": phase, "region": "ruins", "mastery": 3, "character": "mage", "night": 14, "score": 123456, "seed": 999999, "place": 1,
				"award": award, "shards": 999999, "taken": taken, "new_gear": taken.slice(0, 1), "opened": ["woodcutter", "mage", Records.LONG], "boss": true, "affordable": true })
			ui.touch = touching
			ui.resulting = true
			ui.result.show(info)
			ui.frame(w, 0.1)
			var what := "the result (%s%s)" % [phase, ", on a phone" if touching else ""]
			_expect(out, what + ": it is the screen in front, alone", [ui.front_screen(), v.visible, ui.box.visible, ui.painter.hud_shown, ui.score_label.visible], ["result", true, false, false, false])
			_expect(out, what + ": its title is the frame's, in the ending's colour", [v.title.text, v.title.position, v.title.get_theme_font_size("font_size"), v.title.get_theme_color("font_color")],
				[ResultView.title_of(phase), Frame.TITLE, Ui.HUGE, ResultView.TITLE_COLOURS[phase]])
			texts[v.title.text] = true
			_expect(out, what + ": its counter is the frame's, the shards owned", [v.counter.text, v.counter.position.y, v.counter.position.x + v.counter.size.x], [Ui.SHARDS % [Ui.SHARD_WORD, 999999], Frame.COUNTER_TOP, Frame.RIGHT])
			_expect(out, what + ": a new record is said in gold after the run's line", [v.mark.text, v.mark.get_theme_color("font_color")], [ResultView.RECORD, Ui.GOLD])
			if _rect(v.mark).end.x > Frame.RIGHT - _wide(v.seed_label) - 4.0 or _rect(v.title).end.x > Frame.RIGHT - _wide(v.counter) - 4.0:
				out.append("%s: the run's line and its mark reach the seed, or the title the counter: \"%s %s\"" % [what, v.line.text, v.mark.text])
			if v.second.text == "" or _rect(v.second).end.x > Frame.RIGHT or _rect(v.second).end.y > Frame.TOP:
				out.append("%s: what the run opened is not on the line under the run's, above the boxes: \"%s\"" % [what, v.second.text])
			var inside: Rect2 = ResultView.RUN.grow(-2.0)
			var shown: Array = v.icons.filter(func(n): return n.visible)
			_expect(out, what + ": every 힘 picked has its icon", shown.size(), Painter.held(w).size())
			for n in shown + v.chest_icons:
				if not inside.encloses(Rect2(n.position, n.size)):
					out.append("%s: an icon is outside the run's box: %s" % [what, Rect2(n.position, n.size)])
			for i in shown.size():
				for j in range(i + 1, shown.size()):
					if Rect2(shown[i].position, shown[i].size).intersects(Rect2(shown[j].position, shown[j].size)):
						out.append("%s: two icons of the build overlap" % what)
			for l in [v.picks_head, v.earned, v.parts, v.chest_head] + v.chest_names:
				if l.visible and not inside.encloses(_rect(l)):
					out.append("%s: \"%s\" is outside the run's box: %s" % [what, l.text, _rect(l)])
			_expect(out, what + ": the chests' items are named, the new one in gold", [v.chest_names.map(func(n): return n.text), v.chest_names[0].get_theme_color("font_color"), v.chest_names[1].get_theme_color("font_color")],
				[taken.map(func(id): return Config.GEAR[id].name), Ui.GOLD, Ui.CREAM])
			for row in v.board_rows:
				for l in row:
					if not l.visible or not ResultView.BOARD.grow(-2.0).encloses(_rect(l)):
						out.append("%s: a line of the best runs is hidden or outside its box: \"%s\" %s" % [what, l.text, _rect(l)])
			if not v.board_rows[0][0].text.contains(Ui.BOARD_WON) or not v.board_rows[1][0].text.contains(Ui.BOARD_LONG):
				out.append("%s: the best runs do not mark a won run and a long night: %s / %s" % [what, v.board_rows[0][0].text, v.board_rows[1][0].text])
			_expect(out, what + ": its line of keys is the frame's (none on a phone)", [v.hint.position, v.hint.text], [Frame.HINT.position, ResultView.TOUCH if touching else ResultView.keys(info)])
			if _wide(v.hint) > Frame.HINT.size.x:
				out.append("%s: its line of keys is wider than the frame's line: \"%s\"" % [what, v.hint.text])
			for i in v.buttons.size():
				var b: PanelContainer = v.buttons[i]
				_expect(out, what + ": button %d is drawn where it answers" % i, [b.visible, Rect2(b.position, b.size)], [true, ui.result.rect(i)])
				var words: Label = b.get_child(0)
				if _wide(words) > Frame.BUTTON.x - 6.0 or words.get_theme_font_size("font_size") != Ui.BIG or words.get_theme_color("font_color") != Ui.GOLD:
					out.append("%s: the button \"%s\" does not fit, or is not in the one look of a button" % [what, words.text])
			ui.resulting = false
	_expect(out, "each ending has its own title", texts.size(), 4)
	# every line it may say next fits its box, and every button's words its button
	var font: Font = Ui.font(Ui.BIG)
	var room: float = ResultView.NEXT.size.x - 40.0 - ResultView.INSIDE
	var longest_region: String = Config.REGIONS.values().map(func(r): return r.name).reduce(func(a, b): return a if a.length() >= b.length() else b)
	for line in [Result.STEP_CHESTS % Config.GEAR_CHESTS.most, Result.STEP_CHESTS_GO, Result.STEP_FINALE, Result.STEP_OPENED % Result.with_subject(longest_region), Result.STEP_MASTERY % Config.MASTERY.most,
			Result.STEP_GEAR % ", ".join(taken.map(func(id): return Config.GEAR[id].name)), Result.STEP_CAMP % Meta.MOST_SHARDS, Result.TIP_LORD, Result.TIP_BOSS, Result.TIP_OUT, Result.TIP_DEAD]:
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.BIG).x > room:
			out.append("a line of what comes next is wider than its box (%d): \"%s\"" % [room, line])
	for act in ResultView.WORDS:
		if font.get_string_size(ResultView.WORDS[act], HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.BIG).x > Frame.BUTTON.x - 6.0:
			out.append("the result's button \"%s\" is wider than a button" % ResultView.WORDS[act])
	if ResultView.RUN.end.y > ResultView.NEXT.position.y or ResultView.NEXT.end.y > Frame.BOTTOM or ResultView.RUN.end.x > ResultView.BOARD.position.x or ResultView.BOARD.end.x > Frame.RIGHT or ResultView.RUN.position.y < Frame.TOP:
		out.append("the result's boxes overlap or leave the frame's place for what a screen holds")
	# a region's endless: its line, with the longest region's short name, fits as a journey's does
	for id in Config.REGIONS:
		ui.resulting = true
		ui.result.show(_info({ "phase": "out", "region": id, "endless": true, "mastery": 0, "character": "woodcutter", "night": 199, "score": 9999999, "place": 1 }))
		ui.frame(w, 0.1)
		if not v.line.text.begins_with(Ui.ENDLESS_IN % Config.REGIONS[id].short) or _rect(v.mark).end.x > Frame.RIGHT - _wide(v.seed_label) - 4.0:
			out.append("the result of %s's endless: its line does not name it, or runs too long: \"%s %s\"" % [id, v.line.text, v.mark.text])
		ui.resulting = false
	# while chests wait, they are counted and nothing is named
	ui.resulting = true
	ui.touch = false
	ui.result.show(_info({ "phase": "clear", "chests": 2 }))
	ui.frame(w, 0.1)
	_expect(out, "chests waiting: counted in the run's box, one button, its key on the line", [v.chest_head.text, v.buttons.filter(func(b): return b.visible).size(), (v.buttons[0].get_child(0) as Label).text, v.hint.text],
		[ResultView.CHESTS_WAIT % 2, 1, ResultView.WORDS[Result.CHESTS], ResultView.KEYS_CHESTS])
	ui.resulting = false
	ui.touch = false
	ui.frame(w, 0.1)
	return out


## The step guide's line: in the view, clear of the touch buttons, over the offer while one is up, under the hint
## when both show; a tap on it (or Q: _flow) skips it, and a tap elsewhere does not.
static func _coach_line(ui) -> Array:
	var out := []
	var w = World.new(1, "knight", "forest")
	ui.coach.start()
	var sword := Rect2(Touch.ATTACK - Vector2.ONE * 23.0, Vector2.ONE * 46.0)
	var dash := Rect2(Touch.DASH - Vector2.ONE * 17.0, Vector2.ONE * 34.0)
	for touching in [false, true]:
		ui.touch = touching
		for id in Coach.STEPS:
			ui.coach.done = {}
			for before in Coach.STEPS.slice(0, Coach.STEPS.find(id)):
				ui.coach.done[before] = true
			ui.coach.fight_steps = 1 if id == "fight" else 0
			w.phase = "pick" if id == "pick" else "night"
			w.player.carrying = id == "feed"
			w.logs = [w.torch + Vector2(60.0, 0.0)]
			for i in 12: # past the offer's deal
				ui.frame(w, 0.1)
			var what := "the step guide's line (%s%s)" % [id, ", on a phone" if touching else ""]
			var r: Rect2 = ui.coach_rect()
			_expect(out, what + ": shown, with its words and how it is done", [ui.coach_box.visible, ui.coach_label.text, ui.coach_how.text.begins_with(Coach.HOW_TOUCH[id] if touching else Coach.HOW_KEYS[id]), ui.coach_how.text.ends_with(Coach.SKIP_TOUCH if touching else Coach.SKIP_KEYS)],
				[true, Coach.WORDS[id], true, true])
			if not VIEW.grow(-2.0).encloses(r) or r.intersects(sword) or r.intersects(dash) or r.size.y > 40.0 or r.size.x > 240.0:
				out.append("%s: it leaves the view, lies on the sword or dash button, or is bigger than a line: %s" % [what, r])
			if r.intersects(Rect2(Vector2.ZERO, Vector2(ui.painter.hud_right(w), Painter.hud_bottom(w)))):
				out.append("%s: it lies on the HUD's top-left panel: %s" % [what, r])
			if id == "pick" and (not ui.box.visible or r.intersects(ui.box.get_global_rect())):
				out.append("%s: it lies on the offer: %s on %s" % [what, r, ui.box.get_global_rect()])
			_expect(out, what + ": the arrow shows only with something to point at", ui.coach_arrow.visible, id in ["log", "feed"])
	ui.touch = false
	w.phase = "night"
	ui.coach.done = { "pick": true }
	ui.show_hint(w, "slime")
	for i in 5: # past its rise into place
		ui.frame(w, 0.1)
	if not ui.hint_box.visible or Rect2(ui.hint_box.position, ui.hint_box.size).intersects(ui.coach_rect()):
		out.append("a first-sight hint and the step guide's line overlap: %s on %s" % [Rect2(ui.hint_box.position, ui.hint_box.size), ui.coach_rect()])
	ui.hint_steps = 0
	# a tap on the line skips it; one beside it steers or swings as ever
	var t = Touch.new()
	t.on = true
	t.mode = "play"
	t.skip_rect = ui.coach_rect()
	var skipped := [0]
	t.skip_pressed.connect(func(): skipped[0] += 1)
	var tap := func(at: Vector2) -> void:
		for down in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.position = at
			e.pressed = down
			t.handle(e)
	tap.call(t.skip_rect.get_center())
	_expect(out, "a tap on the step guide's line skips it and swings nothing", [skipped[0], t.take().keys()], [1, []])
	tap.call(Touch.ATTACK)
	_expect(out, "a tap on the sword button still swings", [skipped[0], t.take().keys()], [1, ["attack"]])
	t.skip_rect = Rect2()
	tap.call(Vector2(240.0, 255.0))
	_expect(out, "with no line up, a tap where it was skips nothing", skipped[0], 1)
	t.free()
	# under a screen, or off, nothing of it shows
	ui.paused = true
	ui.frame(w, 0.1)
	_expect(out, "under a screen the step guide's line and arrow are hidden", [ui.coach_box.visible, ui.coach_arrow.visible, ui.coach_rect()], [false, false, Rect2()])
	ui.paused = false
	ui.coach.skip()
	ui.frame(w, 0.1)
	_expect(out, "skipped, it is gone", [ui.coach_box.visible, ui.coach_arrow.visible], [false, false])
	return out


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])
