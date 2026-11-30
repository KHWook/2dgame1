## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once.
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(480.0, 270.0) # the screen, in game pixels; project.godot's viewport must match (R1 checks)
const FIELD := Rect2(8.0, 8.0, 464.0, 254.0) # where the player can walk: the view less the treetops at its edges

## The keeper, as the knight plays it; a character (CHARACTERS) changes some of these. A swing's blow lands from
## attack_hit_at to attack_hit_until seconds into it (while the painter shows its trail), on every enemy that is in it
## then (World.in_blow), each at most once per swing. attack: "swing" (a blow round the keeper), "chop" (a blow that
## lands in front of it, see chop) or "shoot" (an ember fired at attack_hit_at, see bolt). damage: what a blow does; push: how hard it knocks back (share of ENEMY.knock).
## carry: how many logs it can hold at once; carry_speed is its speed with one, carry_slow less for each more.
## log_bonus: fuel each log it brings adds besides TORCH.log_fuel.
const PLAYER := {
	"start": Vector2(240.0, 165.0), "speed": 80.0, "carry_speed": 58.0, "radius": 6.0, "hp": 5,
	"invuln": 1.2, "hurt_time": 0.25, "hurt_knock": 140.0,
	"attack_time": 0.28, "attack_hit_at": 0.1, "attack_hit_until": 0.18, "reach": 22.0, "arc": 0.3, "aim_slack": 10.0, "grab": 9.0,
	"dash_speed": 250.0, "dash_time": 0.14, # the dash upgrade: how fast and how long; you cannot be hurt during it
	"attack": "swing", "damage": 1, "push": 1.0, "carry": 1, "carry_slow": 0.0, "log_bonus": 0.0,
}

## Who keeps the torch: chosen at the start of a run, all three from the first. stats: what it changes in PLAYER (the
## knight changes nothing, so it plays exactly as the keeper always has). name, text, trait and bars are for the
## choosing screen (src/ui.gd): bars are 1 to 5 of 5 pips, after one for hp that is worked out from stats.
## bolt (attack "shoot"): the ember it fires toward World.aim(). It flies speed pixels a second for range pixels,
## hits what its radius touches (World.in_bolt), does damage, lit_bonus more to an enemy in the torch's light, pushes
## push of a blow's knockback and passes through pierce enemies before it stops (lit_pierce more in the light); spread: radians between the embers
## of a fan (the spin upgrade as the mage has it). splash: where an ember burns an enemy it bursts, and splash_damage
## burns every other enemy whose body comes within splash pixels of that enemy's middle (World.in_splash), pushed out
## by splash_push of a blow's knockback, so a crowd melts and does not just queue up for the next shot.
## chop (attack "chop"): the axe comes down on a round of radius pixels whose middle is ahead pixels in front of the
## keeper along its facing (World.in_chop); what is behind it or at its sides is not struck, however close. A spin
## (the spin upgrade) still goes all the way round at reach.
## Upgrade rows can read differently per character (UPGRADES' as).
const CHARACTERS := {
	"knight": {
		"name": "기사", "text": "칼을 든 횃불 지기. 무엇이든 고르게 해낸다", "trait": "약점 없음",
		"bars": [["힘", 2], ["거리", 2], ["장작", 2]],
		"stats": {},
	},
	"woodcutter": {
		"name": "나무꾼", "text": "느리지만 앞을 세게 내리찍는 도끼. 장작을 셋까지 들고, 하나에 연료 +5",
		"trait": "약점: 느린 도끼질",
		"bars": [["힘", 4], ["거리", 2], ["장작", 5]],
		"stats": { "attack": "chop", "attack_time": 0.38, "attack_hit_at": 0.13, "attack_hit_until": 0.2, "reach": 21.0,
			"chop": { "ahead": 19.0, "radius": 14.0 },
			"damage": 2, "push": 1.5, "carry": 3, "carry_speed": 70.0, "carry_slow": 6.0, "log_bonus": 5.0 },
	},
	"mage": {
		"name": "불씨 술사", "text": "겨눈 쪽으로 불씨를 쏜다. 빛 안의 적에게 피해 +1, 하나를 꿰뚫는다",
		"trait": "약점: 체력 3",
		"bars": [["힘", 2], ["거리", 5], ["장작", 1]],
		"stats": { "hp": 3, "attack": "shoot", "attack_time": 0.68, "attack_hit_at": 0.06, "attack_hit_until": 0.06,
			"carry_speed": 50.0,
			"bolt": { "speed": 200.0, "range": 100.0, "radius": 3.0, "damage": 1, "lit_bonus": 1, "push": 0.5, "pierce": 0, "lit_pierce": 1, "spread": 0.3,
				"splash": 16.0, "splash_damage": 1, "splash_push": 0.3 } },
	},
}

## How many directions the touch stick steers in (InputFrame.stick). The keys give eight; the stick's 64 are fine
## enough to feel like any direction, and whole numbers, so a touch run is as exact as a key run.
const STICK_DIRECTIONS := 64

## The spark upgrade: embers the torch shoots at an enemy in its light. They fly straight and burn the first enemy
## they touch.
const SPARK := { "speed": 170.0, "life": 1.2, "radius": 3.0, "damage": 1, "mouth": Vector2(0.0, -6.0) }

## The torch you keep alive until dawn. Fuel burns every second (how fast is in NIGHTS); a log adds fuel; slimes at
## the torch smother it. Light radius follows fuel: from light_min (almost out) to light_max (full).
const TORCH := {
	"pos": Vector2(240.0, 135.0), "max_fuel": 100.0, "start_fuel": 70.0, "log_fuel": 25.0,
	"smother": 8.0, "reach": 12.0, "light_min": 28.0, "light_max": 100.0,
}

## Logs appear on the ground away from the torch, a few at a time. On a night whose torch burns faster than pace
## (fuel per second, before upgrades), they come that much more often, so the wood keeps up with the fire.
const WOOD := { "first": 1.0, "every": 5.5, "max_on_ground": 3, "keep_away": 45.0, "pace": 2.8 }

## Berries appear now and then, far from the torch. Walking over one heals you if you are hurt.
const BERRY := { "first": 18.0, "every": 20.0, "max_on_ground": 1, "keep_away": 55.0, "heal": 1 }

const SPOT_TRIES := 12 # random spots tried when placing a log or a berry before giving up for this turn

## Every night: how long until dawn, when in it the torch offers a choice besides at dusk (shares of the night),
## how many upgrades it offers, and how long after dusk the first enemy comes.
const NIGHT := { "length": 60.0, "picks_at": [0.5], "offer_size": 3, "first_spawn": 2.5 }

## The nights, one row each. burn: fuel the torch uses per second. spawn: seconds between enemies at dusk and
## just before dawn. who: each enemy kind's share of them; a kind first shows up on the night whose row first names
## it. with (optional): kinds that come along with a kind, from the same spot on the edge (a thief guarded by a shade,
## a boar with bats at its side); each must be one the row names. Nights after the last row use it again, each one
## harder than the one before by LATER_NIGHTS.
const NIGHTS := [
	{ "burn": 2.0, "spawn": [3.0, 2.0], "who": { "slime": 0.8, "bat": 0.2 } },
	{ "burn": 2.4, "spawn": [2.5, 1.7], "who": { "slime": 0.6, "bat": 0.2, "thief": 0.2 } },
	{ "burn": 2.8, "spawn": [2.3, 1.55], "who": { "slime": 0.5, "bat": 0.2, "thief": 0.1, "shade": 0.2 } },
	{ "burn": 3.2, "spawn": [2.0, 1.3], "who": { "slime": 0.45, "bat": 0.2, "thief": 0.1, "shade": 0.15, "big_slime": 0.1 } },
	{ "burn": 3.5, "spawn": [1.75, 1.15], "who": { "slime": 0.45, "bat": 0.2, "thief": 0.1, "shade": 0.15, "big_slime": 0.1 } },
	{ "burn": 3.75, "spawn": [1.6, 1.05], "who": { "slime": 0.4, "bat": 0.17, "thief": 0.08, "shade": 0.13, "big_slime": 0.1, "boar": 0.12 } },
	{ "burn": 4.05, "spawn": [1.4, 0.92], "who": { "slime": 0.33, "bat": 0.17, "thief": 0.14, "shade": 0.14, "big_slime": 0.1, "boar": 0.12 },
		"with": { "thief": ["shade"], "boar": ["bat"] } },
	{ "burn": 4.35, "spawn": [1.25, 0.84], "who": { "slime": 0.28, "bat": 0.16, "thief": 0.15, "shade": 0.13, "big_slime": 0.1, "boar": 0.18 },
		"with": { "thief": ["shade"], "boar": ["bat", "bat"] } },
	{ "burn": 4.65, "spawn": [1.05, 0.7], "who": { "slime": 0.24, "bat": 0.14, "thief": 0.16, "shade": 0.14, "big_slime": 0.1, "boar": 0.22 },
		"with": { "thief": ["shade", "shade"], "boar": ["bat", "bat"], "big_slime": ["boar"] } },
]
## Per night past the table: fuel per second added, spawn gap multiplied. min_gap: the gap never gets shorter than
## this (seconds), however late. It first bites at the very end of night 19, so the crowds up to there grow freely;
## past twenty it keeps the count (and the frame time) from running away.
const LATER_NIGHTS := { "burn": 0.3, "spawn": 0.82, "min_gap": 0.1 }

## Stronger tiers of the regular kinds, for later nights. A boss is always tier 1; what a big slime breaks into
## is of its tier. One row per tier from 2, applied to the kind's row in ENEMY_TYPES (Enemy.row): hp and score
## multiplied and rounded up, speed and smother multiplied, heavy (optional) the share of a blow's knockback it takes.
## Each tier is the same picture in other colours (TIERS in src/art/sprites.gd) and has a name (looks.gd).
const TIERS := [
	{ "hp": 1.5, "speed": 1.1, "smother": 1.25, "score": 1.5 },
	{ "hp": 2.0, "speed": 1.2, "smother": 1.5, "score": 2.0, "heavy": 0.6 },
]
## Which tiers come when. From the night of a row (and until the next row's), each enemy that comes out of the dark,
## with those that come along with it, is of one tier, rolled over shares (tier 1, tier 2, tier 3). Before the
## first row every enemy is tier 1 and nothing is rolled, so those nights are the same as before tiers.
const TIER_NIGHTS := [
	{ "from": 8, "shares": [0.85, 0.15, 0.0] },
	{ "from": 10, "shares": [0.7, 0.3, 0.0] },
	{ "from": 12, "shares": [0.5, 0.4, 0.1] },
	{ "from": 14, "shares": [0.35, 0.45, 0.2] },
	{ "from": 16, "shares": [0.2, 0.4, 0.4] },
	{ "from": 18, "shares": [0.1, 0.35, 0.55] },
]

## Dawn: the sun clears the field, you rest (heal), and the torch is topped up to at least its starting fuel (its
## start_fuel share of the tank, so a big torch is topped up further).
const DAWN := { "heal": 1 }

## The keeper hardens as the nights go on, to keep up with crowds that grow faster than a few hearts can take. From
## the night from: hp_first more hearts that night and one more on every hp_every-th night after it, at most hp_most
## more; from that night on dawn heals the keeper fully (new hearts too); and after a hit it cannot be
## hurt for invuln_grow seconds longer per night from from on (counting that night), at most invuln_most in all.
const HARDEN := { "from": 10, "hp_first": 3, "hp_every": 2, "hp_most": 6, "invuln_grow": 0.15, "invuln_most": 2.4 }

## Every few nights bosses come, partway through the night, besides the usual enemies (which come a little less
## often that night). counts: how many come, from the night of a row (until the next row's). The first comes at at
## (a share of the night), each next one apart seconds after the one before. kinds take turns: the first boss night
## brings the first kind, the next the second, and so on; on a night with several, each next boss is the next kind.
## warn: seconds before each comes that the world picks the edge it comes from and says so (the screen points there).
## strength: what a boss's hp (and the numbers it summons and breaks into, never under one) is multiplied by on the boss night
## numbered n from 1: first, plus grow for each boss night before it, at most most. The first boss is gentle.
const BOSS := {
	"every": 3, "at": 0.25, "kinds": ["slime_king", "shade_lord"], "spawn_mult": 1.35, "warn": 2.0, "apart": 6.0,
	"counts": [{ "from": 3, "count": 1 }, { "from": 12, "count": 2 }, { "from": 21, "count": 3 }],
	"strength": { "first": 0.5, "grow": 0.2, "most": 1.5 },
}

const SCORE := { "kill": 10, "log": 5, "dawn": 100 }

const ENEMY := {
	"knock": 150.0, "knock_decay": 0.002, "knock_stop": 4.0, "flash": 0.12, "edge": 12.0,
	"steal": 8.0, "split_spread": 6.0, "split_knock": 70.0, "summon_gap": 6.0,
	"with_gap": 10.0, # pixels apart along the edge that a kind and those coming with it (NIGHTS with) appear
	"orbit_lead": 0.4, # radians ahead on its circle a boss that circles the light aims for: it goes round, not in
	"orbit_top": 64.0, # it keeps this far below the top of the field, where the HUD would hide it
	"pierce_all": 1000, # what "goes through every enemy" counts as (the mage's camp first_pierce)
}

## Enemy kinds: add a row to add an enemy (and draw <kind>_a and <kind>_b in src/art/sprites.gd).
## target: "torch" walks to the torch and smothers it, "player" hunts you, "log" carries a log off the field.
## Optional: smother (how many slimes it counts as at the torch), split_count and splits_into (what it breaks into
## when it dies), dark_proof (blows pass through it outside the torch's light), harmless (touching it does not hurt),
## boss (comes on boss nights only, see BOSS; name is what the screen calls it), heavy (share of a blow's knockback it
## takes), summon (every so many seconds it calls count enemies of kind around itself), score (worth more than a kill),
## dark_speed_mult (how much faster it moves outside the torch's light: the dark is where it hunts), flies (over the
## mud of a bog: it is not slowed there), poison (a hurt it gives poisons the keeper, and where it dies it leaves a
## puddle that does too: POISON).
## leap (the slime king): every so many seconds, when the player is within range, it marks the spot where the player
## stands (but never closer to the torch than torch_gap beyond where it would smother it), crouches there for warn
## seconds, flies for air seconds and lands on the mark; a player within shock of the
## mark is hurt. hops: every each-th leap is count short hops in a row instead, each marked and warned the same way
## with its own warn, air and shock, toward where the player stands but at most reach pixels from the king.
## lunge (the shade lord): it circles ring pixels outside the torch's light, where blows pass through it;
## every so many seconds it stops for warn seconds, then rushes to the torch at speed, smothers it for stay seconds
## (in the light, so it can be cut) and walks back out into the dark. split (the shade lord): every so many seconds
## while it circles (the first first seconds after it comes) it stops and flickers for warn seconds, then count
## decoys of it appear round its ring. A decoy
## has no crown and dull eyes; it hurts no one and smothers nothing, rushes the torch when its lord does and fades
## there; a blow in the light (where blows reach it) breaks it with no score; it fades after life seconds.
## charge (the boar): every so many seconds, on the field with the player within range, it fixes a line at the
## player and paws the ground for warn seconds, then charges along it at speed for dist pixels (or to the field's
## edge; blows do not stop it) and stands dazed for rest seconds.
const ENEMY_TYPES := {
	"slime": { "hp": 2, "speed": 16.0, "radius": 7.0, "target": "torch" },
	"bat": { "hp": 1, "speed": 26.0, "radius": 5.0, "target": "player", "dark_speed_mult": 1.5, "flies": true },
	"shade": { "hp": 2, "speed": 24.0, "radius": 6.0, "target": "player", "dark_proof": true },
	"big_slime": { "hp": 5, "speed": 10.0, "radius": 10.0, "target": "torch", "smother": 2.0, "split_count": 2, "splits_into": "slime" },
	"thief": { "hp": 1, "speed": 40.0, "radius": 6.0, "target": "log", "harmless": true },
	"boar": { "hp": 3, "speed": 18.0, "radius": 7.0, "target": "player",
		"charge": { "every": 3.5, "range": 110.0, "warn": 0.8, "speed": 170.0, "dist": 150.0, "rest": 1.2 } },
	"poison_slime": { "hp": 2, "speed": 14.0, "radius": 7.0, "target": "player", "poison": true },
	"slime_king": {
		"hp": 16, "speed": 9.0, "radius": 13.0, "target": "torch", "smother": 1.2, "split_count": 2, "splits_into": "big_slime",
		"boss": true, "name": "슬라임 왕", "heavy": 0.15, "summon": { "kind": "slime", "every": 8.0, "count": 2 }, "score": 150,
		"leap": { "every": 5.0, "range": 110.0, "warn": 0.6, "air": 0.45, "shock": 24.0, "torch_gap": 24.0,
			"hops": { "each": 2, "count": 3, "warn": 0.45, "air": 0.3, "shock": 18.0, "reach": 45.0 } },
	},
	"shade_lord": {
		"hp": 18, "speed": 28.0, "radius": 10.0, "target": "torch", "smother": 2.0, "dark_proof": true,
		"boss": true, "name": "그림자 군주", "heavy": 0.2, "summon": { "kind": "shade", "every": 7.0, "count": 2 }, "score": 150,
		"lunge": { "every": 7.0, "warn": 1.0, "speed": 110.0, "stay": 3.5, "ring": 16.0 },
		"split": { "every": 12.0, "first": 4.0, "warn": 0.9, "count": 2, "life": 9.0 },
	},
}

## Torch upgrades. At each offer the torch puts on the table upgrades you do not have yet, or the next level of one
## you have. A row is its first level; levels holds what changes at the second level, the third, and so on (merged
## over the row, so a level names only what it changes). Effects are read by the rules through World.mod(); add a
## row here and handle its key there. as (optional): how the upgrade reads for a character, merged over the row (a
## key set to null is taken out; levels are merged one by one), for the characters whose attack is not the sword's.
## auto_attack (swift's last level): the keeper attacks by itself whenever its attack is ready, an enemy is within
## World.attack_range() (for a chop: in the round it would come down on, turned to the nearest) and it carries nothing
## (the attack key would put the logs down), turned to the nearest as a pressed attack is (World.aim). With nothing in
## reach it does not swing at the air. The key still works as before. chop_ahead, chop_radius: pixels added to a
## chop's (Config.CHARACTERS' chop) ahead and radius.
## from_night (optional): the torch offers it only from that night on (World._offer); before it, the offers are
## drawn as if the row were not there. A row with one goes last, so the rows before it keep their order.
const UPGRADES := {
	"slow_burn": { "name": "느린 불꽃", "text": "연료가 25% 천천히 탄다", "burn_mult": 0.75,
		"levels": [{ "text": "연료가 40% 천천히 탄다", "burn_mult": 0.6 }] },
	"big_logs": { "name": "마른 장작", "text": "장작 하나에 연료 +12", "log_bonus": 12.0,
		"levels": [{ "text": "장작 하나에 연료 +20", "log_bonus": 20.0 }] },
	"ember_ring": { "name": "불씨 고리", "text": "횃불 곁의 적을 1.5초마다 그을려 체력 1까지 깎고, 덮는 힘을 25% 줄인다",
		"ember_radius": 26.0, "ember_every": 1.5, "smother_mult": 0.75,
		"levels": [{ "text": "고리가 넓어지고 1.2초마다 그을린다, 덮는 힘 40% 줄임", "ember_radius": 32.0, "ember_every": 1.2, "smother_mult": 0.6 },
			{ "text": "고리가 더 넓어지고 0.9초마다 그을린다, 덮는 힘 절반", "ember_radius": 38.0, "ember_every": 0.9, "smother_mult": 0.5 }] },
	"warm_glow": { "name": "따뜻한 빛", "text": "빛 안의 적이 40% 느려진다", "glow_slow": 0.6,
		"levels": [{ "text": "빛 안의 적이 55% 느려진다", "glow_slow": 0.45 }] },
	"woodpile": { "name": "장작더미", "text": "장작이 더 자주, 더 많이 나온다", "wood_mult": 0.65, "wood_extra": 2,
		"levels": [{ "text": "장작이 훨씬 자주, 더 많이 나온다", "wood_mult": 0.5, "wood_extra": 3 }] },
	"quick_hands": { "name": "날랜 손", "text": "장작을 들어도 느려지지 않는다", "carry_full": true,
		"as": { "woodcutter": { "text": "장작을 여럿 들어도 느려지지 않는다" } } },
	"long_blade": { "name": "긴 칼날", "text": "베기 거리 +8", "reach_bonus": 8.0,
		"levels": [{ "text": "베기 거리 +14", "reach_bonus": 14.0 }],
		"as": { "woodcutter": { "name": "긴 도끼자루", "text": "도끼가 5 더 멀리 찍는다", "chop_ahead": 5.0,
				"levels": [{ "text": "도끼가 9 더 멀리 찍는다", "chop_ahead": 9.0 }] },
			"mage": { "name": "먼 불씨", "text": "불씨가 날아가는 거리 +30", "reach_bonus": null, "range_bonus": 30.0,
				"levels": [{ "text": "불씨가 날아가는 거리 +50", "reach_bonus": null, "range_bonus": 50.0 }] } } },
	"bright": { "name": "밝은 불", "text": "빛 반경 +30%, 빛 안에서 15% 빨리 걷는다", "light_mult": 1.3, "lit_speed_mult": 1.15,
		"levels": [{ "text": "빛 반경 +50%, 빛 안에서 25% 빨리 걷는다", "light_mult": 1.5, "lit_speed_mult": 1.25 }] },
	"sturdy": { "name": "튼튼한 몸", "text": "최대 체력 +1, 체력 1 회복", "hp_bonus": 1,
		"levels": [{ "hp_bonus": 2 }, { "hp_bonus": 3 }] },
	"thorns": { "name": "가시 망토", "text": "나를 때린 적도 피해 1, 바짝 붙은 적은 1초마다 찔린다", "thorns": 1,
		"thorn_every": 1.0, "thorn_reach": 6.0,
		"levels": [{ "text": "나를 때린 적도 피해 2, 바짝 붙은 적은 0.7초마다 찔린다", "thorns": 2, "thorn_every": 0.7 }] },
	"wide_swing": { "name": "넓은 베기", "text": "베기 범위가 넓어진다", "arc_bonus": -0.5,
		"levels": [{ "text": "베기 범위가 더 넓어진다", "arc_bonus": -0.8 }],
		"as": { "woodcutter": { "name": "넓게 찍기", "text": "찍는 자리가 넓어진다 (반경 +3)", "arc_bonus": null, "chop_radius": 3.0,
				"levels": [{ "text": "찍는 자리가 더 넓어진다 (반경 +5)", "arc_bonus": null, "chop_radius": 5.0 }] },
			"mage": { "name": "큰 불씨", "text": "불씨가 커져 맞히는 반경 +2", "arc_bonus": null, "bolt_bonus": 2.0,
				"levels": [{ "text": "불씨가 더 커져 맞히는 반경 +3.5", "arc_bonus": null, "bolt_bonus": 3.5 }] } } },
	"fire_blade": { "name": "불붙은 칼", "text": "빛 안에서 베면 피해 +1", "lit_damage": 1,
		"levels": [{ "text": "빛 안에서 베면 피해 +2", "lit_damage": 2 }],
		"as": { "woodcutter": { "name": "불붙은 도끼", "text": "빛 안에서 찍으면 피해 +1", "levels": [{ "text": "빛 안에서 찍으면 피해 +2" }] },
			"mage": { "name": "타오르는 불씨", "text": "빛 안의 적을 맞히면 피해 +1 더", "levels": [{ "text": "빛 안의 적을 맞히면 피해 +2 더" }] } } },
	"dash": { "name": "돌진", "text": "Shift로 짧게 돌진, 그동안 무적 (1.2초마다)", "dash_every": 1.2,
		"levels": [{ "text": "돌진을 0.7초마다 쓸 수 있다", "dash_every": 0.7 }] },
	"spin": { "name": "회전 베기", "text": "세 번째 베기마다 한 바퀴를 벤다", "spin_every": 3,
		"levels": [{ "text": "두 번째 베기마다 한 바퀴를 벤다", "spin_every": 2 }],
		"as": { "woodcutter": { "name": "회전 도끼", "text": "세 번째 도끼질마다 한 바퀴를 휘두른다", "levels": [{ "text": "두 번째 도끼질마다 한 바퀴를 휘두른다" }] },
			"mage": { "name": "세 갈래 불씨", "text": "세 번째 쏠 때마다 불씨 셋을 부채꼴로 쏜다", "spin_every": null, "spread_every": 3,
			"levels": [{ "text": "두 번째 쏠 때마다 불씨 셋을 쏜다", "spin_every": null, "spread_every": 2 }] } } },
	"spark": { "name": "불씨 화살", "text": "횃불이 2.5초마다 빛 안의 적에게 불씨를 쏜다", "spark_every": 2.5,
		"levels": [{ "text": "횃불이 1.6초마다 불씨를 쏜다", "spark_every": 1.6 },
			{ "text": "횃불이 1.2초마다 불씨를 쏜다", "spark_every": 1.2 }] },
	"vampire": { "name": "흡혈 칼날", "text": "칼로 8번 처치할 때마다 체력 1, 5번째 밤부터 필요한 처치 수가 밤마다 25%씩 늘어난다",
		"vamp_kills": 8, "vamp_grow": 1.25, "vamp_from": 4,
		"levels": [{ "text": "칼로 5번 처치할 때마다 체력 1, 5번째 밤부터 밤마다 25%씩 늘어난다", "vamp_kills": 5 }],
		"as": { "woodcutter": { "name": "흡혈 도끼", "text": "도끼로 8번 처치할 때마다 체력 1, 5번째 밤부터 필요한 처치 수가 밤마다 25%씩 늘어난다",
				"levels": [{ "text": "도끼로 5번 처치할 때마다 체력 1, 5번째 밤부터 밤마다 25%씩 늘어난다" }] },
			"mage": { "name": "흡혈 불씨", "text": "불씨로 8번 처치할 때마다 체력 1, 5번째 밤부터 필요한 처치 수가 밤마다 25%씩 늘어난다",
				"levels": [{ "text": "불씨로 5번 처치할 때마다 체력 1, 5번째 밤부터 밤마다 25%씩 늘어난다" }] } } },
	"big_torch": { "name": "큰 횃불", "text": "연료 최대치 +30, 새벽에 그만큼 더 채워진다", "fuel_bonus": 30.0,
		"levels": [{ "text": "연료 최대치 +60, 새벽에 그만큼 더 채워진다", "fuel_bonus": 60.0 }] },
	"swift": { "name": "빠른 칼놀림", "text": "베기 간격이 30% 짧아진다", "attack_mult": 0.7, "from_night": 10,
		"levels": [{ "text": "베기 간격이 45% 짧아진다", "attack_mult": 0.55 },
			{ "text": "베기 간격 60% 짧게, 최대: 닿는 적을 저절로 벤다", "attack_mult": 0.4, "auto_attack": true }],
		"as": { "woodcutter": { "name": "빠른 도끼질", "text": "도끼질 간격이 30% 짧아진다",
				"levels": [{ "text": "도끼질 간격이 45% 짧아진다" }, { "text": "도끼질 간격 60% 짧게, 최대: 닿는 적을 저절로 찍는다" }] },
			"mage": { "name": "잦은 불씨", "text": "불씨를 쏘는 간격이 20% 짧아진다", "attack_mult": 0.8,
				"levels": [{ "text": "불씨를 쏘는 간격이 35% 짧아진다", "attack_mult": 0.65 },
					{ "text": "쏘는 간격 절반으로, 최대: 닿는 적에게 저절로 쏜다", "attack_mult": 0.5 }] } } },
}

## The keeper's numbers that time its attack (PLAYER): the attack_mult upgrade (swift) shortens them all alike, so a
## faster swing lands at the same share of it (World.stat).
const ATTACK_TIMES := ["attack_time", "attack_hit_at", "attack_hit_until"]

## Journey (여정): regions with a set number of nights, the last one a boss night; endless (끝없는 밤) is the game
## with no region, exactly as it has always been. A region row: name, nights, text (one line about what is new there),
## after (the region that must be cleared first, "" for none), bosses (night -> { kinds, strength }: who comes that
## night, through the boss system, as strong as strength makes them; a region has bosses only on these nights),
## clear_shards (Ember shards for clearing it, SHARDS). Optional: nights_table (its own NIGHTS rows, one per night; the
## endless table otherwise), light_mult (the torch's light radius in its fog), bog (mud patches, below), summon (boss
## kind -> the kind it calls there instead of its own), look (how src/art/painter.gd paints its ground).
## A region is cleared on its last night: at dawn with every boss of that night dead. Until they are, dawn waits.
## bog: count patches of mud, round, each of a radius from radius[0] to radius[1], laid from the run's seed at least
## keep_away pixels (edge) from the torch, apart pixels from each other and inside the field (tries spots each); the
## keeper walks slow times as fast
## inside one, and enemies that walk (not those that fly) enemy_slow times as fast.
const SWAMP_NIGHTS := [
	{ "burn": 2.3, "spawn": [2.8, 1.9], "who": { "slime": 0.55, "bat": 0.2, "poison_slime": 0.25 } },
	{ "burn": 2.7, "spawn": [2.35, 1.6], "who": { "slime": 0.45, "bat": 0.2, "thief": 0.1, "poison_slime": 0.25 } },
	{ "burn": 3.25, "spawn": [1.9, 1.28], "who": { "slime": 0.35, "bat": 0.15, "thief": 0.1, "shade": 0.15, "poison_slime": 0.25 } },
	{ "burn": 3.65, "spawn": [1.66, 1.09], "who": { "slime": 0.3, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.25 } },
	{ "burn": 3.95, "spawn": [1.47, 0.95], "who": { "slime": 0.3, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.25 } },
	{ "burn": 4.25, "spawn": [1.33, 0.87], "who": { "slime": 0.25, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.3 } },
]
const REGIONS := {
	"forest": {
		"name": "어두운 숲", "nights": 5, "text": "늘 지키던 숲. 다섯째 밤에 그림자 군주가 온다", "after": "",
		"bosses": { 3: { "kinds": ["slime_king"], "strength": 0.5 }, 5: { "kinds": ["shade_lord"], "strength": 0.7 } },
		"clear_shards": 60,
	},
	"swamp": {
		"name": "안개 늪", "nights": 6, "text": "안개에 빛이 좁고 진흙이 발을 잡는다. 독 슬라임이 산다", "after": "forest",
		"bosses": { 3: { "kinds": ["shade_lord"], "strength": 0.5 }, 6: { "kinds": ["slime_king"], "strength": 1.6 } },
		"clear_shards": 100, "nights_table": SWAMP_NIGHTS, "light_mult": 0.82, "look": "swamp",
		"summon": { "slime_king": "poison_slime" },
		"bog": { "count": 6, "radius": [13.0, 22.0], "keep_away": 34.0, "apart": 6.0, "tries": 20, "slow": 0.6, "enemy_slow": 0.7 },
	},
}

## 숙련 (mastery): every clear of a region raises the level its next runs there are played at, up to most (the
## journey's map lets the player go back down: src/meta.gd keeps both). A level is a run input like the seed. Level
## n (from 1) uses row n: what comes out of the dark is drawn over tiers' shares (tier 1, 2, 3; Config.TIERS: harder
## and worth more), the gap between enemies is multiplied by spawn, and the night's bosses are boss_strength more per
## level as strong; the run's shards are shards more per level (World.shards). Endless has no mastery.
const MASTERY := {
	"most": 3, "shards": 0.25, "boss_strength": 0.1,
	"levels": [
		{ "spawn": 0.95, "tiers": [0.9, 0.1, 0.0] },
		{ "spawn": 0.91, "tiers": [0.8, 0.18, 0.02] },
		{ "spawn": 0.87, "tiers": [0.7, 0.25, 0.05] },
	],
}

## The poison a poison slime (ENEMY_TYPES' poison) leaves on the keeper: for time seconds after it hurts them, or
## while they stand in its puddle (and puddle_time after), they walk slow times as fast. Where one dies it leaves a
## puddle of radius pixels for life seconds.
const POISON := { "time": 2.5, "slow": 0.6, "puddle_radius": 11.0, "puddle_life": 4.0, "puddle_time": 0.6 }

## Ember shards (불씨 조각), earned at the end of every run (src/meta.gd keeps them): night for each night survived
## (all of a cleared region's), one for each score_per points, boss for each boss killed, and the region's
## clear_shards for clearing it.
const SHARDS := { "night": 5, "score_per": 100, "boss": 10 }

## The camp (야영지): what the shards buy, for every run after (src/meta.gd). levels: one row per level, its cost in
## shards, what the camp says it does, and value: vigor (hearts added to the character's hp), kindling (share more of
## the torch's starting fuel), haul (carry_speed multiplied, and pixels added to how far the keeper reaches for a log
## or a berry: grab_bonus), reroll (offers the keeper may draw again per run), head_start (one small upgrade drawn at random
## from its from and taken value levels, before the first offer). World applies them on top of the character's stats (World.run_stats), from the
## levels the run starts with, so the same profile gives the same run.
const CAMP := {
	"vigor": { "name": "단단한 몸", "levels": [
		{ "cost": 40, "text": "최대 체력 +1", "value": 1 }, { "cost": 110, "text": "최대 체력 +2", "value": 2 }] },
	"kindling": { "name": "마른 불쏘시개", "levels": [
		{ "cost": 30, "text": "시작 연료 +10%", "value": 0.1 }, { "cost": 80, "text": "시작 연료 +20%", "value": 0.2 },
		{ "cost": 150, "text": "시작 연료 +30%", "value": 0.3 }] },
	"haul": { "name": "가벼운 장작", "levels": [
		{ "cost": 35, "text": "장작을 들고 5% 빨리, 조금 멀리서 줍는다", "value": 1.05, "grab_bonus": 1.0 },
		{ "cost": 90, "text": "장작을 들고 10% 빨리, 더 멀리서 줍는다", "value": 1.1, "grab_bonus": 2.0 }] },
	"reroll": { "name": "다시 뽑기", "levels": [
		{ "cost": 50, "text": "판마다 강화 카드를 한 번 다시 뽑는다", "value": 1 },
		{ "cost": 130, "text": "판마다 강화 카드를 두 번 다시 뽑는다", "value": 2 }] },
	"head_start": { "name": "첫 불씨", "from": ["long_blade", "thorns", "dash", "wide_swing"], "levels": [
		{ "cost": 70, "text": "작은 강화 하나를 들고 시작한다", "value": 1 },
		{ "cost": 180, "text": "작은 강화 하나를 2단계로 들고 시작한다", "value": 2 }] },
}


## The camp's items for one character each (src/meta.gd keeps them under its id), applied only when that character
## keeps the torch, through the same path as CAMP (World.run_stats), rows as CAMP's. Two items of two levels and one
## that changes how it plays, one level. What each value does:
## knight: sweep (every value-th swing goes all the way round, as the spin upgrade; that upgrade's own count wins
## when it is taken), long_arm (pixels more reach), ward (the first value hits each night do not hurt);
## woodcutter: big_back (logs more it can carry), wide_chop (pixels more on the round its axe comes down on), kindle
## (fuel the torch gains for each enemy the axe kills); mage: big_splash (pixels more on its embers' burst), far_ember
## (pixels further its embers fly), first_pierce (the first ember it fires each night goes through every enemy).
const CAMP_CHARACTERS := {
	"knight": {
		"sweep": { "name": "휘도는 칼", "levels": [
			{ "cost": 50, "text": "다섯 번째 베기마다 한 바퀴를 벤다", "value": 5 },
			{ "cost": 120, "text": "네 번째 베기마다 한 바퀴를 벤다", "value": 4 }] },
		"long_arm": { "name": "긴 팔", "levels": [
			{ "cost": 45, "text": "베기 거리 +3", "value": 3.0 }, { "cost": 110, "text": "베기 거리 +6", "value": 6.0 }] },
		"ward": { "name": "수호의 불씨", "levels": [
			{ "cost": 150, "text": "밤마다 처음 맞는 한 번은 다치지 않는다", "value": 1 }] },
	},
	"woodcutter": {
		"big_back": { "name": "넓은 등짐", "levels": [
			{ "cost": 50, "text": "장작을 넷까지 든다", "value": 1 }, { "cost": 120, "text": "장작을 다섯까지 든다", "value": 2 }] },
		"wide_chop": { "name": "넓은 도끼날", "levels": [
			{ "cost": 45, "text": "찍는 자리 반경 +3", "value": 3.0 }, { "cost": 110, "text": "찍는 자리 반경 +6", "value": 6.0 }] },
		"kindle": { "name": "불씨 도끼", "levels": [
			{ "cost": 150, "text": "도끼로 처치할 때마다 횃불 연료 +3", "value": 3.0 }] },
	},
	"mage": {
		"big_splash": { "name": "큰 불꽃", "levels": [
			{ "cost": 50, "text": "불씨가 터지는 반경 +2", "value": 2.0 }, { "cost": 120, "text": "불씨가 터지는 반경 +4", "value": 4.0 }] },
		"far_ember": { "name": "먼 불꽃", "levels": [
			{ "cost": 45, "text": "불씨가 날아가는 거리 +8", "value": 8.0 }, { "cost": 110, "text": "불씨가 날아가는 거리 +15", "value": 15.0 }] },
		"first_pierce": { "name": "꿰뚫는 첫 불씨", "levels": [
			{ "cost": 150, "text": "밤마다 첫 불씨는 모든 적을 꿰뚫는다", "value": 1 }] },
	},
}
