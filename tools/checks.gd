## Line rules over our own GDScript (src/ and tools/). Each rule id is explained in docs/PRINCIPLES.md.
## An exception needs "# check-ok: <reason>" at the end of that line; a bare "# check-ok" is not accepted.
extends RefCounted

const RULES := [
	{
		"id": "D1", "where": "^res://src/", "except": "^res://src/sim/rng\\.gd$",
		"re": "\\b(randf|randi|randf_range|randi_range|randfn|randomize|rand_from_seed)\\s*\\(|RandomNumberGenerator\\.new",
		"msg": "Randomness outside the seeded sim RNG.", "fix": "Use world.rng (src/sim/rng.gd).",
		"bad": "var r := randf()", "good": "var r: float = world.rng.next()",
	},
	{
		"id": "D2", "where": "^res://src/sim/", "except": "",
		"re": "\\b(Time\\.get_|OS\\.get_ticks|OS\\.get_unix)",
		"msg": "The simulation must not read the clock.", "fix": "Use Config.STEP and world.time.",
		"bad": "var t := Time.get_ticks_msec()", "good": "var t: float = world.time",
	},
	{
		"id": "D3", "where": "^res://src/sim/", "except": "",
		"re": "create_timer|Timer\\.new|\\bawait\\b",
		"msg": "No engine timers or await in the simulation.", "fix": "Use world.later(seconds, callable).",
		"bad": "await get_tree().create_timer(1.0).timeout", "good": "world.later(1.0, spawn.bind(\"slime\"))",
	},
	{
		"id": "S1", "where": "^res://src/sim/", "except": "",
		"re": "\\b(get_tree|get_node|get_viewport|Input\\.|extends\\s+Node)|\\$[A-Za-z\"]",
		"msg": "The simulation is pure data: no nodes, scene tree or engine input.",
		"fix": "Read input from the InputFrame passed to step(); let src/main.gd talk to the engine.",
		"bad": "if Input.is_action_pressed(\"jump\"):", "good": "if inp.is_pressed(\"jump\"):",
	},
	{
		"id": "C1", "where": "^res://src/", "except": "",
		"re": "\\b(draw_string|draw_char|draw_multiline_string)\\s*\\(",
		"msg": "Words are UI: don't draw text into the world.", "fix": "Use a Label or other Control node.",
		"bad": "draw_string(font, Vector2.ZERO, \"hi\")", "good": "hud.text = \"hi\"",
	},
	{
		"id": "A8", "where": "^res://src/", "except": "",
		"re": "\\b(draw_line|draw_dashed_line|draw_arc|draw_circle|draw_polyline|draw_polyline_colors|draw_multiline|draw_multiline_colors|draw_polygon|draw_colored_polygon|draw_primitive)\\s*\\(",
		"msg": "A smooth line, arc, circle or polygon is drawn at the window's size, not in the art's pixels (it came back twice: the effects, then the telegraphs).",
		"fix": "Draw whole pixels with src/art/pixels.gd (ring, dashed_ring, disc, stroke, dashes, area), or a sprite.",
		"bad": "c.draw_arc(at, r, 0.0, TAU, 32, colour, 1.0)", "good": "Pixels.ring(c, at, r, colour)",
	},
	{
		"id": "C5", "where": "^res://(src|tools)/", "except": "^res://tools/checks\\.gd$",
		"re": "(?i)#.*\\b(hack|for now|workaround|kludge|temp fix)\\b",
		"msg": "A comment that excuses a shortcut.", "fix": "Fix the cause, or record the tradeoff in docs/DECISIONS.md and add a check.",
		"bad": "x += 1 # workaround for the jitter", "good": "x += 1",
	},
	# T1-T5: the words on screen (docs/PRINCIPLES.md, T; the table of old and new words is in docs/DECISIONS.md). The
	# same thing was written three ways on one screen ("Lv.2", "2단계", "+3"), so the losing forms are banned here.
	# They are looked for in every line of src/, comments too: a comment that quotes the game quotes it as it is.
	{
		"id": "T1", "where": "^res://src/", "except": "",
		"re": "Lv\\.",
		"msg": "A level written \"Lv.N\".",
		"fix": "An upgrade's or a camp item's level is \"N단계\" (Ui.LEVEL, Ui.TAG_LEVEL); only equipment is \"+N\" (GearView.LEVEL).",
		"bad": "name.text = u.name + \" Lv.%d\" % level", "good": "name.text = u.name + Ui.LEVEL % level",
	},
	{
		"id": "T2", "where": "^res://src/", "except": "",
		"re": "(?:(?:[가-힣](?<![보마])다|[보하]자|[가-힣]까|[어아여해돼예에네워와져려쳐켜봐줘겨래죠]요)(?=[\\s.!?,)\"'·:\\\\]|$)|[가-힣]라(?=[.!?)\"'\\\\]|$))",
		"msg": "A sentence that ends in 해라체 (\"버텨라\", \"뱉는다\", \"보자\", \"갈까\") or tells a fact in 해요체 (\"뱉어요\"): 해라체 read as rude.",
		"fix": "What the player is asked to do is 해요체 (\"버티세요\", \"고르세요\", \"해 보세요\", \"갈까요\"); what is so ends in a noun (\"독을 뱉음\", \"완료하면 열림\", \"아직 없음\", \"보스 등장\").",
		"bad": "\"멀리서 독을 뱉는다. 점선에서 비켜라\"", "good": "\"멀리서 독을 뱉음. 점선에서 비키세요\"",
	},
	{
		"id": "T3", "where": "^res://src/", "except": "",
		"re": "클리어|켜짐|[\":] ?꺼짐|꺼짐 [\\d%]|입음|입기|입지 않|같은 것|같은 장비|캐릭터|덮는 힘|숙련%d|숙련\\d|조각 %d개|◀ 지도|닫기|베라[\\s.,\"]|[A-Za-z] / [A-Za-z]+ [가-힣]",
		"msg": "A word the game says another way: one meaning, one word.",
		"fix": "완료 (not 클리어); a setting is 켬/끔, the torch's time \"남은 불\" (꺼짐 only with what goes out: \"횃불이 꺼짐\"); equipment is 착용; a second one is 여분; who keeps the torch is 지기; \"불 덮기\"; \"숙련 N\" and \"불씨 조각 N\" (Ui.MASTERY, Ui.SHARDS); every way back is 돌아가기 (Ui.BACK_WORD); 베세요; a line of keys joins one act's keys with a space and the pairs with \" · \" (Ui.HINT_GAP).",
		"bad": "const CLEARED := \"클리어\"", "good": "const CLEARED := \"완료\"",
	},
	{
		"id": "T4", "where": "^res://src/", "except": "^res://src/gear_(view|screen)\\.gd$",
		"re": "강화",
		"msg": "\"강화\" outside the equipment screen: it means raising an item (+N) and nothing else.",
		"fix": "What a run picks up is 힘 (\"새 힘\", \"횃불의 힘\", \"지기의 힘\"); what the camp sells is 단련.",
		"bad": "held_head.text = \"고른 강화\"", "good": "held_head.text = \"고른 힘\"",
	},
	{
		"id": "T5", "where": "^res://src/", "except": "",
		"re": "단단한 몸|마른 불쏘시개|먼 불꽃|큰 불꽃|바싹 마른 나무|가벼운 장작|수호의 불씨|불씨 줍기|첫 불씨|불씨 도끼|불씨 옮기기|마른 장작 하나|빨리 걷|걷는 빠르기|간격이 \\d+% 짧|천천히 탄다|밀쳐 내|체력을? \\d+을? (더 )?채",
		"msg": "A name that was renamed because it read as another's twin, or a number said the long way.",
		"fix": "The names are in docs/DECISIONS.md's table (밥심, 미리 지핀 불, 멀리 쏘기, 번지는 불, ...). Numbers are a noun and a signed amount: \"걷기 +N%\", \"베기 간격 -N%\", \"연료 소모 -N%\", \"체력 N 회복\", \"밀침\".",
		"bad": "\"text\": \"빈손으로 걷는 빠르기 +2%\"", "good": "\"text\": \"빈손 걷기 +2%\"",
	},
]

## File rule S1: every simulation file declares itself pure data.
const SIM_DIR := "res://src/sim/"
const SIM_EXTENDS := "extends RefCounted"


static func _compiled(rule: Dictionary) -> RegEx:
	var re := RegEx.new()
	re.compile(rule.re)
	return re


static func _applies(rule: Dictionary, path: String) -> bool:
	var where := RegEx.create_from_string(rule.where)
	if where.search(path) == null:
		return false
	return rule.except == "" or RegEx.create_from_string(rule.except).search(path) == null


static func scan(path: String, text: String) -> Array:
	var out := []
	var ok := RegEx.create_from_string("#\\s*check-ok:\\s*\\S")
	var lines := text.split("\n")
	for rule in RULES:
		if not _applies(rule, path):
			continue
		var re := _compiled(rule)
		for i in lines.size():
			if re.search(lines[i]) != null and ok.search(lines[i]) == null:
				out.append("%s:%d [%s] %s Fix: %s" % [path, i + 1, rule.id, rule.msg, rule.fix])
	if path.begins_with(SIM_DIR) and not text.contains(SIM_EXTENDS):
		out.append("%s:1 [S1] Simulation files must be pure data. Fix: start the file with \"%s\"." % [path, SIM_EXTENDS])
	return out


static func _files(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_files(dir.path_join(sub)))
	return out


static func run() -> Array:
	var out := []
	for path in _files("res://src") + _files("res://tools"):
		out.append_array(scan(path, FileAccess.get_file_as_string(path)))
		out.append_array(broken(path))
	out.append_array(art())
	var juice: GDScript = Juice
	out.append_array(shake_problems(Juice.SHAKE, juice.get_script_constant_map()))
	return out


## J1 (docs/PRINCIPLES.md): the view moves for the rare big events only, and a little. The same mistake came twice:
## players found the field wobbling on every chop too much, and later the view's kick on every blow and cast and the
## shake on three kills at once (docs/DECISIONS.md). So the bounds live here, not in juice.gd beside the numbers: every
## row of Juice.SHAKE is a SHAKE_ALLOWED kind, at most SHAKE_MOST pixels and SHAKE_LONGEST frames, and juice.gd keeps
## no kick of the view (no constant named for one). A blow's weight goes in the keeper's body (src/art/motion.gd).
const Juice := preload("res://src/art/juice.gd")
const SHAKE_ALLOWED := ["boss_kill", "landed"]
const SHAKE_MOST := 2.0
const SHAKE_LONGEST := 20
const SHAKE_RULES := {
	"bad": [[{ "hit": [1.0, 4] }, {}], [{ "boss_kill": [3.0, 24] }, {}], [{ "landed": [1.0, 40] }, {}], [{ "landed": [1.0, 12] }, { "KICK": {} }]],
	"good": [{ "boss_kill": [2.0, 18], "landed": [1.0, 12] }, { "SHAKE_MOST": 2.0 }],
}


static func shake_problems(shake: Dictionary, constants: Dictionary) -> Array:
	var out := []
	for kind in shake:
		var s: Array = shake[kind]
		if not SHAKE_ALLOWED.has(kind):
			out.append("res://src/art/juice.gd:1 [J1] \"%s\" shakes the field, but only %s may. Fix: give it weight in the keeper's body (src/art/motion.gd) or an effect (src/art/effects.gd), not the view." % [kind, SHAKE_ALLOWED])
		elif s[0] > SHAKE_MOST or s[1] > SHAKE_LONGEST:
			out.append("res://src/art/juice.gd:1 [J1] \"%s\" shakes %s px for %d frames. Fix: at most %s px and %d frames." % [kind, s[0], s[1], SHAKE_MOST, SHAKE_LONGEST])
	for name in constants:
		if String(name).contains("KICK"):
			out.append("res://src/art/juice.gd:1 [J1] %s kicks the view with blows. Fix: lunge the keeper instead (src/art/motion.gd)." % name)
	return out


## Rule B1: every script of ours compiles. The replay loads only the simulation, so without this a script the
## replay never touches (src/main.gd, src/art/) could be broken and verify would still pass.
static func broken(path: String) -> Array:
	var script = ResourceLoader.load(path)
	if script != null and script.can_instantiate():
		return []
	return ["%s:1 [B1] The script does not compile. Fix: see Godot's parse error for this file in the output." % path]


## The checks check themselves (G4): each rule must catch its planted violation and pass its clean line.
static func selftest() -> Array:
	var fails := []
	for rule in RULES:
		var path: String = "res://src/sim/x.gd" if rule.where.begins_with("^res://src/sim/") or rule.where == "^res://src/" else "res://tools/x.gd"
		var head := SIM_EXTENDS + "\n" if path.begins_with(SIM_DIR) else ""
		if scan(path, head + rule.bad).filter(func(v): return v.contains("[%s]" % rule.id)).is_empty():
			fails.append("[%s] missed its planted violation: %s" % [rule.id, rule.bad])
		if not scan(path, head + rule.good).filter(func(v): return v.contains("[%s]" % rule.id)).is_empty():
			fails.append("[%s] flagged its clean line: %s" % [rule.id, rule.good])
		if not scan(path, head + rule.bad + " # check-ok: selftest").filter(func(v): return v.contains("[%s]" % rule.id)).is_empty():
			fails.append("[%s] ignored a check-ok with a reason" % rule.id)
		if scan(path, head + rule.bad + " # check-ok").filter(func(v): return v.contains("[%s]" % rule.id)).is_empty():
			fails.append("[%s] accepted a check-ok without a reason" % rule.id)
	if scan("res://src/sim/x.gd", "extends Object").filter(func(v): return v.contains("[S1]")).is_empty():
		fails.append("[S1] missed a sim file that is not RefCounted")
	fails.append_array(art_selftest())
	for bad in SHAKE_RULES.bad:
		if shake_problems(bad[0], bad[1]).is_empty():
			fails.append("[J1] missed a view that moves too much or too often: %s %s" % [bad[0], bad[1].keys()])
	if not shake_problems(SHAKE_RULES.good[0], SHAKE_RULES.good[1]).is_empty():
		fails.append("[J1] flagged a small shake of a big event")
	return fails


## Art rules over the sprite grids (A5, A6, A7; docs/PRINCIPLES.md). Top-down, the ground is what the eye should slide
## over and the things that act are what it should land on, so the two get opposite budgets of value (luma, the
## brightness Color.get_luminance() reads): a thing on the ground stays within DECOR_BUDGET of its ground, and an
## actor's body stands at least ACTOR_SEPARATION away from every ground colour, so no decoration is ever as far from
## the ground as an actor must be. Each rule has a planted bad grid and a clean one that art_selftest() runs (G4).
const Sprites := preload("res://src/art/sprites.gd")
const Looks := preload("res://src/art/looks.gd")
const Painter := preload("res://src/art/painter.gd")
const Config := preload("res://src/sim/config.gd")
const TerrainPainter := preload("res://src/art/terrain_painter.gd")
const OUTLINE := "k" # the one outline colour, one pixel thick, that every actor wears
const OUTLINE_EDGE := 0.7 # A5: at least this share of an actor's silhouette edge is OUTLINE
const DECOR_BUDGET := 0.10 # A6: no pixel of a thing on the ground is further from its ground's luma than this (walkable things only: obstacles are not decoration, A9 checks them instead, docs/PRINCIPLES.md A6)
const OBSTACLE_CONTRAST := 0.08 # A9: an obstacle's solid pixels are on average at least this far from its ground's luma
const ACTOR_SEPARATION := 0.14 # A7: an actor's body colour is at least this far from every ground colour's luma
const PICKUPS := ["log", "berry"] # things on the ground that matter: they are drawn as actors
const ICON := "icon_" # every icon's name starts so (Looks.ICON): A5 holds them to the outline and to one size
const ART_RULES := {
	"A5": { "msg": "An actor's silhouette is not outlined in the shared outline colour.",
		"fix": "Draw its edge pixels with 'k' (PALETTE's outline), one pixel thick, like every other actor.",
		"bad": ["KKK", "KgK", "KKK"], "good": ["kkk", "kgk", "kkk"],
		# icons: one size, so the HUD's tiles, the cards and the menus' rows show them at one density
		"icon_msg": "An icon is not the one icon size, so it shows at another density beside the others.",
		"icon_fix": "Draw it on an 11x11 grid (Painter.ICON_SIZE): the 'k' outline round what it shows, the picture up to the edge.",
		"icon_bad": ["kkkkkkkkk", "kgggggggk", "kgggggggk", "kgggggggk", "kgggggggk", "kgggggggk", "kgggggggk", "kgggggggk", "kkkkkkkkk"],
		"icon_good": ["kkkkkkkkkkk", "kgggggggggk", "kgggggggggk", "kgggggggggk", "kgggggggggk", "kgggggggggk", "kgggggggggk", "kgggggggggk",
			"kgggggggggk", "kgggggggggk", "kkkkkkkkkkk"] },
	"A6": { "msg": "A thing lying on walkable ground stands out from it.",
		"fix": "Use no outline ('k') and colours close to the ground in value (keys like '2', '3', '4', '[', '{'), or make it an actor.",
		"bad": [["k4k"], ["2W2"]], "good": ["242", ".3."] },
	"A7": { "msg": "An actor's body is about as bright as a ground it stands on, so it sinks into it.",
		"fix": "Make its most used colour (outline aside) clearly lighter or darker, or give it a key of its own; do not darken the ground's walkable colours toward it.",
		"bad": ["kkkk", "k22k", "kkkk"], "good": ["kkkk", "kggk", "kkkk"] },
	"A9": { "msg": "An obstacle does not read as one: it blocks the way but looks like ground, or like an actor.",
		"fix": "Draw it lighter or darker than its ground on the whole (lit tops, dark feet, a glow), and without the actors' outline 'k'.",
		"bad": [["2342", "3423"], ["kggk", "kggk"]], "good": ["gWgW", "WggW"] },
	"A10": { "msg": "Colour says the tier, on every kind: tier 2 is the amber ramp, tier 3 the red one with yellow eyes, and no kind's own body is either.",
		"fix": "Give the kind's keys roles of the shared ramps in Sprites.TIER_ROLES (its most used colour light, main or shade; its eyes eye, or its white glint glint), and draw its tier-1 body in a colour that is neither ramp's.",
		# the grid, then per case the tier's map: a body off the ramp, a body on its dark step, too little of it on the ramp, no eyes where the ramp marks them
		"grid": ["kkkkk", "kgegk", "kgGgk", "kkkkk"],
		"bad": [[{ "g": "#63b3a6", "G": "#d9782a", "e": "#fff6c0" }, 0], [{ "g": "#8f4a1f", "G": "#d9782a", "e": "#fff6c0" }, 0],
			[{ "g": "#f2584a", "G": "#bd2f3b", "e": "#ffffff" }, 1]],
		"good": [[{ "g": "#ffb347", "G": "#d9782a", "e": "#fff6c0" }, 0], [{ "g": "#f2584a", "G": "#bd2f3b", "e": "#ffe04a" }, 1]],
		"bad_base": { "g": Color("#ef4b5a") }, "good_base": { "g": Color("#9fdc55") } },
}
const TIER_SHARE := 0.85 # A10: at least this share of a tier picture's coloured pixels are its ramp's colours (the rest: a kind's own mark)
const BASE_APART := 0.15 # A10: a kind's own body colour is at least this far (in RGB, 0 to 1 a channel) from each ramp's main and shade


static func luma(c: Color) -> float:
	return c.get_luminance()


## The colours the selftest paints its planted grids with, and their ground: fixed here, so retuning PALETTE never
## turns a planted case good or bad.
const TEST_GROUND := Color("#253f2d")
const TEST_PALETTE := { "k": Color("#1a1423"), "K": Color("#3a3350"), "g": Color("#9fdc55"), "W": Color("#ffffff"),
	"2": Color("#2a4431"), "3": Color("#1c3024"), "4": Color("#2f4e37") }


## The colour each character of a grid is painted with: the palette, or a tier's map over it ({} for none).
static func _colour(key: String, tier: Dictionary, palette: Dictionary = Sprites.PALETTE) -> Color:
	return Color(tier[key]) if tier.has(key) else palette[key]


## Every sprite that acts or matters on the field: each character's frames, each enemy kind's (bosses and decoys
## included) at every tier, and the pickups.
static func actors() -> Array:
	var out := []
	for id in Looks.CHARACTERS:
		for f in Looks.CHARACTER_FRAMES:
			out.append(f % Looks.CHARACTERS[id].sprite)
	for kind in Config.ENEMY_TYPES.keys() + Looks.DECOYS.values():
		for f in Looks.FRAMES:
			out.append(f % kind)
	return out + Sprites.tier_names() + PICKUPS


## What is not on the field but is drawn as a thing all the same, so wears the same outline (A5 only: it stands on
## no ground): the journey map's nodes, the arrows on the view's edge, and every icon (upgrades, fillers, the camp's,
## the gear's and its empty slots), which sit side by side on the HUD's tiles, the cards and the menus' rows.
static func outlined() -> Array:
	return Sprites.names().filter(func(n): return n.begins_with("node_") or n.begins_with("arrow_") or n.begins_with(ICON))


## A5 for icons: each is ICON_SIZE square, so side by side they show at one density.
static func icon_problems(sprite: String, grid: Array) -> Array:
	var size := Vector2(grid[0].length() if not grid.is_empty() else 0, grid.size())
	if size == Vector2(Painter.ICON_SIZE, Painter.ICON_SIZE) and grid.all(func(r): return r.length() == size.x):
		return []
	return ["%s [A5] %s It is %dx%d, icons are %dx%d. Fix: %s" % [sprite, ART_RULES.A5.icon_msg, size.x, size.y, Painter.ICON_SIZE, Painter.ICON_SIZE, ART_RULES.A5.icon_fix]]


## The walkable ground of each place (Painter.LOOKS): its colour, its clearing's earth, its bogs' mud; and what the
## regions' layouts lay on it (src/art/terrain_painter.gd): the forest's grove, the heart's road.
static func grounds() -> Dictionary:
	var out := {}
	for id in Painter.LOOKS:
		var look: Dictionary = Painter.LOOKS[id]
		out["%s ground" % id] = look.ground
		out["%s clearing" % id] = Sprites.PALETTE[look.dirt[2]]
		if look.has("bog"):
			out["%s bog" % id] = Sprites.PALETTE[look.bog.fill]
	out["forest grove"] = Sprites.PALETTE[TerrainPainter.GROVE]
	out["heart road"] = Sprites.PALETTE[TerrainPainter.ROAD]
	return out


## Which obstacles lie on which place's ground: what each region's layouts lay (Config.TERRAIN), and the heart's
## climb (Config.CLIMB: crystals, fissures, its block, the gate's rampart, the village's rubble). Exempt from A6 by
## name, each one checked by A9 instead.
static func obstacles() -> Dictionary:
	var out := {}
	for id in Config.TERRAIN.layouts:
		var looks := {}
		for row in Config.TERRAIN.layouts[id]:
			for key in ["scatter", "grove_scatter"]:
				for kind in row.get(key, {}):
					looks[kind] = true
			if row.has("line"):
				looks[row.line.kind] = true
			if row.has("rubble") or row.has("court"):
				looks["rubble"] = true
			if row.has("court"):
				looks["arch"] = true
			if row.has("colonnade"):
				looks["pillar"] = true
		out[id] = looks.keys()
	out["heart"] = ["crystal", "fissure", "rampart", "rubble"] # Config.CLIMB.block.kind is a fissure
	return out


## A9: an obstacle (a picture of it, solid pixels only: its shadow is the ground's) uses no actor outline, and on
## average stands OBSTACLE_CONTRAST or more off its ground's luma.
static func obstacle_problems(name: String, img: Image, ground: Color, where: String, outline: Color = Sprites.PALETTE[OUTLINE]) -> Array:
	var n := 0
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.9:
				continue
			if c.is_equal_approx(outline):
				return ["%s [A9] %s It uses the outline '%s'. Fix: %s" % [name, ART_RULES.A9.msg, OUTLINE, ART_RULES.A9.fix]]
			n += 1
			sum += absf(luma(c) - luma(ground))
	var mean: float = sum / maxi(n, 1)
	if mean >= OBSTACLE_CONTRAST:
		return []
	return ["%s [A9] %s On the %s it is %.3f off in luma on average, at least %.2f must be. Fix: %s" % [name, ART_RULES.A9.msg, where, mean, OBSTACLE_CONTRAST, ART_RULES.A9.fix]]


## A grid in a palette as an Image, for the A9 selftest.
static func _grid_image(grid: Array, palette: Dictionary) -> Image:
	var img := Image.create_empty(grid[0].length(), grid.size(), false, Image.FORMAT_RGBA8)
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] != ".":
				img.set_pixel(x, y, palette[grid[y][x]])
	return img


## A5: how much of the silhouette's edge (a drawn pixel next to an empty one or the grid's border) is the outline.
static func outline_problems(sprite: String, grid: Array) -> Array:
	var edge := 0
	var outlined := 0
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] == "." or grid[y][x] == "_":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var at: Vector2i = Vector2i(x, y) + d
				if at.y < 0 or at.y >= grid.size() or at.x < 0 or at.x >= grid[at.y].length() or grid[at.y][at.x] in [".", "_"]:
					edge += 1
					if grid[y][x] == OUTLINE:
						outlined += 1
					break
	if edge > 0 and float(outlined) / edge >= OUTLINE_EDGE:
		return []
	return ["%s [A5] %s %d%% of its edge is '%s', at least %d%% must be. Fix: %s" % [sprite, ART_RULES.A5.msg,
		roundi(100.0 * outlined / maxi(edge, 1)), OUTLINE, roundi(100.0 * OUTLINE_EDGE), ART_RULES.A5.fix]]


## A6: a thing on the ground uses no outline and no colour further than DECOR_BUDGET from its ground's luma.
static func decor_problems(sprite: String, grid: Array, ground: Color, where: String, palette: Dictionary = Sprites.PALETTE) -> Array:
	var worst := ""
	var worst_by := 0.0
	for row in grid:
		for key in row:
			if key == "." or key == "_":
				continue
			var by: float = 1.0 if key == OUTLINE else absf(luma(palette[key]) - luma(ground))
			if by > worst_by:
				worst = key
				worst_by = by
	if worst_by <= DECOR_BUDGET:
		return []
	var why := "it uses the outline '%s'" % OUTLINE if worst == OUTLINE else "'%s' is %.2f from the %s in luma, at most %.2f may be" % [worst, worst_by, where, DECOR_BUDGET]
	return ["%s [A6] %s %s. Fix: %s" % [sprite, ART_RULES.A6.msg, why, ART_RULES.A6.fix]]


## A7: the most used colour of an actor, outline aside, against each ground colour.
static func body_problems(sprite: String, grid: Array, tier: Dictionary, ground_colours: Dictionary, palette: Dictionary = Sprites.PALETTE) -> Array:
	var count := {}
	for row in grid:
		for key in row:
			if not key in [".", "_", OUTLINE]:
				count[key] = count.get(key, 0) + 1
	var body := ""
	for key in count:
		if body == "" or count[key] > count[body]:
			body = key
	if body == "":
		return []
	var out := []
	for where in ground_colours:
		var by := absf(luma(_colour(body, tier, palette)) - luma(ground_colours[where]))
		if by < ACTOR_SEPARATION:
			out.append("%s [A7] %s Its body '%s' is %.2f from the %s in luma, at least %.2f must be. Fix: %s" % [sprite,
				ART_RULES.A7.msg, body, by, where, ACTOR_SEPARATION, ART_RULES.A7.fix])
	return out


## A10 for one tier's picture: its grid, the colour map it is painted with and the ramp of its tier
## (Sprites.TIER_RAMPS). Its body (the most used colour, as A7 counts it) is one of the ramp's body steps; TIER_SHARE
## of its coloured pixels (the outline and unpainted white aside) are the ramp's; and where the ramp marks the tier
## by its eyes (it has a glint), some pixel is the eyes' colour.
static func tier_problems(sprite: String, grid: Array, colours: Dictionary, ramp: Dictionary, palette: Dictionary = Sprites.PALETTE) -> Array:
	var count := {}
	for row in grid:
		for key in row:
			if not key in [".", "_", OUTLINE] and (colours.has(key) or not Sprites.TIER_KEEP.has(key)):
				count[key] = count.get(key, 0) + 1
	var body := ""
	var total := 0
	var on_ramp := 0
	var eyes := 0
	for key in count:
		if body == "" or count[key] > count[body]:
			body = key
		total += count[key]
		var colour := _colour(key, colours, palette)
		if ramp.values().any(func(v): return Color(v).is_equal_approx(colour)):
			on_ramp += count[key]
		if Color(ramp.eye).is_equal_approx(colour):
			eyes += count[key]
	if body == "":
		return []
	var out := []
	var head := "%s [A10] %s" % [sprite, ART_RULES.A10.msg]
	if not Sprites.TIER_BODY.any(func(step): return Color(ramp[step]).is_equal_approx(_colour(body, colours, palette))):
		out.append("%s Its body '%s' is not the ramp's %s. Fix: %s" % [head, body, ", ".join(Sprites.TIER_BODY), ART_RULES.A10.fix])
	if float(on_ramp) / total < TIER_SHARE:
		out.append("%s Only %d%% of it is the ramp's colours, at least %d%% must be. Fix: %s" % [head, roundi(100.0 * on_ramp / total), roundi(100.0 * TIER_SHARE), ART_RULES.A10.fix])
	if ramp.has("glint") and eyes == 0:
		out.append("%s It has no pixel in the eyes' colour %s. Fix: %s" % [head, ramp.eye, ART_RULES.A10.fix])
	return out


## A10 for a tiered kind's own (tier 1) frame: its body colour is not a tier's, BASE_APART or more from every ramp's
## main and shade.
static func base_problems(sprite: String, grid: Array, ramps: Array, palette: Dictionary = Sprites.PALETTE) -> Array:
	var count := {}
	for row in grid:
		for key in row:
			if not key in [".", "_", OUTLINE]:
				count[key] = count.get(key, 0) + 1
	var body := ""
	for key in count:
		if body == "" or count[key] > count[body]:
			body = key
	var out := []
	for t in ramps.size():
		for step in ["main", "shade"]:
			var to := Color(ramps[t][step])
			var c: Color = palette[body]
			var apart := Vector3(c.r - to.r, c.g - to.g, c.b - to.b).length()
			if body != "" and apart < BASE_APART:
				out.append("%s [A10] %s Its own body '%s' is %.2f from tier %d's %s, at least %.2f must be. Fix: %s" % [sprite, ART_RULES.A10.msg, body, apart, t + 2, step, BASE_APART, ART_RULES.A10.fix])
	return out


## A5, A6, A7 and A10 over the game's sprites.
static func art() -> Array:
	var out := []
	var ground_colours := grounds()
	for sprite in actors():
		if not Sprites.names().has(sprite.get_slice("~", 0)):
			continue # not drawn: A2 says so
		var grid := Sprites.rows(sprite)
		out.append_array(outline_problems(sprite, grid))
		out.append_array(body_problems(sprite, grid, Sprites.tier_colours(sprite), ground_colours))
	for sprite in outlined():
		out.append_array(outline_problems(sprite, Sprites.rows(sprite)))
		if sprite.begins_with(ICON):
			out.append_array(icon_problems(sprite, Sprites.rows(sprite)))
	for kind in Sprites.TIERS:
		for frame in Sprites.TIER_FRAMES:
			var grid := Sprites.rows(frame % kind)
			out.append_array(base_problems(frame % kind, grid, Sprites.TIER_RAMPS))
			for t in Sprites.TIERS[kind].size():
				out.append_array(tier_problems(Sprites.tiered(frame % kind, t + 2), grid, Sprites.TIERS[kind][t], Sprites.TIER_RAMPS[t]))
	for id in Painter.LOOKS:
		var look: Dictionary = Painter.LOOKS[id]
		for s in look.scenery:
			out.append_array(decor_problems(s[0], Sprites.rows(s[0]), look.ground, "%s ground" % id))
		out.append_array(decor_problems("%s clearing" % id, [look.dirt], look.ground, "%s ground" % id))
	out.append_array(decor_problems("forest grove", [TerrainPainter.GROVE], Painter.LOOKS.forest.ground, "forest ground"))
	out.append_array(decor_problems("heart road", [TerrainPainter.ROAD], Painter.LOOKS.heart.ground, "heart ground"))
	out.append_array(TerrainPainter.Tiles.problems())
	var lying := obstacles()
	for id in lying:
		for look in lying[id]:
			for sample in [Rect2(0.0, 0.0, 40.0, 12.0), Rect2(0.0, 0.0, 12.0, 40.0)]: # the ones drawn to their size, at a typical one, lying and standing
				out.append_array(obstacle_problems(look, TerrainPainter.piece(look, sample), Painter.LOOKS[id].ground, "%s ground" % id))
	return out


## The art rules check themselves (G4) on their planted grids, in TEST_PALETTE on TEST_GROUND.
static func art_selftest() -> Array:
	var fails := []
	var ground := TEST_GROUND
	var ground_colours := { "test ground": ground }
	if outline_problems("bad", ART_RULES.A5.bad).is_empty():
		fails.append("[A5] missed an actor outlined in another colour")
	if not outline_problems("good", ART_RULES.A5.good).is_empty():
		fails.append("[A5] flagged an outlined actor")
	if icon_problems("bad", ART_RULES.A5.icon_bad).is_empty():
		fails.append("[A5] missed an icon of another size")
	if not icon_problems("good", ART_RULES.A5.icon_good).is_empty() or not outline_problems("good", ART_RULES.A5.icon_good).is_empty():
		fails.append("[A5] flagged an outlined icon of the one size")
	for bad in ART_RULES.A6.bad:
		if decor_problems("bad", bad, ground, "test ground", TEST_PALETTE).is_empty():
			fails.append("[A6] missed a loud thing on the ground: %s" % [bad])
	if not decor_problems("good", ART_RULES.A6.good, ground, "test ground", TEST_PALETTE).is_empty():
		fails.append("[A6] flagged a quiet thing on the ground")
	if body_problems("bad", ART_RULES.A7.bad, {}, ground_colours, TEST_PALETTE).is_empty():
		fails.append("[A7] missed an actor as bright as its ground")
	if not body_problems("good", ART_RULES.A7.good, {}, ground_colours, TEST_PALETTE).is_empty():
		fails.append("[A7] flagged an actor that stands out from its ground")
	for bad in ART_RULES.A9.bad:
		if obstacle_problems("bad", _grid_image(bad, TEST_PALETTE), ground, "test ground", TEST_PALETTE.k).is_empty():
			fails.append("[A9] missed an obstacle that reads as ground or as an actor: %s" % [bad])
	if not obstacle_problems("good", _grid_image(ART_RULES.A9.good, TEST_PALETTE), ground, "test ground", TEST_PALETTE.k).is_empty():
		fails.append("[A9] flagged an obstacle that stands out from its ground")
	var rule: Dictionary = ART_RULES.A10
	for bad in rule.bad:
		if tier_problems("bad", rule.grid, bad[0], Sprites.TIER_RAMPS[bad[1]], TEST_PALETTE).is_empty():
			fails.append("[A10] missed a tier that is not its ramp: %s" % [bad])
	for good in rule.good:
		if not tier_problems("good", rule.grid, good[0], Sprites.TIER_RAMPS[good[1]], TEST_PALETTE).is_empty():
			fails.append("[A10] flagged a tier in its ramp: %s" % [good])
	if base_problems("bad", rule.grid, Sprites.TIER_RAMPS, rule.bad_base.merged(TEST_PALETTE)).is_empty():
		fails.append("[A10] missed a kind whose own body is tier 3's red")
	if not base_problems("good", rule.grid, Sprites.TIER_RAMPS, rule.good_base.merged(TEST_PALETTE)).is_empty():
		fails.append("[A10] flagged a kind whose own body is no tier's colour")
	return fails
