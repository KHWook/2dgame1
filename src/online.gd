## The online save and the leaderboard, on Supabase (docs/DECISIONS.md, "온라인 저장과 순위표"). Everything here is
## asynchronous and optional: a call that gets no answer (offline, a timeout, the server down) changes nothing on this
## device and the game plays exactly as before; status says so quietly ("오프라인").
## - Who: an anonymous player, signed up the first time it is needed; the session (the user id and its tokens) is kept
##   in its own file (user://online.json, beside the queue of runs not sent yet), and refreshed when it runs out.
## - The save: src/meta.gd's store (to_data, the same JSON as user://meta.json) with what is open and the wins
##   (src/records.gd's progress) beside it, under "records". At start (start, then pump) the online save and this
##   device's are compared once (choose): the one with more progress (progress: ember shards earned, then clears,
##   then gear) is kept; the device's is copied aside first (BACKUP) when it is replaced. After that, every time the
##   store is written the save goes up, SAVE_WAIT after the last write and never sooner than SAVE_GAP after the one
##   before.
## - The runs: each run a person ends (step, close) goes into the queue on disk and up one at a time, no sooner than
##   RUN_GAP apart (the server takes one in 10 s); a run the server cannot take now is tried again later (RETRY), one it
##   refuses for what it is (a 4xx other than auth and the rate limit) is dropped. Only runs that count go in (counts:
##   not the bot's, not a staged or --seed run, not with dev flags), and none while the player has switched it off
##   (src/records.gd's online).
## - Endless runs go up as mode "endless" with their region (each region has its own endless). Before that there was
##   one endless, sent with region "": those runs are the forest's endless (OLD_ENDLESS). Rows are only ever inserted
##   (no update rule), so the forest's endless board reads both until the server's rows are moved (the SQL in
##   docs/DECISIONS.md), and keeps each player's best once (board); a queued run of an older version goes up as the
##   forest's (queued).
## - The leaderboard, the name (1 to NAME_MOST characters: src/board_screen.gd keeps what is typed to the pixel font)
##   and the device link (make_code, use_code) are asked for by src/main.gd for src/board_screen.gd.
## The HTTP is behind transport: anything with send(method, url, headers, body, done), done(code, body, headers) with
## code 0 for no answer. The game's is HttpTransport (HTTPRequest, desktop and the web build alike); the tests give a
## fake (tools/online_test.gd), so ./verify never needs the network.
extends Node

const Config := preload("res://src/sim/config.gd")
const World := preload("res://src/sim/world.gd")
const Meta := preload("res://src/meta.gd")

const URL := "https://aemmswqknkzgkbioauyi.supabase.co"
const KEY := "sb_publishable_RHECNHd5rrAZppTmJWVKKA_ZP820602" # the publishable key: public by design, the rows' own rules (RLS) guard them
const FILE := "user://online.json"
const FILE_VERSION := 1
const PART := "%s.part" # written whole under this name, then renamed over the file (as src/meta.gd's)
const BACKUP := "%s.before_online" # this device's store, copied here before the online save or a link replaces it
const TIMEOUT := 20.0 # seconds a request may take before it counts as no answer: a slow phone may be busy for a while (a lost answer to a refresh can cost the session)
const EARLY := 60.0 # a session is refreshed this many seconds before it runs out
const SAVE_WAIT := 4.0 # seconds after the store's last write before the save goes up
const SAVE_GAP := 30.0 # the least time between two uploads of the save
const RUN_GAP := 11.0 # the least time between two runs sent: the server takes one per 10 s
const RETRY := [15.0, 30.0, 60.0, 120.0, 300.0] # seconds before trying again after no answer, by how many in a row
const QUEUE_MOST := 50 # runs kept waiting on disk; the oldest goes first when there are more
const NAME_MOST := 12
const TOP := 20 # rows of the leaderboard
const OLD_ENDLESS := Meta.OLD_ENDLESS # the region an endless run with none (sent before regions had their own) is counted under
const ABOVE_MOST := 1000 # rows read to count the players above this one on the forest's endless board (distinct players)
const CODE_LIFE := 600.0 # a link code's seconds (the server's make_link_code)
const ME := "{me}" # in a request's path or body: the player's user id, filled in once there is a session
const RATE_WORDS := "too many runs" # what the server says when a run comes within 10 s of the last
const ONLINE := "온라인"
const OFFLINE := "오프라인"
const CONNECTING := "연결 중"
const SWITCHED_OFF := "기록 올리기 끔"

signal took_save # the online save (or a device link) replaced this device's store: the screens read it again

var transport # see the header: HttpTransport, or a test's fake
var meta # src/meta.gd
var records # src/records.gd: the setting (online) and what is open and won
var clock := Callable() # the unix time in seconds; a test sets its own
var path := FILE
var user_id := ""
var access := ""
var refresh := ""
var expires := 0.0 # the unix time the access token runs out
var my_name := "" # the name on the leaderboard as last set here ("" for none yet)
var queue: Array = [] # the runs not sent yet, oldest first (run_row)
var status := "" # ONLINE or OFFLINE after the last answer, CONNECTING while signing in, "" before any
var uploads := false # this game's runs count (counts); set by src/main.gd
var syncs := false # the save may be synced: the store is this player's (src/meta.gd's saves); set by src/main.gd
var started := false
var synced := false # the start's choice between this device's save and the online one is made
var _over := false # whether the world was already in an ending on the last step
var _waiting: Array = [] # what waits for a session being made
var _seen := 0 # meta.writes when the save was last looked at
var _save_dirty := false
var _save_due := 0.0
var _save_last := -1000000.0
var _save_busy := false
var _save_tries := 0
var _sync_busy := false
var _sync_next := 0.0
var _sync_tries := 0
var _run_busy := false
var _run_next := 0.0
var _run_tries := 0


func _init(file := FILE, the_transport = null) -> void:
	path = file
	transport = the_transport
	if transport == null:
		transport = HttpTransport.new()
		add_child(transport)
	_read()


func _process(_delta: float) -> void:
	pump()


func now() -> float:
	return clock.call() if clock.is_valid() else Time.get_unix_time_from_system()


## Whether the player lets the runs and the save go up (the setting "온라인 기록 올리기").
func allowed() -> bool:
	return records == null or records.online


## The word for how it is going, for the leaderboard's corner.
func status_text() -> String:
	return SWITCHED_OFF if not allowed() and status != OFFLINE else status


## The game's version as runs carry it: project.godot's application/config/version.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "dev")).left(24)


## Whether a game's runs count for the leaderboard: kept in the records (Main.keeps: not the bot's, not one without a
## screen, not staged with --goal, --night or --crowd), on a seed of its own (not --seed=N, which a replay of a known
## night is), and without a dev flag that changes what a run starts with (--meta, --gear, --mastery).
static func counts(keeps: bool, seed_fixed: bool, args: Array) -> bool:
	return keeps and not seed_fixed and not args.any(func(a): return a.begins_with("--meta=") or a.begins_with("--gear=") or a.begins_with("--mastery="))


## A run as the server's runs table takes it (without the user id, which is filled in when it is sent).
static func run_row(w, seed_value: int, game_version: String) -> Dictionary:
	return {
		"mode": "endless" if w.endless else "journey", "region": w.region if w.region != "" else OLD_ENDLESS, "hero": w.character,
		"nights": clampi(w.nights_kept(), 0, 200), "score": clampi(w.score, 0, 10000000), "cleared": w.phase == "clear",
		"seed": seed_value, "game_version": game_version,
	}


## The save as it goes up: the store and, under "records", what is open and won.
func local_data() -> Dictionary:
	var d: Dictionary = meta.to_data() if meta != null else {}
	if records != null:
		d["records"] = records.progress()
	return d


## How far a save has gone, to compare two: [ember shards earned (those held and those spent at the camp and on raising
## gear), regions cleared (all clears), gear found (items and copies)], the first that differs deciding.
static func progress(data) -> Array:
	var d := Meta.from_data(data)
	var earned: int = d.shards
	for id in d.levels:
		for i in d.levels[id]:
			earned += Config.CAMP[id].levels[i].cost
	for who in d.chars:
		for item in d.chars[who]:
			for i in d.chars[who][item]:
				earned += Config.CAMP_CHARACTERS[who][item].levels[i].cost
	var found := 0
	for id in d.gear:
		found += 1 + d.gear[id].copies
		for i in d.gear[id].level:
			earned += Config.GEAR_RAISE.shards[i]
	var clears := 0
	for r in d.regions:
		clears += d.regions[r].clears
	return [earned, clears, found]


static func _more(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


## The merge rule at start: "online" when the online save has more progress than this device's (progress), "same"
## when the two hold the same, else "local" (this device's goes up). A tie keeps this device's. A save this version
## does not read (none yet, another version) is never taken.
static func choose(mine: Dictionary, theirs) -> String:
	if not Meta.readable(theirs):
		return "local"
	if _more(progress(theirs), progress(mine)):
		return "online"
	return "same" if canon(mine) == canon(theirs) else "local"


## A save in one fixed form, to tell two apart: the store as read (from_data) and what is open and won, sorted.
static func canon(data) -> String:
	var r = data.get("records", {}) if typeof(data) == TYPE_DICTIONARY else {}
	var opened: Array = []
	var wins := {}
	if typeof(r) == TYPE_DICTIONARY:
		if typeof(r.get("open")) == TYPE_ARRAY:
			opened = r.open.filter(func(id): return typeof(id) == TYPE_STRING and Config.CHARACTERS.has(id))
			opened.sort()
		if typeof(r.get("wins")) == TYPE_DICTIONARY:
			for id in Config.CHARACTERS:
				if [TYPE_FLOAT, TYPE_INT].has(typeof(r.wins.get(id))) and r.wins[id] >= 1:
					wins[id] = int(r.wins[id])
	return JSON.stringify([Meta.from_data(data), opened, wins])


## Call once the store and the records are in place: from the next pump the online save is compared and kept in step.
func start() -> void:
	started = true
	if meta != null:
		_seen = meta.writes


## Every frame (_process): the start's comparison until it is made, the save after the store changes, the next run
## of the queue. Nothing is sent while another of its kind waits for an answer.
func pump() -> void:
	if not started:
		return
	var t := now()
	if meta != null and meta.writes != _seen:
		_seen = meta.writes
		_save_dirty = true
		_save_due = t + SAVE_WAIT
	if not allowed():
		return
	if syncs and meta != null:
		if not synced:
			if not _sync_busy and t >= _sync_next:
				sync()
		elif _save_dirty and not _save_busy and t >= _save_due and t >= _save_last + SAVE_GAP:
			upload_save()
	if not queue.is_empty() and not _run_busy and t >= _run_next:
		_send_run()


## The start's comparison (choose): the online save is read; the better is kept on both sides. What is open and won
## is joined either way (src/records.gd's merge_progress: nothing there is ever taken away). The name is read too.
func sync() -> void:
	_sync_busy = true
	api("GET", "/rest/v1/saves?select=data&user_id=eq." + ME, "", "", func(code: int, text: String, _got: PackedStringArray):
		_sync_busy = false
		var rows = _json(text)
		if code != 200 or typeof(rows) != TYPE_ARRAY:
			_sync_next = now() + _backoff(_sync_tries)
			_sync_tries += 1
			return
		_sync_tries = 0
		var theirs = rows[0].get("data") if not rows.is_empty() and typeof(rows[0]) == TYPE_DICTIONARY else null
		var pick := choose(local_data(), theirs)
		if pick == "online":
			take_save(theirs)
		elif Meta.readable(theirs) and records != null:
			records.merge_progress(theirs.get("records"))
		synced = true
		if canon(local_data()) != canon(theirs if Meta.readable(theirs) else {}):
			_save_dirty = true
			_save_due = now()
		_read_name())


func _read_name() -> void:
	api("GET", "/rest/v1/profiles?select=name&id=eq." + ME, "", "", func(code: int, text: String, _got: PackedStringArray):
		var rows = _json(text)
		if code == 200 and typeof(rows) == TYPE_ARRAY and not rows.is_empty() and typeof(rows[0]) == TYPE_DICTIONARY and typeof(rows[0].get("name")) == TYPE_STRING:
			if my_name != rows[0].name:
				my_name = rows[0].name
				write())


## The store becomes a save from elsewhere (the online save that won the start's comparison, or a device link's):
## this device's file is copied aside first (BACKUP), what is open and won is joined. Whether it was taken.
func take_save(data) -> bool:
	if meta == null or not Meta.readable(data):
		return false
	if meta.saves and FileAccess.file_exists(meta.path):
		DirAccess.copy_absolute(meta.path, BACKUP % meta.path)
	meta.take(data)
	if records != null:
		records.merge_progress(data.get("records"))
	_seen = meta.writes
	_save_dirty = false
	took_save.emit()
	return true


## Puts the save up now (an upsert of this player's row). done(ok) when it is answered.
func upload_save(done := Callable()) -> void:
	_save_busy = true
	_save_dirty = false
	var body := JSON.stringify({ "user_id": ME, "version": Meta.VERSION, "data": local_data(), "updated_at": _iso(now()) })
	api("POST", "/rest/v1/saves", body, "resolution=merge-duplicates,return=minimal", func(code: int, _text: String, _got: PackedStringArray):
		_save_busy = false
		var ok := code >= 200 and code < 300
		if ok:
			_save_last = now()
			_save_tries = 0
		else:
			_save_dirty = true
			_save_due = now() + _backoff(_save_tries)
			_save_tries += 1
		if done.is_valid():
			done.call(ok))


## Call after every world step of a person's game: the step a run's ending begins, it joins the queue (add_run).
func step(w, seed_value: int) -> void:
	var over: bool = World.ENDINGS.has(w.phase)
	if over and not _over:
		add_run(w, seed_value)
	_over = over


## The player leaves a run that has not ended (the win box's new run): it joins the queue as it stands, once.
func close(w, seed_value: int) -> void:
	if not _over:
		add_run(w, seed_value)
	_over = true


## A run joins the queue on disk, if this game's runs count and the player lets them go up.
func add_run(w, seed_value: int) -> void:
	if not uploads or not allowed():
		return
	queue.append(run_row(w, seed_value, version()))
	while queue.size() > QUEUE_MOST:
		queue.pop_front()
	write()


func _send_run() -> void:
	var run: Dictionary = queue[0]
	_run_busy = true
	var row := run.duplicate()
	row["user_id"] = ME
	api("POST", "/rest/v1/runs", JSON.stringify(row), "return=minimal", func(code: int, text: String, _got: PackedStringArray):
		_run_busy = false
		var t := now()
		if code >= 200 and code < 300:
			queue.erase(run)
			write()
			_run_tries = 0
			_run_next = t + RUN_GAP
		elif text.contains(RATE_WORDS):
			_run_next = t + RUN_GAP
		elif code == 0 or code == 401 or code == 429 or code >= 500:
			_run_next = t + _backoff(_run_tries)
			_run_tries += 1
		else:
			print_verbose("online: the server refused a run (%d), it is dropped: %s" % [code, text.left(200)])
			queue.erase(run)
			write()
			_run_next = t + RUN_GAP)


## The server's filter for a board's region: that region, and for the forest's endless also "" (the endless runs sent
## before every region had its own, until the server's rows are moved).
static func region_filter(mode: String, region: String) -> String:
	if old_endless(mode, region):
		return "in.(%s,%s)" % [region.uri_encode(), "\"\"".uri_encode()]
	return "eq.%s" % region.uri_encode()


## Whether a board also reads the endless runs sent with no region (the forest's endless).
static func old_endless(mode: String, region: String) -> bool:
	return mode == "endless" and region == OLD_ENDLESS


## The leaderboard of a mode ("endless" or "journey") and region: done({ ok, rows, rank, mine }): rows the top TOP
## (board_row), each player once, rank where this player stands (from 1; 0 if nowhere), mine this player's best when
## it is not in rows ({} otherwise), its rank counted as the rows scored above it (on the forest's endless, the
## players: one may have a row under both regions there). Read without signing in.
func board(mode: String, region: String, done: Callable) -> void:
	var base := "/rest/v1/leaderboard?mode=eq.%s&region=%s&select=user_id,name,hero,nights,score,cleared" % [mode.uri_encode(), region_filter(mode, region)]
	var twice := old_endless(mode, region)
	_send("GET", base + "&order=score.desc,created_at.asc&limit=%d" % (TOP * 2 if twice else TOP), "", "", func(code: int, text: String, _got: PackedStringArray):
		var rows = _json(text)
		if code != 200 or typeof(rows) != TYPE_ARRAY:
			done.call({ "ok": false })
			return
		var list := []
		var rank := 0
		var seen := {}
		for r in rows:
			var c := board_row(r)
			if not c.is_empty() and not seen.has(c.user_id) and list.size() < TOP:
				seen[c.user_id] = true
				list.append(c)
				if user_id != "" and c.user_id == user_id and rank == 0:
					rank = list.size()
		if user_id == "" or rank > 0:
			done.call({ "ok": true, "rows": list, "rank": rank, "mine": {} })
			return
		_send("GET", base + "&user_id=eq.%s&order=score.desc&limit=1" % user_id, "", "", func(code2: int, text2: String, _got2: PackedStringArray):
			var found = _json(text2)
			var me := board_row(found[0]) if code2 == 200 and typeof(found) == TYPE_ARRAY and not found.is_empty() else {}
			if me.is_empty():
				done.call({ "ok": true, "rows": list, "rank": 0, "mine": {} })
				return
			if twice: # the players above, each once
				_send("GET", base.replace("select=user_id,name,hero,nights,score,cleared", "select=user_id") + "&score=gt.%d&limit=%d" % [me.score, ABOVE_MOST], "", "", func(code3: int, text3: String, _got3: PackedStringArray):
					var ids = _json(text3)
					var who := {}
					if typeof(ids) == TYPE_ARRAY:
						for r in ids:
							if typeof(r) == TYPE_DICTIONARY and typeof(r.get("user_id")) == TYPE_STRING and r.user_id != user_id:
								who[r.user_id] = true
					done.call({ "ok": true, "rows": list, "rank": who.size() + 1 if code3 == 200 and typeof(ids) == TYPE_ARRAY else 0, "mine": me }))
				return
			_send("GET", base.replace("select=user_id,name,hero,nights,score,cleared", "select=user_id") + "&score=gt.%d&limit=1" % me.score, "", "count=exact", func(code3: int, _text3: String, got3: PackedStringArray):
				var above := counted(got3)
				done.call({ "ok": true, "rows": list, "rank": above + 1 if code3 >= 200 and code3 < 300 and above >= 0 else 0, "mine": me }))))


## A leaderboard row as the screen shows it, every field of its type ({} for a row that is not one).
static func board_row(r) -> Dictionary:
	if typeof(r) != TYPE_DICTIONARY or typeof(r.get("user_id")) != TYPE_STRING:
		return {}
	var nights = r.get("nights")
	var score = r.get("score")
	if not [TYPE_FLOAT, TYPE_INT].has(typeof(nights)) or not [TYPE_FLOAT, TYPE_INT].has(typeof(score)):
		return {}
	var hero = r.get("hero")
	return {
		"user_id": r.user_id, "name": r.name if typeof(r.get("name")) == TYPE_STRING else "",
		"hero": hero if typeof(hero) == TYPE_STRING and Config.CHARACTERS.has(hero) else "knight",
		"nights": int(nights), "score": int(score), "cleared": is_same(r.get("cleared"), true),
	}


## The total a "Prefer: count=exact" answer gives in its Content-Range header ("0-0/37", "*/0"), -1 without one.
static func counted(headers: PackedStringArray) -> int:
	for h in headers:
		if h.to_lower().begins_with("content-range:"):
			var total := h.get_slice("/", 1).strip_edges()
			return int(total) if total.is_valid_int() else -1
	return -1


## Sets the name on the leaderboard (already kept to the pixel font and 1 to NAME_MOST characters by the screen).
## done(ok).
func set_name_online(name_: String, done: Callable) -> void:
	if name_.length() < 1 or name_.length() > NAME_MOST:
		done.call(false)
		return
	var body := JSON.stringify({ "id": ME, "name": name_, "updated_at": _iso(now()) })
	api("POST", "/rest/v1/profiles", body, "resolution=merge-duplicates,return=minimal", func(code: int, _text: String, _got: PackedStringArray):
		var ok := code >= 200 and code < 300
		if ok:
			my_name = name_
			write()
		done.call(ok))


## A device link's code, made on the old device: the save goes up first (so the code carries what is here now), then
## the server makes a code of 6 characters for CODE_LIFE seconds. done(code) with "" when either failed.
func make_code(done: Callable) -> void:
	upload_save(func(ok: bool):
		if not ok:
			done.call("")
			return
		api("POST", "/rest/v1/rpc/make_link_code", "{}", "", func(code: int, text: String, _got: PackedStringArray):
			var c = _json(text)
			done.call(c if code == 200 and typeof(c) == TYPE_STRING and c.length() == 6 else "")))


## On the new device: the code's save, name and runs become this player's on the server, and done(ok, data, why)
## hands the save back for src/main.gd to take after the player said so (take_save). why: "bad" (no such code, or it
## ran out), "same" (made on this device), "offline", or "error".
func use_code(code_text: String, done: Callable) -> void:
	api("POST", "/rest/v1/rpc/use_link_code", JSON.stringify({ "p_code": code_text }), "", func(code: int, text: String, _got: PackedStringArray):
		if code == 200:
			synced = true
			_read_name()
			done.call(true, _json(text), "")
		elif code == 0:
			done.call(false, {}, "offline")
		else:
			done.call(false, {}, "same" if text.contains("same device") else "bad" if text.contains("bad code") else "error"))


## Asks for a session, then sends: ME in where and body becomes the user id. An answer of 401 (the token ran out on
## the server's clock) refreshes the session and sends once more. done(code, body, headers); code 0 for no session.
func api(method: String, where: String, body: String, prefer: String, done: Callable, again := false) -> void:
	with_session(func(ok: bool):
		if not ok:
			done.call(0, "", PackedStringArray())
			return
		_send(method, where.replace(ME, user_id), body.replace(ME, user_id), prefer, func(code: int, text: String, got: PackedStringArray):
			if code == 401 and not again:
				expires = 0.0
				api(method, where, body, prefer, done, true)
			else:
				done.call(code, text, got), true))


## then(ok) once there is a session: the one kept while it has more than EARLY seconds left, else a refreshed one,
## else a new anonymous player. A refresh the server refuses (the token is no longer good) signs up anew; no answer
## keeps what is kept, for the next try.
func with_session(then: Callable) -> void:
	if access != "" and user_id != "" and now() < expires - EARLY:
		then.call(true)
		return
	_waiting.append(then)
	if _waiting.size() > 1:
		return
	if refresh != "":
		_ask_session(true)
	else:
		_ask_session(false)


func _ask_session(refreshing: bool) -> void:
	status = CONNECTING
	var where := "/auth/v1/token?grant_type=refresh_token" if refreshing else "/auth/v1/signup"
	var body := JSON.stringify({ "refresh_token": refresh }) if refreshing else "{}"
	_send("POST", where, body, "", func(code: int, text: String, _got: PackedStringArray):
		var d = _json(text)
		if code == 200 and _take_session(d):
			write()
			_wake(true)
		elif refreshing and code >= 400 and code < 500:
			refresh = ""
			access = ""
			_ask_session(false)
		else:
			_wake(false))


func _take_session(d) -> bool:
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("access_token")) != TYPE_STRING or typeof(d.get("refresh_token")) != TYPE_STRING:
		return false
	var user = d.get("user")
	if typeof(user) != TYPE_DICTIONARY or typeof(user.get("id")) != TYPE_STRING or user.id == "":
		return false
	if user.id != user_id:
		my_name = "" # a new player has no name yet
	user_id = user.id
	access = d.access_token
	refresh = d.refresh_token
	var life = d.get("expires_in")
	expires = now() + (float(life) if [TYPE_FLOAT, TYPE_INT].has(typeof(life)) else 3600.0)
	return true


func _wake(ok: bool) -> void:
	var waiting := _waiting
	_waiting = []
	for then in waiting:
		then.call(ok)


func _send(method: String, where: String, body: String, prefer: String, done: Callable, auth := false) -> void:
	var headers := PackedStringArray(["apikey: " + KEY, "Content-Type: application/json"])
	if auth:
		headers.append("Authorization: Bearer " + access)
	if prefer != "":
		headers.append("Prefer: " + prefer)
	transport.send(method, URL + where, headers, body, func(code: int, text: String, got: PackedStringArray):
		status = OFFLINE if code == 0 or code >= 500 else ONLINE
		done.call(code, text, got))


static func _json(text: String):
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


static func _backoff(tries: int) -> float:
	return RETRY[mini(tries, RETRY.size() - 1)]


static func _iso(t: float) -> String:
	return Time.get_datetime_string_from_unix_time(int(t)) + "Z"


## The session, the name and the queue, as src/meta.gd writes its store: whole beside the file, then renamed over it.
func write() -> void:
	var part := PART % path
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		push_warning("online: %s cannot be written" % part)
		return
	f.store_string(JSON.stringify({ "version": FILE_VERSION, "user": user_id, "access": access, "refresh": refresh, "expires": expires, "name": my_name, "queue": queue }))
	f.close()
	DirAccess.rename_absolute(part, path)


## Reads the file; anything missing or of the wrong type is as if there were none (a new player, nothing waiting).
func _read() -> void:
	var from := path if FileAccess.file_exists(path) else PART % path
	if not FileAccess.file_exists(from):
		return
	var d = _json(FileAccess.get_file_as_string(from))
	if typeof(d) != TYPE_DICTIONARY or not is_same(d.get("version"), float(FILE_VERSION)):
		return
	for key in ["user", "access", "refresh", "name"]:
		if typeof(d.get(key)) != TYPE_STRING:
			d[key] = ""
	user_id = d.user
	access = d.access
	refresh = d.refresh
	my_name = d.name
	expires = float(d.expires) if typeof(d.get("expires")) == TYPE_FLOAT else 0.0
	if typeof(d.get("queue")) == TYPE_ARRAY:
		for r in d.queue:
			var run := queued(r)
			if not run.is_empty():
				queue.append(run)


## A run read back from the file, if it is one (run_row's fields, of their types), else {}.
static func queued(r) -> Dictionary:
	if typeof(r) != TYPE_DICTIONARY:
		return {}
	for key in ["mode", "region", "hero", "game_version"]:
		if typeof(r.get(key)) != TYPE_STRING:
			return {}
	for key in ["nights", "score", "seed"]:
		if not [TYPE_FLOAT, TYPE_INT].has(typeof(r.get(key))):
			return {}
	var region: String = OLD_ENDLESS if r.mode == "endless" and r.region == "" else r.region # queued before every region had its own endless
	return { "mode": r.mode, "region": region, "hero": r.hero, "nights": int(r.nights), "score": int(r.score),
		"cleared": is_same(r.get("cleared"), true), "seed": int(r.seed), "game_version": r.game_version }


## The HTTP of the game: one HTTPRequest per request, freed when it is answered, TIMEOUT seconds at most. It works in
## the web build too (the browser's fetch underneath). proxy and tls are for a tool behind a proxy; the game sets none.
class HttpTransport extends Node:
	const METHODS := { "GET": HTTPClient.METHOD_GET, "POST": HTTPClient.METHOD_POST, "PATCH": HTTPClient.METHOD_PATCH, "DELETE": HTTPClient.METHOD_DELETE }
	var timeout := TIMEOUT
	var proxy_host := ""
	var proxy_port := -1
	var tls: TLSOptions = null

	func send(method: String, url: String, headers: PackedStringArray, body: String, done: Callable) -> void:
		var r := HTTPRequest.new()
		r.timeout = timeout
		# In a browser the response is already unpacked but still says gzip, and Godot would unpack it again and fail
		# (seen in the web build). The bodies are small: ask for none, on every platform alike.
		r.accept_gzip = false
		if proxy_host != "":
			r.set_https_proxy(proxy_host, proxy_port)
		if tls != null:
			r.set_tls_options(tls)
		add_child(r)
		r.request_completed.connect(func(result: int, code: int, got: PackedStringArray, bytes: PackedByteArray):
			r.queue_free()
			done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, bytes.get_string_from_utf8(), got), CONNECT_ONE_SHOT)
		if r.request(url, headers, METHODS.get(method, HTTPClient.METHOD_GET), body) != OK:
			r.queue_free()
			done.call_deferred(0, "", PackedStringArray())
