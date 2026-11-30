## How the things the rules name look: each enemy kind and each upgrade. The rules know nothing of this.
## By convention an enemy kind is drawn as the sprites <kind>_a and <kind>_b and an upgrade as icon_<id>, so a new
## row in Config needs only its grids in sprites.gd. ./verify checks they are there (A2), because a missing one
## would otherwise fail only when that enemy or upgrade first shows up in a game.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")

const ICON := "icon_%s"
const FRAMES := ["%s_a", "%s_b"]

## What an enemy looks like unless its row below says otherwise. steps: simulation steps per frame. anchor: the
## pixel of the sprite that sits on its position. shadow, shadow_at: the shadow sprite and where its top-left goes.
## flies: painted above everything that stands, bobbing. turns: mirrored when it heads left. bits: PALETTE keys of
## the pixels that fly off it when it is hit. glow: a sprite painted over it that the night does not dim.
## dark_glow: the same, painted only while it is outside the torch's light, with a streak behind it (a kind with
## dark_speed_mult in its row, so you see where it is faster). in_dark: [PALETTE key, PALETTE key]: the pixels of its
## own sprite drawn with the first key (its eyes) show in the second colour while it is outside the light, where the
## night is too dark to see the rest of it. A kind with a glow or a dark_glow needs none. death: how it bursts when
## it is killed (src/art/effects.gd's DEATHS): "chunks" of it flying and bouncing, "goo" thrown up and splatting on
## the ground, or "smoke" curling up into wisps.
const DEFAULT := {
	"steps": 12, "anchor": Vector2(8.0, 10.0), "shadow": "shadow", "shadow_at": Vector2(-6.0, 1.0),
	"flies": false, "turns": false, "bits": ["W", "a", "A"], "glow": "", "dark_glow": "", "in_dark": [],
	"death": "chunks",
}
const DEATHS := ["chunks", "goo", "smoke"]
const ENEMIES := {
	"slime": { "steps": 14, "bits": ["h", "g", "G"], "in_dark": ["W", "h"], "death": "goo" },
	"bat": { "steps": 5, "anchor": Vector2(8.0, 11.0), "shadow": "shadow_small", "shadow_at": Vector2(-4.0, 4.0), "flies": true, "bits": ["p", "P", "q"], "dark_glow": "bat_eyes" },
	"shade": { "steps": 14, "bits": ["7", "8", "l"], "glow": "shade_eyes", "death": "smoke" },
	"big_slime": { "steps": 18, "anchor": Vector2(12.0, 13.0), "shadow": "shadow_big", "shadow_at": Vector2(-10.0, 2.0), "bits": ["h", "G", "j"], "in_dark": ["W", "h"], "death": "goo" },
	"thief": { "steps": 6, "turns": true, "bits": ["o", "@", "n"], "in_dark": ["W", "y"] },
	"boar": { "steps": 7, "turns": true, "bits": ["%", "&", "S"], "in_dark": ["i", "i"] },
	"moth": { "steps": 4, "anchor": Vector2(8.0, 9.0), "shadow": "shadow_small", "shadow_at": Vector2(-4.0, 5.0), "flies": true, "bits": ["w", "c", "d"], "in_dark": ["w", "f"], "death": "smoke" },
	"spitter": { "steps": 16, "bits": ["C", "D", "y"], "in_dark": ["e", "e"] },
	"drummer": { "steps": 15, "anchor": Vector2(8.0, 11.0), "bits": ["C", "O", "w"], "in_dark": ["w", "y"] },
	"boar_chief": { "steps": 7, "turns": true, "anchor": Vector2(12.0, 12.0), "shadow": "shadow_big", "shadow_at": Vector2(-10.0, 4.0), "bits": ["%", "&", "W"], "in_dark": ["i", "i"] },
	"poison_slime": { "steps": 16, "bits": ["p", "P", "g"], "in_dark": ["W", "g"], "death": "goo" },
	"slime_king": { "steps": 20, "anchor": Vector2(16.0, 17.0), "shadow": "shadow_huge", "shadow_at": Vector2(-14.0, 5.0), "bits": ["h", "g", "Y"], "in_dark": ["W", "h"], "death": "goo" },
	"shade_lord": { "steps": 16, "anchor": Vector2(12.0, 14.0), "shadow": "shadow_big", "shadow_at": Vector2(-10.0, 6.0), "bits": ["7", "8", "Y"], "glow": "shade_lord_eyes", "death": "smoke" },
	"shade_decoy": { "steps": 16, "anchor": Vector2(12.0, 14.0), "shadow": "shadow_big", "shadow_at": Vector2(-10.0, 6.0), "bits": ["7", "8", "9"], "glow": "shade_decoy_eyes", "death": "smoke" },
	"archer": { "steps": 14, "bits": ["w", "d", "c"], "in_dark": ["i", "i"], "death": "chunks" },
	"shieldman": { "steps": 12, "bits": ["a", "A", "G"], "in_dark": ["e", "Y"], "death": "chunks" },
	"gargoyle": { "steps": 9, "bits": ["t", "T", "z"], "in_dark": ["e", "e"], "death": "chunks" },
	"leech": { "steps": 6, "anchor": Vector2(7.0, 11.0), "shadow": "shadow_small", "shadow_at": Vector2(-4.0, 3.0), "flies": true, "turns": true, "bits": ["Q", "V", "0"], "in_dark": ["Y", "Y"], "death": "goo" },
	"night_lord": { "steps": 18, "anchor": Vector2(20.0, 33.0), "shadow": "shadow_giant", "shadow_at": Vector2(-16.0, -1.0), "bits": ["8", "7", "x"], "glow": "night_lord_glow", "death": "smoke" },
}
## What a boss's decoys (its row's split) look like: a look above, drawn as <look>_a and <look>_b. The shade lord's
## have its shape under a plain hood, with dull eyes where its own burn blue: the real one has the crown and the blue eyes.
const DECOYS := { "shade_lord": "shade_decoy" }

## One line that says what a thing does, shown the first time it turns up in a game. One per enemy kind, and "berry".
## {who} in a line is the keeper being played (say()), never a name written out.
const HINTS := {
	"slime": "슬라임: 횃불에 붙어 불을 덮는다",
	"bat": "박쥐: {who}를 쫓아온다, 빛 밖에서는 더 빠르다",
	"thief": "도둑 비버: 장작을 물고 달아난다",
	"shade": "그림자: 횃불 빛 안에서만 벨 수 있다",
	"big_slime": "큰 슬라임: 죽으면 둘로 갈라진다",
	"boar": "멧돼지: 멈춰 붉은 띠가 깔리면 곧장 돌진한다, 띠 밖으로 비켜라. 돌진 뒤 어지러울 때 베라",
	"moth": "불나방: 불꽃에 뛰어들어 연료를 태워 없앤다. 횃불에 닿기 전에 베어라",
	"spitter": "독 두꺼비: 멀찍이 서서 몸을 부풀리고 점선을 따라 독을 뱉는다. 옆으로 비키거나 다가가 베어라",
	"drummer": "북 도깨비: 빛 가장자리에서 북을 쳐 둘레의 적을 빠르게 한다. 불을 떠나 먼저 베어라",
	"boar_chief": "멧돼지 대장: 긴 띠를 깔고 세 번 내리 돌진한다, 띠 밖으로 비켜라. 숨을 몰아쉴 때 베라",
	"poison_slime": "독 슬라임: {who}를 쫓는다. 맞거나 죽은 자리의 독 웅덩이를 밟으면 느려진다",
	"slime_king": "슬라임 왕: 가까이 가면 뛰어올라 덮친다, 빨간 원 밖으로 피하라",
	"shade_lord": "그림자 군주: 어둠 속을 돌다 횃불로 달려든다, 빛 안에 있을 때 베라. 왕관이 없고 눈이 흐린 분신은 가짜다",
	"archer": "해골 궁수: 물러나며 점선을 따라 화살을 쏜다. 멀면 횃불을 쏜다. 벽 뒤에 숨어라",
	"shieldman": "방패병: 앞의 칼과 도끼를 막는다(불씨는 넘는다). 옆·뒤로 돌거나 밀친 뒤 베라",
	"gargoyle": "돌 석상: {who}가 바라보면 멈추고, 등을 돌리면 횃불로 기어간다",
	"leech": "어둠 거머리: {who}에게 달라붙어 발을 무겁게 하고 곧 문다. 베어서 떼어 내라",
	"night_lord": "밤의 군주: 바닥에 표시된 곳을 피하라. 화로에 장작을 넣어 불을 밝히면 휘청인다",
	"berry": "열매: 다쳤을 때 밟으면 체력이 회복된다",
}

## The stronger tiers of each regular kind (Config.TIERS, coloured by TIERS in src/art/sprites.gd): their names,
## from tier 2, and what the first sighting of one says about it (TIER_HINTS, one per tier from 2). The names say
## the tier's colour, the same word on every kind: tier 2 is amber (주황), tier 3 red.
const TIER_NAMES := {
	"slime": ["주황 슬라임", "빨간 슬라임"],
	"bat": ["주황 박쥐", "붉은 박쥐"],
	"shade": ["주황 그림자", "붉은 그림자"],
	"big_slime": ["큰 주황 슬라임", "큰 빨간 슬라임"],
	"thief": ["주황 도둑 비버", "붉은 도둑 비버"],
	"boar": ["주황 멧돼지", "붉은 멧돼지"],
	"moth": ["주황 불나방", "붉은 불나방"],
	"spitter": ["주황 독 두꺼비", "붉은 독 두꺼비"],
	"drummer": ["주황 북 도깨비", "붉은 북 도깨비"],
	"poison_slime": ["주황 독 슬라임", "붉은 독 슬라임"],
	"archer": ["주황 해골 궁수", "붉은 해골 궁수"],
	"shieldman": ["주황 방패병", "붉은 방패병"],
	"gargoyle": ["주황 돌 석상", "붉은 돌 석상"],
	"leech": ["주황 거머리", "붉은 거머리"],
}
const TIER_HINTS := ["더 튼튼하고 빠르다", "훨씬 튼튼하고 빠르며, 칼에 덜 밀린다"]

## The two sides an upgrade can be on (its row's side in Config.UPGRADES), in the order the HUD, the pause screen
## and the end screen group them: the torch and its fire, then the keeper. Order within a group is the order taken.
const SIDES := ["torch", "keeper"]
const SIDE_NAMES := { "torch": "횃불의 힘", "keeper": "{who}의 힘" }

## How each character (Config.CHARACTERS) looks. sprite: the prefix of its pictures, each drawn as <sprite>_<down,
## up, side>_<a,b> walking, _lift_<a,b> with logs overhead, _atk while it attacks, and <sprite>_dead (CHARACTER_FRAMES).
## weapon: what it swings (WEAPONS), "" for none. cloak: the thorn cloak upgrade shows on it (its thorns_* fit
## the body). heavy: its swing's trail is drawn thick. button: the sprite on the touch attack button (src/touch.gd).
const CHARACTERS := {
	"knight": { "sprite": "keeper", "weapon": "sword", "cloak": true, "heavy": false, "button": "sword" },
	"woodcutter": { "sprite": "woodcutter", "weapon": "axe", "cloak": true, "heavy": true, "button": "axe" },
	"mage": { "sprite": "mage", "weapon": "", "cloak": true, "heavy": false, "button": "icon_wide_swing_mage" },
}
const CHARACTER_FRAMES := ["%s_down_a", "%s_down_b", "%s_up_a", "%s_up_b", "%s_side_a", "%s_side_b",
	"%s_down_lift_a", "%s_down_lift_b", "%s_up_lift_a", "%s_up_lift_b", "%s_side_lift_a", "%s_side_lift_b",
	"%s_down_atk", "%s_up_atk", "%s_side_atk", "%s_dead"]
## A weapon is drawn as its sprite and the variants the swing's upgrades show: <weapon>, _fire, _long, _long_fire.
## grip: the pixel of its sprite held in the fist.
## The equipment's weapons (Config.GEAR's look) too: smear, the swing's smear they leave (src/art/painter.gd's SMEAR,
## their own name when not given); head, pixels from an axe's end back to the middle of its head (an axe's chop);
## staff, a mage's: held upright at rest and pointed where it casts, never swung, drawn as its sprite alone.
const WEAPONS := {
	"sword": { "grip": Vector2(1.5, 2.5) },
	"axe": { "grip": Vector2(1.5, 3.5) },
	"spear": { "grip": Vector2(1.5, 2.5), "smear": "sword" },
	"rapier": { "grip": Vector2(1.5, 2.5), "smear": "sword" },
	"heavy_axe": { "grip": Vector2(1.5, 4.5), "smear": "axe", "head": 5.0 },
	"hatchet": { "grip": Vector2(1.5, 2.5), "smear": "axe", "head": 3.0 },
	"long_staff": { "grip": Vector2(4.5, 2.5), "staff": true },
	"cinder_rod": { "grip": Vector2(4.5, 2.5), "staff": true },
}
const WEAPON_FRAMES := ["%s", "%s_fire", "%s_long", "%s_long_fire"]

## The journey's map (src/journey.gd, drawn by src/ui.gd): each place's picture, node_<region id> for a region of
## Config.REGIONS; and the camp's (Config.CAMP) item icons, one per item.
const PLACES := { "camp": "node_camp", "endless": "node_endless" }
const PLACE := "node_%s"
const MAP_MARKS := ["lock", "flag", "shard", "icon_reroll"]
const CAMP_ICONS := { "vigor": "icon_sturdy", "kindling": "icon_big_logs", "haul": "icon_quick_hands", "reroll": "icon_reroll", "head_start": "icon_spark",
	"knight/sweep": "icon_spin", "knight/long_arm": "icon_long_blade", "knight/ward": "heart",
	"woodcutter/dry_wood": "icon_big_logs", "woodcutter/wide_chop": "icon_wide_swing", "woodcutter/ember_axe": "icon_fire_blade",
	"mage/big_splash": "icon_wide_swing_mage", "mage/far_ember": "icon_long_blade_mage", "mage/first_pierce": "icon_spin_mage",
	"stride": "icon_stride", "sweet_berry": "icon_sweet_berry", "near_wood": "icon_near_wood", "banked": "icon_banked",
	"gleaning": "icon_gleaning", "room": "icon_room", "second_wind": "icon_second_wind",
	"knight/vigil": "icon_vigil", "knight/bane": "icon_bane", "woodcutter/quick_chop": "icon_quick_chop",
	"woodcutter/log_guard": "icon_log_guard", "mage/hand_lamp": "icon_hand_lamp", "mage/flare": "icon_flare" }

static var _looks := {} # kind -> its finished look, made the first time it is asked for
static var _bits := {} # "kind~tier" -> bit_colours(), made once


static func enemy(kind: String) -> Dictionary:
	if not _looks.has(kind):
		var look: Dictionary = DEFAULT.duplicate()
		look.merge(ENEMIES.get(kind, {}), true)
		_looks[kind] = look
	return _looks[kind]


## What an enemy kind is called: the name its hint opens with.
static func kind_name(kind: String) -> String:
	return HINTS[kind].get_slice(":", 0)


## What a first sighting is of: an enemy kind at tier 1 (its HINTS line), or "<kind>~<tier>" for a stronger tier.
static func thing(kind: String, tier: int) -> String:
	return kind if tier <= 1 else "%s~%d" % [kind, tier]


## The line a first sighting shows ("name: what it does") to one playing who, or "" for a thing that has none.
static func hint(what: String, who: String = "knight") -> String:
	if not "~" in what:
		return say(HINTS.get(what, ""), who)
	var t := int(what.get_slice("~", 1)) - 2
	return "%s: %s" % [TIER_NAMES[what.get_slice("~", 0)][t], TIER_HINTS[t]]


## The colours of the pixels that fly off an enemy of this kind and tier when it is hit: its bits, in its tier's
## colours.
static func bit_colours(kind: String, tier: int) -> Array:
	var key := thing(kind, tier)
	if not _bits.has(key):
		var colours: Dictionary = Sprites.tier_colours(Sprites.tiered(FRAMES[0] % kind, tier))
		_bits[key] = enemy(kind).bits.map(func(b): return Color(colours[b]) if colours.has(b) else Sprites.PALETTE[b])
	return _bits[key]


## The icon of a camp item as the store names it (an id, or "<character>/<item>").
static func camp_icon(key: String) -> String:
	return CAMP_ICONS[key]


## The picture of a place on the journey's map: the camp, the endless night, or a region.
static func place(id: String) -> String:
	return PLACES.get(id, PLACE % id)


static func character(id: String) -> Dictionary:
	return CHARACTERS[id]


## The icon an upgrade shows for a character: icon_<id>_<character> where one is drawn (the mage's embers), else icon_<id>.
static func icon(upgrade: String, who: String = "knight") -> String:
	var own := "%s_%s" % [ICON % upgrade, who]
	return own if Sprites.SPRITES.has(own) else ICON % upgrade


## The name the HUD gives a side for a character: the torch's, or the character's own ("나무꾼의 힘").
static func side_name(side_id: String, who: String = "knight") -> String:
	return say(SIDE_NAMES[side_id], who)


## Korean particles that change with the word before them: [after a vowel, after a final consonant]. 로 is the odd
## one: a word ending in ㄹ takes 로 too (particle()).
const PARTICLES := [["를", "을"], ["가", "이"], ["는", "은"], ["와", "과"], ["로", "으로"]]
const WHO := "{who}"


## A line as one playing who reads it: {who} is that character's name (Config.CHARACTERS), and a particle written
## right after it (in its after-a-vowel form, PARTICLES) is put in the form that name takes: {who}를 reads 을 after
## 나무꾼, 를 after 불씨 술사.
static func say(line: String, who: String = "knight") -> String:
	var name: String = Config.CHARACTERS[who].name
	for pair in PARTICLES:
		line = line.replace(WHO + pair[0], name + particle(name, pair[0]))
	return line.replace(WHO, name)


## The particle (given in its after-a-vowel form, one of PARTICLES) that goes after word: 을, 이, 은, 과, 으로 after
## a final consonant, 를, 가, 는, 와, 로 after a vowel (and 로 after ㄹ as well). A word that does not end in a
## Korean syllable is read as ending in a vowel.
static func particle(word: String, vowel_form: String) -> String:
	var forms: Array = PARTICLES.filter(func(p): return p[0] == vowel_form)[0]
	var last := word.unicode_at(word.length() - 1) if word != "" else 0
	if last < 0xAC00 or last > 0xD7A3:
		return forms[0]
	var coda := (last - 0xAC00) % 28 # the final consonant: 0 none, 8 ㄹ
	return forms[1] if coda != 0 and not (coda == 8 and vowel_form == "로") else forms[0]


static func side(upgrade: String) -> String:
	return Config.UPGRADES[upgrade].side


## The sprite an enemy shows on this simulation step. offset keeps a crowd from moving in step.
static func frame(kind: String, steps: int, offset: int = 0) -> String:
	return FRAMES[frame_index(kind, steps, offset)] % kind


## Which of FRAMES that is.
static func frame_index(kind: String, steps: int, offset: int = 0) -> int:
	return (steps / enemy(kind).steps + offset) % 2


## Rule A2: messages for every sprite the rules' data asks for by name that is not drawn, for every enemy kind
## that has no hint, and for every enemy kind that would not show at all out in the dark.
static func problems() -> Array:
	var wanted := []
	var out := []
	for kind in Config.ENEMY_TYPES:
		if not HINTS.has(kind):
			out.append("Enemy kind '%s' has no hint. Fix: add a line for it to HINTS in src/art/looks.gd." % kind)
		var look := enemy(kind)
		wanted.append_array([FRAMES[0] % kind, FRAMES[1] % kind, look.shadow])
		for g in [look.glow, look.dark_glow]:
			if g != "":
				wanted.append(g)
		if Config.ENEMY_TYPES[kind].get("dark_speed_mult", 1.0) > 1.0 and look.dark_glow == "":
			out.append("Enemy kind '%s' is faster in the dark but does not show it. Fix: give it a dark_glow in ENEMIES in src/art/looks.gd." % kind)
		var frames := [FRAMES[0] % kind, FRAMES[1] % kind]
		if Sprites.missing(frames).is_empty():
			out.append_array(dark_problems(kind, look, frames.map(func(f): return Sprites.rows(f))))
		out.append_array(tier_problems(kind, Config.ENEMY_TYPES[kind].get("boss", false), Sprites.TIERS.get(kind, []), TIER_NAMES.get(kind, []), Config.TIERS.size()))
		out.append_array(death_problems(kind, look))
	for kind in Config.ENEMY_TYPES:
		if Config.ENEMY_TYPES[kind].has("split") and not DECOYS.has(kind):
			out.append("Boss '%s' splits off decoys but they have no look. Fix: add it to DECOYS in src/art/looks.gd (and draw that look's _a and _b in src/art/sprites.gd)." % kind)
	for kind in DECOYS:
		wanted.append_array([FRAMES[0] % DECOYS[kind], FRAMES[1] % DECOYS[kind]])
		if enemy(DECOYS[kind]).glow != "":
			wanted.append(enemy(DECOYS[kind]).glow)
	for id in Config.UPGRADES:
		wanted.append(ICON % id)
	out.append_array(character_problems(Config.CHARACTERS.keys(), CHARACTERS))
	for id in CHARACTERS:
		if CHARACTERS[id].has("sprite"):
			for f in CHARACTER_FRAMES:
				wanted.append(f % CHARACTERS[id].sprite)
			wanted.append(CHARACTERS[id].get("button", "sword"))
			var weapon: String = CHARACTERS[id].get("weapon", "")
			if weapon != "":
				for f in WEAPON_FRAMES:
					wanted.append(f % weapon)
	for id in Config.UPGRADES:
		if not SIDES.has(Config.UPGRADES[id].get("side", "")):
			out.append("Upgrade '%s' has no side the screen knows. Fix: give its row in Config.UPGRADES a side, one of %s." % [id, SIDES])
	for id in Config.FILLERS:
		wanted.append(ICON % id)
	for id in Config.REGIONS:
		wanted.append(place(id))
	for id in PLACES:
		wanted.append(PLACES[id])
	wanted.append_array(MAP_MARKS)
	var camp_keys: Array = Config.CAMP.keys()
	for who in Config.CAMP_CHARACTERS:
		for item in Config.CAMP_CHARACTERS[who]:
			camp_keys.append(who + "/" + item)
	for id in camp_keys:
		if not CAMP_ICONS.has(id):
			out.append("Camp item '%s' has no icon. Fix: add it to CAMP_ICONS in src/art/looks.gd." % id)
		else:
			wanted.append(CAMP_ICONS[id])
	for id in Config.CAMP: # the camp says which region an item waits for by its name (src/ui.gd)
		if Config.CAMP[id].has("after") and not Config.REGIONS.has(Config.CAMP[id].after):
			out.append("Camp item '%s' waits for region '%s', which is not in Config.REGIONS. Fix: name a region there, or take its after out." % [id, Config.CAMP[id].after])
	out.append_array(gear_problems(Config.GEAR))
	for id in Config.GEAR:
		wanted.append(ICON % id)
		var weapon: String = Config.GEAR[id].get("look", "")
		if weapon != "" and WEAPONS.has(weapon):
			for f in ["%s"] if WEAPONS[weapon].get("staff", false) else WEAPON_FRAMES:
				wanted.append(f % weapon)
	for slot in Config.GEAR_SLOTS:
		if slot != "weapon":
			wanted.append(ICON % ("gear_none_" + slot))
	wanted.append("chest")
	return out + Sprites.missing(wanted)


## What is wrong with how an enemy kind dies on screen: its death is one Effects knows how to burst (DEATHS).
static func death_problems(kind: String, look: Dictionary) -> Array:
	if DEATHS.has(look.get("death", "")):
		return []
	return ["Enemy kind '%s' dies as '%s', which is no death the effects know. Fix: give it one of %s in ENEMIES in src/art/looks.gd." % [kind, look.get("death", ""), DEATHS]]


## What is wrong with the characters' looks: every character in the rules (ids) has one, with a sprite and a weapon
## that WEAPONS knows (or none), and no look is for a character the rules do not have.
static func character_problems(ids: Array, looks: Dictionary) -> Array:
	var out := []
	for id in ids:
		if not looks.has(id):
			out.append("Character '%s' has no look. Fix: add it to CHARACTERS in src/art/looks.gd (and draw its frames in src/art/sprites.gd)." % id)
			continue
		for key in ["sprite", "weapon", "cloak", "heavy", "button"]:
			if not looks[id].has(key):
				out.append("Character '%s' has no %s in its look. Fix: add it to CHARACTERS in src/art/looks.gd." % [id, key])
		if looks[id].get("weapon", "") != "" and not WEAPONS.has(looks[id].weapon):
			out.append("Character '%s' swings '%s', which WEAPONS does not know. Fix: add it (and its grip) to WEAPONS in src/art/looks.gd." % [id, looks[id].weapon])
	for id in looks:
		if not ids.has(id):
			out.append("CHARACTERS in src/art/looks.gd has '%s', which is not a character. Fix: remove it, or add it to Config.CHARACTERS." % id)
	return out


## What is wrong with how one enemy kind shows outside the light, given the grids of its frames: the night is nearly
## black there, so it needs a glow, a dark_glow, or in_dark pixels that are on every frame.
static func dark_problems(kind: String, look: Dictionary, frames: Array) -> Array:
	if look.glow != "" or look.dark_glow != "":
		return []
	if look.in_dark.size() != 2:
		return ["Enemy kind '%s' cannot be seen in the dark. Fix: give it in_dark (the PALETTE key of its eyes, then of the colour they glow), a glow or a dark_glow in ENEMIES in src/art/looks.gd." % kind]
	for grid in frames:
		if not grid.any(func(row): return look.in_dark[0] in row):
			return ["Enemy kind '%s' has a frame with no '%s' pixel, so it vanishes in the dark on that frame. Fix: draw its eyes with that key on both frames, or change in_dark in src/art/looks.gd." % [kind, look.in_dark[0]]]
	return []


## What is wrong with one kind's tiers: a regular kind needs a colour map (src/art/sprites.gd TIERS) and a name for
## each of the want tiers above the first, and a boss (always tier 1) has none.
static func tier_problems(kind: String, boss: bool, maps: Array, names: Array, want: int) -> Array:
	if boss:
		if not maps.is_empty() or not names.is_empty():
			return ["Boss '%s' has tiers, but a boss always comes at tier 1. Fix: remove it from TIERS in src/art/sprites.gd and TIER_NAMES in src/art/looks.gd." % kind]
		return []
	var out := []
	if maps.size() != want:
		out.append("Enemy kind '%s' has %d tier colour maps, Config.TIERS has %d tiers above the first. Fix: give it one map per tier in TIERS in src/art/sprites.gd." % [kind, maps.size(), want])
	if names.size() != want:
		out.append("Enemy kind '%s' has %d tier names, Config.TIERS has %d tiers above the first. Fix: give it one name per tier in TIER_NAMES in src/art/looks.gd." % [kind, names.size(), want])
	if TIER_HINTS.size() != want:
		out.append("TIER_HINTS has %d lines, Config.TIERS has %d tiers above the first. Fix: one line per tier in src/art/looks.gd." % [TIER_HINTS.size(), want])
	return out


## A2's dark rule checks itself (G4).
static func selftest() -> Array:
	var fails := []
	var blind: Dictionary = DEFAULT.duplicate()
	var eyed: Dictionary = DEFAULT.duplicate()
	eyed.in_dark = ["W", "h"]
	if dark_problems("x", blind, [["kW"]]).is_empty():
		fails.append("[A2] missed an enemy with nothing to show in the dark")
	if dark_problems("x", eyed, [["kW"], ["kk"]]).is_empty():
		fails.append("[A2] missed a frame without its in_dark pixels")
	if not dark_problems("x", eyed, [["kW"], ["Wk"]]).is_empty():
		fails.append("[A2] flagged an enemy whose eyes show on both frames")
	var maps := [{}, {}]
	maps.resize(TIER_HINTS.size())
	var names := maps.map(func(_m): return "x")
	if tier_problems("x", false, maps.slice(1), names, maps.size()).is_empty():
		fails.append("[A2] missed a regular kind short of a tier's colours")
	if tier_problems("x", true, maps, names, maps.size()).is_empty():
		fails.append("[A2] missed a boss with tiers")
	if not tier_problems("x", false, maps, names, maps.size()).is_empty():
		fails.append("[A2] flagged a regular kind with every tier coloured and named")
	var look := { "sprite": "x", "weapon": "", "cloak": false, "heavy": false, "button": "x" }
	if character_problems(["a", "b"], { "a": look }).is_empty():
		fails.append("[A2] missed a character with no look")
	if character_problems(["a"], { "a": { "sprite": "x", "weapon": "spoon", "cloak": false, "heavy": false, "button": "x" } }).is_empty():
		fails.append("[A2] missed a character swinging a weapon nobody drew")
	if not character_problems(["a"], { "a": look }).is_empty():
		fails.append("[A2] flagged a character with a full look")
	var melts: Dictionary = DEFAULT.duplicate()
	melts.death = "melt"
	if death_problems("x", melts).is_empty():
		fails.append("[A2] missed an enemy dying in a way the effects do not know")
	if not death_problems("x", DEFAULT).is_empty():
		fails.append("[A2] flagged an enemy dying in chunks")
	var good := { "x": { "name": "x", "slot": "clothes", "rarity": 1, "up": "x %s", "values": [1, 2, 3, 4, 5, 6], "shown": [1, 2, 3, 4, 5, 6], "down": "x", "special": "x" } }
	var bad := good.duplicate(true)
	bad.x.region = "nowhere"
	bad.x.shown = [1]
	if not gear_problems(good).is_empty():
		fails.append("[A2] flagged a well-formed gear row: %s" % [gear_problems(good)])
	if gear_problems(bad).size() < 2:
		fails.append("[A2] missed a gear row naming no region and short of a level's words")
	return fails


## What is wrong with the equipment's rows (Config.GEAR) that the screen and the chests read: a slot the screen
## knows, a weapon for a character there is (and a look WEAPONS knows), a rarity with a name, a region there is, and
## for an item that rises, a value and a number to show for every level from +0 to the most.
static func gear_problems(gear: Dictionary) -> Array:
	var out := []
	var levels: int = Config.GEAR_RAISE.most + 1
	for id in gear:
		var row: Dictionary = gear[id]
		if not Config.GEAR_SLOTS.has(row.get("slot", "")):
			out.append("Gear '%s' has no slot the screen knows. Fix: give it one of %s." % [id, Config.GEAR_SLOTS.keys()])
		if row.get("slot", "") == "weapon" and not Config.CHARACTERS.has(row.get("who", "")):
			out.append("Gear weapon '%s' is no character's. Fix: give it a who from Config.CHARACTERS." % id)
		if row.get("look", "") != "" and not WEAPONS.has(row.look):
			out.append("Gear '%s' is drawn as '%s', which WEAPONS does not know. Fix: add it (its grip) to WEAPONS in src/art/looks.gd." % [id, row.look])
		if int(row.get("rarity", 0)) < 1 or int(row.get("rarity", 0)) >= Config.GEAR_RARITY.size():
			out.append("Gear '%s' has a rarity with no name. Fix: one of 1 to %d (Config.GEAR_RARITY)." % [id, Config.GEAR_RARITY.size() - 1])
		if row.get("region", "") != "" and not Config.REGIONS.has(row.region):
			out.append("Gear '%s' is the region '%s''s, which is not in Config.REGIONS. Fix: name a region, or take its region out." % [id, row.region])
		if not row.get("starter", false) and (row.get("values", []).size() != levels or row.get("shown", []).size() != levels):
			out.append("Gear '%s' does not have a value and a number to show for each of its %d levels. Fix: its values and shown in Config.GEAR." % [id, levels])
	return out
