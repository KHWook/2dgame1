## Boot, and the only bridge between the engine and the simulation. It turns key events into InputFrames, steps the
## world on Godot's fixed physics tick (D5), and shows the world by reading it (D4): src/art/painter.gd paints it.
## Words go in Control nodes such as Label, never into the world (C1): src/ui.gd holds them all.
## Touches become the same actions as keys in src/touch.gd, which main.gd merges in here.
extends Node2D

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Records := preload("res://src/records.gd")
const Juice := preload("res://src/art/juice.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Ui := preload("res://src/ui.gd")
const Touch := preload("res://src/touch.gd")
const Guide := preload("res://src/guide.gd")
const Looks := preload("res://src/art/looks.gd")
const Picker := preload("res://src/picker.gd")
const Meta := preload("res://src/meta.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")

const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_X: "attack", KEY_J: "attack", KEY_SPACE: "attack",
	KEY_SHIFT: "dash", KEY_K: "dash",
	KEY_1: "pick_1", KEY_2: "pick_2", KEY_3: "pick_3", KEY_R: "restart",
	KEY_Q: "reroll", # the camp's reroll, while the torch's offer is up
}
const PAUSE_KEYS := [KEY_P, KEY_ESCAPE]
const HELP_KEY := KEY_H # brings the first screen back
const SFX_DB := -12.0 # how loud the sound effects play: under the player's own music, if any
const TORCH_LIGHT := Color("#ffcf8a")
const TORCH_ENERGY := 1.25 # the night is nearly black, so what you see by is all the torch's
const DAY_ENERGY := 0.3 # the torch still glows a little once the sun is up
const FLARE_ENERGY := 0.5 # how much brighter the torch burns for a moment when it is fed
const BOT_LOOKS := 90 # steps a demo bot leaves an offer on screen before it picks, so a person watching can read it
## On the web, the first tap asks the browser for the whole screen held sideways (Android browsers allow it after a
## tap; an iPhone's Safari has no such call for a page, and nothing happens).
const FULL_SCREEN_JS := "try{var d=document.documentElement;if(d.requestFullscreen){d.requestFullscreen({navigationUI:'hide'}).then(function(){if(screen.orientation&&screen.orientation.lock){return screen.orientation.lock('landscape');}}).catch(function(){});}}catch(e){}"

var world
var painter
var bot = null # set by the --bot user arg: the bot plays instead of the keyboard
var bot_looked := 0 # steps the demo bot has spent on the offer in front of it
var held := {}
var pending := {} # presses since the last step; each counts for exactly one step (D6)
var sky: CanvasModulate
var overlay: Node2D # above the night and the lights: what glows by itself, and the HUD pictures
var ui # src/ui.gd: every word on screen, and the offer cards
var records # src/records.gd: the best runs on disk
var seed_value := 1
var torch_lights: Array = [] # one PointLight2D per ring of tongues (Painter.LIGHT_RINGS), turning against each other
var juice # src/art/juice.gd: hit-stop, shake, and which sounds the last step made
var sfx := {} # sound name -> its AudioStreamPlayer
var paused := false
var intro := false # the first screen is up (src/ui.gd, src/guide.gd): the world waits until its start button
var choosing := false # the choosing screen is up (src/chooser.gd): the world waits until a character is taken
var chosen_by_flag := false # --char=ID picked the character: the choosing screen is skipped, as for the bot
var mapping := false # the journey's map is up (src/journey.gd): the world waits until a place is taken
var camping := false # the camp is up (src/camp.gd), opened from the map
var meta # src/meta.gd: the ember shards, the camp's levels and the journey's progress on disk
var region := "" # where the runs go: a region of Config.REGIONS, or "" for endless
var region_by_flag := false # --region=ID (or --region=endless) picked it: the map is skipped
var mastery_flag := -1 # --mastery=N: the journey is played at that mastery level (dev and bot runs); -1: the chosen one
var meta_flag := "" # --meta=max or --meta=none: a person's runs start with every camp level, or none, whatever is saved
var start_night := 0 # --night=N: each run (whoever keeps the torch) starts at the dusk of night N
var start_slot := 1
var player_light: PointLight2D
var ember_lights: Array = [] # Painter.MAX_LIGHTS PointLight2Ds the mage's embers and bursts light the dark with
var touch # src/touch.gd: the stick and buttons on a phone
## Dev flags for looking at and measuring late nights; the replay and the balance tool never pass through here.
## --night=N starts at the dusk of night N (World.begin_at); --crowd=K keeps K enemies on the field and the keeper and
## the torch from failing (World.crowd); --perf prints, once a second, the crowd, the time world.step takes, the frame
## time and the draw calls.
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
		if a.begins_with("--skip="):
			skip = int(a.substr(7))
		if a.begins_with("--slot="): # which offer the bot always takes; --bot --seed=6 --slot=3 is the replay's night
			slot = int(a.substr(7))
		if a.begins_with("--crowd="):
			crowd = int(a.substr(8))
		if a.begins_with("--char="): # who keeps the torch, without the choosing screen (for the bot and dev runs)
			character = a.substr(7)
		if a.begins_with("--region="): # where the run goes, without the map: a region id, or endless
			region = a.substr(9)
			region_by_flag = true
		if a.begins_with("--meta="):
			meta_flag = a.substr(7)
		if a.begins_with("--mastery="):
			mastery_flag = int(a.substr(10))
	perf = OS.get_cmdline_user_args().has("--perf")
	if OS.get_cmdline_user_args().has("--bot"):
		bot = Bot.new(slot)
	# The window's title is the game's name on the first screen. project.godot keeps the old config/name, which on
	# desktop names the folder user://records.json lives in; the web build's page title comes from config/name.web.
	get_window().title = Ui.INTRO_TITLE
	records = Records.new()
	meta = Meta.new()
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
	world = World.new(seed_value, character if chosen_by_flag else records.last_character(), region, _levels(), _mastery(region))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--night="):
			start_night = int(a.substr(8))
			start_slot = slot
			world.begin_at(start_night, slot)
	for i in skip if bot != null else 0: # --bot --skip=N: the bot plays N steps before the first frame, to look at a late night
		world.step(bot.frame(world))
	painter = Painter.new(seed_value)
	painter.set_look(world)
	juice = Juice.new(seed_value)
	juice.seen(world)
	for name in Sfx.SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = Sfx.make(name)
		player.volume_db = SFX_DB
		add_child(player)
		sfx[name] = player
	sky = CanvasModulate.new()
	add_child(sky)
	for ring in Painter.LIGHT_RINGS:
		var light := PointLight2D.new()
		light.texture = ImageTexture.create_from_image(Painter.light_image(ring[0], Painter.LIGHT_LICK))
		light.color = TORCH_LIGHT
		light.position = Config.TORCH.pos
		add_child(light)
		torch_lights.append(light)
	var glow := ImageTexture.create_from_image(Painter.light_image())
	player_light = PointLight2D.new()
	player_light.texture = glow
	add_child(player_light)
	for i in Painter.MAX_LIGHTS:
		var light := PointLight2D.new()
		light.texture = glow
		light.color = TORCH_LIGHT
		light.visible = false
		add_child(light)
		ember_lights.append(light)
	overlay = Node2D.new()
	overlay.draw.connect(func():
		var t0 := Time.get_ticks_usec()
		painter.paint_overlay(overlay, world)
		perf_paint_us += Time.get_ticks_usec() - t0)
	ui = Ui.new()
	add_child(ui)
	ui.setup(painter, records, overlay, bot.pick if bot != null else 0, world)
	ui.meta = meta
	ui.coach.on = bot == null and not records.guide_read() # the first night is coached until the guide has been read once
	_set_intro(bot == null) # the demo bot starts at once
	ui.chosen.connect(func(slot: int): pending["pick_%d" % (slot + 1)] = true)
	ui.reroll_pressed.connect(func(): pending["reroll"] = true)
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = ui.layer + 1
	add_child(touch_layer)
	touch = Touch.new()
	touch_layer.add_child(touch)
	touch.pause_pressed.connect(_toggle_pause)
	touch.help_pressed.connect(func(): _set_intro(true)) # the H key's touch: over the pause screen too, as H is
	get_tree().root.size_changed.connect(_fit)
	_fit()


## The camp's levels a run starts with (Config.CAMP id -> level): none for the demo bot, and so for every run it
## plays (src/meta.gd; the replay and the balance tool make their worlds with none too); for a person, what the camp
## bought, or with --meta=max every level and with --meta=none none.
static func run_levels(bot_playing: bool, flag: String, saved: Dictionary) -> Dictionary:
	if bot_playing:
		return {}
	if flag == "max":
		var out := {}
		for id in Config.CAMP:
			out[id] = Config.CAMP[id].levels.size()
		return out
	return {} if flag == "none" else Meta.run_levels(false, saved)


func _levels() -> Dictionary:
	return run_levels(bot != null, meta_flag, meta.levels)


## The mastery level a run of a region is played at: --mastery=N, else none for the bot, else the one chosen.
func _mastery(id: String) -> int:
	if mastery_flag >= 0:
		return mastery_flag
	return 0 if bot != null or id == "" else meta.mastery(id)


## On the web and on phones, the field keeps whole-pixel scaling unless that leaves it small (Touch.stretch_for).
func _fit() -> void:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		get_tree().root.content_scale_stretch = Touch.stretch_for(Vector2(get_tree().root.size))


func _toggle_pause() -> void:
	paused = not paused
	ui.set_paused(paused, world)


func _set_intro(on: bool) -> void:
	intro = on
	ui.intro = on
	if on:
		ui.guide.show(records.guide_read(), world.steps > 0)


## The journey's map: open on where the last run went, the regions not open yet locked.
func _set_mapping(on: bool) -> void:
	mapping = on
	ui.mapping = on
	if on:
		var closed := {}
		var chosen := {}
		var most := {}
		for id in Config.REGIONS:
			if not meta.unlocked(id):
				closed[id] = true
			chosen[id] = meta.mastery(id)
			most[id] = meta.mastery_most(id)
		ui.journey.show(region if region != "" else (Journey.ENDLESS if world.steps > 0 else Config.REGIONS.keys()[0]), closed, chosen, most)


func _set_camping(on: bool) -> void:
	camping = on
	ui.camping = on
	if on:
		ui.camp.show()


## A place taken on the map: the camp opens, or the next run goes there (from the camp's levels as they are now) and
## the choosing screen opens for it, unless --char=ID already said who keeps the torch.
func _take_place(id: String) -> void:
	_set_mapping(false)
	if id == Journey.CAMP:
		_set_camping(true)
		return
	region = "" if id == Journey.ENDLESS else id
	if region != "":
		meta.choose_mastery(region, ui.journey.mastery.get(region, 0))
	world.set_run(region, _levels(), _mastery(region))
	painter.set_look(world)
	if chosen_by_flag:
		if start_night > 0:
			world.begin_at(start_night, start_slot)
	else:
		_set_choosing(true)


## Where a new run of a person's begins: the map, or with --region=ID the choosing screen, or with --char=ID as well
## nothing (the world restarts itself).
func _new_run() -> void:
	if not region_by_flag:
		_set_mapping(true)
	elif not chosen_by_flag:
		_set_choosing(true)


func _set_choosing(on: bool) -> void:
	choosing = on
	ui.choosing = on
	if on:
		ui.chooser.show(world.character)


## The run starts (again) with this keeper: the same seed, the offers drawn for it.
func _take_character(id: String) -> void:
	records.remember_character(id)
	world.choose(id)
	if start_night > 0:
		world.begin_at(start_night, start_slot)
	_set_choosing(false)


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	var click := event as InputEventMouseButton
	if intro: # the guide takes every key and click; only its start button (or Enter, Space) closes it
		var did := ""
		if k != null and k.pressed and not k.echo:
			did = ui.guide.key(k.keycode)
		elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				ui.guide.press(click.position)
			else:
				did = ui.guide.release(click.position)
		if did == "start":
			records.read_guide()
			var returning: bool = ui.guide.returning
			_set_intro(false)
			if not returning and bot == null:
				_new_run()
			if touch.on and OS.has_feature("web"): # a tap on the start button asks for the whole screen
				JavaScriptBridge.eval(FULL_SCREEN_JS, true)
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
		elif moved != null and mapping and Journey.node_at(moved.position) >= 0 and ui.journey.listening():
			ui.journey.focus = Journey.node_at(moved.position)
		if did == "":
			return
		if mapping:
			_take_place(did)
		elif did == Camp.LEAVE:
			_set_camping(false)
			_set_mapping(true)
		elif did.begins_with(Camp.BUY):
			ui.bought(did.substr(Camp.BUY.length()), meta.buy(did.substr(Camp.BUY.length())))
		return
	if choosing: # the choosing screen takes every key and click; a card taken starts the run with that keeper
		var took := ""
		var moved := event as InputEventMouseMotion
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
			_take_character(took)
		return
	if k != null and k.pressed and not k.echo and k.keycode == HELP_KEY:
		_set_intro(true)
		return
	if k != null and k.pressed and not k.echo and PAUSE_KEYS.has(k.keycode):
		_toggle_pause()
		return
	# While the torch's offer is up, ← → (A D) move the focus between its cards and Enter or Space takes it
	# (src/picker.gd), as the same pick_N action a number key or a click on the card sends; they do not walk or swing.
	if k != null and k.pressed and not k.echo and world.phase == "pick" and bot == null and Picker.hears(k.keycode):
		var slot: int = ui.picker.key(k.keycode)
		if slot >= 0:
			pending["pick_%d" % (slot + 1)] = true
		return
	if k == null or not KEYS.has(k.keycode):
		return
	var action: String = KEYS[k.keycode]
	if k.pressed and not k.echo:
		if not held.has(action):
			pending[action] = true
		held[action] = true
	elif not k.pressed:
		held.erase(action)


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
	if paused or intro or choosing or mapping or camping or touch.upright(): # presses made while paused are dropped; keys still held count again once it goes on
		return
	if f.pressed.has("restart") and Ui.ENDINGS.has(world.phase) and bot == null and not chosen_by_flag:
		_new_run() # a new run: where it goes and who keeps the torch this time (the last ones in focus)
		if mapping or choosing:
			return
	var holding: bool = juice.hold > 0 # hit-stop: the world is not stepped, so it is the same step a moment later
	juice.frame()
	position = juice.offset # the field and its lights; the HUD is on its own layer and stays put
	painter.shake = juice.offset
	if holding:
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
	painter.step(world)
	juice.step(world)
	for name in juice.sounds:
		sfx[name].play()
	ui.after_step(world)
	queue_redraw()
	overlay.queue_redraw()


func _process(delta: float) -> void:
	if perf:
		_perf(delta)
	touch.mode = "off" if intro or choosing or mapping or camping else "paused" if paused else "ended" if Ui.ENDINGS.has(world.phase) else world.phase if world.phase == "pick" else "play"
	touch.dash_shown = world.mod("dash_every", 0.0) > 0.0
	touch.attack_icon = Looks.character(world.character).button
	touch.guide_controls = intro and ui.guide.page == Guide.CONTROLS
	touch.frame(delta)
	ui.touch = touch.on
	ui.frame(world, delta)
	overlay.queue_redraw() # the ui's dim, flights and flashes move on real time, also while the world is not stepped
	var day: float = painter.daylight(world)
	sky.color = painter.sky(world)
	var energy: float = lerpf(TORCH_ENERGY, DAY_ENERGY, day) * (Painter.flicker(world) + FLARE_ENERGY * painter.flare()) if world.fuel > 0.0 else 0.0
	for i in torch_lights.size(): # together as bright as one light; where only one ring's tongue reaches, half
		torch_lights[i].texture_scale = world.light_radius() * 2.0 / Painter.LIGHT_SIZE
		torch_lights[i].rotation = Painter.light_turn(world, i)
		torch_lights[i].energy = energy / torch_lights.size()
	# The keeper's ember (painter.gd) fades where the torch already lights them, so the two never add up to a white blot.
	var from_torch: float = world.player.pos.distance_to(Config.TORCH.pos) / world.light_radius()
	player_light.energy = painter.ember_glow(world) * (1.0 - day) * (clampf(from_torch, 0.0, 1.0) if world.fuel > 0.0 else 1.0)
	player_light.texture_scale = painter.ember_reach() * 2.0 / Painter.LIGHT_SIZE
	player_light.color = painter.ember_colour()
	player_light.position = world.player.pos
	var lit: Array = painter.ember_lights(world)
	for i in ember_lights.size():
		var light: PointLight2D = ember_lights[i]
		light.visible = i < lit.size() and day < 1.0
		if light.visible:
			light.position = lit[i][0]
			light.texture_scale = lit[i][1] * 2.0 / Painter.LIGHT_SIZE
			light.energy = lit[i][2] * (1.0 - day)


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
