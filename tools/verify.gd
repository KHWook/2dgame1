## Done = this passes (G1): rule checks, the checks' own selftest, the sprite grids (A1), and the deterministic
## replay against the golden.
## Run through ./verify (or ./verify --check for the rules only, ./verify --update-golden to re-record on purpose).
extends SceneTree

const Checks := preload("res://tools/checks.gd")
const Replay := preload("res://tools/replay_test.gd")
const Balance := preload("res://tools/balance.gd")
const Variety := preload("res://tools/variety.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Looks := preload("res://src/art/looks.gd")
const RulesTest := preload("res://tools/rules_test.gd")
const RecordsTest := preload("res://tools/records_test.gd")
const TouchTest := preload("res://tools/touch_test.gd")
const GoalsTest := preload("res://tools/goals_test.gd")
const OnlineTest := preload("res://tools/online_test.gd")
const Ui := preload("res://src/ui.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Juice := preload("res://src/art/juice.gd")


## Hears every script error while verify runs (G5). A GDScript function that hits a runtime error stops and hands
## back an empty value: a scene that crashed returns [] and looks like a scene that holds. So an error counts as a
## failure here, whatever part of verify it happened in.
class ScriptErrors extends Logger:
	var seen: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		_lock.lock()
		seen.append("%s:%d in %s(): %s" % [file, line, function, rationale if rationale != "" else code])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	await process_frame # the root joins the tree only after _initialize: the scenes that lay out the real Ui need it there
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	var args := OS.get_cmdline_user_args()
	if args.has("--balance"):
		var character := "knight"
		var region := ""
		var mastery := 0
		for a in args:
			if a.begins_with("--mastery="):
				mastery = int(a.substr(10))
			if a.begins_with("--char="):
				character = a.substr(7)
			if a.begins_with("--region="):
				region = a.substr(9)
		print(Balance.run(args.has("--late"), character, region, Balance.meta_flag(args), args.has("--long"), mastery, args.has("--endless")))
		print("verify: PASS")
		quit(0)
		return
	if args.has("--variety"):
		print(Variety.run())
		print("verify: PASS")
		quit(0)
		return
	var failed := false
	var v := Checks.run()
	for line in v:
		printerr(line)
	var self_fails := Checks.selftest()
	for line in self_fails:
		printerr("selftest: " + line)
	if v.is_empty() and self_fails.is_empty():
		print("check: all rules pass (selftest ok)")
	else:
		failed = true
	var art: Array = Sprites.problems() + Looks.problems() + Sprites.selftest() + Looks.selftest()
	for line in art:
		printerr("art: " + line)
	if art.is_empty():
		print("art: %d sprites are well formed" % Sprites.names().size())
	else:
		failed = true
	var fonts: Array = Ui.font_problems()
	for line in fonts:
		printerr("fonts: " + line)
	if fonts.is_empty():
		print("fonts: every character the game writes is in the pixel font (selftest ok)")
	else:
		failed = true
	var sources := []
	for path in Checks._files("res://src"):
		if path != "res://src/audio/sfx.gd":
			sources.append(FileAccess.get_file_as_string(path))
	var sounds: Array = Sfx.problems(sources, [Juice.SWING, Juice.BLOW, Juice.EVENT_SOUNDS])
	for line in sounds:
		printerr("sounds: " + line)
	if sounds.is_empty():
		print("sounds: %d effects and %d beds, each played by the code and each with its file (selftest ok)" % [Sfx.SOUNDS.size(), Sfx.LOOPS.size()])
	else:
		failed = true
	var rules: Array = RulesTest.run()
	for line in rules:
		printerr("rules: " + line)
	if rules.is_empty():
		print("rules: every scene holds")
	else:
		failed = true
	var records: Array = RecordsTest.run()
	for line in records:
		printerr("records: " + line)
	if records.is_empty():
		print("records: kept best first, once per run, and read back as saved; what is open, the wins and the music and numbers settings kept; nothing in a file lost")
	else:
		failed = true
	var goals: Array = GoalsTest.run()
	for line in goals:
		printerr("goals: " + line)
	if goals.is_empty():
		print("goals: the win is told once and changes no step; the same seed is the same run; the music follows the world")
	else:
		failed = true
	var touches: Array = TouchTest.run()
	for line in touches:
		printerr("touch: " + line)
	if touches.is_empty():
		print("touch: the stick, the buttons and the taps give the keys' actions; phones scale as chosen")
	else:
		failed = true
	var online: Array = OnlineTest.run()
	for line in online:
		printerr(line)
	if online.is_empty():
		print("online: sign-in, refresh, offline, the queue and its retries, the merge rule, no runs from the bot or a seed; the leaderboard's keys, taps and words (fake network)")
	else:
		failed = true
	if not args.has("--check"):
		var r := Replay.run(args.has("--update-golden"))
		if r[0]:
			print(r[1])
		else:
			printerr(r[1])
			failed = true
	OS.remove_logger(errors)
	for e in errors.seen:
		printerr("script error: " + e)
	if not errors.seen.is_empty():
		printerr("script: %d runtime error(s) above; the part that hit one stopped early, so its result does not count (G5). Make that code not error, do not catch it." % errors.seen.size())
		failed = true
	print("verify: " + ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)
