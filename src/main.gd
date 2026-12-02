## Boot, and the only bridge between the engine and the simulation. It turns key events into InputFrames, steps the
## world on Godot's fixed physics tick (D5), and shows the world by reading it (D4): src/art/painter.gd paints it.
## Words go in Control nodes such as Label, never into the world (C1): src/ui.gd holds them all.
## Touches become the same actions as keys in src/touch.gd, which main.gd merges in here.
## It also says which seed each run is played on: a new one for every run a person starts (fresh_seed).
extends Node2D

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Records := preload("res://src/records.gd")
const Juice := preload("res://src/art/juice.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Music := preload("res://src/audio/music.gd")
const Ui := preload("res://src/ui.gd")
const Touch := preload("res://src/touch.gd")
const Guide := preload("res://src/guide.gd")
const Looks := preload("res://src/art/looks.gd")
const Coach := preload("res://src/coach.gd")
const Result := preload("res://src/result.gd")
const Picker := preload("res://src/picker.gd")
const GroundShader := preload("res://src/art/ground.gdshader")
const Night := preload("res://src/art/night.gd")
const Meta := preload("res://src/meta.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")
const Gear := preload("res://src/sim/gear.gd")
const GearScreen := preload("res://src/gear_screen.gd")
const ChestScreen := preload("res://src/chest_screen.gd")
const GearView := preload("res://src/gear_view.gd")
const Online := preload("res://src/online.gd")
const BoardScreen := preload("res://src/board_screen.gd")
const BoardView := preload("res://src/board_view.gd")

const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_X: "attack", KEY_J: "attack", KEY_SPACE: "attack",
	KEY_SHIFT: "dash", KEY_K: "dash",
	KEY_1: "pick_1", KEY_2: "pick_2", KEY_3: "pick_3",
}
## How long an ended run's field stays in view before its result screen covers it (physics steps): the torch is
## seen to go out, the keeper to fall. Nothing is heard meanwhile, nor for Result.WAIT after.
const END_BEAT := 45
const PAUSE_KEYS := [KEY_P, KEY_ESCAPE]
const HELP_KEY := KEY_H # brings the first screen back
const MUSIC_KEY := KEY_M # the music on or off; the effects stay
const QUIT_KEY := KEY_G # on the pause screen: let the run go and open the map (quit_press)
const NUMBERS_KEY := KEY_N # the blows' numbers in the field on or off (src/art/numbers.gd); the bars stay
const SFX_DB := -12.0 # how loud the sound effects play: over the music (MUSIC_DB)
const AMBIENCE_DB := -14.0 # the night's bed (Sfx.LOOPS), under everything: its file already sits low (docs/DECISIONS.md)
const MUSIC_DB := -19.0 # the loops, under the effects: a warning is never the quieter of the two (tools/goals_test.gd)
const STING_DB := -14.0 # the dawn's and the win's stings
const MUSIC_WORK_USEC := 3000 # the most of a frame spent making the music's samples, until they are all made
const TORCH_LIGHT := Color("#ffcf8a")
const TORCH_ENERGY := 1.25 # the night is nearly black, so what you see by is all the torch's
const DAY_ENERGY := 0.3 # the torch still glows a little once the sun is up
const FLARE_ENERGY := 0.5 # how much brighter the torch burns for a moment when it is fed
const BOT_LOOKS := 90 # steps a demo bot leaves an offer on screen before it picks, so a person watching can read it
const SEED_MOST := 999999 # a run's seed is 1 to this: few enough digits to read off the screen and to type after --seed=
const STIR_BITS := 0x7fffffff # fresh_seed mixes on 31 bits, so that its products stay inside an int
## On the web, the first tap asks the browser for the whole screen held sideways (Android browsers allow it after a
## tap; an iPhone's Safari has no such call for a page, and nothing happens).
const FULL_SCREEN_JS := "try{var d=document.documentElement;if(d.requestFullscreen){d.requestFullscreen({navigationUI:'hide'}).then(function(){if(screen.orientation&&screen.orientation.lock){return screen.orientation.lock('landscape');}}).catch(function(){});}}catch(e){}"

var world
var painter
var bot = null # set by the --bot user arg: the bot plays instead of the keyboard
var bot_looked := 0 # steps the demo bot has spent on the offer in front of it
var held := {}
var pending := {} # presses since the last step; each counts for exactly one step (D6)
var night: Night # the dark over the field, its lights and the long shadows (src/art/night.gd)
var ground: ShaderMaterial = null
var overlay: Node2D # above the night and the lights: what glows by itself, and the HUD pictures
var ui # src/ui.gd: every word on screen, and the offer cards
var records # src/records.gd: everything kept between plays
var seed_value := 1
var seed_fixed := false
var juice # src/art/juice.gd: hit-stop, shake, and which sounds the last step made
var sfx := {} # sound name -> its AudioStreamPlayer (Sfx.SOUNDS and Sfx.LOOPS)
var music = Music.new() # src/audio/music.gd: how much of each loop sounds now
var music_players := {} # loop or sting name -> its AudioStreamPlayer; none in a run without a screen
var music_makers: Array = [] # the samples still to make, the next one first (Music.Maker)
var winning := false # the win box is up (src/winbox.gd): the world waits until it is answered
var goal_flag := 0 # --goal=N: the dawn that wins, to look at the win box
var paused := false
var intro := false # the first screen is up (src/ui.gd, src/guide.gd): the world waits until its start button
var choosing := false # the choosing screen is up (src/chooser.gd): the world waits until a character is taken
var chosen_by_flag := false # --char=ID picked the character: the choosing screen is skipped, as for the bot
var mapping := false # the journey's map is up (src/journey.gd): the world waits until a place is taken
var camping := false # the camp is up (src/camp.gd), opened from the map
var gearing := false # the equipment screen is up (src/gear_screen.gd), opened from the camp
var chesting := false # a journey run's chests are up (src/chest_screen.gd), over its result
var resulting := false # the result screen is up (src/result.gd): the run has ended, and only its buttons lead on
var won_left := false # the run was won and left from the win box: its result is shown though its night never ended
var ended_for := 0 # physics steps the run has been over with its field still in view (END_BEAT)
var result_taken: Array = [] # the items taken from the chests of the run that just ended, for its result
var result_new: Array = [] # those of them not owned before
var chest_total := 0 # how many offers the run that just ended left (src/meta.gd's last_chests when they came up)
var chests_first := false # the chests up are ones an earlier session left unchosen: once taken, the run's start goes on
var boarding := false # the leaderboard is up (src/board_screen.gd), opened from the map or the camp
var board_from := "" # where it goes back to: "map" or "camp"
var online # src/online.gd: the online save, the runs that go up, the leaderboard
var meta # src/meta.gd: the ember shards, the camp's levels and the journey's progress on disk
var region := "" # where the runs go: a region of Config.REGIONS, or "" for the classic endless (dev flags only)
var endless := false # the runs go to region's own endless (Config.REGION_ENDLESS): its button on the map, or --endless
var region_by_flag := false # --region=ID (or --region=endless) picked it, or --char=ID did (endless): the map is skipped
var meta_flag := "" # --meta=max or --meta=none: a person's runs start with every camp level, or none, whatever is saved
var gear_flag := "" # --gear=id:level,...: every run wears that gear (journeys only, the bot's too), whatever is saved
var mastery_flag := -1 # --mastery=N: the journey is played at that mastery level (dev and bot runs); -1: the chosen one
var start_night := 0 # --night=N: each run (whoever keeps the torch) starts at the dusk of night N
var start_slot := 1
var paper_rect: ColorRect # the paper ground's rectangle: the whole map, under everything (_lay_paper)
var touch # src/touch.gd: the stick and buttons on a phone
## Dev flags for looking at and measuring late nights; the replay and the balance tool never pass through here.
## --night=N starts at the dusk of night N (World.begin_at); --crowd=K keeps K enemies on the field and the keeper and
## the torch from failing (World.crowd); --perf prints, once a second, the crowd, the time world.step takes, the frame
## time and the draw calls. --flat paints the ground in flat colours.
var crowd := 0
var perf := false
var perf_frames := 0
var perf_step_us := 0
var perf_steps := 0
var perf_frame_max := 0.0
var perf_since := 0
var perf_held := 0
var perf_paint_us := 0

func _ready() -> void:
	var skip := 0
	var slot := 1
	var character := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_value = int(a.substr(7))
			seed_fixed = true
		if a.begins_with("--skip="):
			skip = int(a.substr(7))
		if a.begins_with("--slot="): # which offer the bot always takes; --bot --seed=6 --slot=3 is the replay's night
			slot = int(a.substr(7))
		if a.begins_with("--crowd="):
			crowd = int(a.substr(8))
		if a.begins_with("--char="): # who keeps the torch, without the choosing screen (for the bot and dev runs)
			character = a.substr(7)
		if a.begins_with("--goal="):
			goal_flag = int(a.substr(7))
		if a.begins_with("--region="): # where the run goes, without the map: a region id (with --endless its endless), or endless
			region = a.substr(9)
			region_by_flag = true
		if a == "--endless":
			endless = true
		if a.begins_with("--meta="):
			meta_flag = a.substr(7)
		if a.begins_with("--mastery="):
			mastery_flag = int(a.substr(10))
		if a.begins_with("--gear="):
			gear_flag = a.substr(7)
	perf = OS.get_cmdline_user_args().has("--perf")
	if OS.get_cmdline_user_args().has("--bot"):
		bot = Bot.new(slot)
		seed_fixed = true
	# The window's title is the game's name on the first screen. project.godot keeps the old config/name, which on
	# desktop names the folder user://records.json lives in; the web build's page title comes from config/name.web.
	get_window().title = Ui.INTRO_TITLE
	records = Records.new()
	ui = Ui.new() # its screens' states are there from here (the chooser's long night); its nodes are built by setup, below
	records.saves = keeps(bot != null, DisplayServer.get_name() == "headless", staged(Array(OS.get_cmdline_user_args())))
	records.settle()
	meta = Meta.new()
	meta.saves = records.saves # the same runs that may not write the records may not earn shards either
	online = Online.new()
	online.meta = meta
	online.records = records
	online.uploads = Online.counts(records.saves, seed_fixed, Array(OS.get_cmdline_user_args())) # only a person's own runs
	online.syncs = meta.saves
	online.took_save.connect(_took_save)
	add_child(online)
	if DisplayServer.get_name() != "headless":
		online.start()
	if region == Journey.ENDLESS:
		region = ""
	if region != "" and not Config.REGIONS.has(region):
		push_warning("--region=%s is not a region (%s, or endless): the run is endless" % [region, ", ".join(Config.REGIONS.keys())])
		region = ""
	if character != "" and not Config.CHARACTERS.has(character):
		push_warning("--char=%s is not a character (%s): the knight keeps the torch" % [character, ", ".join(Config.CHARACTERS.keys())])
		character = "knight"
	chosen_by_flag = character != ""
	region_by_flag = region_by_flag or chosen_by_flag # --char=ID alone plays endless, as it always has: no map either
	seed_value = _next_seed()
	endless = endless and region != ""
	world = World.new(seed_value, character if chosen_by_flag else records.last_character(), region, _levels(), _mastery(region), endless)
	if goal_flag > 0:
		world.goal = goal_flag
	painter = Painter.new(seed_value)
	painter.set_look(world)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--night="):
			start_night = int(a.substr(8))
			start_slot = slot
			world.begin_at(start_night, slot)
	if unasked(bot != null, chosen_by_flag):
		_take_character(world.character)
	for i in skip if bot != null else 0: # --bot --skip=N: the bot plays N steps before the first frame, to look at a late night
		world.step(bot.frame(world))
	juice = Juice.new(seed_value)
	juice.seen(world, Painter.fuel_low(world))
	for name in Sfx.SOUNDS.keys() + Sfx.LOOPS:
		var player := AudioStreamPlayer.new()
		player.stream = Sfx.make(name)
		player.volume_db = AMBIENCE_DB if Sfx.LOOPS.has(name) else SFX_DB
		player.max_polyphony = 1 if Sfx.LOOPS.has(name) else Sfx.SOUNDS[name].voices
		add_child(player)
		sfx[name] = player
	if makes_music(DisplayServer.get_name() == "headless"):
		for name in Music.LOOPS.keys() + Music.STINGS.keys():
			var player := AudioStreamPlayer.new()
			player.volume_db = STING_DB if Music.STINGS.has(name) else -80.0
			add_child(player)
			music_players[name] = player
			music_makers.append(Music.Maker.new(name))
	if not OS.get_cmdline_user_args().has("--flat"):
		_lay_paper()
	night = Night.new(painter)
	add_child(night)
	overlay = Node2D.new()
	overlay.draw.connect(func():
		var t0 := Time.get_ticks_usec()
		painter.paint_overlay(overlay, world)
		perf_paint_us += Time.get_ticks_usec() - t0)
	add_child(ui)
	ui.setup(painter, records, overlay, bot.pick if bot != null else 0, world)
	ui.meta = meta
	ui.maps_back = maps_back()
	if bot == null and not records.was_told(Coach.TOLD): # the step guide, until its first dawn (or Q)
		ui.coach.start()
	_set_intro(bot == null) # the demo bot starts at once
	ui.board_view.asked.connect(_board_act)
	ui.chosen.connect(func(slot: int): pending["pick_%d" % (slot + 1)] = true)
	ui.rerolled.connect(func(): pending["reroll"] = true)
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = ui.layer + 1
	add_child(touch_layer)
	touch = Touch.new()
	touch_layer.add_child(touch)
	touch.pause_pressed.connect(_toggle_pause)
	touch.help_pressed.connect(func(): # the H key's touch: over the pause screen too, as H is
		_sound("click")
		_set_intro(true))
	touch.music_pressed.connect(func():
		_sound("click")
		records.set_music(not records.music))
	touch.numbers_pressed.connect(_toggle_numbers)
	touch.skip_pressed.connect(_skip_coach)
	touch.quit_pressed.connect(quit_press)
	get_tree().root.size_changed.connect(_fit)
	_fit()


## The camp's levels a run starts with (Config.CAMP id -> level, a character's own under its id): none for the demo
## bot, and so for every run it plays (src/meta.gd; the replay and the balance tool make their worlds with none
## too); for a person, what the camp bought, or with --meta=max every level and with --meta=none none.
static func run_levels(bot_playing: bool, flag: String, saved: Dictionary) -> Dictionary:
	if bot_playing:
		return {}
	if flag == "max":
		return World.max_camp()
	return {} if flag == "none" else Meta.run_levels(false, saved)


func _levels() -> Dictionary:
	var out := run_levels(bot != null, meta_flag, meta.all_levels())
	var worn := run_gear(bot != null, gear_flag, meta.run_gear())
	if not worn.is_empty():
		out.gear = worn # the world wears it on a journey only (src/sim/gear.gd)
	return out


## The gear a run wears (src/sim/gear.gd; under the camp's levels as "gear"): with --gear=... that, for anyone; else
## none for the demo bot (as its camp), and for a person what each character wears (src/meta.gd).
static func run_gear(bot_playing: bool, flag: String, saved: Dictionary) -> Dictionary:
	if flag != "":
		return Gear.from_flag(flag)
	return {} if bot_playing else saved.duplicate(true)


## The mastery level a run of a region is played at: --mastery=N, else none for the bot, else the one chosen.
func _mastery(id: String) -> int:
	if mastery_flag >= 0:
		return mastery_flag
	return 0 if bot != null or id == "" or endless else meta.mastery(id)


## The journey's map: open on where the last run went, the regions not open yet locked, each region's mastery.
func _set_mapping(on: bool) -> void:
	mapping = on
	ui.mapping = on
	if not on:
		ui.map_first = false
	elif not records.was_told("map"): # the first time the map is seen, it says what it is for
		ui.map_first = true
		records.tell("map")
	if on:
		var closed := {}
		var chosen := {}
		var most := {}
		var forever := {} # the regions whose own endless is open (src/meta.gd's endless_open)
		for id in Config.REGIONS:
			if not meta.unlocked(id):
				closed[id] = true
			chosen[id] = meta.mastery(id)
			most[id] = meta.mastery_most(id)
			if meta.endless_open(id, records.played_endless):
				forever[id] = true
		ui.journey.show(region if region != "" else Config.REGIONS.keys()[0], closed, chosen, most, forever)


func _set_camping(on: bool) -> void:
	camping = on
	ui.camping = on
	if not on:
		ui.camp_first = false
	elif not records.was_told("camp"): # and the camp
		ui.camp_first = true
		records.tell("camp")
	if on:
		ui.camp.show(Camp.SHARED)


## The equipment screen, opened from the camp on who's tab; closing it goes back to the camp.
func _set_gearing(on: bool, who := "knight") -> void:
	gearing = on
	ui.gearing = on
	if on:
		ui.gear.show(who, meta.wearing(who, "weapon"))


## The result screen goes up (read anew from the run, the store and the records, and deaf for Result.WAIT) or away.
func _set_resulting(on: bool) -> void:
	resulting = on
	ui.resulting = on
	if on:
		ui.result.show(Result.gather(world, meta, records, maps_back(), result_taken, result_new, won_left))
	else:
		ui.result.close()


## What the result screen's button or key asked for: the run's chests (the result waits under them), a new run, the
## same one again, or a way on to the camp, the map, the region the clear opened or the equipment.
func _result_act(did: String) -> void:
	if did == "":
		return
	_sound("click")
	if did == Result.CHESTS:
		_set_chesting(true)
		return
	var next: String = ui.result.info.get("next", "")
	_set_resulting(false)
	match did:
		Result.RESTART:
			_again(false)
		Result.RETRY:
			_again(true)
		Result.TO_CAMP:
			_set_camping(true)
		Result.TO_GEAR:
			_set_gearing(true, world.character)
		Result.NEXT:
			region = next # the map opens on the region the clear opened
			_set_mapping(true)
		_:
			_set_mapping(true)


## The step guide is skipped (Q, or a tap on its line): gone for good (src/ui.gd has the records keep it).
func _skip_coach() -> void:
	if ui.coach.on:
		_sound("click")
		ui.coach.skip()


## The chests of the run that just ended (meta.last_chests), one offer after another; closing shows its result.
func _set_chesting(on: bool) -> void:
	chesting = on
	ui.chesting = on
	if on:
		chest_total = meta.last_chests.size()
		ui.chest_region = meta.last_chests[0].get("region", world.region)
		ui.chests.show(meta.last_chests[0], 1, chest_total)


## The leaderboard (src/board_screen.gd), opened from the map or the camp (from), on the tab of where the runs go;
## closing it goes back there.
func _set_boarding(on: bool, from := "") -> void:
	boarding = on
	ui.boarding = on
	if not on:
		if board_from == "camp":
			_set_camping(true)
		else:
			_set_mapping(true)
		return
	board_from = from
	var s = ui.board_screen
	s.upload = records.online
	s.my_name = online.my_name
	s.me = online.user_id
	s.boards = {}
	var here: String = world.region if world.region != "" else Config.REGIONS.keys()[0]
	_board_act(s.show(BoardScreen.key_of(BoardScreen.ENDLESS if world.endless else BoardScreen.JOURNEY, here)))


## What the leaderboard asked for (a key, a tap, Enter or Esc in its field): src/online.gd does it and the screen is
## told how it went. Nothing here waits: every answer comes back later, or never (offline), and the game goes on.
func _board_act(did: String) -> void:
	if did == "":
		return
	var s = ui.board_screen
	if did != BoardScreen.LOAD:
		_sound("click")
	match did:
		BoardScreen.LEAVE:
			_set_boarding(false)
		BoardScreen.LOAD:
			_load_board(s.tab_id())
		BoardScreen.TOGGLE:
			records.set_online(not records.online)
			s.upload = records.online
			s.tell(BoardView.UPLOAD_NOW_ON if records.online else BoardView.UPLOAD_NOW_OFF, records.online)
		BoardScreen.FIELD_ACT:
			ui.board_view.ask_keyboard()
		BoardScreen.SAVE_NAME:
			var name_: String = s.text.strip_edges()
			if name_ == "":
				s.tell(BoardView.NAME_EMPTY, false)
				return
			s.tell(BoardView.SAVING, true)
			online.set_name_online(name_, func(ok: bool):
				if not ok:
					s.tell(BoardView.NO_ANSWER, false)
					return
				if s.panel == "name":
					s.cancel()
				s.tell(BoardView.NAME_SAVED, true)
				_load_board(s.tab_id()))
		BoardScreen.MAKE_CODE:
			s.tell(BoardView.MAKING, true)
			online.make_code(func(code: String):
				if code == "":
					s.tell(BoardView.NO_ANSWER, false)
					return
				s.code = code
				s.code_until = Time.get_unix_time_from_system() + Online.CODE_LIFE
				s.note_age = -1.0)
		BoardScreen.USE_CODE:
			s.tell(BoardView.MOVING, true)
			online.use_code(s.text, func(ok: bool, data, why: String):
				if not ok:
					s.tell({ "bad": BoardView.BAD_CODE, "same": BoardView.SAME_DEVICE }.get(why, BoardView.NO_ANSWER), false)
					return
				s.panel = ""
				s.me = online.user_id
				s.tell(BoardView.MOVED if online.take_save(data) else BoardView.NOTHING_TO_MOVE, true)
				s.boards = {}
				_load_board(s.tab_id()))


## Reads a tab's board: loading until it is answered, then its rows (or offline).
func _load_board(id: String) -> void:
	var s = ui.board_screen
	s.loading(id)
	online.board(BoardScreen.mode_of(id), BoardScreen.region_of(id), func(got: Dictionary): s.loaded(id, got))


## The online save (or a device link) replaced the store: what the map shows of it is read again.
func _took_save() -> void:
	if mapping:
		_set_mapping(true)


## What the equipment screen or the chests asked for: wear or take off an item, raise one, take a chest, or go back.
func _gear_act(did: String) -> void:
	_sound("click")
	var view = ui.gear_view
	if did == GearScreen.LEAVE:
		var tab: int = Camp.tabs().find(ui.gear.who_id())
		_set_gearing(false)
		_set_camping(true)
		ui.camp.tab = maxi(0, tab)
	elif did.begins_with(GearScreen.WEAR):
		var who := did.substr(GearScreen.WEAR.length()).get_slice("/", 0)
		var id := did.substr(GearScreen.WEAR.length()).get_slice("/", 1)
		var slot := id.substr(1) if id.begins_with("-") else Gear.slot(id)
		if id.begins_with("-") or (meta.wearing(who, slot) == id and slot != "weapon"):
			meta.unequip(who, slot)
			view.told(GearView.TOOK_OFF, true)
		elif meta.wearing(who, slot) == id:
			view.told(GearView.ALREADY, true)
		elif meta.equip(who, id):
			view.told(GearView.PUT_ON % Config.GEAR[id].name, true)
		else:
			view.told(GearView.NOT_YET, false)
	elif did.begins_with(GearScreen.RAISE_ACT):
		var id := did.substr(GearScreen.RAISE_ACT.length())
		var cost: Dictionary = meta.raise_cost(id)
		if meta.raise(id):
			view.told(GearView.RAISED % [Config.GEAR[id].name, meta.gear_level(id)], true)
		elif not meta.owns(id):
			view.told(GearView.NOT_YET, false)
		elif cost.is_empty():
			view.told(GearView.AT_MOST, false)
		else:
			view.told(Ui.short_of(Ui.SHARD_WORD if meta.shards < cost.shards else GearView.SPARE_WORD), false)
	elif did.begins_with(ChestScreen.TAKEN):
		var item := did.substr(ChestScreen.TAKEN.length())
		if not chests_first: # the run's own: its result names them, the new ones in gold
			result_taken.append(item)
			if not meta.owns(item):
				result_new.append(item)
		meta.take_chest(item)
		if meta.last_chests.is_empty():
			_set_chesting(false)
			if chests_first: # an earlier session's chests, offered at the start: now the start goes on
				chests_first = false
				_new_run()
			elif resulting: # back on the run's result, which now says what was won and where to go
				_set_resulting(true)
		else:
			ui.chest_region = meta.last_chests[0].get("region", world.region)
			ui.chests.show(meta.last_chests[0], chest_total - meta.last_chests.size() + 1, chest_total)


## A place taken on the map: the camp opens, or the next run goes there (from the camp's levels and the mastery as
## they are now) and the choosing screen opens for it, unless --char=ID already said who keeps the torch, or this is
## a new player's first run (straight: first_run), kept by whoever is open (the knight).
func _take_place(id: String, straight := false) -> void:
	_set_mapping(false)
	if id == Journey.CAMP:
		_set_camping(true)
		return
	if id == Journey.TO_BOARD:
		_sound("click")
		_set_boarding(true, "map")
		return
	endless = Journey.endless_of(id) != ""
	region = Journey.endless_of(id) if endless else id
	if not endless:
		meta.choose_mastery(region, ui.journey.mastery.get(region, 0))
	world.set_run(region, _levels(), _mastery(region), endless)
	_relook()
	if unasked(bot != null, chosen_by_flag) or straight:
		_take_character(world.character if records.is_open(world.character) else Records.starters()[0])
	else:
		_set_choosing(true)


## Where a person's first run begins, once the guide is closed: the chests an earlier session left unchosen first
## (src/meta.gd saves them), then the map, or with --region=ID the choosing screen. The very first run of a new
## player (first_run) goes straight into the first region with the knight: the map and the choosing screen would
## offer nothing else yet, so they first show after it ends (its result screen's buttons lead there). A run after it
## begins at the choosing screen as before (_again), which can go back to the map (maps_back).
func _new_run() -> void:
	if not meta.last_chests.is_empty() and bot == null:
		chests_first = true
		_set_chesting(true)
		return
	if first_run(records.runs.is_empty(), meta.regions.is_empty() and meta.shards == 0, region_by_flag):
		_take_place(Config.REGIONS.keys()[0], true)
	elif not region_by_flag:
		_set_mapping(true)
	else:
		_set_choosing(true)


## Whether this is a new player's very first run: no run kept, no journey begun, no --region=ID or --char=ID.
static func first_run(no_runs: bool, no_journey: bool, by_flag: bool) -> bool:
	return no_runs and no_journey and not by_flag


## Whether the choosing screen offers the way back to the journey's map: not when --region=ID or --char=ID chose.
func maps_back() -> bool:
	return not region_by_flag


## The choosing screen gives way to the map (Esc, or its "지도" button: Journey.TO_MAP).
func _back_to_map() -> void:
	_set_choosing(false)
	_set_mapping(true)


## A camp item bought from the camp's screen: refused for a character not open yet (its items show locked).
func _buy(key: String) -> void:
	if "/" in key and not records.is_open(key.get_slice("/", 0)):
		ui.bought(key, false, true)
		return
	ui.bought(key, meta.buy(key))


## The ground for where the run is (a region's look, src/art/painter.gd), on the paper too.
func _relook() -> void:
	painter.set_look(world)
	if ground != null:
		ground.set_shader_parameter("ground", ImageTexture.create_from_image(Painter.ground_map(painter.look_id, world)))
		paper_rect.size = world.map_size


## The paper ground: one rectangle the size of the view under everything main.gd draws, which the shader fills with
## crayon strokes in the ground's colours. The painter then leaves the ground out of what it paints.
func _lay_paper() -> void:
	ground = ShaderMaterial.new()
	ground.shader = GroundShader
	ground.set_shader_parameter("ground", ImageTexture.create_from_image(Painter.ground_map(painter.look_id, world)))
	var rect := ColorRect.new()
	rect.size = world.map_size
	paper_rect = rect
	rect.z_index = -1
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = ground
	add_child(rect)
	painter.paper = true


## On the web and on phones, the field keeps whole-pixel scaling unless that leaves it small (Touch.stretch_for).
func _fit() -> void:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		get_tree().root.content_scale_stretch = Touch.stretch_for(Vector2(get_tree().root.size))


func _toggle_pause() -> void:
	_sound("click")
	paused = not paused
	ui.set_paused(paused, world)


## Whether the pause screen offers the way out of the run to the map: a person's run with the map behind it.
func quits() -> bool:
	return bot == null and maps_back()


## The pause screen's way out (its button, a tap on it, or G): the first press only asks (the button says so), the
## second lets the run go as it stands and opens the map. Nothing of it is recorded and it earns no shards: records
## and meta read only steps, and the world waits under the map until a place is taken (_take_place starts it anew).
func quit_press() -> void:
	if not paused or not quits():
		return
	_sound("click")
	if not ui.quit_asked:
		ui.quit_asked = true
		return
	paused = false
	ui.set_paused(false, world)
	held.clear()
	pending.clear()
	if touch != null: # none in a test that drives main.gd without its tree
		touch.release()
	_set_mapping(true)


func _set_intro(on: bool) -> void:
	intro = on
	ui.intro = on
	if on:
		ui.guide.show(records.guide_read(), world.steps > 0, records.was_told(Coach.TOLD))


func _set_choosing(on: bool) -> void:
	choosing = on
	ui.choosing = on
	if on:
		ui.chooser.show(world.character, locks(records.opened, unasked(bot != null, chosen_by_flag)), records.long_open())


## The win box goes up or away (src/winbox.gd). While it is up the world is not stepped.
func _set_winning(on: bool) -> void:
	winning = on
	ui.winning = on
	bot_looked = 0
	if on:
		ui.winbox.show()
	else:
		ui.winbox.close()


## The win box's answer: "go_on" plays on from the same step; "restart" records the run as it stands (and it earns
## its shards) and shows its result, whose buttons lead on to a new run.
func _win_answer(did: String) -> void:
	_sound("click")
	_set_winning(false)
	if did == "restart":
		records.close(world, seed_value, Time.get_datetime_string_from_system(false, true))
		meta.close(world)
		if online != null:
			online.close(world, seed_value)
		won_left = true
		_set_resulting(true)


## A new run from a result screen: the same seed and keeper at once (same), or the choosing screen (the keeper
## --char=ID named, without it).
func _again(same: bool) -> void:
	if same or unasked(bot != null, chosen_by_flag):
		_take_character(world.character, same)
	else:
		_set_choosing(true)


## A run starts with this keeper, on a new seed unless the seed is fixed or the run before is played again (same):
## the offers are drawn for the keeper and the ground is laid out from the seed. The long night, when the choosing
## screen has it on, moves the dawn that wins.
func _take_character(id: String, same := false) -> void:
	seed_value = _next_seed(same)
	won_left = false
	ended_for = 0
	result_taken = []
	result_new = []
	var long: bool = ui.chooser.long and world.endless # the long night is endless's: a journey ends at its clear
	records.mode = "long" if long else ""
	if goal_flag <= 0:
		world.goal = Config.UNLOCKS.long.night if long else Config.GOAL.night
	world.choose(id, seed_value)
	if start_night > 0:
		world.begin_at(start_night, start_slot)
	painter.lay_ground(seed_value)
	_relook()
	print("run: seed %d, %s%s%s" % [seed_value, id, (", " + world.region) if world.region != "" else "", " endless" if world.endless else ""])


## The seed the next world is made from: the fixed one, the one just played (same), or a new one from the system's
## clock and the time since the game began.
func _next_seed(same := false) -> int:
	return seed_after(same, seed_fixed, seed_value, int(Time.get_unix_time_from_system() * 1000000.0), Time.get_ticks_usec())


## Pure: the seed of the next run. The one in hand when the seed is fixed or the run is played again, else fresh_seed.
static func seed_after(same: bool, fixed: bool, now: int, clock_usec: int, ticks_usec: int) -> int:
	return now if same or fixed else fresh_seed(clock_usec, ticks_usec)


## The characters the choosing screen keeps locked: those not opened yet. None when free: the demo bot and --char=ID
## never ask what is open, so tools keep working on a new machine.
static func locks(opened: Array, free: bool) -> Array:
	return [] if free else Config.CHARACTERS.keys().filter(func(id): return not opened.has(id))


## Whether this run may write the player's files (records, what is open, the music setting): not the demo bot's, not
## one without a screen, not a staged one.
static func keeps(is_bot: bool, headless: bool, staged_: bool) -> bool:
	return not (is_bot or headless or staged_)


## Whether a run is staged: started with a flag (args: the user's) that moves the goal or the night, --goal=N,
## --night=N or --crowd=K. A dawn seen that way would open a character, or win.
static func staged(args: Array) -> bool:
	return args.any(func(a): return a.begins_with("--goal=") or a.begins_with("--night=") or a.begins_with("--crowd="))


## Whether runs start without the choosing screen and its locks: the demo bot's, and those whose keeper --char=ID named.
static func unasked(is_bot: bool, by_flag: bool) -> bool:
	return is_bot or by_flag


## Whether the music's players and samples are made: not in a run without a screen, which then needs no audio device.
static func makes_music(headless: bool) -> bool:
	return not headless


## The input the world steps with on this physics frame (f, with what was pressed while it was held), or null while
## the juice holds it (hit-stop, a boss's slowed fall: Juice.gate). Every step gets the input it would have had; only
## when it comes moves (tools/rules_test.gd's _hit_stop runs the bot and a player's presses through this).
static func gated(juice, f: InputFrame):
	var go = juice.gate(f.pressed)
	if go == null:
		return null
	f.pressed = go
	return f


## What holds the world this tick, so that it is not stepped: "screen" under the pause, the guide, the choosing
## screen or a phone held upright (the presses made there are dropped), "win" under the win box alone (which those
## presses may answer), "" when nothing does.
static func held_by(paused_: bool, intro_: bool, choosing_: bool, upright: bool, winning_: bool) -> String:
	return "screen" if paused_ or intro_ or choosing_ or upright else "win" if winning_ else ""


## Whether the step that made these events won the run: the world tells it once ("won").
static func won_in(events: Array) -> bool:
	return events.any(func(ev): return ev.kind == "won")


## Whether an ended run's result screen goes up on this physics step: once its field has been in view for END_BEAT
## steps (ended_for counts them), or at once for a won run left from the win box. Never while it is already up.
static func result_due(ended: bool, left: bool, up: bool, ended_for_: int) -> bool:
	return not up and (left or (ended and ended_for_ >= END_BEAT))


## A run's seed, 1 to SEED_MOST, from two clocks in microseconds: the system's, which tells one launch from another,
## and the time since the game began, which tells apart two starts inside one tick of the system's (on Windows it
## moves a whole millisecond at a time). Pure: the same two numbers give the same seed.
static func fresh_seed(clock_usec: int, ticks_usec: int) -> int:
	var h := 0
	for n in [clock_usec, ticks_usec]:
		var left: int = n & 0x7fffffffffffffff
		for i in 3:
			h = _stir(h ^ (left & STIR_BITS))
			left >>= 31
	return 1 + h % SEED_MOST


## One turn of fresh_seed's mix: 31 bits in, 31 bits out, no two inputs giving the same output, and each bit that goes
## in moving about half of those that come out.
static func _stir(h: int) -> int:
	h = ((h ^ (h >> 16)) * 0x7feb352d) & STIR_BITS
	h = ((h ^ (h >> 15)) * 0x5bd1e995) & STIR_BITS
	return h ^ (h >> 16)


## Whether an event is a mouse's own left button going down. The click Godot makes of every touch is not: the
## touch itself has been heard by then (src/touch.gd), and would be answered twice.
static func own_click(event: InputEvent) -> bool:
	var b := event as InputEventMouseButton
	return b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and b.device != InputEvent.DEVICE_ID_EMULATION


## The blows' numbers on or off (the N key, the touch button while paused), remembered as the music is.
func _toggle_numbers() -> void:
	_sound("click")
	records.set_numbers(not records.numbers)


## Any press is the first input a browser waits for before a page may sound (Music.may_play).
func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		music.heard = true


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	var click := event as InputEventMouseButton
	if k != null and not k.pressed: # a key let go is let go under every screen, or it would still be held when the screen closes
		held.erase(KEYS.get(k.keycode, ""))
		return
	if k != null and k.pressed and not k.echo and k.keycode == MUSIC_KEY:
		_sound("click")
		records.set_music(not records.music)
		return
	if k != null and k.pressed and not k.echo and k.keycode == NUMBERS_KEY:
		_toggle_numbers()
		return
	if winning and not intro: # the win box takes every key but M, and every click; a tap comes through src/touch.gd
		var did := ""
		if k != null and not k.echo and bot == null:
			did = ui.winbox.key(k.keycode)
		elif own_click(event) and bot == null and ui.winbox.listening():
			did = touch.box_press(click.position)
		if did != "":
			_win_answer(did)
		return
	if intro: # the guide takes every key and click; only its start button (or Enter, Space) closes it
		var did := ""
		if k != null and k.pressed and not k.echo:
			did = ui.guide.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				ui.guide.press(click.position)
			else:
				did = ui.guide.release(click.position)
		if did == "replay": # the step guide once more, from its first line
			records.untell(Coach.TOLD)
			ui.coach.start()
			did = "start"
		if did == "start":
			_sound("click")
			records.read_guide()
			var returning: bool = ui.guide.returning
			_set_intro(false)
			if not returning and not unasked(bot != null, chosen_by_flag):
				_new_run()
			if touch.on and OS.has_feature("web"): # a tap on the start button asks for the whole screen
				JavaScriptBridge.eval(FULL_SCREEN_JS, true)
		return
	if boarding: # the leaderboard takes every key and click (a key typed into its field never gets here)
		var asked := ""
		if k != null and k.pressed and not k.echo:
			asked = ui.board_screen.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				ui.board_screen.press(click.position)
			else:
				asked = ui.board_screen.release(click.position)
		elif click != null and click.pressed and ui.board_screen.listening() and [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN].has(click.button_index):
			ui.board_screen.turn_page(-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		_board_act(asked)
		return
	if gearing or chesting: # the equipment and the chests take every key and click
		var acted := ""
		var front = ui.gear if gearing else ui.chests
		if k != null and k.pressed and not k.echo:
			acted = front.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				front.press(click.position)
			else:
				acted = front.release(click.position)
		if acted != "":
			_gear_act(acted)
		return
	if mapping or camping: # the map and the camp take every key and click
		var did := ""
		var moved := event as InputEventMouseMotion
		var screen = ui.journey if mapping else ui.camp
		if k != null and k.pressed and not k.echo:
			did = screen.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				screen.press(click.position)
			else:
				did = screen.release(click.position)
		elif click != null and camping and click.pressed and ui.camp.listening() and [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN].has(click.button_index):
			ui.camp.turn_page(-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1) # the wheel turns the camp's pages
		elif moved != null and mapping and Journey.node_at(moved.position) >= 0 and ui.journey.listening():
			ui.journey.focus = Journey.node_at(moved.position)
		if did == "":
			return
		if mapping:
			_take_place(did)
		elif did == Camp.LEAVE:
			_set_camping(false)
			_set_mapping(true)
		elif did == Camp.TO_GEAR:
			_sound("click")
			var tab: String = Camp.tabs()[ui.camp.tab]
			_set_camping(false)
			_set_gearing(true, tab if Config.CHARACTERS.has(tab) else world.character)
		elif did == Camp.TO_BOARD:
			_sound("click")
			_set_camping(false)
			_set_boarding(true, "camp")
		elif did.begins_with(Camp.BUY):
			_buy(did.substr(Camp.BUY.length()))
		return
	if choosing: # the choosing screen takes every key and click; a card taken starts the run with that keeper
		var took := ""
		var moved := event as InputEventMouseMotion
		if maps_back() and k != null and k.pressed and not k.echo and Journey.TO_MAP_KEYS.has(k.keycode):
			_back_to_map()
			return
		if maps_back() and click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and ui.chooser.listening() and Journey.TO_MAP.grow(Journey.PAD).has_point(click.position):
			_back_to_map()
			return
		if k != null and k.pressed and not k.echo:
			took = ui.chooser.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				ui.chooser.press(click.position)
			else:
				took = ui.chooser.release(click.position)
		elif moved != null:
			ui.chooser.hover(moved.position)
		if took != "":
			_sound("click")
			records.remember_character(took)
			_set_choosing(false)
			_take_character(took)
		return
	if resulting: # the result screen takes every key and click: only its buttons lead on from an ended run
		var did := ""
		if bot != null:
			return
		if k != null and k.pressed and not k.echo:
			did = ui.result.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				ui.result.press(click.position)
			else:
				did = ui.result.release(click.position)
		_result_act(did)
		return
	if paused and k != null and k.pressed and not k.echo and k.keycode == QUIT_KEY:
		quit_press()
		return
	if paused and own_click(event) and ui.quit_rect().has_area() and ui.quit_rect().has_point(click.position):
		quit_press()
		return
	if own_click(event): # on the step guide's line it skips the guide; anywhere else, nothing
		if bot == null and ui.coach_rect().has_point(click.position):
			_skip_coach()
		return
	if k != null and k.pressed and not k.echo and k.keycode == Coach.SKIP_KEY and ui.coach.on and bot == null:
		_skip_coach()
		return
	if k != null and k.pressed and not k.echo and k.keycode == HELP_KEY:
		_sound("click")
		_set_intro(true)
		return
	if k != null and k.pressed and not k.echo and PAUSE_KEYS.has(k.keycode):
		if not Ui.ENDINGS.has(world.phase): # an ended run has nothing to pause
			_toggle_pause()
		return
	# While the torch's offer is up, ← → (A D) move the focus between its cards and Enter or Space takes it
	# (src/picker.gd), as the same pick_N action a number key or a click on the card sends; they do not walk or swing.
	if k != null and k.pressed and not k.echo and world.phase == "pick" and bot == null and Picker.hears(k.keycode):
		var slot: int = ui.picker.key(k.keycode)
		if slot >= 0:
			pending["pick_%d" % (slot + 1)] = true
		return
	if k != null and k.pressed and world.phase == "pick" and k.keycode == Picker.REROLL_KEY:
		if not k.echo and bot == null and ui.picker.reroll_key(k.keycode):
			pending["reroll"] = true
		return
	if k == null or k.echo or not KEYS.has(k.keycode):
		return
	var action: String = KEYS[k.keycode]
	if not held.has(action):
		pending[action] = true
	held[action] = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held.clear()
		if touch != null:
			touch.release()


func _physics_process(_delta: float) -> void:
	var f := InputFrame.new()
	f.held = held.duplicate()
	f.held.merge(touch.held())
	f.stick = touch.steer()
	pending.merge(touch.take())
	f.pressed = pending
	pending = {}
	if mapping or camping or gearing or chesting or boarding: # under the map, the camp, the equipment, the chests and the leaderboard the world waits
		return
	var holder := held_by(paused, intro, choosing, touch.upright(), winning)
	if holder == "screen": # keys still held count again once it goes on
		return
	if holder == "win": # the demo bot reads the box for a while and keeps going
		bot_looked += 1
		if bot != null and bot_looked >= BOT_LOOKS * 2:
			_win_answer("go_on")
		elif bot == null and (f.pressed.has("go_on") or f.pressed.has("restart")):
			_win_answer("go_on" if f.pressed.has("go_on") else "restart")
		return
	# An ended run: its field stays in view for a beat, then its result screen covers it and the world waits under
	# it. No press starts a run from here: only the screen's buttons do (_result_act).
	ended_for = ended_for + 1 if Ui.ENDINGS.has(world.phase) else 0
	if result_due(Ui.ENDINGS.has(world.phase), won_left, resulting, ended_for):
		_set_resulting(true)
	if resulting:
		return
	# Hit-stop and a boss's slowed fall: the world is not stepped, so it is the same step a moment later, and what was
	# pressed meanwhile is kept for it (Juice.gate). Nothing is caught up afterwards.
	var go = gated(juice, f)
	painter.cam = Painter.camera(world) # a map taller than the view scrolls with the keeper
	position = juice.offset - painter.cam # the field and its lights; the HUD is on its own layer and stays put
	painter.shake = juice.offset
	painter.danger = juice.danger
	painter.white = juice.white()
	if go == null:
		perf_held += 1
		overlay.queue_redraw()
		return
	bot_looked = bot_looked + 1 if bot != null and world.phase == "pick" else 0
	ui.bot_looked = bot_looked
	if bot_looked > 0 and bot_looked < BOT_LOOKS:
		return
	if crowd > 0:
		world.crowd(crowd)
	var t0 := Time.get_ticks_usec()
	world.step(bot.frame(world) if bot != null else f)
	perf_step_us += Time.get_ticks_usec() - t0
	perf_steps += 1
	if bot == null: # the demo bot's runs are not the player's records
		records.step(world, seed_value, Time.get_datetime_string_from_system(false, true))
		meta.step(world) # the run's ember shards, on the step it ends
		if online != null:
			online.step(world, seed_value) # the run goes up, if it counts (Online.counts)
	painter.step(world)
	juice.step(world, Painter.fuel_low(world))
	var stung := [] # the music's stings that play this step
	for name in juice.stings if records.music and music.may_play(OS.has_feature("web")) else []:
		var sting: AudioStreamPlayer = music_players.get(name)
		if sting != null and sting.stream != null: # none in a run without a screen, or its sample is not made yet
			sting.play()
			stung.append(name)
	for name in juice.sounds:
		if not stung.has(Sfx.STAND_INS.get(name, "")): # a sting that plays takes its effect's place (Sfx.STAND_INS)
			_sound(name, juice.pitches.get(name, 1.0))
	music.sounded(juice.sounds)
	if won_in(world.events):
		_set_winning(true)
	ui.combo_step(juice.combo, juice.combo_grew)
	ui.after_step(world)
	queue_redraw()
	overlay.queue_redraw()


func _process(delta: float) -> void:
	if perf:
		_perf(delta)
	if boarding:
		ui.board_screen.status = online.status_text()
		ui.board_screen.me = online.user_id
		ui.board_screen.my_name = online.my_name
	touch.mode = "off" if intro or choosing or mapping or camping or gearing or chesting or boarding or resulting else "paused" if paused else "won" if winning else world.phase if world.phase == "pick" else "play"
	touch.targets = ui.targets(world)
	touch.skip_rect = ui.coach_rect()
	ui.quit_shown = quits()
	touch.quit_rect = ui.quit_rect()
	touch.music_on = records.music
	touch.numbers_on = records.numbers
	painter.numbers.shown = records.numbers
	_music(delta)
	_ambience()
	touch.dash_shown = world.dash_every() > 0.0
	touch.attack_icon = Looks.character(world.character).button
	touch.guide_controls = intro and ui.guide.page == Guide.CONTROLS
	touch.frame(delta)
	ui.touch = touch.on
	ui.frame(world, delta)
	overlay.queue_redraw() # the ui's dim, flights and flashes move on real time, also while the world is not stepped
	painter.cam = Painter.camera(world)
	position = juice.offset - painter.cam
	var day: float = painter.daylight(world)
	if ground != null:
		ground.set_shader_parameter("day", day)
	var energy: float = lerpf(TORCH_ENERGY, DAY_ENERGY, day) * (Painter.flicker(world) + FLARE_ENERGY * painter.flare()) if world.fuel > 0.0 else 0.0
	perf_paint_us += night.frame(world, TORCH_LIGHT, energy) # the dark, the lights and the long shadows (src/art/night.gd)


## The music, every drawn frame: a few milliseconds of making its samples until all are made (each player gets its
## sample when it is whole), then each loop's player turned to what the world asks for (src/audio/music.gd). A loop
## plays from the moment it may (after the first press, in a browser) and is only ever turned down, never stopped;
## the three of one length start on the same frame, so the tight one stays in step with the night's and the boss's.
func _music(delta: float) -> void:
	if music_players.is_empty():
		return
	if not music_makers.is_empty() and music_makers[0].work(Time.get_ticks_usec() + MUSIC_WORK_USEC):
		var made = music_makers.pop_front()
		music_players[made.name].stream = made.stream
	music.frame(delta, Music.state(world, intro or choosing or mapping or camping or gearing or chesting or boarding), Music.urgency(world), records.music)
	if not music.may_play(OS.has_feature("web")):
		return
	var layers_made: bool = Music.LAYERED.all(func(name): return music_players[name].stream != null)
	for name in Music.LOOPS:
		var player: AudioStreamPlayer = music_players[name]
		if player.stream == null or (Music.LAYERED.has(name) and not layers_made):
			continue
		player.volume_db = MUSIC_DB + linear_to_db(maxf(music.gain(name), 0.0001))
		if not player.playing:
			player.play()


## A sound effect (Sfx.SOUNDS), from the moment a browser lets the page sound (Music.may_play): one played before that
## would wait in the suspended page and all sound at once on the first tap. None before _ready has made the players
## (the touch tests drive a main.gd that never entered the tree).
## pitch: how much higher this play is (a kill in a combo, Juice.pitches), on top of the sound's own stray.
func _sound(name: String, pitch := 1.0) -> void:
	if sfx.has(name) and music.may_play(OS.has_feature("web")):
		sfx[name].pitch_scale = pitch
		sfx[name].play()


## The bed of where the run is (Sfx.bed: the swamp's own, else the night's) plays from the moment the page may sound,
## under everything, with the music on or off (M turns the music off; the effects stay, and the bed is one of them).
## The other beds are stopped. Not in a run without a screen (makes_music): a loop still playing when Godot quits
## there leaks its playback.
func _ambience() -> void:
	if not makes_music(DisplayServer.get_name() == "headless") or not music.may_play(OS.has_feature("web")):
		return
	var here := Sfx.bed(world.region)
	for name in Sfx.LOOPS:
		var player: AudioStreamPlayer = sfx[name]
		if name != here:
			if player.playing:
				player.stop()
		elif player.stream != null and not player.playing:
			player.play()


## --perf: once a second, how big the crowd is and what it costs. The draw calls are the last frame's.
func _perf(delta: float) -> void:
	perf_frames += 1
	perf_frame_max = maxf(perf_frame_max, delta)
	var now := Time.get_ticks_msec()
	if now - perf_since < 1000:
		return
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("perf: night %d, %d enemies, %d fps, frame max %.1f ms, step %.2f ms (%d steps), %d held, paint %.2f ms/frame, process %.1f ms, physics %.1f ms, %d draw calls" % [world.night, world.enemies.size(), perf_frames * 1000 / maxi(1, now - perf_since), perf_frame_max * 1000.0, perf_step_us / 1000.0 / maxi(1, perf_steps), perf_steps, perf_held, perf_paint_us / 1000.0 / maxi(1, perf_frames), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, calls])
	perf_since = now
	perf_frames = 0
	perf_frame_max = 0.0
	perf_step_us = 0
	perf_steps = 0
	perf_held = 0
	perf_paint_us = 0


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	painter.paint(self, world)
	perf_paint_us += Time.get_ticks_usec() - t0
