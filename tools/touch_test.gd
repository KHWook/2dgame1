## The touch controls (src/touch.gd) give the actions they claim: the stick's directions (all of
## Config.STICK_DIRECTIONS, not snapped to eight), its dead zone and the way it holds a direction and a walk against a
## trembling thumb, the ring following the thumb, the keeper walking at full speed the way it points, the big sword
## button and any tap on the right half below the HUD swinging, the dash button beside it, the sword held
## while a second thumb steers, each tap pressed once (D6), dash only with the upgrade, nothing steered while the cards
## are up, the tap that restarts only after the end has shown a moment, the "?" button bringing the start screen back
## (as H does) while playing or paused, a key press hiding it all, and the scaling chosen for common phone screens.
extends RefCounted

const GearTest := preload("res://tools/gear_test.gd")
const LayoutTest := preload("res://tools/layout_test.gd")
const Frame := preload("res://src/frame.gd")
const Touch := preload("res://src/touch.gd")
const Config := preload("res://src/sim/config.gd")
const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Guide := preload("res://src/guide.gd")
const Ui := preload("res://src/ui.gd")
const Chooser := preload("res://src/chooser.gd")
const Picker := preload("res://src/picker.gd")
const Main := preload("res://src/main.gd")
const Winbox := preload("res://src/winbox.gd")
const Records := preload("res://src/records.gd")
const Painter := preload("res://src/art/painter.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")
const Meta := preload("res://src/meta.gd")
const ResultTest := preload("res://tools/result_test.gd")

const AT := Vector2(100.0, 180.0) # where the left thumb lands


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_stick())
	out.append_array(_buttons())
	out.append_array(_modes())
	out.append_array(_help())
	out.append_array(_guide())
	out.append_array(_chooser())
	out.append_array(_picker())
	out.append_array(_reroll())
	out.append_array(_journey())
	out.append_array(_camp())
	out.append_array(_scaling())
	out.append_array(_locked_cards())
	out.append_array(_winbox())
	out.append_array(_let_go())
	out.append_array(_end_boxes())
	out.append_array(_music_button())
	out.append_array(_numbers_button())
	out.append_array(ResultTest.run()) # a run's result screen and the step guide (tools/result_test.gd)
	out.append_array(GearTest.screens()) # the equipment screen and the chests (tools/gear_test.gd)
	out.append_array(LayoutTest.run()) # nothing on the screen covers anything else (tools/layout_test.gd)
	return out


## A locked character's card cannot be taken by a tap, its number or Enter, and the screen opens on an open card
## instead; the others are taken as ever. The long night's button answers only once it is open: a tap let go on it,
## or L, turns it on and off; it is thumb-sized, on the screen, clear of the cards and the line of keys.
static func _locked_cards() -> Array:
	var out := []
	var ids: Array = Chooser.ids()
	var c = Chooser.new()
	c.show("mage", ["woodcutter", "mage"])
	c.frame(Chooser.WAIT)
	if c.focus != ids.find("knight"):
		out.append("the choosing screen opens on a locked card (focus %d)" % c.focus)
	for i in [ids.find("woodcutter"), ids.find("mage")]:
		var mid: Vector2 = Chooser.rect(i).get_center()
		c.press(mid)
		var tapped: String = c.release(mid)
		c.focus = i
		if tapped != "" or c.key(Chooser.PICK_KEYS[i]) != "" or c.key(KEY_ENTER) != "" or not c.open:
			out.append("a locked card (%s) is taken by a tap, its number or Enter" % ids[i])
	var open_mid: Vector2 = Chooser.rect(ids.find("knight")).get_center()
	c.press(open_mid)
	if c.release(open_mid) != "knight":
		out.append("beside locked cards, a tap on the open one does not take it")
	c.show("knight", ["mage"])
	c.frame(Chooser.WAIT)
	if c.key(KEY_2) != "woodcutter":
		out.append("a card opened since is not taken by its number")
	var button: Vector2 = Chooser.LONG.get_center()
	c.show("knight")
	c.frame(Chooser.WAIT)
	c.press(button)
	c.release(button)
	c.key(Chooser.LONG_KEY)
	if c.long or not c.open:
		out.append("the long night is turned on before a win has opened it")
	c.show("knight", [], true)
	c.press(button) # pressed while deaf
	c.frame(Chooser.WAIT)
	c.release(button)
	if c.long:
		out.append("a press begun before the choosing screen listens turns the long night on")
	var states := []
	for i in 2:
		c.press(button)
		c.release(button)
		states.append(c.long)
	c.key(Chooser.LONG_KEY)
	states.append(c.long)
	c.press(button)
	c.release(open_mid) # slid off the button onto a card: neither
	states.append([c.long, c.open])
	if states != [true, false, true, [true, true]]:
		out.append("a tap on the long night's button, or L, does not turn it on and off (and nothing else): %s" % [states])
	if c.key(KEY_1) != "knight" or not c.long:
		out.append("the long night turned on does not stay on when a card is taken")
	c.show("knight", [], false)
	if c.long:
		out.append("the long night stays on when it is no longer open")
	var r: Rect2 = Chooser.LONG
	if not Rect2(Vector2.ZERO, Touch.VIEW).encloses(r.grow(Chooser.PAD)) or r.size.x < 40.0 or r.size.y < 16.0:
		out.append("the long night's button is off the screen or smaller than a thumb: %s" % r)
	if r != Frame.right_button(0) or r.intersects(Frame.HINT) or range(ids.size()).any(func(i): return Chooser.rect(i).grow(Chooser.PAD).intersects(r.grow(Chooser.PAD))):
		out.append("the long night's button is not the last of the frame's line of buttons, clear of the cards and the line of keys: %s" % r)
	if Chooser.PICK_KEYS.has(Chooser.LONG_KEY) or Chooser.START_KEYS.has(Chooser.LONG_KEY) or Chooser.NEXT_KEYS.has(Chooser.LONG_KEY) or Chooser.BACK_KEYS.has(Chooser.LONG_KEY):
		out.append("the long night's key is also one of the choosing screen's other keys")
	return out


## The win box hears nothing for Winbox.WAIT seconds (the keeper was swinging a moment ago), then Enter or Space keeps
## the run going and R starts a new one; no other key answers. On a phone only its two buttons answer, after
## Touch.REST: a tap anywhere else does nothing. Under an ending the same-seed button asks for the same seed, and a
## tap anywhere else starts again.
static func _winbox() -> Array:
	var out := []
	var b = Winbox.new()
	b.show()
	b.frame(Winbox.WAIT * 0.9)
	if b.key(KEY_SPACE) != "" or b.key(KEY_ENTER) != "" or b.key(KEY_R) != "":
		out.append("the win box answers a key in its first %.1f s" % Winbox.WAIT)
	b.frame(Winbox.WAIT * 0.2)
	var keys := [b.key(KEY_ENTER), b.key(KEY_SPACE), b.key(KEY_KP_ENTER), b.key(KEY_R), b.key(KEY_X), b.key(KEY_T), b.key(KEY_ESCAPE)]
	if keys != ["go_on", "go_on", "go_on", "restart", "", "", ""]:
		out.append("the win box's keys are not Enter and Space to go on and R for a new run, and nothing else: %s" % [keys])
	b.close()
	if b.key(KEY_ENTER) != "":
		out.append("the win box answers a key once it is closed")
	var go := Rect2(150.0, 180.0, 80.0, 18.0)
	var anew := Rect2(250.0, 180.0, 64.0, 18.0)
	var t = _fresh()
	t.mode = "won"
	t.targets = { "go_on": go, "restart": anew }
	t.frame(Touch.REST / 2.0)
	_touch(t, 0, go.get_center())
	_touch(t, 0, go.get_center(), false)
	if not t.take().is_empty():
		out.append("a tap answers the win box before it has shown for %.1f s" % Touch.REST)
	t.frame(Touch.REST)
	for at in [AT, Touch.ATTACK, Vector2(240.0, 60.0), go.get_center() + Vector2(0.0, go.size.y / 2.0 + Touch.TARGET_PAD + 2.0)]:
		_touch(t, 0, at)
		_touch(t, 0, at, false)
	if not t.take().is_empty() or not _held(t).is_empty():
		out.append("a tap beside the win box's buttons answers it")
	_touch(t, 0, go.get_center())
	_touch(t, 0, go.get_center(), false)
	var went: Array = t.take().keys()
	_touch(t, 0, anew.get_center() + Vector2(anew.size.x / 2.0 + Touch.TARGET_PAD - 1.0, 0.0))
	var started: Array = t.take().keys()
	if went != ["go_on"] or started != ["restart"]:
		out.append("the win box's buttons do not give go_on and restart: %s, %s" % [went, started])
	t.mode = "off" # a run that ended: its result is a screen, and no tap under one asks the touch controls for anything
	t.targets = {}
	t.frame(Touch.REST * 2.0)
	_touch(t, 1, anew.get_center())
	_touch(t, 1, AT)
	if not t.take().is_empty() or t.box_press(AT) != "":
		out.append("a tap under a run's result screen asks the touch controls for something: no tap there may start a run")
	t.free()
	return out


## A key let go is let go whatever is on screen. The win box, the guide (H in the middle of a run) and the choosing
## screen take every press, but a key that was down when one of them came up and is released under it is no longer
## held when it closes: the keeper does not walk on by itself. main.gd's own input function is given the release.
static func _let_go() -> Array:
	var out := []
	for screen in ["winning", "intro", "choosing"]:
		var main = Main.new()
		main.held = { "up": true, "attack": true }
		main.set(screen, true)
		var e := InputEventKey.new()
		e.keycode = KEY_W
		e.pressed = false
		main._unhandled_input(e)
		if main.held.keys() != ["attack"]:
			out.append("W let go while main.gd's %s is on is still held when it goes off: %s" % [screen, main.held.keys()])
		main.free()
	return out


## Sorts a box's containers now, top down, so that its buttons are where a frame would draw them.
static func _settle(node: Node) -> void:
	if node is Container:
		node.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in node.get_children():
		_settle(c)


## The boxes the real Ui lays out, with the list of records full, wins to list, two characters just opened and a big
## build held: the ending's (of a run that won and went on) and the win's both fit the view; each has its two
## buttons side by side, thumb-sized, apart, inside the box; Ui.targets gives src/touch.gd both buttons of either
## box, and a tap at each one's middle gives its action, as a mouse click there does (_box_clicks).
static func _end_boxes() -> Array:
	var out := []
	var file := "user://records_touch_test.json"
	DirAccess.remove_absolute(file)
	var records = Records.new(file)
	for i in Records.KEEP:
		records.add({ "score": 12345 + i, "night": 14, "seed": 999999, "picks": [], "date": "2026-11-%02d 10:00:00" % (i + 1), "char": Chooser.ids()[i % 3], "won": i % 2 == 0, "mode": "long" })
	records.wins = { "knight": 12, "woodcutter": 3, "mage": 7 }
	records.fresh = ["woodcutter", "mage", Records.LONG]
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var w = World.new(999999, "mage")
	ui.setup(Painter.new(1), records, Node2D.new(), 0, w)
	var slotted := func(side: String) -> Array:
		return Config.UPGRADES.keys().filter(func(id): return World.side(id) == side and World.takes_slot(id) and World.open_to(id, "mage") and not Config.UPGRADES[id].has("needs")).slice(0, Config.BUILD.slots[side])
	w.picks = slotted.call("torch") + slotted.call("keeper") + Config.UPGRADES.keys().filter(func(id): return not World.takes_slot(id) and World.open_to(id, "mage"))
	w.night = 14
	w.score = 123456
	w.won = true
	var view := Rect2(Vector2.ZERO, Touch.VIEW)
	for touching in [false, true]:
		for win in [true]: # an ending has a screen of its own (tools/result_test.gd)
			var what := "the win box%s" % (" on a phone" if touching else "")
			w.phase = "pick"
			ui.winning = win
			ui.touch = touching
			ui.frame(w, 0.1)
			ui.frame(w, 0.1)
			_settle(ui.box)
			var size: Vector2 = ui.box.get_combined_minimum_size()
			if size.x > view.size.x or size.y > view.size.y:
				out.append("%s does not fit the view: %s" % [what, size])
			if (view.size.x - size.x) / 2.0 < Painter.HUD_PICKS.x + Config.BUILD.slots.torch * Painter.TILE_STEP.x:
				out.append("%s is so wide (%s) that it lies over the HUD's slots, top left" % [what, size])
			if not ui.box.visible or not ui.end_buttons.visible or not ui.opened_line.visible:
				out.append("%s does not show its buttons, what was opened%s" % [what, "" if win else ", the records or that the run was won"])
			var a: Rect2 = ui.first_box.get_global_rect()
			var b: Rect2 = ui.second_box.get_global_rect()
			var inside: Rect2 = ui.box.get_global_rect()
			if not inside.encloses(a) or not inside.encloses(b) or not view.encloses(a.grow(Touch.TARGET_PAD)) or not view.encloses(b.grow(Touch.TARGET_PAD)):
				out.append("%s's buttons are not inside it and the view: %s, %s in %s" % [what, a, b, inside])
			if a.grow(Touch.TARGET_PAD).intersects(b.grow(Touch.TARGET_PAD)) or a.size.x < Ui.BUTTON.x or b.size.x < Ui.BUTTON.x or a.size.y < Ui.BUTTON.y or b.size.y < Ui.BUTTON.y:
				out.append("%s's buttons touch or are smaller than a thumb: %s, %s" % [what, a, b])
			var want := { "go_on": a, "restart": b }
			if ui.targets(w) != want:
				out.append("%s hands the touch controls %s, not %s" % [what, ui.targets(w), want])
			var t = _fresh()
			t.mode = "won"
			t.targets = ui.targets(w)
			t.frame(Touch.REST)
			for action in want:
				_touch(t, 0, want[action].get_center())
				var got: Array = t.take().keys()
				if got != [action]:
					out.append("a tap in the middle of %s's %s button gives %s" % [what, action, got])
			t.free()
			var said := [ui.first_words.text, ui.second_words.text]
			var words := [Ui.GO_ON, Ui.NEW]
			if said != words:
				out.append("%s's buttons say %s, not %s" % [what, said, words])
			# no button names its key: the keys are on the line under the buttons, which a phone does not show
			var keys: String = Ui.WIN_KEYS
			if ui.end_keys.visible == touching or ui.end_keys.text != keys or (not touching and not inside.encloses(LayoutTest.text_rect(ui.end_keys))):
				out.append("%s's line of keys is not \"%s\" under its buttons (hidden on a phone): \"%s\", shown %s" % [what, keys, ui.end_keys.text, ui.end_keys.visible])
			var looks := [] # over a second of frames: how solid each button and its words are
			for i in 10:
				ui.frame(w, 0.1)
				for n in [ui.first_words, ui.second_words, ui.first_box, ui.second_box, ui.end_buttons]:
					if not looks.has(n.modulate.a * n.self_modulate.a):
						looks.append(n.modulate.a * n.self_modulate.a)
			var edges: Array = [ui.first_box, ui.second_box].map(func(n): return (n.get_theme_stylebox("panel") as StyleBoxFlat).border_color.get_luminance())
			var fills: Array = [ui.first_box, ui.second_box].map(func(n): return (n.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.get_luminance())
			if ui.opened_line.text != Ui.OPENED % ", ".join([Config.CHARACTERS.woodcutter.name, Config.CHARACTERS.mage.name, Ui.LONG_NAME]):
				out.append("%s does not name what the records say this run opened, the long night among them: %s" % [what, ui.opened_line.text])
			if looks != [1.0]:
				out.append("%s's buttons or their words are not steady and solid, so one reads as switched off: over a second they are %s" % [what, looks])
			if edges[0] <= edges[1] or fills[0] <= fills[1]:
				out.append("%s's first button is not told apart by a brighter edge and fill: edges %s, fills %s" % [what, edges, fills])
			out.append_array(_box_clicks(ui, records, w, win, what))
	w.phase = "night"
	ui.winning = false
	ui.frame(w, 0.1)
	if not ui.targets(w).is_empty():
		out.append("the touch controls are handed buttons while no box is up: %s" % [ui.targets(w)])
	# The choosing screen: a locked card says what opens it, an open one what the character does; a crown and a count
	# on the cards that have won; the long night's button where it answers.
	ui.choosing = true
	ui.chooser.show("knight", ["mage"], true)
	records.wins = { "woodcutter": 3 }
	ui.frame(w, 0.1)
	var cards: Array = ui.choose_cards
	var mage: int = Chooser.ids().find("mage")
	var woodcutter: int = Chooser.ids().find("woodcutter")
	if not cards[mage].lock.visible or cards[mage].text.text.replace("\n", " ") != Ui.LOCKED % Config.UNLOCKS.opens.mage or cards[woodcutter].lock.visible or cards[woodcutter].text.text.replace("\n", " ") != Config.CHARACTERS.woodcutter.text:
		out.append("a locked card does not show its lock and what opens it, or an open one does: %s / %s" % [cards[mage].text.text, cards[woodcutter].text.text])
	if not cards[woodcutter].crown.visible or cards[woodcutter].wins.text != Ui.WINS % 3 or cards[mage].crown.visible or cards[0].wins.visible:
		out.append("the cards do not mark who has won, and how often")
	if not ui.choose_long.visible or ui.choose_long.position != Chooser.LONG.position or ui.choose_long.get_combined_minimum_size().x > Chooser.LONG.size.x or ui.choose_long.get_combined_minimum_size().y > Chooser.LONG.size.y:
		out.append("the long night's button is not drawn where it answers: %s, %s" % [ui.choose_long.position, ui.choose_long.get_combined_minimum_size()])
	for locks in [["mage"], []]: # every card holds its words, locked or open, with its crown
		ui.chooser.show("knight", locks, true)
		ui.frame(w, 0.1)
		for i in cards.size():
			var need: Vector2 = cards[i].card.get_combined_minimum_size()
			if need.y > Chooser.CARD.y or need.x > Chooser.CARD.x:
				out.append("card %d's words do not fit it (%s locked): it needs %s of %s" % [i + 1, locks, need, Chooser.CARD])
	ui.choosing = false
	out.append_array(_camp_words(ui, w, records))
	ui.free()
	DirAccess.remove_absolute(file)
	return out


## Every row of the camp holds its words, on every tab and page, at every level an item can be at (Ui.camp_words:
## what its next level does after "다음:", with what it does now before that where there is room; its last after
## "최대:"), and locked (a character not open, a region not cleared). Every level's line says which it is.
static func _camp_words(ui, w, records) -> Array:
	var out := []
	var file := "user://meta_touch_test.json"
	DirAccess.remove_absolute(file)
	var store = Meta.new(file)
	store.saves = false
	ui.meta = store
	ui.camping = true
	var most := 0
	for t in Camp.tabs():
		for key in Camp.items_of(t):
			most = maxi(most, Meta.row(key).levels.size())
	for opened in [["knight"], Config.CHARACTERS.keys()]:
		records.opened = opened
		store.regions = {} if opened.size() == 1 else { "forest": { "cleared": true } }
		for t in Camp.tabs():
			for n in most + 1:
				store.levels = {}
				store.chars = {}
				for key in Camp.items_of(t):
					var at := mini(n, Meta.row(key).levels.size())
					if "/" in key:
						if not store.chars.has(t):
							store.chars[t] = {}
						store.chars[t][key.get_slice("/", 1)] = at
					else:
						store.levels[key] = at
				ui.camp.show(t)
				for page in Camp.pages_of(t):
					ui.camp.page = page
					ui.frame(w, 0.1)
					for i in ui.camp_rows.size():
						var r: Dictionary = ui.camp_rows[i]
						var need: Vector2 = r.frame.get_combined_minimum_size()
						if r.frame.visible and (need.x > Camp.ROW.x or need.y > Camp.ROW.y):
							out.append("the camp's row for %s (level %d) does not hold its words: it needs %s of %s (%s)" % [ui.camp.shown()[i], n, need, Camp.ROW, r.text.text])
						var open_row: bool = r.frame.visible and not r.text.text.begins_with(Ui.CAMP_LOCKED_ROW.left(3))
						if open_row and not (r.text.text.begins_with(Ui.CAMP_NEXT.left(3)) or r.text.text.begins_with(Ui.CAMP_NOW_NEXT.left(3)) or r.text.text.begins_with(Ui.CAMP_MOST.left(3))):
							out.append("the camp's row for %s (level %d) does not say whether its line is now, next or the most: %s" % [ui.camp.shown()[i], n, r.text.text])
	ui.camping = false
	ui.frame(w, 0.1)
	DirAccess.remove_absolute(file)
	return out


## The note button turns the music on and off (as M does) while playing or paused, and is nothing else: it holds no
## action, does not swing, pause or bring the start screen back, and does not answer while the cards are up. It is
## on the screen, apart from the "?" and pause buttons.
static func _music_button() -> Array:
	var out := []
	var t = _fresh()
	var count := { "music": 0, "pause": 0, "help": 0 }
	t.music_pressed.connect(func(): count.music += 1)
	t.pause_pressed.connect(func(): count.pause += 1)
	t.help_pressed.connect(func(): count.help += 1)
	_touch(t, 0, Touch.MUSIC)
	_touch(t, 0, Touch.MUSIC, false)
	if count != { "music": 1, "pause": 0, "help": 0 } or not t.take().is_empty() or not _held(t).is_empty():
		out.append("a tap on the note button while playing is not the music's toggle alone: %s" % [count])
	t.mode = "paused"
	_touch(t, 0, Touch.MUSIC + Vector2(Touch.MUSIC_REACH - 1.0, 0.0))
	_touch(t, 0, Touch.MUSIC, false)
	if count != { "music": 2, "pause": 0, "help": 0 }:
		out.append("a tap on the note button while paused does not toggle the music, or also goes on: %s" % [count])
	for mode in ["pick", "won", "off"]:
		t.mode = mode
		t.frame(Touch.REST)
		_touch(t, 0, Touch.MUSIC)
		_touch(t, 0, Touch.MUSIC, false)
	if count.music != 2:
		out.append("the note button answers where it is not drawn (the cards, the win, the start screen)")
	if Touch.MUSIC.distance_to(Touch.HELP) < Touch.MUSIC_REACH + Touch.HELP_REACH or Touch.MUSIC.distance_to(Touch.PAUSE) < Touch.MUSIC_REACH + Touch.PAUSE_REACH:
		out.append("the note button and the buttons beside it both answer one tap")
	if not Rect2(Vector2.ZERO, Touch.VIEW).grow(-Touch.EDGE + 5.0).has_point(Touch.MUSIC) or Touch.MUSIC.y > Touch.STICK_TOP:
		out.append("the note button is off the screen or where the thumbs play: %s" % Touch.MUSIC)
	if Main.MUSIC_KEY != KEY_M or Main.KEYS.has(KEY_M) or Chooser.LONG_KEY == KEY_M or Winbox.GO_KEYS.has(KEY_M) or Winbox.NEW_KEYS.has(KEY_M):
		out.append("M is not the music's key alone")
	t.free()
	return out


## The "20" button turns the blows' numbers on and off (as N does), only while paused: while playing the spot is the
## field's (a tap there swings, as anywhere on the right), and it answers nowhere else. It is on the screen, apart
## from the note button.
static func _numbers_button() -> Array:
	var out := []
	var t = _fresh()
	var count := { "numbers": 0, "music": 0, "pause": 0, "help": 0 }
	t.numbers_pressed.connect(func(): count.numbers += 1)
	t.music_pressed.connect(func(): count.music += 1)
	t.pause_pressed.connect(func(): count.pause += 1)
	t.help_pressed.connect(func(): count.help += 1)
	t.mode = "paused"
	_touch(t, 0, Touch.NUMBERS + Vector2(0.0, Touch.NUMBERS_REACH - 1.0))
	_touch(t, 0, Touch.NUMBERS, false)
	if count != { "numbers": 1, "music": 0, "pause": 0, "help": 0 }:
		out.append("a tap on the numbers button while paused is not the numbers' toggle alone: %s" % [count])
	for mode in ["play", "pick", "won", "off"]:
		t.mode = mode
		t.frame(Touch.REST)
		_touch(t, 0, Touch.NUMBERS)
		_touch(t, 0, Touch.NUMBERS, false)
	if count.numbers != 1:
		out.append("the numbers button answers where it is not drawn (playing, the cards, the win, the start screen)")
	if Touch.NUMBERS.distance_to(Touch.MUSIC) < Touch.NUMBERS_REACH + Touch.MUSIC_REACH:
		out.append("the numbers button and the note button both answer one tap")
	if not Rect2(Vector2.ZERO, Touch.VIEW).grow(-Touch.EDGE + 5.0).has_point(Touch.NUMBERS) or Touch.NUMBERS.y > Touch.STICK_TOP:
		out.append("the numbers button is off the screen or where the thumbs play: %s" % Touch.NUMBERS)
	if Main.NUMBERS_KEY != KEY_N or Main.KEYS.has(KEY_N) or Main.NUMBERS_KEY == Main.MUSIC_KEY or Chooser.LONG_KEY == KEY_N or Winbox.GO_KEYS.has(KEY_N) or Winbox.NEW_KEYS.has(KEY_N):
		out.append("N is not the numbers' key alone")
	t.free()
	return out


## A mouse button going down at a point, given to main.gd's own input function. from_touch: the click Godot makes of
## a touch, which is not the mouse's.
static func _click(main, at: Vector2, button := MOUSE_BUTTON_LEFT, from_touch := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = at
	e.pressed = true
	if from_touch:
		e.device = InputEvent.DEVICE_ID_EMULATION
	main._unhandled_input(e)


## A left click of the mouse on a button of the box the Ui has laid out (the win's, or an ending's) does what a tap
## there does, through main.gd's own input function: on the win box "go_on" takes it away, and not in its first
## Winbox.WAIT seconds; on an ending the two buttons press "restart" and "retry" for the next step, and not in its
## first Touch.REST seconds. A click beside the buttons, another mouse button, and the click Godot makes of a touch
## (the touch has answered already) do nothing.
static func _box_clicks(ui, records, w, win: bool, what: String) -> Array:
	var out := []
	var main = Main.new()
	main.ui = ui
	main.records = records
	main.world = w
	main.touch = Touch.new()
	main.touch.mode = "won"
	main.touch.targets = ui.targets(w)
	main.winning = win
	var first: Rect2 = ui.first_box.get_global_rect()
	var second: Rect2 = ui.second_box.get_global_rect()
	var beside := [ui.box.get_global_rect().position + Vector2(3.0, 3.0), Vector2(2.0, 2.0), first.get_center() - Vector2(0.0, first.size.y / 2.0 + Touch.TARGET_PAD + 2.0)]
	var state := func() -> Array:
		return [main.winning, main.choosing, main.pending.keys()]
	var idle := [win, false, []]
	ui.winbox.show()
	main.touch.frame(Touch.REST * 0.9)
	ui.winbox.frame(Touch.REST * 0.9)
	_click(main, first.get_center())
	_click(main, second.get_center())
	if state.call() != idle:
		out.append("a click on %s's buttons answers before it has shown for %.1f s: %s" % [what, Touch.REST, state.call()])
	main.touch.frame(Touch.REST * 0.2)
	ui.winbox.frame(Touch.REST * 0.2)
	if win:
		_click(main, first.get_center())
		if state.call() != idle or main.touch.box_press(first.get_center()) != "go_on":
			out.append("a click on %s's first button answers %.1f s after it opened, before its %.1f s are over: %s" % [what, Touch.REST * 1.1, Winbox.WAIT, state.call()])
		ui.winbox.frame(Winbox.WAIT)
	for at in beside:
		_click(main, at)
	_click(main, first.get_center(), MOUSE_BUTTON_RIGHT)
	_click(main, second.get_center(), MOUSE_BUTTON_LEFT, true)
	if state.call() != idle:
		out.append("a click beside %s's buttons, a right click on one, or the click made of a touch answers it: %s" % [what, state.call()])
	if win:
		if main.touch.box_press(second.get_center()) != "restart":
			out.append("a click on %s's second button does not ask for a new run: %s" % [what, main.touch.box_press(second.get_center())])
		_click(main, first.get_center())
		if state.call() != [false, false, []] or ui.winning or ui.winbox.open:
			out.append("a click on %s's first button does not take the box away and keep the run going: %s" % [what, state.call()])
	main.touch.free()
	main.free()
	return out


static func _touch(t, index: int, at: Vector2, down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	t.handle(e)


static func _drag(t, index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	t.handle(e)


static func _fresh():
	var t = Touch.new()
	t.mode = "play"
	return t


static func _held(t) -> Array:
	var keys: Array = t.held().keys()
	keys.sort()
	return keys


static func _stick() -> Array:
	var out := []
	var t = _fresh()
	var n: int = Config.STICK_DIRECTIONS
	if t.on:
		out.append("the controls show before any touch on a device without a touch screen")
	for i in n: # every direction the stick has, pushed straight at it
		_touch(t, 0, AT)
		_drag(t, 0, AT + Vector2.from_angle(TAU * i / n) * 10.0)
		if t.steer() != i:
			out.append("the stick pushed at direction %d steers %d" % [i, t.steer()])
		if not _held(t).is_empty():
			out.append("the stick also holds actions: %s" % [_held(t)])
		_touch(t, 0, AT, false)
	if not t.on:
		out.append("a touch does not show the controls")
	for index in [-1560278124, -1, 2734689172 & 0x7fffffff]: # iOS Safari's touch.identifier, as Godot's web build passes it (32 bits, so often negative)
		_touch(t, index, AT)
		_drag(t, index, AT + Vector2(10.0, 0.0))
		if t.steer() != 0:
			out.append("a thumb whose touch index is %d does not steer (%d): the stick takes every 32-bit index" % [index, t.steer()])
		_touch(t, index, AT, false)
		if t.steer() != -1:
			out.append("a thumb lifted with touch index %d still steers" % index)
	_touch(t, 0, AT)
	_drag(t, 0, AT + Vector2(Touch.DEAD - 1.0, 0.0))
	if t.steer() != -1:
		out.append("a thumb inside the dead zone walks: %d" % t.steer())
	_drag(t, 0, AT + Vector2(0.0, -10.0).rotated(0.3)) # a little right of straight up: that way, not snapped to up
	var up_right := posmod(roundi((-PI / 2.0 + 0.3) / (TAU / n)), n)
	if t.steer() != up_right:
		out.append("a thumb pushed a little right of straight up steers %d, not %d" % [t.steer(), up_right])
	_drag(t, 0, AT + Vector2(Touch.DEAD_STOP + 0.5, 0.0)) # back nearly to the middle, but past DEAD_STOP: still walks
	if t.steer() != 0:
		out.append("a walking thumb drawn back inside the start dead zone stops (or turns): %d" % t.steer())
	_drag(t, 0, AT + Vector2(Touch.DEAD_STOP - 0.5, 0.0))
	if t.steer() != -1:
		out.append("a thumb back inside DEAD_STOP still walks: %d" % t.steer())
	_drag(t, 0, AT + Vector2(10.0, 0.0))
	var step := TAU / n
	_drag(t, 0, AT + Vector2(10.0, 0.0).rotated(step * 0.55)) # past the half-way line to the next, short of TURN_HOLD
	if t.steer() != 0:
		out.append("a thumb resting just past the boundary to the next direction flips to it: %d" % t.steer())
	_drag(t, 0, AT + Vector2(10.0, 0.0).rotated(step * (Touch.TURN_HOLD + 0.1)))
	if t.steer() != 1:
		out.append("a thumb turned past TURN_HOLD does not turn: %d" % t.steer())
	_drag(t, 0, AT + Vector2(60.0, 0.0)) # far right: the ring follows, so turning back answers at once
	_drag(t, 0, AT + Vector2(60.0 - Touch.REACH - Touch.DEAD - 1.0, 0.0))
	if t.steer() != n / 2:
		out.append("after a long push right, turning back does not walk left at once: %d" % t.steer())
	_touch(t, 0, AT, false)
	if t.steer() != -1:
		out.append("letting go of the stick still walks: %d" % t.steer())
	_touch(t, 0, Vector2(100.0, Touch.STICK_TOP - 10.0)) # on the HUD's top-left panel
	_drag(t, 0, Vector2(130.0, Touch.STICK_TOP - 10.0))
	if t.steer() != -1:
		out.append("a thumb on the HUD panel starts the stick")
	_touch(t, 0, Vector2.ZERO, false)
	_touch(t, 0, Vector2(Touch.VIEW.x - 120.0, 150.0)) # the right half, away from the buttons
	_drag(t, 0, Vector2(Touch.VIEW.x - 150.0, 150.0))
	if t.steer() != -1:
		out.append("a thumb on the right half steers")
	_touch(t, 0, Vector2.ZERO, false)
	t.mode = "pick"
	_touch(t, 0, AT)
	_drag(t, 0, AT + Vector2(10.0, 0.0))
	if t.steer() != -1:
		out.append("the stick steers while the cards are up")
	_touch(t, 0, AT, false)
	t.free()
	# The simulation: the stick walks the keeper at full speed exactly the way it points, and faces it there; the
	# keys are read as before when it is not pushed.
	for i in [0, 5, 21, 40]:
		var w = World.new(1)
		w.phase = "night"
		w.offer = []
		var from: Vector2 = w.player.pos
		var f := InputFrame.new()
		f.stick = i
		w.step(f)
		var want := Vector2.from_angle(TAU * i / n)
		if not (w.player.pos - from).normalized().is_equal_approx(want) or not is_equal_approx((w.player.pos - from).length(), Config.PLAYER.speed * Config.STEP) or not w.player.face.is_equal_approx(want):
			out.append("the stick at %d moves the keeper by %s facing %s, not %s at full speed" % [i, w.player.pos - from, w.player.face, want])
	var k = World.new(1)
	k.phase = "night"
	k.offer = []
	var kf := InputFrame.new()
	kf.held["left"] = true
	var kfrom: Vector2 = k.player.pos
	k.step(kf)
	if not (k.player.pos - kfrom).is_equal_approx(Vector2.LEFT * Config.PLAYER.speed * Config.STEP):
		out.append("with the stick let go, the keys no longer walk the keeper as before")
	return out


static func _buttons() -> Array:
	var out := []
	var t = _fresh()
	_touch(t, 0, AT)
	_drag(t, 0, AT + Vector2(10.0, 0.0))
	_touch(t, 1, Touch.ATTACK + Vector2(5.0, 5.0))
	if _held(t) != ["attack"] or t.steer() != 0:
		out.append("walking and the sword at once hold %s steering %d" % [_held(t), t.steer()])
	if t.take().keys() != ["attack"]:
		out.append("the sword's tap is not pressed")
	if not t.take().is_empty():
		out.append("one tap of the sword is pressed for more than one step")
	_touch(t, 1, Touch.ATTACK, false)
	if not _held(t).is_empty() or t.steer() != 0:
		out.append("letting go of the sword stops the walk, or keeps the sword: %s" % [_held(t)])
	for spot in [Touch.ATTACK + Vector2(-30.0, 20.0), Vector2(Touch.VIEW.x / 2.0 + 4.0, Touch.STICK_TOP + 2.0), Vector2(Touch.VIEW.x - 60.0, 120.0)]:
		_touch(t, 1, spot) # anywhere on the right half below the HUD swings, past the drawn button too
		if not t.take().has("attack"):
			out.append("a tap on the right half at %s does not swing" % spot)
		_touch(t, 1, spot, false)
	_touch(t, 1, Vector2(Touch.VIEW.x - 60.0, Touch.STICK_TOP - 8.0)) # up by the score: not a swing
	if t.take().has("attack"):
		out.append("a tap on the HUD's top-right swings")
	_touch(t, 1, Vector2.ZERO, false)
	var big: Texture2D = Touch.Sprites.texture("button")
	if big.get_width() < 40 or Touch.ATTACK_REACH < big.get_width() / 2.0:
		out.append("the sword button is %d pixels across (want 40 or more) and answers %d from its middle" % [big.get_width(), Touch.ATTACK_REACH])
	var mid: Texture2D = Touch.Sprites.texture("button_mid")
	if mid.get_width() < 30 or Touch.DASH_REACH < mid.get_width() / 2.0:
		out.append("the dash button is %d pixels across (want 30 or more) and answers %d from its middle" % [mid.get_width(), Touch.DASH_REACH])
	if Touch.ATTACK.distance_to(Touch.DASH) <= Touch.ATTACK_REACH + Touch.DASH_REACH:
		out.append("a tap can reach both the sword and the dash button")
	for b in [[Touch.ATTACK, big], [Touch.DASH, mid]]:
		var r: float = b[1].get_width() / 2.0
		if b[0].x + r > Touch.VIEW.x - Touch.EDGE or b[0].y + r > Touch.VIEW.y - Touch.EDGE or b[0].y - r < Touch.STICK_TOP or b[0].x - r < Touch.VIEW.x / 2.0:
			out.append("a button at %s comes within %d pixels of the screen's edge, onto the HUD, or onto the stick's half" % [b[0], Touch.EDGE])
	_touch(t, 2, Touch.DASH)
	if t.take().keys() != ["attack"]:
		out.append("without the dash upgrade a tap where its button would be is a swing, as anywhere on the right half")
	_touch(t, 2, Touch.DASH, false)
	t.dash_shown = true
	_touch(t, 2, Touch.DASH)
	if t.take().keys() != ["dash"]:
		out.append("dash is not pressed (alone) with the dash upgrade")
	_touch(t, 2, Touch.DASH, false)
	var paused := [0]
	t.pause_pressed.connect(func(): paused[0] += 1)
	_touch(t, 3, Touch.PAUSE)
	if paused[0] != 1:
		out.append("the pause button does not pause")
	t.free()
	return out


static func _modes() -> Array:
	var out := []
	var t = _fresh()
	t.mode = "pick"
	_touch(t, 0, AT)
	_drag(t, 0, AT + Vector2(10.0, 0.0))
	_touch(t, 1, Touch.ATTACK)
	if not _held(t).is_empty() or not t.take().is_empty():
		out.append("touches steer or swing while the cards are up")
	_touch(t, 0, AT, false)
	_touch(t, 1, Touch.ATTACK, false)
	t.mode = "off" # a run that ended: its result screen is up, and a tap on the field starts nothing
	t.frame(Touch.REST * 2.0)
	_touch(t, 0, AT)
	if not t.take().is_empty():
		out.append("a tap on the field after the end asks for something: only the result screen's buttons lead on")
	_touch(t, 0, AT, false)
	t.mode = "paused"
	var resumed := [0]
	t.pause_pressed.connect(func(): resumed[0] += 1)
	_touch(t, 0, AT)
	if resumed[0] != 1:
		out.append("a tap while paused does not go on")
	t.mode = "play"
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.pressed = true
	t.handle(key)
	if t.on:
		out.append("a key press does not hide the touch controls")
	if not _held(t).is_empty():
		out.append("the touch controls hold actions after a key press hid them")
	t.free()
	return out


## The "?" button: the start screen again when the tap is lifted on it, while playing or on the pause screen (where
## it does not also go on), not while the cards are up or the end shows; it holds no action and is not the pause button.
static func _help() -> Array:
	var out := []
	var t = _fresh()
	var helped := [0]
	var paused := [0]
	t.help_pressed.connect(func(): helped[0] += 1)
	t.pause_pressed.connect(func(): paused[0] += 1)
	if Touch.HELP.distance_to(Touch.PAUSE) <= Touch.HELP_REACH + Touch.PAUSE_REACH:
		out.append("a tap can reach both the \"?\" and the pause button")
	_touch(t, 0, Touch.HELP + Vector2(3.0, 3.0))
	if helped[0] != 0:
		out.append("the \"?\" button answers as it is touched, so the same tap's click would close the start screen again")
	t.frame(0.1)
	_touch(t, 0, Touch.HELP, false)
	if helped[0] != 1:
		out.append("lifting a tap on the \"?\" button does not bring the start screen back")
	if paused[0] != 0 or not t.take().is_empty() or not _held(t).is_empty():
		out.append("the \"?\" button also pauses or gives an action")
	_touch(t, 0, Touch.HELP)
	_touch(t, 0, Touch.HELP + Vector2(0.0, 40.0), false)
	if helped[0] != 1:
		out.append("a tap that slid off the \"?\" button before lifting still brings the start screen back")
	t.mode = "paused"
	_touch(t, 0, Touch.HELP)
	t.frame(0.1)
	_touch(t, 0, Touch.HELP, false)
	if helped[0] != 2 or paused[0] != 0:
		out.append("on the pause screen the \"?\" button does not bring the start screen back, or also goes on")
	_touch(t, 0, Touch.PAUSE)
	_touch(t, 0, Touch.PAUSE, false)
	if helped[0] != 2 or paused[0] != 1:
		out.append("the pause button on the pause screen does not go on, or brings the start screen back")
	var quits := [0] # the pause screen's way out: a tap on it (a little past its edge too) asks for it and does not go on
	t.quit_pressed.connect(func(): quits[0] += 1)
	t.mode = "paused"
	t.quit_rect = Rect2(174.0, 200.0, 132.0, 18.0)
	_touch(t, 0, t.quit_rect.get_center())
	_touch(t, 0, t.quit_rect.get_center(), false)
	_touch(t, 0, t.quit_rect.position - Vector2(Touch.TARGET_PAD - 1.0, 0.0))
	if quits[0] != 2 or paused[0] != 1:
		out.append("a tap on the pause screen's way out does not ask for it, or also goes on (%d, %d)" % [quits[0], paused[0]])
	_touch(t, 0, t.quit_rect.position + Vector2(0.0, -Touch.TARGET_PAD - 4.0))
	if quits[0] != 2 or paused[0] != 2:
		out.append("a tap beside the pause screen's way out does not go on, or asks for it")
	t.mode = "play"
	_touch(t, 0, t.quit_rect.get_center())
	_touch(t, 0, t.quit_rect.get_center(), false)
	t.quit_rect = Rect2()
	if quits[0] != 2:
		out.append("the pause screen's way out answers while playing")
	for mode in ["pick", "off"]:
		t.mode = mode
		t.frame(0.1)
		_touch(t, 0, Touch.HELP)
		_touch(t, 0, Touch.HELP, false)
		if helped[0] != 2:
			out.append("the \"?\" button answers while %s" % mode)
		helped[0] = 2
	t.free()
	return out


## The start screen's guide: deaf for Guide.WAIT seconds after it opens (the tap that opened it, or a press begun
## before, does nothing); then a tap anywhere turns the page, a swipe turns it either way, and only the start button
## (on the last page until the guide has been read; on every page once it has, or when opened during a run) or
## Enter / Space closes it. Its buttons and panel stay clear of the controls the touch page draws.
static func _guide() -> Array:
	var out := []
	var g = Guide.new()
	var mid := Vector2(240.0, 120.0)
	var right: Vector2 = Guide.RIGHT.get_center()
	var left: Vector2 = Guide.LEFT.get_center()
	g.show(false, false)
	g.press(right)
	g.frame(Guide.WAIT * 0.9)
	if g.release(right) != "" or g.key(KEY_ENTER) != "" or not g.open or g.page != 0:
		out.append("the guide answers a tap or a key in its first %.1f s" % Guide.WAIT)
	g.press(right) # pressed while deaf, let go once it listens: still nothing
	g.frame(Guide.WAIT * 0.2)
	if g.release(right) != "" or g.page != 0:
		out.append("a press begun before the guide listens turns or closes it when let go")
	for at in [mid, left, Vector2(20.0, 260.0)]: # anywhere, the left button too while unread: the next page
		g.page = 0
		g.quiet = 0.0
		g.press(at)
		if g.release(at) != "next" or g.page != 1 or not g.open:
			out.append("a quick tap at %s on the first page does not just turn to the next page" % at)
	g.page = 0
	g.quiet = 0.0
	for i in 4: # tapping fast on the spot of "다음": the pages turn, but the start button in that spot is not reached
		g.press(right)
		g.release(right)
		g.frame(Guide.TURN_WAIT + 0.05)
	if not g.open or g.page != Guide.PAGES - 1:
		out.append("tapping fast on the next button runs on through the start button (open %s, page %d)" % [g.open, g.page])
	g.frame(Guide.WAIT)
	g.page = Guide.PAGES - 1
	for at in [mid, left]:
		g.quiet = 0.0
		g.press(at)
		if g.release(at) != "" or not g.open:
			out.append("a tap at %s on the last page closes the guide, or turns it" % at)
	g.quiet = 0.0
	g.press(mid)
	if g.release(mid + Vector2(Guide.SWIPE + 5.0, 4.0)) != "back" or g.page != Guide.PAGES - 2:
		out.append("a swipe to the right does not turn back a page")
	g.quiet = 0.0
	g.press(mid)
	if g.release(mid - Vector2(Guide.SWIPE + 5.0, 0.0)) != "next" or g.page != Guide.PAGES - 1:
		out.append("a swipe to the left does not turn to the next page")
	g.quiet = 0.0
	g.press(mid)
	if g.release(mid + Vector2(Guide.SWIPE + 5.0, Guide.SWIPE + 20.0)) != "" or g.page != Guide.PAGES - 1:
		out.append("a press slid mostly up or down turns the page, or closes it")
	g.quiet = 0.0
	if g.key(KEY_W) != "" or g.key(KEY_X) != "" or not g.open:
		out.append("a key other than Enter, Space or the arrows does something in the guide")
	g.quiet = 0.0
	g.press(right + Vector2(Guide.PAD - 1.0, 0.0) + Vector2(Guide.RIGHT.size.x / 2.0, 0.0))
	if g.release(right + Vector2(Guide.PAD - 1.0, 0.0) + Vector2(Guide.RIGHT.size.x / 2.0, 0.0)) != "start" or g.open:
		out.append("the start button on the last page (or just past its edge) does not close the guide")
	for keycode in [KEY_ENTER, KEY_SPACE]:
		g.show(false, false)
		g.frame(Guide.WAIT)
		var turned: String = g.key(KEY_RIGHT)
		g.frame(Guide.TURN_WAIT)
		var back: String = g.key(KEY_LEFT)
		g.frame(Guide.TURN_WAIT)
		if turned != "next" or back != "back" or g.key(keycode) != "start" or g.open:
			out.append("the arrow keys do not turn the guide, or key %d does not start" % keycode)
	for how in [[true, false], [false, true]]: # read before, or opened during a run: start on the first page
		g.show(how[0], how[1])
		g.frame(Guide.WAIT)
		g.press(left)
		if not g.start_shown() or g.release(left) != "start":
			out.append("the guide read before (%s) or opened during a run (%s) cannot be started from its first page" % how)
	g.show(false, false)
	if g.start_shown():
		out.append("a guide never read shows its start button before the last page")
	var spots: Array = [[Touch.ATTACK, 22.5], [Touch.DASH, 16.5], [Touch.DEMO_STICK, 24.5]]
	for b in [Guide.RIGHT, Guide.LEFT, Ui.GUIDE_BOX]:
		if not Rect2(Vector2.ZERO, Touch.VIEW).encloses(b):
			out.append("a part of the guide at %s is off the screen" % b)
		for spot in spots:
			var near: Vector2 = spot[0].clamp(b.position, b.end)
			if near.distance_to(spot[0]) < spot[1]:
				out.append("the guide's %s covers the control drawn at %s" % [b, spot[0]])
	if Guide.RIGHT.intersects(Guide.LEFT.grow(Guide.PAD * 2.0)):
		out.append("the guide's two buttons are too close to tell apart")
	return out


## The choosing screen: deaf for Chooser.WAIT seconds after it opens (a tap, a press begun before, or a key does
## nothing); then a tap let go on the card it landed on takes that character, a press slid onto another card takes
## none, the number keys take theirs, ← → move the focus (no further than the ends) and Enter or Space takes it; it
## opens on the last pick. Its cards are on the screen, apart, as big as a thumb, and the bot's world never sees it.
static func _chooser() -> Array:
	var out := []
	var ids: Array = Chooser.ids()
	var c = Chooser.new()
	c.show("mage")
	if c.focus != ids.find("mage"):
		out.append("the choosing screen does not open on the last pick")
	var mid: Vector2 = Chooser.rect(0).get_center()
	c.press(mid)
	c.frame(Chooser.WAIT * 0.9)
	if c.release(mid) != "" or c.key(KEY_1) != "" or c.key(KEY_ENTER) != "" or not c.open:
		out.append("the choosing screen answers a tap or a key in its first %.1f s" % Chooser.WAIT)
	c.press(mid) # pressed while deaf, let go once it listens
	c.frame(Chooser.WAIT * 0.2)
	if c.release(mid) != "" or not c.open:
		out.append("a press begun before the choosing screen listens takes a card when let go")
	for i in ids.size():
		c.show("knight")
		c.frame(Chooser.WAIT)
		var at: Vector2 = Chooser.rect(i).get_center() + Vector2(0.0, 40.0)
		c.press(at)
		if c.release(at) != ids[i] or c.open:
			out.append("a tap on card %d does not take %s" % [i + 1, ids[i]])
	c.show("knight")
	c.frame(Chooser.WAIT)
	c.press(Chooser.rect(0).get_center())
	if c.release(Chooser.rect(1).get_center()) != "" or not c.open:
		out.append("a press slid from one card onto another takes a card")
	c.press(Vector2(Chooser.rect(0).position.x - Chooser.PAD - 2.0, 120.0))
	if c.release(Vector2(Chooser.rect(0).position.x - Chooser.PAD - 2.0, 120.0)) != "" or not c.open:
		out.append("a tap beside the cards takes one")
	var edge := Vector2(Chooser.rect(2).end.x + Chooser.PAD - 1.0, 100.0)
	c.press(edge)
	if c.release(edge) != ids[2]:
		out.append("a tap just past a card's drawn edge does not take it")
	for i in ids.size():
		c.show("knight")
		c.frame(Chooser.WAIT)
		if c.key([KEY_1, KEY_2, KEY_3][i]) != ids[i]:
			out.append("key %d does not take %s" % [i + 1, ids[i]])
	c.show("knight")
	c.frame(Chooser.WAIT)
	var walked := [c.key(KEY_RIGHT), c.focus, c.key(KEY_RIGHT), c.key(KEY_RIGHT), c.focus, c.key(KEY_LEFT), c.focus]
	if walked != ["", 1, "", "", ids.size() - 1, "", ids.size() - 2]:
		out.append("the arrow keys do not move the focus card by card, stopping at the ends: %s" % [walked])
	if c.key(KEY_X) != "" or not c.open:
		out.append("a key other than the numbers, the arrows, Enter or Space takes a card")
	for keycode in [KEY_ENTER, KEY_SPACE]:
		c.show("woodcutter")
		c.frame(Chooser.WAIT)
		if c.key(keycode) != "woodcutter":
			out.append("key %d does not take the card in focus" % keycode)
	for i in ids.size():
		var r: Rect2 = Chooser.rect(i)
		if not Rect2(Vector2.ZERO, Touch.VIEW).encloses(r.grow(Chooser.PAD)):
			out.append("card %d is (partly) off the screen: %s" % [i + 1, r])
		if r.size.x < 40.0 or r.size.y < 40.0:
			out.append("card %d is smaller than a thumb: %s" % [i + 1, r.size])
		if i > 0 and r.grow(Chooser.PAD).intersects(Chooser.rect(i - 1).grow(Chooser.PAD)):
			out.append("cards %d and %d are too close to tell apart" % [i, i + 1])
	if Chooser.TOP + Chooser.CARD.y + 18.0 > Touch.VIEW.y:
		out.append("the words under the cards are off the screen")
	return out


## The reroll button (Picker.reroll_rect, REROLL_PAD): in the middle, thumb-sized, answering CLEAR pixels or more
## under the cards and deaf for Picker.WAIT; R rerolls while an offer is up and stays restart in main.gd's KEYS.
static func _reroll() -> Array:
	var out := []
	const CLEAR := 8.0
	var across: float = Config.NIGHT.offer_size * Ui.CARD.x + (Config.NIGHT.offer_size - 1) * Ui.CARD_GAP
	for tall in [80.0, 120.0, 160.0]:
		var button := Picker.reroll_rect(across, tall)
		var answers := button.grow(Picker.REROLL_PAD)
		if answers.position.y - tall < CLEAR:
			out.append("the reroll button answers %.0f pixels under cards %d tall (want %d or more)" % [answers.position.y - tall, tall, CLEAR])
		if answers.size.x < 80.0 or answers.size.y < 20.0:
			out.append("the reroll button answers on %s pixels: small for a thumb (want 80 by 20 or more)" % answers.size)
		if absf(button.get_center().x - across / 2.0) > 0.5 or button.position.x < 0.0 or button.end.x > across:
			out.append("the reroll button is not in the middle under the cards: %s of %d across" % [button, across])
		var p = Picker.new()
		p.show(Config.NIGHT.offer_size)
		var early: bool = p.reroll_at(button.get_center(), across, tall)
		p.frame(Picker.WAIT)
		var cards := []
		for i in Config.NIGHT.offer_size:
			var card := Rect2(i * (Ui.CARD.x + Ui.CARD_GAP), 0.0, Ui.CARD.x, tall)
			cards.append_array([p.reroll_at(card.get_center(), across, tall), p.reroll_at(Vector2(card.get_center().x, tall - 1.0), across, tall), p.reroll_at(Vector2(card.get_center().x, tall + CLEAR - 1.0), across, tall)])
		var on: bool = p.reroll_at(button.get_center(), across, tall)
		p.close()
		if [early, cards.has(true), on, p.reroll_at(button.get_center(), across, tall)] != [false, false, true, false]:
			out.append("the reroll button (cards %d tall) answers too early, on or just under a card, not on itself, or with no offer up: %s" % [tall, [early, cards, on]])
	if Picker.REROLL_KEY != KEY_R or Picker.hears(KEY_R) or Main.KEYS.has(KEY_R) or ResultTest.Result.KEYS.get(KEY_R, "") != ResultTest.Result.RESTART:
		out.append("R is not the reroll key while the offer is up, a new run on the result screen, and nothing on the field")
	# The key waits as the button does: the second R of a double press on an end screen lands on the new run's first
	# offer before it listens, and must not spend a reroll there.
	var keys = Picker.new()
	var closed: bool = keys.reroll_key(KEY_R)
	keys.show(Config.NIGHT.offer_size)
	var early_key: bool = keys.reroll_key(KEY_R)
	keys.frame(Picker.WAIT)
	if [closed, early_key, keys.reroll_key(KEY_R), keys.reroll_key(KEY_1)] != [false, false, true, false]:
		out.append("the R key rerolls with no offer up, before the offer listens, not once it does, or another key does: %s" % [[closed, early_key, keys.reroll_key(KEY_R), keys.reroll_key(KEY_1)]])
	if not FileAccess.get_file_as_string("res://src/main.gd").contains("ui.picker.reroll_key(k.keycode)"):
		out.append("main.gd does not ask the picker whether the R key rerolls now (Picker.reroll_key): a key pressed before the offer listens would spend a reroll")
	return out


## The torch's offer by the keys (src/picker.gd), as the choosing screen does it: it opens on the middle card and is
## deaf for Picker.WAIT seconds (a move or swing key pressed as the cards come up neither moves the focus nor takes
## one), and again after something covered it; then ← → and A D move the focus card by card, stopping at the ends,
## Enter or Space takes the card in focus, and the mouse onto a card focuses it. The number keys stay pick_N in
## main.gd's KEYS (they are never play keys), and the slot taken, sent as pick_N, takes exactly that card.
static func _picker() -> Array:
	var out := []
	var p = Picker.new()
	p.show(3)
	if p.focus != 1:
		out.append("the offer does not open on its middle card: %d" % p.focus)
	p.frame(Picker.WAIT * 0.9)
	var early := [p.key(KEY_RIGHT), p.focus, p.key(KEY_SPACE), p.key(KEY_ENTER), p.open]
	if early != [-1, 1, -1, -1, true]:
		out.append("the offer answers a move or the attack key in its first %.1f s: %s" % [Picker.WAIT, early])
	p.frame(Picker.WAIT * 0.2)
	var walked := [p.key(KEY_RIGHT), p.focus, p.key(KEY_RIGHT), p.focus, p.key(KEY_LEFT), p.key(KEY_A), p.focus, p.key(KEY_LEFT), p.focus, p.key(KEY_D), p.focus]
	if walked != [-1, 2, -1, 2, -1, -1, 0, -1, 0, -1, 1]:
		out.append("← → and A D do not move the offer's focus card by card, stopping at the ends: %s" % [walked])
	if p.key(KEY_X) != -1 or p.key(KEY_W) != -1 or not p.open:
		out.append("a key other than the arrows, A D, Enter or Space moves or takes an offer card")
	for keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		p.show(3)
		p.frame(Picker.WAIT)
		p.key(KEY_LEFT)
		if p.key(keycode) != 0 or p.open:
			out.append("key %d does not take the offer card in focus" % keycode)
		if p.key(keycode) != -1:
			out.append("a taken offer takes again on key %d" % keycode)
	p.show(3)
	p.frame(Picker.WAIT)
	p.hold() # the pause screen (or the first screen) was over it
	p.frame(Picker.WAIT * 0.5)
	if p.key(KEY_ENTER) != -1 or not p.open:
		out.append("the key that closes a screen over the offer also takes a card")
	p.show(1)
	p.frame(Picker.WAIT)
	if [p.focus, p.key(KEY_RIGHT), p.focus] != [0, -1, 0]:
		out.append("a one-card offer moves its focus off its card")
	p.show(3)
	p.hover(2)
	p.hover(-1)
	p.hover(5)
	if p.focus != 2:
		out.append("the mouse onto a card does not focus it (or off the cards moves it): %d" % p.focus)
	for keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D, KEY_ENTER, KEY_SPACE]:
		if not Picker.hears(keycode):
			out.append("key %d moves the keeper or swings while the offer is up" % keycode)
	for keycode in [KEY_1, KEY_2, KEY_3]:
		if Picker.hears(keycode) or Main.KEYS.get(keycode, "") != "pick_%d" % ([KEY_1, KEY_2, KEY_3].find(keycode) + 1):
			out.append("number key %d no longer takes its offer card" % keycode)
	var w = World.new(3)
	var offered: Array = w.offer.duplicate()
	p.show(offered.size())
	p.frame(Picker.WAIT)
	p.key(KEY_RIGHT)
	var slot: int = p.key(KEY_ENTER)
	var f := InputFrame.new()
	f.pressed["pick_%d" % (slot + 1)] = true
	w.step(f)
	if w.phase != "night" or w.picks != [offered[mini(slot, offered.size() - 1)]]:
		out.append("the offer card taken by the keys is not the one the world takes: %s of %s" % [w.picks, offered])
	return out


## Integer scaling where it fills most of the screen, fractional where it would leave the field small.
static func _scaling() -> Array:
	var out := []
	var want := {
		Vector2(1440, 810): Window.CONTENT_SCALE_STRETCH_INTEGER, # the desktop window: 3x exactly
		Vector2(2340, 1080): Window.CONTENT_SCALE_STRETCH_INTEGER, # 4x fills the height
		Vector2(2532, 1170): Window.CONTENT_SCALE_STRETCH_INTEGER, # 4x of 4.33x
		Vector2(1600, 720): Window.CONTENT_SCALE_STRETCH_FRACTIONAL, # 2x of 2.67x would leave a quarter empty
		Vector2(1280, 720): Window.CONTENT_SCALE_STRETCH_FRACTIONAL,
		Vector2(400, 200): Window.CONTENT_SCALE_STRETCH_FRACTIONAL, # smaller than the field
	}
	for size in want:
		if Touch.stretch_for(size) != want[size]:
			out.append("a %dx%d screen scales %s" % [size.x, size.y, "by a fraction" if want[size] == Window.CONTENT_SCALE_STRETCH_INTEGER else "by whole pixels"])
	return out


static func _tap(screen, at: Vector2):
	screen.press(at)
	return screen.release(at)


## The journey's map: deaf for WAIT after it opens; a first tap on a node shows it, a second (or the go button, or
## Enter) takes it; a locked region is never taken, by tap, key or button; a press let go elsewhere takes nothing;
## ← → move along the path and stop at its ends; every node and the go button are on screen, apart, and big enough
## for a thumb.
static func _journey() -> Array:
	var out := []
	var ids: Array = Journey.ids()
	var j = Journey.new()
	j.show("forest", { "swamp": true })
	if _tap(j, Journey.node_rect(0).get_center()) != "" or j.key(KEY_ENTER) != "" or j.focus != ids.find("forest"):
		out.append("the map answers a tap or a key before its %.1f s are up" % Journey.WAIT)
	j.frame(Journey.WAIT)
	if _tap(j, Journey.node_rect(0).get_center()) != "" or j.focus != 0 or not j.open:
		out.append("a first tap on a node takes it instead of showing it")
	if _tap(j, Journey.node_rect(0).get_center()) != Journey.CAMP or j.open:
		out.append("a second tap on the camp does not take it")
	j.show("forest", { "swamp": true })
	j.frame(Journey.WAIT)
	var swamp := ids.find("swamp")
	_tap(j, Journey.node_rect(swamp).get_center())
	if _tap(j, Journey.node_rect(swamp).get_center()) != "" or _tap(j, Journey.GO.get_center()) != "" or j.key(KEY_ENTER) != "" or not j.open:
		out.append("a locked region is taken")
	if j.refused <= 0.0:
		out.append("taking a locked region does not show that it is locked")
	j.press(Journey.node_rect(1).get_center())
	if j.release(Journey.node_rect(3).get_center()) != "" or j.focus != swamp:
		out.append("a press let go on another node does something")
	j.show("ruins", {})
	j.frame(Journey.WAIT)
	if _tap(j, Journey.GO.get_center()) != "ruins":
		out.append("the go button does not take the node in focus")
	if Journey.ids().has(Journey.ENDLESS):
		out.append("the map still has an endless node: each region has its own endless instead")
	j.show("camp", {})
	j.frame(Journey.WAIT)
	j.key(KEY_LEFT)
	if j.focus != 0 or j.on_board:
		out.append("← past the first node moves the focus")
	for i in ids.size() - 1:
		j.key(KEY_RIGHT)
	if j.focus != ids.size() - 1 or j.on_board:
		out.append("→ does not walk to the last node")
	j.key(KEY_RIGHT) # past it: the leaderboard's button, at the right end of the line of buttons
	j.key(KEY_LEFT)
	if j.on_board or j.focus != ids.size() - 1 or j.key(KEY_SPACE) != ids[-1]:
		out.append("← does not come back from the leaderboard's button to the last node, or Space does not take it")
	var screen := Rect2(Vector2.ZERO, Touch.VIEW)
	for i in ids.size():
		var r: Rect2 = Journey.node_rect(i)
		if not screen.encloses(r.grow(Journey.PAD)) or r.size.x < 40.0:
			out.append("node %s is off the screen or too small for a thumb: %s" % [ids[i], r])
		if i > 0 and r.grow(Journey.PAD).intersects(Journey.node_rect(i - 1).grow(Journey.PAD)):
			out.append("nodes %d and %d overlap" % [i - 1, i])
		if r.grow(Journey.PAD).intersects(Journey.GO.grow(Journey.PAD)):
			out.append("node %s overlaps the go button" % ids[i])
	if not screen.encloses(Journey.GO) or Journey.GO.size.y < 24.0:
		out.append("the go button is off the screen or too small")
	# a region's mastery: its row's ← → and the two buttons, within 0 and its most; no mastery for the camp
	j.show("forest", {}, { "forest": 1 }, { "forest": 2 })
	j.frame(Journey.WAIT)
	_tap(j, Journey.MORE.get_center())
	_tap(j, Journey.MORE.get_center())
	if j.chosen() != 2 or not j.open:
		out.append("the mastery button goes past the most, or takes the region: %d" % j.chosen())
	j.key(KEY_DOWN) # into the panel: the mastery row
	if j.zone != "mastery" or j.focus != ids.find("forest"):
		out.append("↓ from a region with a level to choose does not go to its mastery row: %s" % j.zone)
	j.key(KEY_LEFT)
	j.key(KEY_LEFT)
	j.key(KEY_LEFT)
	if j.chosen() != 0 or j.focus != ids.find("forest"):
		out.append("← on the mastery row goes below mastery 0, or moves along the path: %d" % j.chosen())
	j.key(KEY_RIGHT)
	_tap(j, Journey.LESS.get_center())
	if j.chosen() != 0:
		out.append("→ on the mastery row and the lower button do not move the level")
	# the panel's buttons: the region's endless and the go button, ← → between them, Enter presses, ↑ back up
	j.show("forest", {}, { "forest": 1 }, { "forest": 2 }, { "forest": true })
	j.frame(Journey.WAIT)
	j.key(KEY_DOWN)
	j.key(KEY_DOWN)
	if j.zone != "buttons" or j.buttons()[j.button] != Journey.GO_ID:
		out.append("↓ ↓ does not come to the panel's buttons, on the go button: %s %d" % [j.zone, j.button])
	j.key(KEY_LEFT)
	if j.buttons()[j.button] != Journey.ENDLESS_ID or j.focus != ids.find("forest"):
		out.append("← on the buttons does not go to the endless button, or moves along the path")
	if j.key(KEY_ENTER) != Journey.ENDLESS_OF % "forest" or j.open or Journey.endless_of(Journey.ENDLESS_OF % "forest") != "forest":
		out.append("Enter on an open endless button does not take that region's endless")
	j.show("swamp", {}, {}, { "swamp": 0 }, { "forest": true })
	j.frame(Journey.WAIT)
	j.key(KEY_DOWN) # no level to choose: straight to the buttons
	if j.zone != "buttons":
		out.append("↓ from a region without a level to choose does not go to its buttons: %s" % j.zone)
	j.key(KEY_LEFT)
	if j.key(KEY_ENTER) != "" or not j.open or j.refused <= 0.0 or not j.refused_endless:
		out.append("a locked endless is taken by a key, or does not shake")
	j.key(KEY_UP)
	if j.zone != "nodes":
		out.append("↑ from the buttons does not come back to the path")
	j.key(KEY_RIGHT)
	if j.focus != ids.find("ruins"):
		out.append("back on the path, → does not move along it")
	j.show("swamp", {}, {}, {}, { "forest": true })
	j.frame(Journey.WAIT)
	if _tap(j, Journey.ENDLESS_GO.get_center()) != "" or not j.open:
		out.append("a tap on a locked endless button takes it")
	j.show("forest", {}, {}, {}, { "forest": true })
	j.frame(Journey.WAIT)
	if _tap(j, Journey.ENDLESS_GO.get_center()) != Journey.ENDLESS_OF % "forest":
		out.append("a tap on an open endless button does not take it")
	j.show("camp", {}, {}, {}, { "forest": true })
	j.frame(Journey.WAIT)
	if j.buttons() != [Journey.GO_ID] or _tap(j, Journey.ENDLESS_GO.get_center()) != "":
		out.append("the camp has an endless button")
	for b in [Journey.ENDLESS_GO, Journey.GO]:
		if not screen.encloses(b) or b.size.y < 24.0:
			out.append("a panel button is off the screen or too small: %s" % b)
	if Journey.ENDLESS_GO.grow(Journey.PAD).intersects(Journey.GO.grow(Journey.PAD)):
		out.append("the endless button overlaps the go button")
	j.focus = 0
	if j.step_mastery(1) or j.chosen() != 0:
		out.append("the camp has a mastery level")
	for b in [Journey.LESS, Journey.MORE]:
		if b.grow(Journey.PAD).intersects(Journey.GO.grow(Journey.PAD)) or b.grow(Journey.PAD).intersects(Journey.ENDLESS_GO.grow(Journey.PAD)) or b.size.x < 24.0:
			out.append("a mastery button overlaps the go button or is too small for a thumb")
		for i in ids.size():
			if b.grow(Journey.PAD).intersects(Journey.node_rect(i).grow(Journey.PAD)):
				out.append("a mastery button overlaps node %s" % ids[i])
	return out


## The camp: deaf for WAIT after it opens; a first tap on a row shows it, a second buys its next level (so a stray
## tap spends nothing); a tap on a tab or ← → brings that tab to the front (its rows are its items: a character's
## own under its id), never past the first or last; the back button leaves at once, and Esc too; ↑ ↓ move the focus,
## Enter buys; every tab, row and the back button are on screen, apart and big enough for a thumb.
static func _camp() -> Array:
	var out := []
	var c = Camp.new()
	c.show()
	var ids: Array = c.items()
	if _tap(c, Camp.row_rect(1).get_center()) != "" or c.key(KEY_ENTER) != "":
		out.append("the camp answers a tap or a key before its %.1f s are up" % Camp.WAIT)
	c.frame(Camp.WAIT)
	if _tap(c, Camp.row_rect(1).get_center()) != "" or c.focus != 1:
		out.append("a first tap on a row buys instead of showing it")
	if _tap(c, Camp.row_rect(1).get_center()) != Camp.BUY + ids[1] or not c.open:
		out.append("a second tap on a row does not buy it, or closes the camp")
	c.press(Camp.row_rect(2).get_center())
	if c.release(Camp.row_rect(3).get_center()) != "":
		out.append("a press let go on another row buys")
	var tabs: Array = Camp.tabs()
	for i in range(1, tabs.size()):
		_tap(c, Camp.tab_rect(i).get_center())
		if c.tab != i or c.focus != 0 or c.items() != Config.CAMP_CHARACTERS[tabs[i]].keys().map(func(k): return tabs[i] + "/" + k):
			out.append("a tap on the %s tab does not bring its items to the front: %s" % [tabs[i], c.items()])
		_tap(c, Camp.row_rect(0).get_center())
		if _tap(c, Camp.row_rect(0).get_center()) != Camp.BUY + c.items()[0]:
			out.append("a %s item is not bought with two taps" % tabs[i])
	c.key(KEY_RIGHT)
	if c.tab != tabs.size() - 1:
		out.append("→ goes past the last tab")
	for i in tabs.size() + 1:
		c.key(KEY_LEFT)
	if c.tab != 0:
		out.append("← does not walk back to the first tab")
	if _tap(c, Camp.BACK.get_center()) != Camp.LEAVE or c.open:
		out.append("the back button does not leave the camp")
	c.show("mage")
	c.frame(Camp.WAIT)
	if c.tab != tabs.find("mage"):
		out.append("the camp does not open on the tab asked for")
	c.key(KEY_DOWN)
	if c.key(KEY_ENTER) != Camp.BUY + c.items()[1]:
		out.append("↓ and Enter do not buy the second row")
	if c.key(KEY_ESCAPE) != Camp.LEAVE:
		out.append("Esc does not leave the camp")
	# pages: a tab of more items than a page holds turns its pages with ↓ past a page's last row, ↑ back, the page
	# buttons and Page Up / Page Down; a tab of one page has no page buttons
	var p = Camp.new()
	p.show()
	p.frame(Camp.WAIT)
	var all: Array = p.items()
	if Camp.pages_of(Camp.SHARED) < 2:
		out.append("the shared tab has one page, so nothing here shows its pages turn")
	for i in Camp.PER_PAGE:
		p.key(KEY_DOWN)
	if p.page != 1 or p.focus != Camp.PER_PAGE or p.shown()[0] != all[Camp.PER_PAGE]:
		out.append("↓ past a page's last row does not turn to the next page: page %d, focus %d" % [p.page, p.focus])
	if p.key(KEY_ENTER) != Camp.BUY + all[Camp.PER_PAGE]:
		out.append("Enter on the second page's first row does not buy its item")
	if _tap(p, Camp.row_rect(1).get_center()) != "" or p.focus != Camp.PER_PAGE + 1 or _tap(p, Camp.row_rect(1).get_center()) != Camp.BUY + all[Camp.PER_PAGE + 1]:
		out.append("two taps on the second page's second row do not buy its item: focus %d" % p.focus)
	p.key(KEY_UP)
	p.key(KEY_UP)
	if p.page != 0 or p.focus != Camp.PER_PAGE - 1:
		out.append("↑ past a page's first row does not turn back: page %d, focus %d" % [p.page, p.focus])
	_tap(p, Camp.PAGE_DOWN.get_center())
	if p.page != 1 or p.focus != Camp.PER_PAGE:
		out.append("the page-down button does not turn to the next page with its first row in focus")
	for i in Camp.pages_of(Camp.SHARED) + 1:
		_tap(p, Camp.PAGE_DOWN.get_center())
	if p.page != Camp.pages_of(Camp.SHARED) - 1:
		out.append("the page-down button goes past the last page: %d" % p.page)
	for i in all.size() + 2:
		p.key(KEY_DOWN)
	if p.focus != all.size() or p.page != Camp.pages_of(Camp.SHARED) - 1 or p.key(KEY_ENTER) != Camp.LEAVE:
		out.append("↓ from the last item does not reach the back button")
	p.show()
	p.frame(Camp.WAIT)
	p.key(KEY_PAGEDOWN)
	_tap(p, Camp.PAGE_UP.get_center())
	if p.page != 0 or p.focus != 0:
		out.append("Page Down then the page-up button do not come back to the first page")
	p.key(KEY_PAGEDOWN)
	p.key(KEY_RIGHT)
	if p.page != 0 or p.focus != 0 or p.pages() != 1 or p.spot_at(Camp.PAGE_DOWN.get_center()) != -1:
		out.append("another tab does not open on its first page, or a tab of one page answers on its page buttons")
	var screen := Rect2(Vector2.ZERO, Touch.VIEW)
	var most := 0
	for t in tabs:
		most = maxi(most, mini(Camp.items_of(t).size(), Camp.PER_PAGE))
	for b in [Camp.PAGE_UP, Camp.PAGE_DOWN]:
		if not screen.encloses(b.grow(Camp.PAD)) or b.size.y < 30.0 or b.size.x < 30.0:
			out.append("a camp page button is off the screen or too small for a thumb: %s" % b)
		for i in most:
			if b.grow(Camp.PAD).intersects(Camp.row_rect(i).grow(Camp.PAD)):
				out.append("a camp page button overlaps row %d" % i)
	if Camp.PAGE_UP.grow(Camp.PAD).intersects(Camp.PAGE_DOWN.grow(Camp.PAD)):
		out.append("the camp's page buttons overlap")
	for i in most:
		var r: Rect2 = Camp.row_rect(i)
		if not screen.encloses(r.grow(Camp.PAD)) or r.size.y < 30.0:
			out.append("camp row %d is off the screen or too small for a thumb: %s" % [i, r])
		if i > 0 and r.grow(Camp.PAD).intersects(Camp.row_rect(i - 1).grow(Camp.PAD)):
			out.append("camp rows %d and %d overlap" % [i - 1, i])
		if r.grow(Camp.PAD).intersects(Camp.BACK.grow(Camp.PAD)):
			out.append("camp row %d overlaps the back button" % i)
	for i in tabs.size():
		var r: Rect2 = Camp.tab_rect(i)
		if not screen.encloses(r.grow(Camp.PAD)) or r.size.y < 24.0 or r.grow(Camp.PAD).intersects(Camp.row_rect(0).grow(Camp.PAD)):
			out.append("camp tab %d is off the screen, too small, or over the first row: %s" % [i, r])
		if i > 0 and r.grow(Camp.PAD).intersects(Camp.tab_rect(i - 1).grow(Camp.PAD)):
			out.append("camp tabs %d and %d overlap" % [i - 1, i])
	if not screen.encloses(Camp.BACK):
		out.append("the camp's back button is off the screen")
	# the choosing screen's way back to the map: on screen, big enough, clear of the cards and the long night's button
	var to_map: Rect2 = Journey.TO_MAP.grow(Journey.PAD)
	if not screen.encloses(Journey.TO_MAP) or Journey.TO_MAP.size.y < 20.0:
		out.append("the choosing screen's map button is off the screen or too small")
	for i in Chooser.ids().size():
		if to_map.intersects(Chooser.rect(i).grow(Chooser.PAD)):
			out.append("the choosing screen's map button overlaps card %d" % i)
	if to_map.intersects(Chooser.LONG):
		out.append("the choosing screen's map button overlaps the long night's button")
	return out
