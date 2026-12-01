## The online save and the leaderboard (src/online.gd, src/board_screen.gd, src/board_view.gd), with a fake transport
## in place of the network: ./verify never needs it. Sign-in once for every waiting call; the session kept on disk and
## refreshed when it runs out, a refused refresh signing up anew; no answer changes nothing here and says "오프라인";
## the runs queued on disk and sent one at a time, retried after the rate limit and no answer, dropped when refused,
## none from the bot, a staged run, a --seed run or a dev flag, none while switched off; the merge rule at start and
## the save going up only after it changes, debounced; the board with this player's rank from a count; a device link.
## Then the screen: deaf for its wait, its keys, its taps, its boxes; every spot on the view, thumb-sized and apart; and
## the real view's words in their places, a name of 12 wide characters and the biggest score among them. The map's and
## the camp's ways to it.
extends RefCounted

const Online := preload("res://src/online.gd")
const Meta := preload("res://src/meta.gd")
const Records := preload("res://src/records.gd")
const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Main := preload("res://src/main.gd")
const BoardScreen := preload("res://src/board_screen.gd")
const BoardView := preload("res://src/board_view.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")
const Ui := preload("res://src/ui.gd")
const Painter := preload("res://src/art/painter.gd")
const Touch := preload("res://src/touch.gd")
const Frame := preload("res://src/frame.gd")
const LayoutTest := preload("res://tools/layout_test.gd")

const FILE := "user://online_test.json"
const META := "user://online_test_meta.json"
const RECORDS := "user://online_test_records.json"
const SIGNED := '{"access_token":"a1","refresh_token":"r1","expires_in":3600,"user":{"id":"u1"}}'
const REFRESHED := '{"access_token":"a2","refresh_token":"r2","expires_in":3600,"user":{"id":"u1"}}'
const OTHER := '{"access_token":"b1","refresh_token":"s1","expires_in":3600,"user":{"id":"u2"}}'


## The network, by hand: every request waits in calls until the test answers it.
class Fake extends RefCounted:
	var calls: Array = [] # { method, url, headers, body, done }

	func send(method: String, url: String, headers: PackedStringArray, body: String, done: Callable) -> void:
		calls.append({ "method": method, "url": url, "headers": headers, "body": body, "done": done })

	## Answers the oldest request; returns it.
	func answer(code: int, body := "", headers := PackedStringArray()) -> Dictionary:
		var c: Dictionary = calls.pop_front()
		c.done.call(code, body, headers)
		return c

	func path(i := 0) -> String:
		return calls[i].url.trim_prefix(Online.URL) if i < calls.size() else ""


static func run() -> Array:
	var out := []
	out.append_array(_session())
	out.append_array(_runs())
	out.append_array(_merge())
	out.append_array(_board_and_link())
	out.append_array(_screen())
	out.append_array(_ways_in())
	out.append_array(_words())
	_clean()
	return out


static func _clean() -> void:
	for f in [FILE, META, RECORDS]:
		for name in [f, f + ".part", Online.BACKUP % f]:
			DirAccess.remove_absolute(name)


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("online: %s: got %s, want %s" % [what, got, want])


## A field of what a new Online reads back from the file.
static func _disk(field: String):
	var o = Online.new(FILE, Fake.new())
	var got = o.get(field)
	o.free()
	return got


## An Online on a fake network, with a fresh store and records on test files, and its own clock (t[0]).
static func _fresh(t: Array):
	_clean()
	var fake := Fake.new()
	var o = Online.new(FILE, fake)
	o.clock = func(): return t[0]
	var m = Meta.new(META)
	var r = Records.new(RECORDS, "user://online_test_guide.json", "user://online_test_char.json")
	o.meta = m
	o.records = r
	o.uploads = true
	o.syncs = true
	return o


static func _ended(score := 900, night := 4, region := ""):
	var w = World.new(7, "mage", region)
	w.score = score
	w.night = night
	w.phase = "dead"
	return w


## Signing in, the session on disk, refreshing it, a 401, a refresh refused, and no answer at all.
static func _session() -> Array:
	var out := []
	var t := [1000.0]
	var o = _fresh(t)
	var fake: Fake = o.transport
	var got := []
	o.with_session(func(ok): got.append(ok))
	o.with_session(func(ok): got.append(ok))
	_expect(out, "two calls waiting for a session send one sign-up", [fake.calls.size(), fake.path(), fake.calls[0].body], [1, "/auth/v1/signup", "{}"])
	_expect(out, "the sign-up carries the publishable key", Array(fake.calls[0].headers).has("apikey: " + Online.KEY), true)
	fake.answer(200, SIGNED)
	_expect(out, "both are answered once signed in", [got, o.user_id, o.access, o.refresh], [[true, true], "u1", "a1", "r1"])
	var again = Online.new(FILE, Fake.new())
	_expect(out, "the session is read back from its file", [again.user_id, again.refresh, again.expires], ["u1", "r1", 4600.0])
	again.free()
	o.api("GET", "/rest/v1/saves?user_id=eq." + Online.ME, "", "", func(_c, _b, _h): got.append("answered"))
	_expect(out, "a call with a session sends at once, the user id filled in and the token borne", [fake.path(), Array(fake.calls[0].headers).has("Authorization: Bearer a1")], ["/rest/v1/saves?user_id=eq.u1", true])
	fake.answer(401)
	_expect(out, "a 401 refreshes the session", [fake.path(), fake.calls[0].body], ["/auth/v1/token?grant_type=refresh_token", '{"refresh_token":"r1"}'])
	fake.answer(200, REFRESHED)
	_expect(out, "and the call is sent once more with the new token", [fake.path(), Array(fake.calls[0].headers).has("Authorization: Bearer a2")], ["/rest/v1/saves?user_id=eq.u1", true])
	fake.answer(200, "[]")
	_expect(out, "the refreshed token is kept on disk", _disk("refresh"), "r2")
	t[0] = 1000.0 + 3600.0 - Online.EARLY + 1.0
	o.with_session(func(ok): got.append(ok))
	_expect(out, "a session about to run out is refreshed first", fake.path(), "/auth/v1/token?grant_type=refresh_token")
	fake.answer(400, '{"error":"invalid_grant"}')
	_expect(out, "a refresh the server refuses signs up anew", fake.path(), "/auth/v1/signup")
	fake.answer(200, OTHER)
	_expect(out, "as a new player", [o.user_id, got[-1]], ["u2", true])
	t[0] += 10000.0
	o.with_session(func(ok): got.append(ok))
	fake.answer(0)
	_expect(out, "no answer: the call hears no, the session is kept for the next try, and it says offline", [got[-1], o.refresh, o.status, o.status_text()], [false, "s1", Online.OFFLINE, Online.OFFLINE])
	o.records.online = false
	_expect(out, "switched off, the corner says so", o.status_text(), Online.OFFLINE)
	o.status = Online.ONLINE
	_expect(out, "switched off while online", o.status_text(), Online.SWITCHED_OFF)
	o.free()
	return out


## The runs: queued on disk, sent one at a time with the user id, retried, dropped when refused; which games count.
static func _runs() -> Array:
	var out := []
	var t := [1000.0]
	var o = _fresh(t)
	var fake: Fake = o.transport
	o.syncs = false # the save is the next scene's
	o.start()
	var w = _ended(900, 4)
	o.step(w, 123)
	o.step(w, 123)
	_expect(out, "a run that ended is queued once, as the runs table takes it (the classic endless as the forest's)", o.queue, [{ "mode": "endless", "region": "forest", "hero": "mage", "nights": 3, "score": 900, "cleared": false, "seed": 123, "game_version": Online.version() }])
	var e = World.new(3, "knight", "ruins", {}, 0, true)
	_expect(out, "a region's endless goes up as endless with its region", [Online.run_row(e, 3, "v").mode, Online.run_row(e, 3, "v").region, Online.run_row(e, 3, "v").cleared], ["endless", "ruins", false])
	var old := { "mode": "endless", "region": "", "hero": "knight", "nights": 7, "score": 3000, "cleared": false, "seed": 5, "game_version": "2026.11.30" }
	_expect(out, "an endless run queued by an older version goes up as the forest's", [Online.queued(old).region, Online.queued(old).mode, Online.queued(old.merged({ "mode": "journey", "region": "swamp" }, true)).region], ["forest", "endless", "swamp"])
	_expect(out, "the queue is on disk", _disk("queue").size(), 1)
	var j = _ended(2000, 5, "forest")
	j.phase = "clear"
	o._over = false
	o.add_run(j, 5)
	_expect(out, "a cleared journey", [o.queue[1].mode, o.queue[1].region, o.queue[1].nights, o.queue[1].cleared], ["journey", "forest", 5, true])
	o.pump()
	fake.answer(200, SIGNED)
	_expect(out, "the first run goes up with the user id", [fake.calls.size(), fake.path(), JSON.parse_string(fake.calls[0].body).user_id, JSON.parse_string(fake.calls[0].body).score], [1, "/rest/v1/runs", "u1", 900.0])
	o.pump()
	_expect(out, "nothing else is sent while a run waits for its answer", fake.calls.size(), 1)
	fake.answer(400, '{"code":"P0001","message":"too many runs"}')
	_expect(out, "the rate limit keeps the run", o.queue.size(), 2)
	t[0] += Online.RUN_GAP - 1.0
	o.pump()
	_expect(out, "and it waits RUN_GAP before the next try", fake.calls.size(), 0)
	t[0] += 1.0
	o.pump()
	fake.answer(201)
	_expect(out, "sent: it leaves the queue and the file", [o.queue.size(), _disk("queue").size()], [1, 1])
	o.pump()
	_expect(out, "the next one waits RUN_GAP after a run went up", fake.calls.size(), 0)
	t[0] += Online.RUN_GAP
	o.pump()
	fake.answer(0)
	t[0] += Online.RETRY[0] - 1.0
	o.pump()
	_expect(out, "no answer: tried again after RETRY, not before", [o.queue.size(), fake.calls.size()], [1, 0])
	t[0] += 1.0
	o.pump()
	fake.answer(400, '{"code":"23514","message":"new row violates check constraint"}')
	_expect(out, "a run the server refuses for what it is is dropped", o.queue.size(), 0)
	o.records.online = false
	o._over = false
	o.step(w, 1)
	_expect(out, "switched off: no run is queued", o.queue.size(), 0)
	o.records.online = true
	o.uploads = false
	o._over = false
	o.step(w, 1)
	_expect(out, "a game whose runs do not count queues none", o.queue.size(), 0)
	o.free()
	var args := ["--region=forest", "--char=mage"]
	_expect(out, "a person's runs count", Online.counts(Main.keeps(false, false, Main.staged(args)), false, args), true)
	_expect(out, "the bot's runs do not", Online.counts(Main.keeps(true, false, false), true, ["--bot"]), false)
	_expect(out, "a --seed run's do not (replays play known seeds)", Online.counts(true, true, ["--seed=6"]), false)
	_expect(out, "a staged run's do not", Online.counts(Main.keeps(false, false, Main.staged(["--night=8"])), false, ["--night=8"]), false)
	for flag in ["--meta=max", "--gear=spear:5", "--mastery=3"]:
		_expect(out, "a run with %s does not" % flag, Online.counts(true, false, [flag]), false)
	if not FileAccess.get_file_as_string("res://src/main.gd").contains("Online.counts(records.saves, seed_fixed"):
		out.append("online: main.gd does not ask Online.counts whether this game's runs go up")
	if not FileAccess.get_file_as_string("res://src/online.gd").contains("r.accept_gzip = false"):
		out.append("online: the HTTP asks for gzip: in a browser the answer comes unpacked but still says gzip, and Godot fails to unpack it again (the web build's board read as offline)")
	return out


## The merge rule at start, the backup, and the save going up only after the store changes.
static func _merge() -> Array:
	var out := []
	var a := { "version": Meta.VERSION, "shards": 50, "levels": { "vigor": 1 } } # 50 + 40 earned
	var b := { "version": Meta.VERSION, "shards": 100, "levels": {} }
	_expect(out, "progress counts the shards held and spent", Online.progress(a), [90, 0, 0])
	_expect(out, "more progress online wins", Online.choose(a, b), "online")
	_expect(out, "more progress here wins", Online.choose(b, a), "local")
	_expect(out, "the same save", Online.choose(a, a.duplicate(true)), "same")
	var c := { "version": Meta.VERSION, "shards": 90, "levels": {} }
	_expect(out, "a tie keeps this device's", Online.choose(a, c), "local")
	_expect(out, "clears break a tie of shards", Online.choose(c, { "version": Meta.VERSION, "shards": 90, "regions": { "forest": { "cleared": true, "clears": 1 } } }), "online")
	for odd in [null, {}, { "version": 99, "shards": 100000 }, "text", []]:
		_expect(out, "a save this version does not read is never taken (%s)" % [odd], Online.choose(a, odd), "local")
	var t := [1000.0]
	var o = _fresh(t)
	var fake: Fake = o.transport
	o.meta.shards = 30
	o.meta.write()
	o.records.opened = ["knight"]
	o.start()
	o.pump()
	fake.answer(200, SIGNED)
	_expect(out, "at start the online save is read", fake.path(), "/rest/v1/saves?select=data&user_id=eq.u1")
	fake.answer(200, JSON.stringify([{ "data": { "version": Meta.VERSION, "shards": 500, "levels": { "vigor": 2 }, "records": { "open": ["knight", "mage"], "wins": { "mage": 2 } } } }]))
	_expect(out, "the online save with more progress replaces this device's", [o.meta.shards, o.meta.level("vigor"), Meta.read(META).shards], [500, 2, 500])
	_expect(out, "what is open and won is joined", [o.records.opened, o.records.wins], [["knight", "mage"], { "mage": 2 }])
	_expect(out, "this device's store is kept aside first", Meta.read(Online.BACKUP % META).shards, 30)
	_expect(out, "then the name is read, and nothing goes up: the two are the same", [fake.calls.size(), fake.path()], [1, "/rest/v1/profiles?select=name&id=eq.u1"])
	fake.answer(200, '[{"name":"불씨"}]')
	_expect(out, "the name read", o.my_name, "불씨")
	o.meta.shards += 5
	o.meta.write()
	o.pump()
	t[0] += Online.SAVE_WAIT - 1.0
	o.meta.shards += 5
	o.meta.write()
	o.pump()
	t[0] += Online.SAVE_WAIT - 1.0
	o.pump()
	_expect(out, "the save waits SAVE_WAIT after the last write", fake.calls.size(), 0)
	t[0] += 1.0
	o.pump()
	_expect(out, "then goes up once, as an upsert of the store and the records", [fake.calls.size(), fake.path(), Array(fake.calls[0].headers).has("Prefer: resolution=merge-duplicates,return=minimal")], [1, "/rest/v1/saves", true])
	var sent = JSON.parse_string(fake.calls[0].body)
	_expect(out, "its data", [sent.user_id, sent.data.shards, sent.data.records.open], ["u1", 510.0, ["knight", "mage"]])
	fake.answer(201)
	o.meta.write()
	o.pump()
	t[0] += Online.SAVE_WAIT
	o.pump()
	_expect(out, "no sooner than SAVE_GAP after the last upload", fake.calls.size(), 0)
	t[0] += Online.SAVE_GAP
	o.pump()
	_expect(out, "after it", fake.path(), "/rest/v1/saves")
	fake.answer(0)
	_expect(out, "no answer: this device's store is as it was", Meta.read(META).shards, 510)
	o.free()
	# less progress online: this device's goes up; an error at start changes nothing and is tried again
	o = _fresh(t)
	fake = o.transport
	o.meta.shards = 300
	o.meta.write()
	o.start()
	o.pump()
	fake.answer(200, SIGNED)
	fake.answer(503, "")
	_expect(out, "an error at start leaves this device's store", [o.synced, o.meta.shards], [false, 300])
	o.pump()
	_expect(out, "and waits before it asks again", fake.calls.size(), 0)
	t[0] += Online.RETRY[0]
	o.pump()
	fake.answer(200, JSON.stringify([{ "data": { "version": Meta.VERSION, "shards": 10 } }]))
	fake.answer(200, "[]") # the name
	o.pump()
	_expect(out, "less progress online: this device's goes up", [fake.path(), JSON.parse_string(fake.calls[0].body).data.shards if not fake.calls.is_empty() else 0], ["/rest/v1/saves", 300.0])
	_expect(out, "and replaces nothing here", [o.meta.shards, FileAccess.file_exists(Online.BACKUP % META)], [300, false])
	o.free()
	# switched off: nothing goes up and nothing is read
	o = _fresh(t)
	fake = o.transport
	o.records.online = false
	o.start()
	o.meta.write()
	t[0] += 1000.0
	o.pump()
	_expect(out, "switched off: nothing is sent", fake.calls.size(), 0)
	o.free()
	return out


## The leaderboard (my rank by a count when I am not in the top), the name, and the device link.
static func _board_and_link() -> Array:
	var out := []
	var t := [1000.0]
	var o = _fresh(t)
	var fake: Fake = o.transport
	var got := []
	o.board("journey", "forest", func(r): got.append(r))
	_expect(out, "the board is read without signing in", [fake.calls.size(), fake.path().begins_with("/rest/v1/leaderboard?mode=eq.journey&region=eq.forest&"), fake.path().contains("order=score.desc"), fake.path().contains("limit=20")], [1, true, true, true])
	fake.answer(200, JSON.stringify([{ "user_id": "x", "name": "가", "hero": "knight", "nights": 5, "score": 700, "cleared": true }, { "user_id": "y", "name": 5, "hero": "dragon", "nights": 2, "score": 100, "cleared": false }, "odd"]))
	_expect(out, "its rows, each field of its type", got[0], { "ok": true, "rank": 0, "mine": {}, "rows": [
		{ "user_id": "x", "name": "가", "hero": "knight", "nights": 5, "score": 700, "cleared": true },
		{ "user_id": "y", "name": "", "hero": "knight", "nights": 2, "score": 100, "cleared": false }] })
	o.user_id = "me"
	o.board("endless", "swamp", func(r): got.append(r))
	_expect(out, "a region's endless board asks for that mode and region alone", [fake.path().begins_with("/rest/v1/leaderboard?mode=eq.endless&region=eq.swamp&"), fake.path().contains("limit=20")], [true, true])
	fake.answer(200, JSON.stringify([{ "user_id": "x", "name": "가", "hero": "mage", "nights": 9, "score": 7000, "cleared": false }]))
	_expect(out, "not in the top: my best is read", fake.path().contains("user_id=eq.me"), true)
	fake.answer(200, JSON.stringify([{ "user_id": "me", "name": "나", "hero": "woodcutter", "nights": 3, "score": 50, "cleared": false }]))
	_expect(out, "and the rows above it counted", [fake.path().contains("score=gt.50"), Array(fake.calls[0].headers).has("Prefer: count=exact")], [true, true])
	fake.answer(206, "[]", PackedStringArray(["Content-Range: 0-0/36"]))
	_expect(out, "my rank", [got[1].rank, got[1].mine.score], [37, 50])
	o.board("endless", "swamp", func(r): got.append(r))
	fake.answer(200, JSON.stringify([{ "user_id": "me", "name": "나", "hero": "mage", "nights": 9, "score": 7000, "cleared": false }]))
	_expect(out, "in the top: my rank is my row's", [got[2].rank, got[2].mine], [1, {}])
	o.board("endless", "swamp", func(r): got.append(r))
	fake.answer(0)
	_expect(out, "no answer: the board is offline", got[3], { "ok": false })
	# the forest's endless also reads the endless runs sent before every region had its own (region ""), each player once
	o.board("endless", "forest", func(r): got.append(r))
	_expect(out, "the forest's endless board reads its region and the old endless's", [fake.path().begins_with("/rest/v1/leaderboard?mode=eq.endless&region=in.(forest,%22%22)&"), fake.path().contains("limit=40")], [true, true])
	fake.answer(200, JSON.stringify([
		{ "user_id": "x", "name": "가", "hero": "mage", "nights": 14, "score": 9000, "cleared": false },
		{ "user_id": "y", "name": "나", "hero": "knight", "nights": 12, "score": 8000, "cleared": false },
		{ "user_id": "x", "name": "가", "hero": "knight", "nights": 9, "score": 6000, "cleared": false }]))
	_expect(out, "my best is read under both", fake.path().contains("region=in.(forest,%22%22)") and fake.path().contains("user_id=eq.me") and fake.path().contains("order=score.desc"), true)
	fake.answer(200, JSON.stringify([{ "user_id": "me", "name": "나", "hero": "mage", "nights": 4, "score": 500, "cleared": false }]))
	_expect(out, "and the players above it read, not counted", [fake.path().contains("score=gt.500"), fake.path().contains("select=user_id&"), Array(fake.calls[0].headers).has("Prefer: count=exact")], [true, true, false])
	fake.answer(200, JSON.stringify([{ "user_id": "x" }, { "user_id": "y" }, { "user_id": "x" }, { "user_id": "z" }]))
	_expect(out, "a player with rows under both regions is one row and counts once", [got[4].rows.map(func(r): return r.user_id), got[4].rows[0].score, got[4].rank, got[4].mine.score], [["x", "y"], 9000, 4, 500])
	_expect(out, "only the forest's endless reads the old rows", [Online.region_filter("endless", "forest"), Online.region_filter("journey", "forest"), Online.region_filter("endless", "heart")], ["in.(forest,%22%22)", "eq.forest", "eq.heart"])
	_expect(out, "Content-Range", [Online.counted(PackedStringArray(["content-range: */0"])), Online.counted(PackedStringArray()), Online.counted(PackedStringArray(["Content-Range: 0-19/120"]))], [0, -1, 120])
	o.user_id = ""
	o.set_name_online("횃불지기", func(ok): got.append(ok))
	fake.answer(200, SIGNED)
	var body = JSON.parse_string(fake.calls[0].body)
	_expect(out, "the name is an upsert of my profile", [fake.path(), body.id, body.name], ["/rest/v1/profiles", "u1", "횃불지기"])
	fake.answer(201)
	_expect(out, "and kept", [got[-1], o.my_name, _disk("my_name")], [true, "횃불지기", "횃불지기"])
	o.set_name_online("가나다라마바사아자차카타파", func(ok): got.append(ok))
	_expect(out, "a name of 13 is not sent", [got[-1], fake.calls.size()], [false, 0])
	o.make_code(func(c): got.append(c))
	_expect(out, "a code: the save goes up first", fake.path(), "/rest/v1/saves")
	fake.answer(201)
	_expect(out, "then the code is asked for", fake.path(), "/rest/v1/rpc/make_link_code")
	fake.answer(200, '"AB12CD"')
	_expect(out, "the code", got[-1], "AB12CD")
	o.use_code("ZZ99ZZ", func(ok, _data, why): got.append([ok, why]))
	_expect(out, "using a code sends it", [fake.path(), fake.calls[0].body], ["/rest/v1/rpc/use_link_code", '{"p_code":"ZZ99ZZ"}'])
	fake.answer(400, '{"code":"P0001","message":"bad code"}')
	_expect(out, "a bad code", got[-1], [false, "bad"])
	o.meta.shards = 7
	o.meta.write()
	o.use_code("AB12CD", func(ok, data, _why):
		got.append(ok)
		o.take_save(data))
	fake.answer(200, JSON.stringify({ "version": Meta.VERSION, "shards": 1234, "records": { "open": ["woodcutter"] } }))
	_expect(out, "a good code's save replaces this device's, the old one kept aside", [got[-1], o.meta.shards, Meta.read(META).shards, Meta.read(Online.BACKUP % META).shards, o.records.is_open("woodcutter")], [true, 1234, 1234, 7, true])
	_expect(out, "an empty save from a link changes nothing", o.take_save({}), false)
	o.free()
	return out


static func _tap(s, at: Vector2) -> String:
	s.press(at)
	return s.release(at)


## The screen's input: its wait, the keys through every zone, the taps, the boxes; every spot on the view.
static func _screen() -> Array:
	var out := []
	var s = BoardScreen.new()
	_expect(out, "it opens asking for its board", s.show("journey:forest"), BoardScreen.LOAD)
	_expect(out, "on the board asked for", s.tab_id(), "journey:forest")
	_expect(out, "deaf for its wait", [_tap(s, BoardScreen.BACK.get_center()), s.key(KEY_ESCAPE), s.open], ["", "", true])
	s.frame(BoardScreen.WAIT)
	_expect(out, "no endless tab among the regions' (the endless night is a mode)", BoardScreen.tabs(), Config.REGIONS.keys())
	_expect(out, "↑ from the tabs goes to the modes", [s.key(KEY_UP), s.zone], ["", "modes"])
	_expect(out, "→ on the modes brings the endless night's board of the same region", [s.key(KEY_RIGHT), s.tab_id(), s.mode_of(s.tab_id()), s.region_of(s.tab_id())], [BoardScreen.LOAD, "endless:forest", "endless", "forest"])
	_expect(out, "← brings the journey's back", [s.key(KEY_LEFT), s.tab_id()], [BoardScreen.LOAD, "journey:forest"])
	_expect(out, "a tap on a mode", [_tap(s, BoardScreen.mode_rect(1).get_center()), s.tab_id(), s.zone], [BoardScreen.LOAD, "endless:forest", "modes"])
	_expect(out, "a tab keeps the mode in front", [_tap(s, BoardScreen.tab_rect(3).get_center()), s.tab_id()], [BoardScreen.LOAD, "endless:heart"])
	_expect(out, "it opens on a region's endless", [s.show("endless:ruins"), s.tab_id(), s.zone], [BoardScreen.LOAD, "endless:ruins", "tabs"])
	s.show("journey:forest")
	s.frame(BoardScreen.WAIT)
	s.key(KEY_UP)
	_expect(out, "↓ from the modes comes back to the tabs", [s.key(KEY_DOWN), s.zone], ["", "tabs"])
	_expect(out, "→ brings the next tab and asks for its board", [s.key(KEY_RIGHT), s.tab_id()], [BoardScreen.LOAD, "journey:swamp"])
	s.loading("journey:swamp")
	_expect(out, "a tab already loading is not asked again", [s.key(KEY_LEFT), s.key(KEY_RIGHT)], [BoardScreen.LOAD, ""])
	var rows := []
	for i in Online.TOP:
		rows.append({ "user_id": str(i), "name": "n", "hero": "knight", "nights": 1, "score": 100 - i, "cleared": false })
	s.loaded("journey:swamp", { "ok": true, "rows": rows, "rank": 0, "mine": {} })
	_expect(out, "20 rows are two pages", s.pages(), 2)
	s.key(KEY_DOWN)
	s.key(KEY_DOWN)
	_expect(out, "↓ goes to the list, then its next page", [s.zone, s.page], ["list", 1])
	s.key(KEY_DOWN)
	_expect(out, "↓ past the last page reaches the buttons", s.zone, "buttons")
	s.key(KEY_RIGHT)
	s.key(KEY_RIGHT)
	s.key(KEY_RIGHT)
	s.key(KEY_RIGHT)
	_expect(out, "→ walks the buttons to the setting, and Enter switches it", [BoardScreen.BUTTONS[s.button], s.key(KEY_ENTER)], ["upload", BoardScreen.TOGGLE])
	s.key(KEY_UP)
	s.key(KEY_UP)
	s.key(KEY_UP)
	_expect(out, "↑ goes back through the pages to the tabs", [s.zone, s.page], ["tabs", 0])
	s.key(KEY_PAGEDOWN)
	_expect(out, "Page Down turns the page", s.page, 1)
	_tap(s, BoardScreen.PAGE_UP.get_center())
	_expect(out, "the page-up button", s.page, 0)
	_expect(out, "a tap on a tab", [_tap(s, BoardScreen.tab_rect(0).get_center()), s.tab_id()], [BoardScreen.LOAD, "journey:forest"])
	_expect(out, "the setting toggles at one tap", _tap(s, BoardScreen.UPLOAD.get_center()), BoardScreen.TOGGLE)
	s.my_name = "불씨"
	_expect(out, "the name button opens its box and asks for the keyboard", [_tap(s, BoardScreen.NAME.get_center()), s.panel, s.text], [BoardScreen.FIELD_ACT, "name", "불씨"])
	_expect(out, "in a box, the board's spots do not answer", _tap(s, BoardScreen.BACK.get_center()), "")
	_expect(out, "a tap on the field asks for the keyboard", _tap(s, BoardScreen.FIELD.get_center()), BoardScreen.FIELD_ACT)
	s.typing = true
	_expect(out, "while typing, keys type: Enter and → do nothing here", [s.key(KEY_ENTER), s.key(KEY_RIGHT), s.pick], ["", "", 0])
	_expect(out, "Enter in the field saves", s.submit(), BoardScreen.SAVE_NAME)
	_expect(out, "Esc in the field closes the box", [s.key(KEY_ESCAPE), s.panel], ["", ""])
	_tap(s, BoardScreen.NAME.get_center())
	s.typing = false
	s.key(KEY_RIGHT)
	_expect(out, "→ and Enter on cancel", [s.key(KEY_ENTER), s.panel], ["", ""])
	_tap(s, BoardScreen.NAME.get_center())
	_expect(out, "the save button", _tap(s, BoardScreen.YES.get_center()), BoardScreen.SAVE_NAME)
	s.cancel()
	_expect(out, "the link button opens its box", [_tap(s, BoardScreen.LINK.get_center()), s.panel], ["", "link"])
	_expect(out, "make a code", _tap(s, BoardScreen.MAKE.get_center()), BoardScreen.MAKE_CODE)
	_expect(out, "enter a code: its box and the keyboard", [_tap(s, BoardScreen.ENTER.get_center()), s.panel, s.text], [BoardScreen.FIELD_ACT, "code", ""])
	s.text = "ab1"
	_expect(out, "a code too short is refused, and told", [s.submit(), s.panel, s.note_age >= 0.0], ["", "code", true])
	s.text = "ab12cd"
	_expect(out, "a code of 6 asks first, on cancel", [s.submit(), s.panel, s.text, s.pick], ["", "confirm", "AB12CD", 1])
	_expect(out, "Enter there cancels, back to the link's box", [s.key(KEY_ENTER), s.panel], ["", "link"])
	s.key(KEY_RIGHT)
	s.key(KEY_ENTER)
	s.text = "AB12CD"
	s.submit()
	s.key(KEY_LEFT)
	_expect(out, "← and Enter say yes", s.key(KEY_ENTER), BoardScreen.USE_CODE)
	s.cancel()
	_expect(out, "the close button", [_tap(s, BoardScreen.CLOSE.get_center()), s.panel], ["", ""])
	_expect(out, "Esc leaves the board", [s.key(KEY_ESCAPE), s.open], [BoardScreen.LEAVE, false])
	s.show()
	s.frame(BoardScreen.WAIT)
	_expect(out, "the back button leaves at one tap", _tap(s, BoardScreen.BACK.get_center()), BoardScreen.LEAVE)
	s.show()
	s.frame(BoardScreen.WAIT)
	s.press(BoardScreen.BACK.get_center())
	_expect(out, "a press let go elsewhere", s.release(BoardScreen.NAME.get_center()), "")
	_expect(out, "codes as the server takes them", [BoardScreen.code_of(" ab12cd "), BoardScreen.code_of("AB12C"), BoardScreen.code_of("AB-2CD"), BoardScreen.code_of("가B12CD")], ["AB12CD", "", "", ""])
	var view := Rect2(Vector2.ZERO, Touch.VIEW)
	var spots := { "up": BoardScreen.PAGE_UP, "down": BoardScreen.PAGE_DOWN }
	for i in BoardScreen.tabs().size():
		spots["tab %d" % i] = BoardScreen.tab_rect(i)
	for i in BoardScreen.MODES.size():
		spots["mode %d" % i] = BoardScreen.mode_rect(i)
	for id in BoardScreen.BUTTONS:
		spots[id] = BoardScreen.button_rect(id)
	out.append_array(_spots("the board", spots, BoardScreen.PAD, view))
	for i in BoardScreen.PER_PAGE:
		for name in spots:
			if BoardScreen.row_rect(i).intersects(spots[name]):
				out.append("online: row %d lies under the board's %s" % [i, name])
	if BoardScreen.row_rect(BoardScreen.PER_PAGE - 1).end.y > BoardScreen.MINE.position.y or BoardScreen.MINE.end.y > BoardScreen.BACK.position.y:
		out.append("online: my row does not sit between the rows and the buttons")
	for which in ["name", "link"]:
		var box := { "field": BoardScreen.FIELD } if which == "name" else {}
		for id in BoardScreen.box_buttons(which):
			box[id] = BoardScreen.box_rect(id)
		out.append_array(_spots("the %s box" % which, box, BoardScreen.PAD, BoardScreen.BOX))
	return out


## The map's and the camp's ways to the board: a tap, and the keys.
static func _ways_in() -> Array:
	var out := []
	var j = Journey.new()
	j.show("camp", {})
	j.frame(Journey.WAIT)
	_expect(out, "the map's button", [_tap(j, Journey.BOARD.get_center()), j.open], [Journey.TO_BOARD, false])
	j.show("forest", {})
	j.frame(Journey.WAIT)
	for i in Journey.ids().size():
		j.key(KEY_RIGHT)
	_expect(out, "→ past the last region, then Enter", [j.on_board, j.key(KEY_ENTER)], [true, Journey.TO_BOARD])
	j.show(Journey.ids()[-1], {})
	j.frame(Journey.WAIT)
	j.key(KEY_RIGHT)
	j.key(KEY_LEFT)
	_expect(out, "← comes off it", [j.on_board, j.focus], [false, Journey.ids().size() - 1])
	_expect(out, "the leaderboard's button is in the same place on the map and in the camp, the last of the line of buttons", [Journey.BOARD, Camp.BOARD], [Frame.right_button(0), Frame.right_button(0)])
	var view := Rect2(Vector2.ZERO, Touch.VIEW)
	var spots := { "board": Journey.BOARD, "go": Journey.GO, "endless": Journey.ENDLESS_GO, "less": Journey.LESS, "more": Journey.MORE }
	for i in Journey.ids().size():
		spots["node %d" % i] = Journey.node_rect(i)
	out.append_array(_spots("the map", spots, Journey.PAD, view))
	var c = Camp.new()
	c.show()
	c.frame(Camp.WAIT)
	_expect(out, "the camp's button", _tap(c, Camp.BOARD.get_center()), Camp.TO_BOARD)
	for i in c.items().size() + 1:
		c.key(KEY_DOWN)
	c.key(KEY_RIGHT)
	c.key(KEY_RIGHT)
	_expect(out, "→ → from the camp's back button (past the equipment's), then Enter", [c.on_board, c.key(KEY_ENTER)], [true, Camp.TO_BOARD])
	c.key(KEY_LEFT)
	c.key(KEY_LEFT)
	_expect(out, "← ← back to the back button", [c.on_board, c.on_gear, c.key(KEY_ENTER)], [false, false, Camp.LEAVE])
	var camp_spots := { "board": Camp.BOARD, "gear": Camp.GEAR, "back": Camp.BACK, "up": Camp.PAGE_UP, "down": Camp.PAGE_DOWN }
	for i in Camp.tabs().size():
		camp_spots["tab %d" % i] = Camp.tab_rect(i)
	for i in Camp.PER_PAGE:
		camp_spots["row %d" % i] = Camp.row_rect(i)
	out.append_array(_spots("the camp", camp_spots, Camp.PAD, view))
	return out


## Every spot inside where (the view, or a box), thumb-sized (24 by 22 at least) and apart from every other.
static func _spots(where: String, spots: Dictionary, pad: float, inside: Rect2) -> Array:
	var out := []
	var names: Array = spots.keys()
	for i in names.size():
		var r: Rect2 = spots[names[i]]
		if not inside.encloses(r.grow(pad)) or r.size.x < 24.0 or r.size.y < 22.0:
			out.append("online: %s's %s is outside it or too small for a thumb: %s" % [where, names[i], r])
		for k in range(i + 1, names.size()):
			if r.grow(pad).intersects(spots[names[k]].grow(pad)):
				out.append("online: %s's %s and %s overlap" % [where, names[i], names[k]])
	return out


## The real view: every row holds a name of 12 wide characters, the biggest score and BoardView.CLEARED; the tabs, the buttons
## (both words of the setting) and each box hold their words; names the font lacks show "?"; what is typed is kept
## to the font (a name) or to a code's letters.
static func _words() -> Array:
	var out := []
	_expect(out, "a name the font lacks a character of", BoardView.shown_name("abกc一"), "ab?c?")
	_expect(out, "an empty name", BoardView.shown_name(" "), BoardView.NO_NAME)
	_expect(out, "what a name may be typed as", BoardView.keep("불씨一 지기\u0007ABCDEFGHIJ", false), "불씨 지기ABCDEFG")
	_expect(out, "what a code may be typed as", BoardView.keep("ab-12 cd99", true), "AB12CD")
	if not Ui.missing(BoardView.keep("가나다라 abc ~!@#", false)).is_empty():
		out.append("online: a kept name has a character the pixel font lacks")
	var records = Records.new(RECORDS)
	records.saves = false
	var ui = Ui.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var w = World.new(1, "knight")
	ui.setup(Painter.new(1), records, Node2D.new(), 0, w)
	ui.meta = Meta.new(META)
	var v = ui.board_view
	var s = ui.board_screen
	ui.boarding = true
	s.show()
	var wide := "가나다라마바사아자차카타"
	var rows := []
	for i in Online.TOP:
		rows.append({ "user_id": "u%d" % i, "name": wide if i % 2 == 0 else "WWWWWWWWWWWW", "hero": Config.CHARACTERS.keys()[i % 3], "nights": 200, "score": 10000000, "cleared": i % 3 == 0 })
	s.me = "u0"
	var shown_id: String = s.tab_id()
	s.loaded(shown_id, { "ok": true, "rows": rows, "rank": 120, "mine": rows[1] })
	for touching in [false, true]:
		ui.touch = touching
		for p in 2:
			s.page = p
			ui.frame(w, 0.1)
			for i in v.rows.size():
				var need: Vector2 = v.rows[i].frame.get_combined_minimum_size()
				if need.x > BoardScreen.ROW.x or need.y > BoardScreen.ROW.y or not v.rows[i].frame.visible:
					out.append("online: row %d (page %d) does not show or needs %s of %s" % [i, p + 1, need, BoardScreen.ROW])
	s.page = 0
	ui.frame(w, 0.1)
	if not v.mine.frame.visible or v.mine.frame.get_combined_minimum_size().x > BoardScreen.MINE.size.x or v.mine.rank.text != "120":
		out.append("online: my row under the list does not show my rank in its place: %s" % v.mine.rank.text)
	if not v.rows[0].name.get_theme_color("font_color").is_equal_approx(Ui.GOLD) or v.rows[1].name.get_theme_color("font_color").is_equal_approx(Ui.GOLD):
		out.append("online: my row in the list is not marked, or another is")
	if v.rows[0].nights.text != BoardView.CLEARED or v.rows[1].nights.text != BoardView.NIGHTS % 200:
		out.append("online: a cleared journey does not say %s, or a run its nights: %s, %s" % [BoardView.CLEARED, v.rows[0].nights.text, v.rows[1].nights.text])
	for i in v.tabs.size():
		if v.tabs[i].get_combined_minimum_size().x > BoardScreen.TAB.x:
			out.append("online: tab %d's word does not fit" % i)
	for i in v.modes.size():
		var need: Vector2 = v.modes[i].get_combined_minimum_size()
		if need.x > BoardScreen.MODE.x or need.y > BoardScreen.MODE.y or not v.modes[i].visible:
			out.append("online: mode %d's word does not fit, or it does not show: %s" % [i, need])
	if v.title.position.x + v.title.get_combined_minimum_size().x > BoardScreen.mode_rect(0).position.x:
		out.append("online: the title runs into the modes")
	s.mode = 1
	ui.frame(w, 0.1)
	if not v.modes[1].get_theme_stylebox("panel").bg_color.is_equal_approx(Ui.TAB_ON) or v.modes[0].get_theme_stylebox("panel").bg_color.is_equal_approx(Ui.TAB_ON):
		out.append("online: the mode in front is not the filled one")
	s.mode = 0
	for on in [true, false]:
		s.upload = on
		ui.frame(w, 0.1)
		for id in v.buttons:
			var need: Vector2 = v.buttons[id].get_combined_minimum_size()
			if need.x > BoardScreen.button_rect(id).size.x or need.y > BoardScreen.button_rect(id).size.y:
				out.append("online: the %s button needs %s" % [id, need])
	s.status = Online.SWITCHED_OFF
	ui.frame(w, 0.1)
	if BoardScreen.mode_rect(BoardScreen.MODES.size() - 1).end.x > v.status.position.x + v.status.size.x - v.status.get_combined_minimum_size().x:
		out.append("online: the modes and the status overlap on the top line")
	for touching in [false, true]:
		ui.touch = touching
		ui.frame(w, 0.1)
		if v.hint.position != Frame.HINT.position or v.hint.get_combined_minimum_size().x > Frame.HINT.size.x:
			out.append("online: the line of keys is not on the frame's last line, or is wider than it: %s" % v.hint.text)
	ui.touch = false
	for state in ["loading", "offline"]:
		s.boards[shown_id].state = state
		ui.frame(w, 0.1)
		if not v.message.visible or v.rows[0].frame.visible or v.message.get_combined_minimum_size().x > BoardScreen.ROW.x:
			out.append("online: the %s board does not say so in place of its rows" % state)
	s.boards[shown_id] = { "state": "ok", "rows": [], "rank": 0, "mine": {} }
	ui.frame(w, 0.1)
	if not v.message.visible or v.message.text != BoardView.EMPTY:
		out.append("online: an empty board does not say so")
	for which in ["name", "link", "code", "confirm"]:
		s.panel = which
		s.text = wide if which == "name" else "AB12CD"
		s.code = "AB12CD"
		s.code_until = Time.get_unix_time_from_system() + 599.0
		s.tell(BoardView.NOTHING_TO_MOVE, false)
		for touching in [false, true]:
			ui.touch = touching
			ui.frame(w, 0.1)
			var need: Vector2 = v.box.get_child(0).get_combined_minimum_size() + Vector2.ONE * 2.0 * BoardView.BOX_MARGIN
			var room: float = (BoardScreen.FIELD.position.y if which == "name" or which == "code" else BoardScreen.YES.position.y - 16.0) - BoardScreen.BOX.position.y
			if need.x > BoardScreen.BOX.size.x or need.y > room:
				out.append("online: the %s box needs %s, %s high above its field or buttons" % [which, need, room])
			var keys := LayoutTest.text_rect(v.box_hint)
			if v.box_hint.visible == touching or v.box_hint.text == "" or (not touching and (not BoardScreen.BOX.encloses(keys) or keys.position.y < BoardScreen.YES.end.y)):
				out.append("online: the %s box's line of keys is not under its buttons inside the box (hidden on a phone): \"%s\" %s" % [which, v.box_hint.text, keys])
			if v.box_note.get_combined_minimum_size().x > BoardScreen.BOX.size.x:
				out.append("online: the %s box's note is wider than the box" % which)
			for id in BoardScreen.box_buttons(which):
				if not v.box_buttons[id].visible or v.box_buttons[id].get_combined_minimum_size().x > BoardScreen.box_rect(id).size.x:
					out.append("online: the %s box's %s button does not show or does not fit" % [which, id])
		if (which == "name" or which == "code") != v.field.visible:
			out.append("online: the %s box's field shows when it should not, or not when it should" % which)
		if v.field.visible and v.field.get_combined_minimum_size().y > BoardScreen.FIELD.size.y:
			out.append("online: the field needs %s" % v.field.get_combined_minimum_size())
	s.panel = "name"
	s.text = ""
	ui.frame(w, 0.1)
	v.field.text = "가一나"
	v.field.text_changed.emit(v.field.text)
	_expect(out, "the field keeps what is typed to the pixel font", [v.field.text, s.text], ["가나", "가나"])
	v.field.text = ""
	v.field.text_changed.emit("")
	ui.frame(w, 0.1)
	for c in "Ab1":
		v.field.insert_text_at_caret(c) # as a key typed does, but without the signal a key sends
		v.field.text_changed.emit(v.field.text)
		ui.frame(w, 0.1)
	_expect(out, "letters typed one a frame go in order", [v.field.text, s.text], ["Ab1", "Ab1"])
	ui.boarding = false
	ui.mapping = true
	ui.journey.show("camp", {})
	ui.frame(w, 0.1)
	if not v.map_button.visible or v.map_button.get_combined_minimum_size().x > Journey.BOARD.size.x:
		out.append("online: the map's button does not show or its word does not fit")
	ui.mapping = false
	ui.camping = true
	ui.camp.show()
	ui.frame(w, 0.1)
	if not v.camp_button.visible or v.camp_button.get_combined_minimum_size().x > Camp.BOARD.size.x or v.map_button.visible:
		out.append("online: the camp's button does not show or its word does not fit")
	ui.free()
	return out
