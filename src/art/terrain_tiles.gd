## The obstacles that are laid to a size (a ridge of rocks, a water channel, a broken wall, a fissure), as hand-drawn
## pieces:
## character grids in Sprites.PALETTE, like every sprite. Each kind is drawn twice, standing (v: longer down than
## across) and lying (h), because the light falls from the top either way (A8) and a piece turned on its side would
## be lit from the side. A set is an end piece (from: the top, or the left), middles that follow one another in turn
## down or along the obstacle, and the other end (to); strip() lays them into exactly the obstacle's rect, so what is
## drawn is what blocks. A set is drawn at one thickness; where an obstacle is thinner or thicker, the row (h) or
## column (v) at grow is left out with its neighbours, or repeated.
## Obstacles sit between the ground and the actors (A9): no outline, lit tops and dark feet, a shadow row inside the
## rect. src/art/terrain_painter.gd asks for them once a run.
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")

const SETS := {
	# A ridge: boulders heaped one over the next, each with its lit top, its body, its foot and the dark crack where
	# the next one starts; a little moss on two of them.
	"ridge": {
		"v": { "grow": 7,
			"from": [
				"....tttttt....",
				"..ttttttttt...",
				".tttTtttttTtt.",
				"tttTTTttttTTtt",
				"tTTTTTTTtTTTTT",
				"TTTzTTTTTTTTzT",
			],
			"mids": [[
				"TTTTTTzTTTTTTz",
				"zTTTTTTTTzTTzz",
				"zzzTTTzzzzzzzK",
				".zzzzzKKttttt.",
				"..KKKKttttttTt",
				".tttttttTtttTT",
				"tttvTttTTTTTTT",
				"ttTTTTTTTTzTTT",
				"tTTTzTTTTTTTTz",
				"TTTTTTTTzTTTzz",
			], [
				"zTTTzzTTTTTzzz",
				"zzzzzKzzzzzzK.",
				".KKKtttKKKKK..",
				".tttttttttt...",
				"tttTtttvvtTtt.",
				"ttTTTTtttTTTtt",
				"tTTTTTTTTTTTTT",
				"TTzTTTTTTzTTTT",
				"TTTTTTzTTTTTTz",
			]],
			"to": [
				"TTTTzTTTTTTTzz",
				"zTTTTTTTTTTzzz",
				"zzzTTTzzTzzzzK",
				".zzzzzzzzzzzK.",
				"..KzzzzzzzKK..",
				"..__________..",
			],
		},
		"h": { "grow": 5,
			"from": [
				".....",
				"...tt",
				"..ttt",
				".ttTT",
				"ttTTT",
				"tTTTT",
				"TTTzT",
				"zTTTT",
				"zzTTz",
				".zzzz",
				"..Kzz",
				"..___",
			],
			"mids": [[
				"..tttt......",
				".tttttt.ttt.",
				"tttTttttttTt",
				"ttTTTtttTTTt",
				"tTTTTTTTTTTT",
				"TTTzTTTTTTzT",
				"TTTTTTzTTTTT",
				"zTTTTTTTTTTz",
				"zzTTTzzTTTzz",
				".zzzzzzzzzzK",
				".KzzzzKKzzK.",
				".__________.",
			], [
				"....ttt...",
				"..tttttt..",
				".ttvvttTt.",
				"tttTTtTTtt",
				"tTTTTTTTTt",
				"TTTTTzTTTT",
				"TzTTTTTTTT",
				"zTTTTTTTzT",
				"zzzTTTTzzz",
				"Kzzzzzzzz.",
				".KKzzzzKK.",
				".________.",
			]],
			"to": [
				".....",
				"tt...",
				"ttt..",
				"TTtt.",
				"TTTtt",
				"TTTTT",
				"TzTTT",
				"TTTTz",
				"zTTzz",
				"zzzz.",
				"zzK..",
				"___..",
			],
		},
	},
	# A water channel: reeds and a lip of mud along each bank, the water dark where it meets them; under the bank it
	# runs out from (the top, where the light comes from) a line of shade, along the far one a glint; ripples in short
	# dashes, and a lily where the reeds lean in.
	"water": {
		"v": { "grow": 12,
			"from": [
				".HJHJ.HJHJH.JHJHJ.HJHJHJH.",
				"HJHJHJHJHJHJHJHJHJHJHJHJHJ",
				"JH++++++++++++++++++++++HJ",
				"HJ+99999999999999999999+JH",
				"JH+9999EE99999EEE99999E+HJ",
				"HJ+9EEEEEEEEEEEEEEEEEE9+JH",
			],
			"mids": [[
				"HJ+9EEEEEEEEEEEEEEEEEE9+JH",
				"JJ+9EEEEDDDEEEEEEEEEEE9+HJ",
				"HH+9EEEEEEEEEEEEEDDEEE9++J",
				"JH+9EEEEEEEEEEEEEEEEEE9+JH",
				"HJ+9EEDDEEEEE~~EEEEEEE9+HH",
				"J++9EEEEEEEEEEEEEEEEEE9+JJ",
				"HJ+9EEEEEEEEEDDDEEEEEE9+HJ",
				"JH+9EEEEEEEEEEEEEEEEDE9++H",
			], [
				"HJ+9EEEEEEEEEEEEEEEEEE9+JH",
				"JH+9EEEEEEEEEEEDDDEEEE9+HJ",
				"HJ+9EEEDDEEEEEEEEEEEEE9++J",
				"JJ+9EEEEEEEEEEEEEEEEEE9+JH",
				"HH+9EEEEEEEEEE~EEEEEEE9+HJ",
				"JH+9EEEEEEEEEEEEEEEDEE9++J",
				"HJ+9EDDDEEEEEEEEEEEEEE9+HH",
				"J++9EEEEEEEEEEEDDEEEEE9+JH",
			], [
				"HJ+9EEEEEEEEEEEEEEEEEE9+JH",
				"JHB9EEEEEEEEEEEDDEEEEE9+HJ",
				"HJHB9EEEEEEEEEEEEEEEEE9++J",
				"JHJHH9EEEEjGjEEEEEEEEE9+JH",
				"HJ+9J9EEEjGG0jEEEEEDDE9+HJ",
				"J++99EEEEEjjEEEEEEEEEE9+JJ",
				"HJ+9EEDDDEEEEEEEE~EEEE9+HH",
				"JH+9EEEEEEEEEEEEEEEEEE9++J",
			]],
			"to": [
				"JH+9EEEEEEEEEEEEEEEEEE9+HJ",
				"HJ+9EE~~~EEEEE~~EEE~EE9+JH",
				"JH+9~~EEEE~~~EEEE~~EEE9+HJ",
				"HJ++++++++++++++++++++++JH",
				"JHJHJHJHJHJHJHJHJHJHJHJHJH",
				".JHJH.HJHJ.JHJHJH.HJHJ.HJ.",
			],
		},
		"h": { "grow": 8,
			"from": [
				"....",
				".HJH",
				"HJ++",
				"JH+9",
				"HJ+9",
				"JH+9",
				"HJ+9",
				"JH+9",
				"HJ+9",
				"JH+9",
				"HJ++",
				".JHJ",
			],
			"mids": [[
				"HJ.HJH.J",
				"JHJHJHJH",
				"++++++++",
				"99999999",
				"EEEEEEEE",
				"EEDDEEEE",
				"EEEEEEEE",
				"EEEEEDDE",
				"EEEEEEEE",
				"E~~EEEE~",
				"++++++++",
				"HJHJHJHJ",
			], [
				".HJH.HJH",
				"HJHJHJHJ",
				"++++++++",
				"99999999",
				"EEEEEEEE",
				"EEEEEDDD",
				"EEEEEEEE",
				"DDEEEEEE",
				"EEEEEEEE",
				"EEE~~EEE",
				"++++++++",
				"JHJHJHJH",
			], [
				".HJB.HJ.",
				"HJHJHJHJ",
				"++++++++",
				"99999999",
				"EEEEEEEE",
				"EEjGjEEE",
				"EjGG0jEE",
				"EEjjEEDD",
				"EEEEEEEE",
				"EEEEE~~E",
				"++++++++",
				"HJHJHJHJ",
			]],
			"to": [
				"....",
				"HJH.",
				"++JH",
				"9+HJ",
				"9+JH",
				"9+HJ",
				"9+JH",
				"9+HJ",
				"9+JH",
				"~+HJ",
				"++JH",
				"JHJ.",
			],
		},
	},
	# A broken wall. Lying: its top with the lit edge away from us and the joints of its blocks, then its near face
	# in shade, its foot and its shadow; a block gone from the top here and there, lichen in a crack, both ends
	# crumbled. Standing: its top all the way down, each block's far edge lit, and its near face at the bottom end.
	"rubble": {
		"h": { "grow": 2,
			"from": [
				"......",
				"...ttt",
				"..tTTT",
				".tTTzT",
				".zzzzz",
				"..zzzK",
				"z..zzz",
				"..KKKK",
				"_._.__",
			],
			"mids": [[
				"ttttttt.",
				"TTTTTTzT",
				"TTTTTTzT",
				"TTzTTTTT",
				"zzzzzzzz",
				"zzzKzzzz",
				"zzzKzzzz",
				"KKKKKKKK",
				"________",
			], [
				".ttttttt",
				"TzTTTTTT",
				"TzTTTTTT",
				"TTTTTzTT",
				"zzzzzzzz",
				"zzzzzzKz",
				"zKzzzzzz",
				"KKKKKKKK",
				"________",
			], [
				"tt...ttt",
				"TTt.tTTT",
				"TTTtTTzT",
				"TzTTTTTT",
				"zzzzzzzz",
				"zzKzzHzz",
				"zzKzzzzz",
				"KKKKKKKK",
				"________",
			]],
			"to": [
				"......",
				"tt....",
				"TTTt..",
				"TzTTt.",
				"zzzzz.",
				"zzKzz.",
				"zzzz.z",
				"KKKK..",
				"___.__",
			],
		},
		"v": { "grow": 4,
			"from": [
				"..tt.....",
				".tTTt.tt.",
				"zTTTTtTTz",
				"zTTzTTTTz",
				"zzzzzzzzz",
			],
			"mids": [[
				"ztttttttz",
				"zTTTTTTTz",
				"zTTTzTTTz",
				"zTTTzTTTz",
				"zzzzzzzzz",
			], [
				"ztttttttz",
				"zTTTTTTTz",
				"zTzTTTTTz",
				"zTTTTTzTz",
				"zTTTTTTTz",
				"zzzzzzzzz",
			], [
				"ztttt.ttz",
				"zTTTTtTTz",
				"zTTzTTHTz",
				"zzzzzzzzz",
			]],
			"to": [
				"ztttttttz",
				"zTTTTTTTz",
				"zzzzzzzzz",
				"zzKzzzzKz",
				"zzKzzzzKz",
				"KKKKKKKKK",
				"_________",
			],
		},
	},
	# A fissure: a crack in the heart's ground with jagged lips, dark walls and, deep in it, a seam of fire that
	# wanders from side to side; both its ends close to a point.
	"fissure": {
		"h": { "grow": 4,
			"from": [
				".....",
				"..>>>",
				".>999",
				">9966",
				">966X",
				">96XX",
				".>966",
				"..>99",
				"...>>",
				".....",
			],
			"mids": [[
				">>.>>>>.>>>>",
				"99>999>99999",
				"999669999999",
				"96666X669966",
				"66XXXXX66666",
				"6XX666XXXX66",
				"966699966XX6",
				"999999996669",
				"9999>9999999",
				">>>>.>>>.>>>",
			], [
				">.>>>>>>.>",
				"9999>99999",
				"9999999669",
				"6699966XX6",
				"X6666XXXX6",
				"XXXXXX6666",
				"66XX666999",
				"9666699999",
				"99999>9999",
				">>.>>>>>.>",
			]],
			"to": [
				".....",
				">>>..",
				"999>.",
				"6699>",
				"X669>",
				"6669>",
				"699>.",
				"99>..",
				">>...",
				".....",
			],
		},
		"v": { "grow": 5,
			"from": [
				"....>>....",
				"...>99>...",
				"..>9669>..",
				".>96XX69>.",
				">996XX699>",
			],
			"mids": [[
				">9966X699>",
				".996XX699>",
				">996XX6999",
				">9966XX69>",
				">99966XX9.",
				">99996XX9>",
				"99996XX69>",
				">9966XX69>",
				">996XX6699",
				".96XX6699>",
				">96XX6999>",
				">996XX699>",
			], [
				">9966X699>",
				">99966X69>",
				">99966XX9>",
				".9996XX69>",
				">996XX6699",
				">96XX66999",
				">96X66999.",
				">966X6699>",
				">9966X699>",
			]],
			"to": [
				">9966X699>",
				".>96X669>.",
				"..>9669>..",
				"...>99>...",
				"....>>....",
			],
		},
	},
}

## What grows on a bog's rim and floats in it (src/art/painter.gd's bog_image): two tufts of reed and a lily. A
## bog is walked through, so these stay near its colours (A6's reason), unlike the channel's lily above.
const TUFTS := {
	"tuft_a": [
		".B..B.",
		".H.BH.",
		"HJHHJH",
		"JHJJHJ",
	],
	"tuft_b": [
		"B..B.",
		"H.HH.",
		"JHJHJ",
	],
	"lily": [
		".v4v.",
		"v44(v",
		".vvv.",
	],
}

static var _tiles := {} # "kind,v|h,part,across" -> a piece fitted to that thickness, as an Image


## The picture of a kind's obstacle, exactly size: its from piece, its middles in turn, its to piece. One too short
## for both ends has the start of the first and the end of the last.
static func strip(kind: String, size: Vector2i) -> Image:
	var upright := size.y > size.x
	var across := size.x if upright else size.y
	var along := size.y if upright else size.x
	var out := Image.create_empty(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	var from := tile(kind, upright, "from", across)
	var to := tile(kind, upright, "to", across)
	var head := mini(_length(from, upright), along if along >= _length(from, upright) + _length(to, upright) else (along + 1) / 2)
	var tail := mini(_length(to, upright), along - head)
	_lay(out, from, upright, 0, 0, head)
	_lay(out, to, upright, along - tail, _length(to, upright) - tail, tail)
	var at := head
	var n := 0
	while at < along - tail:
		var mid := tile(kind, upright, "mids/%d" % (n % SETS[kind]["v" if upright else "h"].mids.size()), across)
		var take := mini(_length(mid, upright), along - tail - at)
		_lay(out, mid, upright, at, 0, take)
		at += take
		n += 1
	return out


static func _length(img: Image, upright: bool) -> int:
	return img.get_height() if upright else img.get_width()


## Copies count rows (upright) or columns of piece, from its start-th, to out's at-th on.
static func _lay(out: Image, piece: Image, upright: bool, at: int, start: int, count: int) -> void:
	if count <= 0:
		return
	if upright:
		out.blit_rect(piece, Rect2i(0, start, piece.get_width(), count), Vector2i(0, at))
	else:
		out.blit_rect(piece, Rect2i(start, 0, count, piece.get_height()), Vector2i(at, 0))


## One piece of a kind's set (part: "from", "to" or "mids/<n>"), fitted to across pixels of thickness.
static func tile(kind: String, upright: bool, part: String, across: int) -> Image:
	var key := "%s,%s,%s,%d" % [kind, upright, part, across]
	if not _tiles.has(key):
		_tiles[key] = image(rows(kind, upright, part, across))
	return _tiles[key]


## The rows of a piece at a thickness: the grid as drawn, with the column (standing) or row (lying) at the set's
## grow left out with its neighbours, or repeated, until it is across thick.
static func rows(kind: String, upright: bool, part: String, across: int) -> Array:
	var set_: Dictionary = SETS[kind]["v" if upright else "h"]
	var grid: Array = set_.mids[int(part.get_slice("/", 1))] if part.begins_with("mids/") else set_[part]
	if upright:
		return grid.map(func(row): return "".join(_fit(row.split(""), across, set_.grow)))
	return _fit(grid, across, set_.grow)


## A list made n long: the entries from at on left out, or the one at at repeated.
static func _fit(list: Array, n: int, at: int) -> Array:
	var out := list.duplicate()
	while out.size() > n and out.size() > 1:
		out.remove_at(mini(at, out.size() - 1))
	while out.size() < n:
		out.insert(clampi(at, 0, out.size() - 1), out[clampi(at, 0, out.size() - 1)])
	return out


## A grid as an Image.
static func image(grid: Array) -> Image:
	var img := Image.create_empty(grid[0].length(), grid.size(), false, Image.FORMAT_RGBA8)
	for y in grid.size():
		for x in grid[y].length():
			img.set_pixel(x, y, Sprites.PALETTE[grid[y][x]])
	return img


## What is wrong with the sets: a ragged piece, a character that is not in PALETTE, pieces of one set that differ in
## thickness (A1's rule, for these grids).
static func problems() -> Array:
	var out := []
	var grids := {}
	for kind in SETS:
		for way in SETS[kind]:
			var set_: Dictionary = SETS[kind][way]
			var parts: Array = [set_.from, set_.to] + set_.mids
			var thick := -1
			for i in parts.size():
				grids["%s %s piece %d" % [kind, way, i]] = parts[i]
				var across: int = parts[i][0].length() if way == "v" else parts[i].size()
				if thick >= 0 and across != thick:
					out.append("terrain %s %s: piece %d is %d thick, the first is %d. Fix: draw every piece of a set at one thickness." % [kind, way, i, across, thick])
				thick = across
	for name in TUFTS:
		grids[name] = TUFTS[name]
	for name in grids:
		for row in grids[name]:
			if row.length() != grids[name][0].length():
				out.append("terrain %s: a row is %d wide, the first is %d. Fix: make every row the same width." % [name, row.length(), grids[name][0].length()])
			for c in row:
				if not Sprites.PALETTE.has(c):
					out.append("terrain %s: '%s' is not in PALETTE. Fix: use a PALETTE key." % [name, c])
	return out
