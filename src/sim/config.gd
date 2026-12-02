## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once.
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(480.0, 270.0) # the screen, in game pixels; project.godot's viewport must match (R1 checks)
const FIELD := Rect2(8.0, 8.0, 464.0, 254.0) # where the player can walk: the view less the treetops at its edges

## Health is counted in hp: HEART hp is what was once a heart, and every hp, blow and heal is a whole number of
## hearts' worth, so the screen reads "체력 100/100" and "20" while every rule plays as it did with hearts
## (docs/DECISIONS.md). A blow is exact (no spread): the same blow always takes the same hp.
const HEART := 20

## The keeper, as the knight plays it; a character (CHARACTERS) changes some of these. A swing's blow lands from
## attack_hit_at to attack_hit_until seconds into it (while the painter shows its trail), on every enemy that is in it
## then (World.in_blow), each at most once per swing. attack: "swing" (a blow round the keeper), "chop" (a blow that
## lands in front of it, see chop) or "shoot" (an ember fired at attack_hit_at, see bolt). damage: the hp a blow takes; push: how hard it knocks back (share of ENEMY.knock).
## hp: its health (HEART a heart); hurt_hp: what a hit it takes costs it.
## carry: how many logs it can hold at once; carry_speed is its speed with one, carry_slow less for each more.
## log_bonus: fuel each log it brings adds besides TORCH.log_fuel.
const PLAYER := {
	"start": Vector2(240.0, 165.0), "speed": 80.0, "carry_speed": 58.0, "radius": 6.0, "hp": 100, "hurt_hp": 20,
	"invuln": 1.2, "hurt_time": 0.25, "hurt_knock": 140.0,
	"attack_time": 0.36, "attack_hit_at": 0.12, "attack_hit_until": 0.22, "reach": 22.0, "arc": 0.3, "aim_slack": 10.0, "grab": 9.0,
	"dash_speed": 250.0, "dash_time": 0.14, # the dash upgrade: how fast and how long; you cannot be hurt during it
	# what the dash key does (the dash upgrade, the feather): "dash" runs; "blink" (the mage) is gone and stands blink
	# pixels on at once, unhurt for blink_invuln seconds; "throw" (the woodcutter) throws a log it holds (THROW)
	"move": "dash", "blink": 56.0, "blink_invuln": 0.3,
	"dash_every": 0.0, # seconds between dashes without the dash upgrade (0: none; the woodcutter throws from the first)
	"attack": "swing", "damage": 20, "push": 1.0, "carry": 1, "carry_slow": 0.0, "log_bonus": 0.0,
}

## The sword's combo (attack "swing" only: the knight, whatever blade it wears): pressed again soon enough, the next
## swing is the next blow in blows, round and round. A press in the last buffer seconds of a swing is kept and starts
## the next blow the step after it ends; a swing started within link seconds of the last one's end carries on the
## combo, a later one starts it over. Each blow: turn 1 sweeps the way the plain swing always has (from the hand side,
## counter-clockwise on the screen), -1 the other way, 0 is a thrust (the blade points straight ahead and is driven
## out along the facing: a narrow arc that reaches far); time multiplies its attack's times (ATTACK_TIMES); arc is
## added to the swing's arc (as arc_bonus: less is wider, more is narrower), reach to its reach, damage to each
## blow's hp; push multiplies its knockback; step: pixels the keeper steps forward along its facing while it winds
## up, into the blow, but never closer than clear pixels to an enemy's body (stepping into it would cost a hit);
## thrust_arc_most: however narrow a weapon's arc (the spear's), a thrust sweeps at least the angle whose cosine this
## is each side (15 degrees), so it still strikes what stands a little off its line; thrust_tip: pixels added to the
## spear's tip (Config.GEAR) on a thrust, the blow the spear is made for. heavy: the finisher, which shakes the ground round the keeper as it lands (a "wave" event of dust out to its
## reach) and which the screen gives its weight (src/art/motion.gd's deep crouch and planted follow-through,
## src/art/juice.gd's longer hold and lower swish). Three moves that read apart: a cut, a long thrust through the
## line, a wide turning sweep that clears round the keeper.
const COMBO := {
	"link": 0.3, "buffer": 0.16, "clear": 3.0, "thrust_arc_most": 0.966, "thrust_tip": 6.0,
	"blows": [
		{ "turn": 1, "time": 1.0, "arc": 0.0, "reach": 0.0, "damage": 0, "push": 1.0, "step": 0.0, "heavy": false },
		{ "turn": 0, "time": 0.9, "arc": 0.62, "reach": 8.0, "damage": 0, "push": 1.4, "step": 4.0, "heavy": false },
		{ "turn": 1, "time": 1.6, "arc": -0.85, "reach": 4.0, "damage": 10, "push": 2.5, "step": 5.0, "heavy": true },
	],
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
		"name": "기사", "text": "칼을 휘두름. 고르게 해냄", "trait": "약점 없음",
		"bars": [["힘", 2], ["거리", 2], ["장작", 2]],
		"stats": {},
	},
	"woodcutter": {
		"name": "나무꾼", "text": "느리고 넓은 도끼. 장작 연료 +3, Shift로 장작 던짐",
		"trait": "약점: 느린 걸음",
		"bars": [["힘", 3], ["거리", 3], ["장작", 4]],
		"stats": { "attack": "chop", "attack_time": 0.38, "attack_hit_at": 0.13, "attack_hit_until": 0.2, "reach": 21.0,
			"chop": { "ahead": 19.0, "radius": 14.0 },
			"damage": 30, "push": 1.5, "carry": 1, "speed": 74.0, "carry_speed": 56.0, "carry_slow": 5.0, "log_bonus": 3.0,
			"move": "throw", "dash_every": 1.2 }, # he throws a log from the first, no card needed (THROW)
	},
	"mage": {
		"name": "불씨 술사", "text": "불씨를 쏨. 빛 안의 적은 피해 +20, 하나를 꿰뚫음",
		"trait": "약점: 장작 들면 느림",
		"bars": [["힘", 2], ["거리", 5], ["장작", 1]],
		"stats": { "hp": 80, "attack": "shoot", "attack_time": 0.68, "attack_hit_at": 0.06, "attack_hit_until": 0.06,
			"carry_speed": 60.0, "move": "blink",
			"bolt": { "speed": 200.0, "range": 100.0, "radius": 3.0, "damage": 20, "lit_bonus": 20, "push": 0.5, "pierce": 0, "lit_pierce": 1, "spread": 0.3,
				"splash": 16.0, "splash_damage": 20, "splash_push": 0.3 } },
	},
}

## The woodcutter's log throw (its move "throw": the dash key, every dash_every seconds from the first, sooner with
## the dash upgrade, which reads as a quicker throw for him, or the feather): one log it holds
## flies speed pixels a second along its way for range pixels. The first enemy its radius touches takes damage (and
## the thorn dash's dash_damage more), pushed by push of a blow's knockback, and the log falls there; one that comes
## within the torch's reach (while the torch burns) goes straight on the fire, as a log carried there would; one that
## flies its range, or into a wall, falls where it is. With nothing held the key does nothing. lift: pixels the
## painter raises it at the top of its flight.
const THROW := { "speed": 190.0, "range": 90.0, "radius": 4.0, "damage": 30, "push": 1.5, "lift": 8.0 }

## How many directions the touch stick steers in (InputFrame.stick). The keys give eight; the stick's 64 are fine
## enough to feel like any direction, and whole numbers, so a touch run is as exact as a key run.
const STICK_DIRECTIONS := 64

## The spark upgrade: embers the torch shoots at an enemy in its light. They fly straight and burn the first enemy
## they touch.
const SPARK := { "speed": 170.0, "life": 1.2, "radius": 3.0, "damage": 20, "mouth": Vector2(0.0, -6.0) }

## The torch you keep alive until dawn. Fuel burns every second (how fast is in NIGHTS); a log adds fuel; slimes at
## the torch smother it. Light radius follows fuel: from light_min (almost out) to light_max (full).
const TORCH := {
	"pos": Vector2(240.0, 135.0), "max_fuel": 100.0, "start_fuel": 70.0, "log_fuel": 25.0,
	"smother": 8.0, "reach": 12.0, "light_min": 28.0, "light_max": 100.0,
}

## Logs appear on the ground away from the torch, a few at a time. On a night whose torch burns faster than pace
## (fuel per second, before upgrades), they come that much more often, so the wood keeps up with the fire.
const WOOD := { "first": 1.0, "every": 5.5, "max_on_ground": 3, "keep_away": 45.0, "pace": 2.8 }

## Berries appear now and then, far from the torch. Walking over one heals you (heal hp) if you are hurt.
const BERRY := { "first": 18.0, "every": 20.0, "max_on_ground": 1, "keep_away": 55.0, "heal": 20 }

const SPOT_TRIES := 12 # random spots tried when placing a log or a berry before giving up for this turn

## Every night: how long until dawn, when in it the torch offers a choice besides at dusk (shares of the night),
## how many upgrades it offers, and how long after dusk the first enemy comes.
const NIGHT := { "length": 60.0, "picks_at": [0.5], "offer_size": 3, "first_spawn": 2.5 }

## The nights, one row each. burn: fuel the torch uses per second. spawn: seconds between enemies at dusk and
## just before dawn. who: each enemy kind's share of them; a kind first shows up on the night whose row first names
## it. with (optional): kinds that come along with a kind, from the same spot on the edge (a thief guarded by a shade,
## a boar with bats at its side, moths in twos and threes); each must be one the row names. Nights after the last
## row use it again, each one harder than the one before by LATER_NIGHTS.
const NIGHTS := [
	{ "burn": 2.0, "spawn": [3.0, 2.0], "who": { "slime": 0.8, "bat": 0.2 } },
	{ "burn": 2.4, "spawn": [2.5, 1.7], "who": { "slime": 0.6, "bat": 0.2, "thief": 0.2 } },
	{ "burn": 2.8, "spawn": [2.3, 1.55], "who": { "slime": 0.44, "bat": 0.2, "thief": 0.1, "shade": 0.2, "moth": 0.06 },
		"with": { "moth": ["moth"] } },
	{ "burn": 3.2, "spawn": [2.0, 1.3], "who": { "slime": 0.4, "bat": 0.19, "thief": 0.1, "shade": 0.15, "big_slime": 0.1, "moth": 0.06 },
		"with": { "moth": ["moth"] } },
	{ "burn": 3.5, "spawn": [1.75, 1.15], "who": { "slime": 0.37, "bat": 0.16, "thief": 0.1, "shade": 0.14, "big_slime": 0.1, "moth": 0.06, "spitter": 0.07 },
		"with": { "moth": ["moth"] } },
	{ "burn": 3.75, "spawn": [1.6, 1.05], "who": { "slime": 0.34, "bat": 0.14, "thief": 0.08, "shade": 0.12, "big_slime": 0.09, "boar": 0.11, "moth": 0.06, "spitter": 0.06 },
		"with": { "moth": ["moth"] } },
	{ "burn": 4.05, "spawn": [1.4, 0.92], "who": { "slime": 0.28, "bat": 0.14, "thief": 0.13, "shade": 0.12, "big_slime": 0.09, "boar": 0.1, "moth": 0.05, "spitter": 0.05, "drummer": 0.04 },
		"with": { "thief": ["shade"], "boar": ["bat"], "moth": ["moth", "moth"] } },
	{ "burn": 4.35, "spawn": [1.25, 0.84], "who": { "slime": 0.24, "bat": 0.13, "thief": 0.14, "shade": 0.11, "big_slime": 0.09, "boar": 0.15, "moth": 0.05, "spitter": 0.05, "drummer": 0.04 },
		"with": { "thief": ["shade"], "boar": ["bat", "bat"], "moth": ["moth", "moth"] } },
	{ "burn": 4.65, "spawn": [1.05, 0.7], "who": { "slime": 0.2, "bat": 0.12, "thief": 0.15, "shade": 0.12, "big_slime": 0.09, "boar": 0.18, "moth": 0.05, "spitter": 0.05, "drummer": 0.04 },
		"with": { "thief": ["shade", "shade"], "boar": ["bat", "bat"], "big_slime": ["boar"], "moth": ["moth", "moth"] } },
]
## Per night past the table: fuel per second added, spawn gap multiplied. min_gap: the gap never gets shorter than
## this (seconds), however late. It first bites at the very end of night 19, so the crowds up to there grow freely;
## past twenty it keeps the count (and the frame time) from running away.
const LATER_NIGHTS := { "burn": 0.3, "spawn": 0.82, "min_gap": 0.1 }

## Stronger tiers of the regular kinds, for later nights. A boss is always tier 1; what a big slime breaks into
## is of its tier. One row per tier from 2, applied to the kind's row in ENEMY_TYPES (Enemy.row): hp and score
## multiplied and rounded up (hp to a whole HEART, and not for a frail kind), speed and smother multiplied, heavy (optional) the share of a
## blow's knockback it takes.
## Each tier is the same picture in other colours (TIERS in src/art/sprites.gd) and has a name (looks.gd).
const TIERS := [
	{ "hp": 1.5, "speed": 1.1, "smother": 1.25, "score": 1.5 },
	{ "hp": 2.0, "speed": 1.2, "smother": 1.5, "score": 2.0, "heavy": 0.6 },
]
## Which tiers come when. From the night of a row (and until the next row's), each enemy that comes out of the dark,
## with those that come along with it, is of one tier, rolled over shares (tier 1, tier 2, tier 3). Before the
## first row every enemy is tier 1 and nothing is rolled, so those nights are the same as before tiers. The first
## row is early and small so a run that ends young still meets a stronger enemy.
const TIER_NIGHTS := [
	{ "from": 5, "shares": [0.9, 0.1, 0.0] },
	{ "from": 8, "shares": [0.85, 0.15, 0.0] },
	{ "from": 10, "shares": [0.7, 0.3, 0.0] },
	{ "from": 12, "shares": [0.5, 0.4, 0.1] },
	{ "from": 14, "shares": [0.35, 0.45, 0.2] },
	{ "from": 16, "shares": [0.2, 0.4, 0.4] },
	{ "from": 18, "shares": [0.1, 0.35, 0.55] },
]

## Dawn: the sun clears the field, you rest (heal), and the torch is topped up to at least its starting fuel (its
## start_fuel share of the tank, so a big torch is topped up further). heal: the hp it heals.
const DAWN := { "heal": 20 }

## The keeper hardens as the nights go on, to keep up with crowds that grow faster than a few hearts can take. From
## the night from: hp_first more hp that night and hp_step more on every hp_every-th night after it, at most hp_most
## more; from that night on dawn heals the keeper fully (the new hp too); and after a hit it cannot be
## hurt for invuln_grow seconds longer per night from from on (counting that night), at most invuln_most in all.
const HARDEN := { "from": 10, "hp_first": 60, "hp_step": 20, "hp_every": 2, "hp_most": 120, "invuln_grow": 0.15, "invuln_most": 2.4 }

## Every few nights bosses come, partway through the night, besides the usual enemies (which come a little less
## often that night). counts: how many come, from the night of a row (until the next row's). The first comes at at
## (a share of the night), each next one apart seconds after the one before. kinds take turns: the first boss night
## brings the first kind, the next the second, and so on; on a night with several, each next boss is the next kind.
## The order they take turns in is not this one but a shuffle of it, drawn at the dusk of the run's first boss night
## (World.boss_order), so one run opens with the slime king and another with the boar chief.
## warn: seconds before each comes that the world picks the edge it comes from and says so (the screen points there).
## strength: what a boss's hp (rounded up to a whole HEART; and the numbers it summons and breaks into, never under one) is multiplied by on the boss night
## numbered n from 1: first, plus grow for each boss night before it, at most most. The first boss is gentle.
## opens: what first is multiplied by for each kind, on the first boss night only: a kind the bot's runs seldom ended on
## opens stronger, so whichever boss opens a run, about as many runs end that night (docs/DECISIONS.md).
const BOSS := {
	"every": 3, "at": 0.25, "kinds": ["slime_king", "shade_lord", "boar_chief"], "spawn_mult": 1.35, "warn": 2.0, "apart": 6.0,
	"counts": [{ "from": 3, "count": 1 }, { "from": 12, "count": 2 }, { "from": 21, "count": 3 }],
	"strength": { "first": 0.5, "grow": 0.2, "most": 1.5, "opens": { "slime_king": 1.0, "shade_lord": 1.4, "boar_chief": 1.0 } },
}

## Each dusk from the night from, the night draws an omen: one row of OMENS, never the one the night before had.
## The first night has none, and nights before from draw nothing from the rng.
const OMEN := { "from": 2 }

## Omens: what tonight is like, besides its row in NIGHTS. name and text are what the screen says of it; the rest
## the rules read through World.mod(), as they read a picked upgrade, so an omen's multiplier and an upgrade's make a
## product. Only multipliers (keys ending in _mult), and kinds: for each enemy kind named, what its share of tonight's
## who is multiplied by. light_mult: the torch's light; burn_mult: fuel burnt per second; wood_mult, berry_mult:
## seconds between logs, between berries (and until the night's first berry); gap_mult: seconds between enemies;
## log_mult: fuel a log gives, bonuses and all. from (optional): the first night it may come, no earlier than the
## kinds it names do.
const OMENS := {
	"fog": { "name": "안개", "text": "빛이 좁고 박쥐가 많음", "light_mult": 0.85, "kinds": { "bat": 2.0 }, "from": 3 },
	"wind": { "name": "바람", "text": "불이 빨리 타고 장작이 잦음", "burn_mult": 1.2, "wood_mult": 0.7, "from": 4 },
	"still": { "name": "고요", "text": "적도 열매도 드묾", "gap_mult": 1.1, "berry_mult": 2.0 },
	"harvest": { "name": "풍년", "text": "장작이 오래 타고 도둑이 많음", "log_mult": 1.2, "kinds": { "thief": 3.0 } },
	"dew": { "name": "이슬", "text": "장작이 덜 타고 열매가 잦음", "log_mult": 0.75, "berry_mult": 0.5 },
	"dark_moon": { "name": "그믐", "text": "빛이 조금 좁고 그림자가 많음", "light_mult": 0.95, "kinds": { "shade": 1.6 }, "from": 4 },
	"sultry": { "name": "무더위", "text": "빛이 조금 넓고 불나방이 많음", "light_mult": 1.08, "kinds": { "moth": 2.5 }, "from": 3 },
}

## Surges: from the night from, packs come besides the steady trickle. Each is one kind (drawn over tonight's who
## among kinds) of one tier, and comes all at once along one edge, ENEMY.with_gap apart; warn seconds before, the
## world picks the edge and says so (the screen points there). packs: how many come in a night and the most one
## holds, from the night of a row (until the next row's). They come at random times, one in each equal part of the
## night between its shares at. Together they are share of the enemies the night would bring without them (fewer when
## most says so), and the trickle comes further apart to make up for makes_up of them, so the night brings about as
## many as before: at most share * (1 - makes_up) more.
## own: what a kind's pack does differently. most: the most it holds on any night (World.pack_size); apart: it comes
## out of the one spot one by one, that many seconds apart, not all at once in a row. Moths have both, so a pack no
## one answers takes own.moth.most * burns of the fuel, over (most - 1) * apart seconds.
const SURGE := {
	"from": 2, "share": 0.3, "makes_up": 0.75, "warn": 2.5, "at": [0.3, 0.9], "kinds": ["slime", "bat", "shade", "thief", "boar", "moth"],
	"own": { "moth": { "most": 6, "apart": 0.5 } },
	"packs": [{ "from": 2, "count": 1, "most": 3 }, { "from": 3, "count": 1, "most": 4 }, { "from": 4, "count": 2, "most": 8 }, { "from": 8, "count": 3, "most": 10 }],
}

const SCORE := { "kill": 10, "log": 5, "dawn": 100 }

## What a run is for: the dawn that ends this night wins it (World.won). The run then goes on for as long as the
## keeper lasts; nothing of the nights changes with it.
const GOAL := { "night": 10 }

## What is kept from run to run beside the records (src/records.gd). opens: character -> the night whose dawn, seen
## by anyone for the first time, opens it; a character not named is open from the start. long: the harder way to
## play a first win opens, the long night: the same run, won only at the dawn that ends this night (src/chooser.gd
## turns it on, main.gd sets World.goal).
const UNLOCKS := { "opens": { "woodcutter": 4, "mage": 7 }, "long": { "night": 15 } }

const ENEMY := {
	"knock": 150.0, "knock_decay": 0.002, "knock_stop": 4.0, "flash": 0.12, "edge": 12.0,
	"steal": 8.0, "split_spread": 6.0, "split_knock": 70.0, "summon_gap": 6.0,
	"with_gap": 10.0, # pixels apart along the edge that a kind and those coming with it (NIGHTS with) appear
	"orbit_lead": 0.4, # radians ahead on its circle a boss that circles the light aims for: it goes round, not in
	"orbit_top": 64.0, # it keeps this far below the top of the field, where the HUD would hide it
	"drum_slack": 2.0, # pixels: a drummer this close to its place on the edge of the light stands still
	"pierce_all": 1000, # what "goes through every enemy" counts as (the mage's camp first_pierce)
}

## Enemy kinds: add a row to add an enemy (and draw <kind>_a and <kind>_b in src/art/sprites.gd).
## target: "torch" walks to the torch and smothers it, "player" hunts you, "log" carries a log off the field, "light"
## walks to the edge of the torch's light and stays there.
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
## edge; blows do not stop it) and stands dazed for rest seconds. count (the boar chief): that many charges in a row,
## rest between them, each lined up afresh; after the last it stands winded for winded seconds, which is when to cut
## it. torch_gap: its line stops that far short of where it would touch the torch, so no charge goes through the
## torch's spot. plough: a log within that many pixels of its body while it charges is pushed along and aside (it
## slides, it is not broken). drops_logs: a keeper the charge hurts loses hold of the logs it carries, and they land
## beside the lane, on the side away from the keeper.
## burns (the moth): reaching the flame it burns up and takes that much fuel with it, the same at every tier; it
## smothers nothing, and one that dies on the way takes nothing. frail: a tier does not raise its hp (a tier's moth is
## only faster and worth more), so one blow fells it on any night.
## spit (the spitter): it hunts the keeper but stops range pixels off; there, on the field, every seconds after its
## last spit it fixes a line at the keeper, puffs up for warn seconds (so a line every every + warn seconds), then
## spits a blob that flies speed pixels a second along the line for reach pixels (or to the field's edge). A blob hurts a keeper its radius touches, and a blow destroys it
## (World.blobs).
## drum (the drummer; target "light"): it stands gap pixels outside the torch's light and beats every beat seconds;
## each beat, every other enemy within radius of it (drummers and decoys excepted) walks speed_mult times as fast
## until its next beat, or until it dies. Two drummers do not add up: an enemy hears one drum.
## bow (the archer), shield (the shieldman), statue (the gargoyle), cling (the leech): the ruins' and the heart's
## kinds, what each key means is in src/sim/foes.gd. reign (the night lord): its patterns are REIGN, its finale
## FINALE (src/sim/boss.gd, realm.gd); final: the boss whose fall ends a journey with finale; unlit: the light never
## counts for it where the keeper's embers burn it (no lit_bonus, no lit_pierce: World._bolts), so the lord takes as long
## to burn from afar as to cut up close (docs/DECISIONS.md).
const ENEMY_TYPES := {
	"slime": { "hp": 40, "speed": 16.0, "radius": 7.0, "target": "torch" },
	"bat": { "hp": 20, "speed": 26.0, "radius": 5.0, "target": "player", "dark_speed_mult": 1.5, "flies": true },
	"shade": { "hp": 40, "speed": 24.0, "radius": 6.0, "target": "player", "dark_proof": true },
	"big_slime": { "hp": 100, "speed": 10.0, "radius": 10.0, "target": "torch", "smother": 2.0, "split_count": 2, "splits_into": "slime" },
	"thief": { "hp": 20, "speed": 40.0, "radius": 6.0, "target": "log", "harmless": true },
	"boar": { "hp": 60, "speed": 18.0, "radius": 7.0, "target": "player",
		"charge": { "every": 3.5, "range": 110.0, "warn": 0.8, "speed": 170.0, "dist": 150.0, "rest": 1.2 } },
	"moth": { "hp": 20, "speed": 36.0, "radius": 4.0, "target": "torch", "harmless": true, "burns": 5.0, "frail": true, "flies": true },
	"spitter": { "hp": 40, "speed": 20.0, "radius": 6.0, "target": "player",
		"spit": { "every": 3.2, "range": 72.0, "warn": 0.8, "speed": 75.0, "reach": 130.0, "radius": 3.0 } },
	"drummer": { "hp": 40, "speed": 22.0, "radius": 6.0, "target": "light",
		"drum": { "gap": 10.0, "beat": 0.5, "radius": 64.0, "speed_mult": 1.3 } },
	"poison_slime": { "hp": 40, "speed": 14.0, "radius": 7.0, "target": "player", "poison": true },
	"archer": { "hp": 40, "speed": 22.0, "radius": 6.0, "target": "player",
		"bow": { "near": 56.0, "far": 100.0, "flee": 1.2, "every": 3.2, "warn": 0.8, "speed": 92.0, "reach": 180.0, "radius": 2.0,
			"torch_from": 160.0, "fuel": 3.0 } },
	"shieldman": { "hp": 60, "speed": 17.0, "radius": 7.0, "target": "player", "heavy": 0.5, "harmless": true,
		"shield": { "arc": 0.3, "turn": 1.6, "every": 4.5, "range": 34.0, "warn": 0.7, "speed": 130.0, "dist": 28.0, "open": 1.8 } },
	"gargoyle": { "hp": 40, "speed": 34.0, "radius": 7.0, "target": "torch",
		"statue": { "look": 0.5, "range": 180.0 } },
	"leech": { "hp": 20, "speed": 36.0, "radius": 4.0, "target": "player", "harmless": true, "flies": true,
		"cling": { "slow": 0.8, "least": 0.55, "bite": 3.0 } },
	"night_lord": {
		"hp": 3400, "speed": 26.0, "radius": 20.0, "target": "player", "heavy": 0.0, "harmless": true,
		"boss": true, "final": true, "name": "밤의 군주", "score": 500, "reign": true, "unlit": true,
	},
	"slime_king": {
		"hp": 320, "speed": 9.0, "radius": 13.0, "target": "torch", "smother": 1.2, "split_count": 2, "splits_into": "big_slime",
		"boss": true, "name": "슬라임 왕", "heavy": 0.15, "summon": { "kind": "slime", "every": 8.0, "count": 2 }, "score": 150,
		"leap": { "every": 5.0, "range": 110.0, "warn": 0.6, "air": 0.45, "shock": 24.0, "torch_gap": 24.0,
			"hops": { "each": 2, "count": 3, "warn": 0.45, "air": 0.3, "shock": 18.0, "reach": 45.0 } },
	},
	"shade_lord": {
		"hp": 360, "speed": 28.0, "radius": 10.0, "target": "torch", "smother": 2.0, "dark_proof": true,
		"boss": true, "name": "그림자 군주", "heavy": 0.2, "summon": { "kind": "shade", "every": 7.0, "count": 2 }, "score": 150,
		"lunge": { "every": 7.0, "warn": 1.0, "speed": 110.0, "stay": 3.5, "ring": 16.0 },
		"split": { "every": 12.0, "first": 4.0, "warn": 0.9, "count": 2, "life": 9.0 },
	},
	"boar_chief": {
		"hp": 400, "speed": 20.0, "radius": 11.0, "target": "player",
		"boss": true, "name": "멧돼지 대장", "heavy": 0.15, "summon": { "kind": "boar", "every": 9.0, "count": 1 }, "score": 150,
		"charge": { "every": 4.0, "range": 400.0, "warn": 1.1, "speed": 190.0, "dist": 260.0, "rest": 0.5,
			"count": 3, "winded": 3.5, "torch_gap": 10.0, "plough": 4.0, "drops_logs": true },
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
## from_night (optional): the torch offers it only from that night on (World.can_offer); before it, the offers are
## drawn as if the row were not there. A row with one goes last, so the rows before it keep their order, and it
## takes no slot (BUILD).
## side: whose power it is, "torch" or "keeper": the side whose slots (BUILD) it takes one of, and the group the
## screen shows it in. rare (optional): it changes how the keeper plays, and is drawn less often (BUILD.rare_weight).
## only (optional): a character (CHARACTERS); the torch offers the row to that character and to no other.
## needs (optional): two upgrades; a combined upgrade, offered only while both are held. It takes no slot and is
## drawn more often than another card (BUILD.combo_weight), so whoever holds the pair soon sees it.
## What the keys of the rows with only or needs mean: guard_invuln, guard_reach, guard_push, guard_damage: a hit the
## keeper takes keeps it from the next one that many seconds longer and throws back every enemy within reach of it
## (push: share of a blow's knockback), doing them that damage (hp); haste, haste_time, haste_attack: after a kill the
## keeper walks haste times as fast for that many seconds, and its attack's times (ATTACK_TIMES) are multiplied by
## haste_attack meanwhile; log_chance: an enemy the keeper's own blow kills leaves a log, that often; carry_bonus:
## logs carried besides the character's carry; pierce_bonus: enemies an ember goes through besides bolt.pierce, and
## pierce_burst: it bursts (bolt.splash) on each of them too, not only where it stops; kindle_reach: an enemy an ember
## kills throws a spark (SPARK) at the nearest other enemy whose body is within that many pixels of it; scorch_every:
## every that many seconds the ember ring burns away the last ember_damage of each enemy in it that is down to that
## much, bosses excepted; beacon_every: the keeper's own blow that lands on an enemy in the torch's light makes the torch fire a
## spark at once, at that enemy if it still lives and else at the nearest enemy a spark can reach, at most once in that
## many seconds, besides the sparks spark_every brings; dash_damage: a dash does that to each enemy it touches, once;
## ember_damage: what the ember ring's scorch takes, never the last of it (an enemy at ember_damage or less is left);
## hp_bonus: max hp added; thorns: what an enemy that hits the keeper takes, prickle: what one pressed up against it
## takes every thorn_every; lit_damage: more a blow does in the light; vamp_heal: hp healed after enough kills.
## feed_reach, feed_push: logs put on the fire throw back every enemy within reach of the torch.
## The sword's combo (COMBO): finisher_full: its finisher goes all the way round; finisher_damage, finisher_reach:
## added to the finisher's blow and reach (the spin upgrade, as the knight has it: the combo already sweeps round
## every third blow, so "every few swings go round" would add nothing); thrust_damage, thrust_reach: added to the
## thrust's; tremor_damage, tremor_reach, tremor_push: the finisher's ground shake does that damage to every enemy
## whose body comes within the finisher's reach and tremor_reach more, thrown back by tremor_push of a blow's knockback.
## The heart's finale (FINALE), where the night lord swallows the torch (World.torchless): by_torch (optional): it works
## only through the burning torch (its ring, its sparks, a log put on it), so the torch does not offer it that night
## (World.can_offer). dark_text (optional, also in levels): what it does instead that night, said on its card then
## (World.card_text): the torch's own numbers carried over onto the lantern and the braziers (src/sim/realm.gd).
const UPGRADES := {
	"slow_burn": { "side": "torch", "name": "느린 불꽃", "text": "연료 소모 -25%", "burn_mult": 0.75,
		"dark_text": "등불 소모 -25%",
		"levels": [{ "text": "연료 소모 -40%", "dark_text": "등불 소모 -40%", "burn_mult": 0.6 }] },
	"big_logs": { "side": "torch", "name": "마른 장작", "text": "장작 연료 +12", "log_bonus": 12.0,
		"dark_text": "화로가 32% 덜 꺼짐",
		"levels": [{ "text": "장작 연료 +20", "dark_text": "화로가 44% 덜 꺼짐", "log_bonus": 20.0 }] },
	"ember_ring": { "side": "torch", "name": "불씨 고리", "text": "횃불 곁의 적을 1.5초마다 체력 20까지 깎음. 불 덮기 -25%",
		"ember_damage": 20, "ember_radius": 26.0, "ember_every": 1.5, "smother_mult": 0.75, "by_torch": true,
		"levels": [{ "text": "더 넓게, 1.2초마다 깎음. 불 덮기 -40%", "ember_radius": 32.0, "ember_every": 1.2, "smother_mult": 0.6 },
			{ "text": "더 넓게, 0.9초마다 깎음. 불 덮기 -50%", "ember_radius": 38.0, "ember_every": 0.9, "smother_mult": 0.5 }] },
	"warm_glow": { "side": "torch", "name": "따뜻한 빛", "text": "빛 안의 적이 40% 느려짐", "glow_slow": 0.6,
		"levels": [{ "text": "빛 안의 적이 55% 느려짐", "glow_slow": 0.45 }] },
	"woodpile": { "side": "torch", "name": "장작더미", "text": "장작이 더 자주, 더 많이 남", "wood_mult": 0.65, "wood_extra": 2,
		"levels": [{ "text": "장작이 훨씬 자주, 더 많이 남", "wood_mult": 0.5, "wood_extra": 3 }] },
	"quick_hands": { "side": "keeper", "name": "날랜 손", "text": "장작을 들어도 느려지지 않음", "carry_full": true,
		"as": { "woodcutter": { "text": "장작을 여럿 들어도 느려지지 않음" } } },
	"long_blade": { "side": "keeper", "name": "긴 칼날", "text": "베기 거리 +8", "reach_bonus": 8.0,
		"levels": [{ "text": "베기 거리 +14", "reach_bonus": 14.0 }],
		"as": { "woodcutter": { "name": "긴 도끼자루", "text": "찍기 거리 +5", "chop_ahead": 5.0,
				"levels": [{ "text": "찍기 거리 +9", "chop_ahead": 9.0 }] },
			"mage": { "name": "먼 불씨", "text": "불씨 거리 +30", "reach_bonus": null, "range_bonus": 30.0,
				"levels": [{ "text": "불씨 거리 +50", "reach_bonus": null, "range_bonus": 50.0 }] } } },
	"bright": { "side": "torch", "name": "밝은 불", "text": "빛 반경 +30%, 빛 안 걷기 +15%", "light_mult": 1.3, "lit_speed_mult": 1.15,
		"dark_text": "등불·화로 빛 반경 +30%, 빛 안 걷기 +15%",
		"levels": [{ "text": "빛 반경 +50%, 빛 안 걷기 +25%", "dark_text": "등불·화로 빛 반경 +50%, 빛 안 걷기 +25%", "light_mult": 1.5, "lit_speed_mult": 1.25 }] },
	"sturdy": { "side": "keeper", "name": "튼튼한 몸", "text": "최대 체력 +20, 체력 20 회복", "hp_bonus": 20,
		"levels": [{ "hp_bonus": 40 }, { "hp_bonus": 60 }] },
	"thorns": { "side": "keeper", "name": "가시 망토", "text": "때린 적에게 피해 20, 붙은 적은 1초마다 찔림", "thorns": 20, "prickle": 20,
		"thorn_every": 1.0, "thorn_reach": 6.0,
		"levels": [{ "text": "때린 적에게 피해 40, 붙은 적은 0.7초마다 찔림", "thorns": 40, "thorn_every": 0.7 }] },
	"wide_swing": { "side": "keeper", "name": "넓은 베기", "text": "베기 범위가 넓어짐", "arc_bonus": -0.5,
		"levels": [{ "text": "베기 범위가 더 넓어짐", "arc_bonus": -0.8 }],
		"as": { "woodcutter": { "name": "넓게 찍기", "text": "찍기 반경 +3", "arc_bonus": null, "chop_radius": 3.0,
				"levels": [{ "text": "찍기 반경 +5", "arc_bonus": null, "chop_radius": 5.0 }] },
			"mage": { "name": "큰 불씨", "text": "불씨 반경 +2", "arc_bonus": null, "bolt_bonus": 2.0,
				"levels": [{ "text": "불씨 반경 +3.5", "arc_bonus": null, "bolt_bonus": 3.5 }] } } },
	"fire_blade": { "side": "keeper", "name": "불붙은 칼", "text": "빛 안에서 베면 피해 +20", "lit_damage": 20,
		"levels": [{ "text": "빛 안에서 베면 피해 +40", "lit_damage": 40 }],
		"as": { "woodcutter": { "name": "불붙은 도끼", "text": "빛 안에서 찍으면 피해 +20", "levels": [{ "text": "빛 안에서 찍으면 피해 +40" }] },
			"mage": { "name": "타오르는 불씨", "text": "빛 안의 적을 맞히면 피해 +20", "levels": [{ "text": "빛 안의 적을 맞히면 피해 +40" }] } } },
	"dash": { "side": "keeper", "rare": true, "name": "돌진", "text": "Shift로 돌진, 그동안 무적 (1.2초마다)", "dash_every": 1.2,
		"levels": [{ "text": "Shift로 돌진, 그동안 무적 (0.7초마다)", "dash_every": 0.7 }],
		"as": { "mage": { "name": "순간이동", "text": "Shift로 순간이동, 잠깐 무적 (1.2초마다)",
				"levels": [{ "text": "Shift로 순간이동, 잠깐 무적 (0.7초마다)" }] },
			"woodcutter": { "name": "빠른 던지기", "text": "장작 던지기 0.7초마다", "dash_every": 0.7,
				"levels": [{ "text": "장작 던지기 0.45초마다", "dash_every": 0.45 }] } } },
	"spin": { "side": "keeper", "rare": true, "name": "회전 베기", "text": "마무리가 한 바퀴 돌고 피해 +10", "finisher_full": true,
		"finisher_damage": 10,
		"levels": [{ "text": "마무리가 한 바퀴 돌고 피해 +10, 거리 +4", "finisher_reach": 4.0 }],
		"as": { "woodcutter": { "name": "회전 도끼", "text": "도끼질 3번마다 한 바퀴 휘두름", "finisher_full": null, "finisher_damage": null,
				"spin_every": 3, "levels": [{ "text": "도끼질 2번마다 한 바퀴 휘두름", "finisher_reach": null, "spin_every": 2 }] },
			"mage": { "name": "세 갈래 불씨", "text": "3번 쏠 때마다 불씨 셋을 부채꼴로 쏨", "finisher_full": null, "finisher_damage": null,
				"spread_every": 3,
				"levels": [{ "text": "2번 쏠 때마다 불씨 셋을 부채꼴로 쏨", "finisher_reach": null, "spread_every": 2 }] } } },
	"spark": { "side": "torch", "name": "불씨 화살", "text": "횃불이 2.5초마다 빛 안의 적을 쏨", "spark_every": 2.5, "by_torch": true,
		"levels": [{ "text": "횃불이 1.6초마다 빛 안의 적을 쏨", "spark_every": 1.6 },
			{ "text": "횃불이 1.2초마다 빛 안의 적을 쏨", "spark_every": 1.2 }] },
	"vampire": { "side": "keeper", "name": "흡혈 칼날", "text": "칼 처치 8번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%",
		"vamp_heal": 20, "vamp_kills": 8, "vamp_grow": 1.25, "vamp_from": 4,
		"levels": [{ "text": "칼 처치 5번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%", "vamp_kills": 5 }],
		"as": { "woodcutter": { "name": "흡혈 도끼", "text": "도끼 처치 8번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%",
				"levels": [{ "text": "도끼 처치 5번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%" }] },
			"mage": { "name": "흡혈 불씨", "text": "불씨 처치 8번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%",
				"levels": [{ "text": "불씨 처치 5번마다 체력 20 회복. 5번째 밤부터 밤마다 횟수 +25%" }] } } },
	"big_torch": { "side": "torch", "name": "큰 횃불", "text": "최대 연료 +30, 새벽에 그만큼 더 채움", "fuel_bonus": 30.0,
		"dark_text": "등불이 30% 오래 감",
		"levels": [{ "text": "최대 연료 +60, 새벽에 그만큼 더 채움", "dark_text": "등불이 60% 오래 감", "fuel_bonus": 60.0 }] },
	"guard": { "side": "keeper", "only": "knight", "name": "굳센 방패", "text": "맞으면 무적 +0.6초, 곁의 적을 밀치고 피해 20",
		"guard_invuln": 0.6, "guard_reach": 30.0, "guard_push": 1.5, "guard_damage": 20,
		"levels": [{ "text": "맞으면 무적 +1초, 더 멀리 밀치고 피해 40", "guard_invuln": 1.0, "guard_reach": 42.0, "guard_damage": 40 }] },
	"pierce_thrust": { "side": "keeper", "only": "knight", "rare": true, "name": "꿰뚫는 찌르기", "text": "찌르기 거리 +12, 피해 +20", "thrust_damage": 20,
		"thrust_reach": 12.0, "levels": [{ "text": "찌르기 거리 +18, 피해 +40", "thrust_damage": 40, "thrust_reach": 18.0 }] },
	"tremor": { "side": "keeper", "only": "knight", "rare": true, "name": "땅울림", "text": "마무리의 땅울림이 둘레의 적에게 피해 40",
		"tremor_damage": 40, "tremor_reach": 24.0, "tremor_push": 1.2,
		"levels": [{ "text": "마무리의 땅울림이 둘레의 적에게 피해 60, 더 멀리 밀침", "tremor_damage": 60, "tremor_push": 2.0 }] },
	"momentum": { "side": "keeper", "only": "knight", "name": "기세", "text": "처치하면 3초 동안 걷기 +25%, 베기 간격 -30%",
		"haste": 1.25, "haste_time": 3.0, "haste_attack": 0.7,
		"levels": [{ "text": "처치하면 4초 동안 걷기 +40%, 베기 간격 -30%", "haste": 1.4, "haste_time": 4.0 }] },
	"splitter": { "side": "keeper", "only": "woodcutter", "name": "쪼개기", "text": "도끼로 처치한 적이 8% 확률로 장작을 남김", "log_chance": 0.08,
		"levels": [{ "text": "도끼로 처치한 적이 14% 확률로 장작을 남김", "log_chance": 0.14 }] },
	"big_pack": { "side": "keeper", "only": "woodcutter", "name": "큰 지게", "text": "장작을 하나 더 듦", "carry_bonus": 1,
		"levels": [{ "text": "장작을 둘 더 듦", "carry_bonus": 2 }] },
	"piercing": { "side": "keeper", "only": "mage", "name": "꿰뚫는 불씨", "text": "불씨가 적 하나를 더 꿰뚫고, 그때마다 터짐", "pierce_bonus": 1, "pierce_burst": true,
		"levels": [{ "text": "불씨가 적 둘을 더 꿰뚫고, 그때마다 터짐", "pierce_bonus": 2 }] },
	"kindle": { "side": "keeper", "only": "mage", "name": "튀는 불씨", "text": "불씨로 처치하면 가까운 적에게 작은 불씨가 튐", "kindle_reach": 40.0,
		"levels": [{ "text": "불씨로 처치하면 더 먼 적에게도 작은 불씨가 튐", "kindle_reach": 64.0 }] },
	"scorch": { "side": "torch", "needs": ["ember_ring", "warm_glow"], "name": "화염 고리", "text": "불씨 고리가 4초마다 체력 20인 적을 태움 (보스 제외)", "scorch_every": 4.0, "by_torch": true },
	"beacon": { "side": "torch", "needs": ["spark", "fire_blade"], "name": "불 표적", "text": "빛 안의 적을 베면 횃불도 그 적이나 곁의 적을 쏨 (1초마다)", "beacon_every": 1.0, "by_torch": true,
		"as": { "woodcutter": { "text": "빛 안의 적을 찍으면 횃불도 그 적이나 곁의 적을 쏨 (1초마다)" },
			"mage": { "text": "빛 안의 적을 맞히면 횃불도 그 적이나 곁의 적을 쏨 (1초마다)" } } },
	"bramble": { "side": "keeper", "needs": ["dash", "thorns"], "name": "가시 돌진", "text": "돌진으로 스친 적에게 피해 40", "dash_damage": 40,
		"as": { "mage": { "name": "가시 순간이동", "text": "순간이동으로 지나친 적에게 피해 40" },
			"woodcutter": { "name": "가시 장작", "text": "던진 장작의 피해 +40" } } },
	"blast": { "side": "torch", "needs": ["big_logs", "woodpile"], "name": "장작 폭발", "text": "장작을 넣으면 횃불 곁의 적이 밀려남", "feed_reach": 40.0, "feed_push": 1.5, "by_torch": true },
	"swift": { "side": "keeper", "name": "빠른 칼놀림", "text": "베기 간격 -30%", "attack_mult": 0.7, "from_night": 10,
		"levels": [{ "text": "베기 간격 -45%", "attack_mult": 0.55 },
			{ "text": "베기 간격 -60%, 닿는 적을 저절로 벰", "attack_mult": 0.4, "auto_attack": true }],
		"as": { "woodcutter": { "name": "빠른 도끼질", "text": "도끼질 간격 -30%",
				"levels": [{ "text": "도끼질 간격 -45%" }, { "text": "도끼질 간격 -60%, 닿는 적을 저절로 찍음" }] },
			"mage": { "name": "잦은 불씨", "text": "쏘는 간격 -20%", "attack_mult": 0.8,
				"levels": [{ "text": "쏘는 간격 -35%", "attack_mult": 0.65 },
					{ "text": "쏘는 간격 -50%, 닿는 적에게 저절로 쏨", "attack_mult": 0.5 }] } } },
}

## The build: what a keeper can hold. slots: how many different upgrades of each side; once a side is full the torch
## offers only further levels of what that side holds (an upgrade with from_night takes no slot and is offered all
## the same). rerolls: how many times in a run an offer can be drawn again (World.step's "reroll"). rare_weight: a
## rare upgrade's chance of being drawn, against 1 for any other; combo_weight: a combined upgrade's (a row with
## needs). The torch has the more slots (docs/DECISIONS.md).
const BUILD := { "slots": { "torch": 6, "keeper": 4 }, "rerolls": 2, "rare_weight": 0.5, "combo_weight": 5.0 }

## What the torch gives when it has fewer upgrades to offer than NIGHT.offer_size: the offer is filled up from these,
## drawn as upgrades are. Taken, one acts once, now, and is gone: it takes no slot and is not part of the build
## (World.picks). fuel: fuel added; heal: hp healed; logs: logs dropped round the torch, log_at pixels from it
## (where logs fall by themselves: WOOD.keep_away); score: points added. Small on purpose: they come when a build is
## done. One that only heals is left out while the keeper is unhurt (World.can_fill); the others can always come, and
## there are NIGHT.offer_size of those, so an offer is never short of a card (in the finale's dark there may be only
## two: World.can_fill). dark_text: as an upgrade's, in the finale.
const FILLERS := {
	"kindling": { "name": "불쏘시개", "text": "연료 +30 (가득 차면 거기까지)", "fuel": 30.0,
		"dark_text": "등불 +30% (가득 차면 거기까지)" },
	"rest": { "name": "숨 고르기", "text": "체력 20 회복", "heal": 20 },
	"spare_log": { "name": "장작 하나", "text": "횃불 곁에 장작이 떨어짐", "logs": 1, "log_at": 48.0 },
	"tale": { "name": "밤의 이야기", "text": "횃불의 옛이야기. 점수 +50", "score": 50 },
}

## The keeper's numbers that time its attack (PLAYER): the attack_mult upgrade (swift) shortens them all alike, so a
## faster swing lands at the same share of it (World.stat); so does haste_attack, for a while after a kill.
const ATTACK_TIMES := ["attack_time", "attack_hit_at", "attack_hit_until"]

## Journey (여정): regions with a set number of nights, the last one a boss night; endless (끝없는 밤) is the game
## with no region, exactly as it has always been (the replay's and the balance tool's; the map offers each region's
## own endless instead, REGION_ENDLESS). A region row: name, short (its name on the leaderboard's tabs and in a run's
## line: "숲 끝없는 밤"), nights, text (one line about what is new there),
## after (the region that must be cleared first, "" for none), bosses (night -> { kinds or turn, strength }: who comes
## that night, through the boss system, as strong as strength makes them: kinds named, or the boss at that turn of
## the run's own order (World.boss_order); a region has bosses only on these nights),
## clear_shards (Ember shards for clearing it, SHARDS). Optional: nights_table (its own NIGHTS rows, one per night; the
## endless table otherwise), light_mult (the torch's light radius in its fog), bog (mud patches, below), summon (boss
## kind -> the kind it calls there instead of its own), look (how src/art/painter.gd paints its ground), wood_mult
## (the seconds between logs multiplied: its layouts' obstacles slow the hauling, src/sim/terrain.gd), climb (the heart:
## a climb up the castle road, Config.CLIMB).
## A region is cleared on its last night: at dawn with every boss of that night dead. Until they are, dawn waits.
## bog: count patches of mud, round, each of a radius from radius[0] to radius[1], laid from the run's seed at least
## keep_away pixels (edge) from the torch, apart pixels from each other and inside the field (tries spots each); the
## keeper walks slow times as fast
## inside one, and enemies that walk (not those that fly) enemy_slow times as fast.
const SWAMP_NIGHTS := [
	{ "burn": 2.65, "spawn": [2.8, 1.9], "who": { "slime": 0.55, "bat": 0.2, "poison_slime": 0.25 } },
	{ "burn": 3.05, "spawn": [2.35, 1.6], "who": { "slime": 0.45, "bat": 0.2, "thief": 0.1, "poison_slime": 0.25 } },
	{ "burn": 3.6, "spawn": [1.52, 1.02], "who": { "slime": 0.35, "bat": 0.15, "thief": 0.1, "shade": 0.15, "poison_slime": 0.25 } },
	{ "burn": 4.0, "spawn": [1.33, 0.87], "who": { "slime": 0.3, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.25 } },
	{ "burn": 4.3, "spawn": [1.18, 0.76], "who": { "slime": 0.3, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.25 } },
	{ "burn": 4.6, "spawn": [1.06, 0.7], "who": { "slime": 0.25, "bat": 0.15, "thief": 0.1, "shade": 0.15, "big_slime": 0.05, "poison_slime": 0.3 } },
]
## The ruins' and the heart's own nights (REGIONS' nights_table), as SWAMP_NIGHTS. The heart's last row is its boss
## night: only what hunts the keeper comes then, for the torch is gone (FINALE).
const RUINS_NIGHTS := [
	{ "burn": 2.6, "spawn": [3.0, 2.1], "who": { "slime": 0.6, "bat": 0.15, "archer": 0.1, "shieldman": 0.15 } },
	{ "burn": 3.1, "spawn": [2.4, 1.65], "who": { "slime": 0.5, "bat": 0.15, "thief": 0.1, "archer": 0.12, "shieldman": 0.13 } },
	{ "burn": 3.3, "spawn": [2.2, 1.5], "who": { "slime": 0.42, "bat": 0.1, "thief": 0.1, "archer": 0.13, "shieldman": 0.13, "gargoyle": 0.12 } },
	{ "burn": 3.8, "spawn": [1.55, 1.02], "who": { "slime": 0.38, "bat": 0.1, "thief": 0.08, "shade": 0.08, "archer": 0.13, "shieldman": 0.12, "gargoyle": 0.11 } },
	{ "burn": 4.1, "spawn": [1.5, 1.0], "who": { "slime": 0.36, "bat": 0.1, "thief": 0.08, "shade": 0.08, "archer": 0.14, "shieldman": 0.13, "gargoyle": 0.11 } },
	{ "burn": 4.3, "spawn": [1.45, 0.97], "who": { "slime": 0.34, "bat": 0.1, "thief": 0.08, "shade": 0.08, "archer": 0.14, "shieldman": 0.14, "gargoyle": 0.12 } },
]
const HEART_NIGHTS := [
	{ "burn": 2.8, "spawn": [2.8, 1.9], "who": { "slime": 0.5, "archer": 0.12, "shieldman": 0.13, "leech": 0.25 } },
	{ "burn": 3.3, "spawn": [2.15, 1.45], "who": { "slime": 0.42, "archer": 0.13, "shieldman": 0.13, "gargoyle": 0.1, "leech": 0.22 } },
	{ "burn": 3.6, "spawn": [1.9, 1.25], "who": { "slime": 0.38, "bat": 0.08, "archer": 0.13, "shieldman": 0.12, "gargoyle": 0.11, "leech": 0.18 } },
	{ "burn": 3.9, "spawn": [1.6, 1.08], "who": { "slime": 0.38, "bat": 0.08, "archer": 0.13, "shieldman": 0.12, "gargoyle": 0.11, "leech": 0.18 } },
	{ "burn": 3.0, "spawn": [4.5, 3.5], "who": { "bat": 0.3, "archer": 0.25, "shieldman": 0.2, "leech": 0.25 } },
]
const REGIONS := {
	"forest": {
		"name": "어두운 숲", "short": "숲", "nights": 5, "text": "짐승이 차지한 숲. 3·5번째 밤에 보스 등장", "after": "",
		"bosses": { 3: { "turn": 0, "strength": 0.6 }, 5: { "turn": 1, "strength": 1.0 } },
		"clear_shards": 60, "wood_mult": 0.88,
	},
	"swamp": {
		"name": "안개 늪", "short": "늪", "nights": 6, "text": "군주의 숨이 고인 늪. 빛이 좁고 진흙이 발을 잡음. 독 슬라임 출몰", "after": "forest",
		"bosses": { 3: { "kinds": ["shade_lord"], "strength": 0.5 }, 6: { "kinds": ["slime_king"], "strength": 2.4 } },
		"clear_shards": 100, "nights_table": SWAMP_NIGHTS, "light_mult": 0.82, "look": "swamp", "wood_mult": 0.92,
		"summon": { "slime_king": "poison_slime" },
		"bog": { "count": 6, "radius": [13.0, 22.0], "keep_away": 34.0, "apart": 6.0, "tries": 20, "slow": 0.6, "enemy_slow": 0.7 },
	},
	"ruins": {
		"name": "무너진 성터", "short": "성터", "nights": 6, "text": "해를 지키던 옛 성. 벽이 길을 막음. 궁수, 방패병, 석상 출몰", "after": "swamp",
		"bosses": { 3: { "kinds": ["boar_chief"], "strength": 0.6 }, 6: { "kinds": ["shade_lord"], "strength": 1.6 } },
		"clear_shards": 140, "nights_table": RUINS_NIGHTS, "look": "ruins", "wood_mult": 1.1,
		"summon": { "shade_lord": "shieldman", "boar_chief": "archer" },
		"rubble": { "count": 6, "sizes": [Vector2(34.0, 9.0), Vector2(9.0, 30.0), Vector2(20.0, 14.0)], "keep_away": 52.0,
			"apart": 20.0, "edge": 22.0, "tries": 30 },
	},
	"heart": {
		"name": "어둠의 심장", "short": "심장", "nights": 5, "text": "해가 갇힌 곳. 마지막 밤에 군주가 횃불을 삼킴", "after": "ruins",
		"bosses": { 5: { "kinds": ["night_lord"], "strength": 1.0, "at": 0.03 } },
		"clear_shards": 250, "nights_table": HEART_NIGHTS, "look": "heart", "light_mult": 0.9, "finale": true, "climb": true,
	},
}

## A region's endless (끝없는 밤: World.endless with a region; its first clear opens it, src/meta.gd): the region's
## ground, look, enemies, omens and hazards, its nights in order and then on past its table the way endless goes on
## past NIGHTS (LATER_NIGHTS: a heavier burn, a shorter gap; tiers by TIER_NIGHTS), and never a clear. Its boss nights
## come round again every REGIONS nights (the forest's 3rd and 5th: the 8th and 10th, the 13th and 15th, ...), a
## turn-taking boss going on to the next kind of the run's boss order, each round's bosses boss_grow more as strong
## as the first round's (boss_most times at most). The heart's endless is played in the throne room (one screen, no
## climb), and its last night, the night lord's, comes round with the rest: the lord swallows the torch, and when it
## falls the torch comes back and dawn comes at once. A finale region's last table row is the lord's: its other nights
## past the table use the row before it. No gear, no mastery, no chests; the night-goal win (GOAL, the long night) as
## endless has it.
const REGION_ENDLESS := { "boss_grow": 0.25, "boss_most": 3.0 }

## 숙련 (mastery): every clear of a region raises the level its next runs there are played at, up to most (the
## journey's map lets the player go back down: src/meta.gd keeps both). A level is a run input like the seed. Level
## n (from 1) uses row n: what comes out of the dark is drawn over tiers' shares (tier 1, 2, 3; Config.TIERS: harder
## and worth more), the gap between enemies is multiplied by spawn, and the night's bosses are boss_strength more per
## level as strong; the run's shards are shards more per level (World.shards), and its chests draw rarer (GEAR_CHESTS'
## weights, a row a level). The last levels, for a keeper who has bought the whole camp, add one plain rule each
## (optional; none without): berry (the seconds between berries multiplied: World.berry_every) and hurt (hp more that
## every hit the keeper takes costs: World.reset). text: what the map says the level adds (src/ui.gd).
## Endless has no mastery.
const MASTERY := {
	"most": 5, "shards": 0.25, "boss_strength": 0.1,
	"levels": [
		{ "spawn": 0.95, "tiers": [0.9, 0.1, 0.0], "text": "적이 세고 많음" },
		{ "spawn": 0.91, "tiers": [0.8, 0.18, 0.02], "text": "적이 세고 많음" },
		{ "spawn": 0.84, "tiers": [0.62, 0.3, 0.08], "text": "적이 세고 많음" },
		{ "spawn": 0.8, "tiers": [0.5, 0.36, 0.14], "berry": 1.6, "text": "열매도 드묾" },
		{ "spawn": 0.76, "tiers": [0.4, 0.4, 0.2], "berry": 1.6, "hurt": 10, "text": "맞으면 -30" },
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
## shards, what the camp says it does, and value: vigor (hp added to the character's), kindling (share more of
## the torch's starting fuel), haul (carry_speed multiplied, and pixels added to how far the keeper reaches for a log
## or a berry: grab_bonus), stride (the keeper's walking speed with empty hands multiplied), sweet_berry (hp a
## berry heals besides BERRY.heal; every: the seconds between berries multiplied), near_wood (a log that falls by
## itself lands value times as far from the torch, never nearer than WOOD.keep_away), reroll (rerolls added to the
## run's own, Config.BUILD.rerolls), banked (for the first value seconds of every night the torch burns mult times as
## fast), head_start (one small upgrade drawn at random from its from and taken value levels, before the first offer),
## gleaning (the run's shards, mastery's share and all, value more: World.shards), room (slots added to each side's
## BUILD.slots: keeper, torch), second_wind (once a run, a keeper that falls gets up with value hp, unhurtable for
## invuln seconds, and throws back what stands within reach of it, push of a blow's knockback).
## World applies them on top of the character's stats (World.run_stats) or where they act, from the levels the run
## starts with, so the same profile gives the same run. after (optional): a region (REGIONS) that must be cleared
## before the item can be bought (src/meta.gd). The order here is the camp's order: the cheap first.
## On the heart's finale, with the torch swallowed, the items that act through the torch (kindling, banked, near_wood,
## and CAMP_CHARACTERS' dry_wood, ember_axe, hand_lamp) act on the lantern and the braziers instead: src/sim/realm.gd's
## stand-ins. Their words stay as they are (docs/DECISIONS.md has the table).
const CAMP := {
	"vigor": { "name": "밥심", "levels": [
		{ "cost": 40, "text": "최대 체력 +20", "value": 20 }, { "cost": 110, "text": "최대 체력 +40", "value": 40 }] },
	"kindling": { "name": "미리 지핀 불", "levels": [
		{ "cost": 30, "text": "시작 연료 +10%", "value": 0.1 }, { "cost": 80, "text": "시작 연료 +20%", "value": 0.2 },
		{ "cost": 150, "text": "시작 연료 +30%", "value": 0.3 }] },
	"haul": { "name": "나르는 요령", "levels": [
		{ "cost": 35, "text": "장작 들고 걷기 +5%, 줍는 거리 +1", "value": 1.05, "grab_bonus": 1.0 },
		{ "cost": 90, "text": "장작 들고 걷기 +10%, 줍는 거리 +2", "value": 1.1, "grab_bonus": 2.0 }] },
	"stride": { "name": "날랜 걸음", "levels": [
		{ "cost": 35, "text": "빈손 걷기 +2%", "value": 1.02 },
		{ "cost": 80, "text": "빈손 걷기 +3%", "value": 1.03 },
		{ "cost": 150, "text": "빈손 걷기 +5%", "value": 1.05 }] },
	"sweet_berry": { "name": "단 열매", "levels": [
		{ "cost": 40, "text": "열매가 15% 자주 남", "value": 0, "every": 0.85 },
		{ "cost": 110, "text": "열매가 15% 자주 나고 체력 40 회복", "value": 20, "every": 0.85 }] },
	"near_wood": { "name": "가까운 장작", "levels": [
		{ "cost": 45, "text": "장작이 횃불에 4% 가까이 남", "value": 0.96 },
		{ "cost": 110, "text": "장작이 횃불에 8% 가까이 남", "value": 0.92 }] },
	"reroll": { "name": "다시 뽑기", "levels": [
		{ "cost": 50, "text": "판마다 다시 뽑기 +1번", "value": 1 },
		{ "cost": 130, "text": "판마다 다시 뽑기 +2번", "value": 2 },
		{ "cost": 200, "text": "판마다 다시 뽑기 +3번", "value": 3 }] },
	"banked": { "name": "묻어 둔 숯불", "levels": [
		{ "cost": 50, "text": "밤마다 첫 6초는 연료 소모 -50%", "value": 6.0, "mult": 0.5 },
		{ "cost": 120, "text": "밤마다 첫 10초는 연료 소모 -50%", "value": 10.0, "mult": 0.5 },
		{ "cost": 200, "text": "밤마다 첫 14초는 연료 소모 -50%", "value": 14.0, "mult": 0.5 }] },
	"head_start": { "name": "첫 힘", "from": ["long_blade", "thorns", "dash", "wide_swing"], "levels": [
		{ "cost": 70, "text": "지기의 힘 하나를 갖고 시작", "value": 1 },
		{ "cost": 180, "text": "지기의 힘 하나를 2단계로 갖고 시작", "value": 2 }] },
	"gleaning": { "name": "이삭줍기", "levels": [
		{ "cost": 60, "text": "얻는 불씨 조각 +10%", "value": 0.1 },
		{ "cost": 160, "text": "얻는 불씨 조각 +20%", "value": 0.2 },
		{ "cost": 300, "text": "얻는 불씨 조각 +30%", "value": 0.3 }] },
	"room": { "name": "넓은 품", "after": "forest", "levels": [
		{ "cost": 160, "text": "지기의 힘 칸 +1", "value": 1, "keeper": 1, "torch": 0 },
		{ "cost": 340, "text": "횃불의 힘 칸도 +1", "value": 2, "keeper": 1, "torch": 1 }] },
	"second_wind": { "name": "다시 일어서기", "after": "forest", "levels": [
		{ "cost": 200, "text": "쓰러지면 체력 20으로 일어남 (판마다 1번)", "value": 20, "invuln": 2.5, "reach": 40.0, "push": 1.5 },
		{ "cost": 300, "text": "일어날 때 무적 4초, 더 멀리 밀침 (판마다 1번)", "value": 20, "invuln": 4.0, "reach": 60.0, "push": 2.0 }] },
}


## The camp's items for one character each (src/meta.gd keeps them under its id), applied only when that character
## keeps the torch, through the same path as CAMP (World.run_stats), rows as CAMP's. What each value does:
## knight: sweep (the combo's finisher, COMBO's heavy blow, does value damage more), long_arm (pixels more reach), vigil (hp dawn heals besides DAWN.heal), ward (the first value
## hits each night do not hurt), bane (every value-th blow the sword lands on a boss does damage more);
## woodcutter: dry_wood (fuel more each log it brings adds: its log_bonus), wide_chop (pixels more on the round its
## axe comes down on), quick_chop (the times of its chop, ATTACK_TIMES, multiplied), ember_axe (fuel the torch gains
## for each enemy the axe kills), log_guard (the first value hits each night that land while it carries a log cost
## that log, not its hp); mage: big_splash (pixels more on its embers' burst), far_ember (pixels further its embers
## fly), hand_lamp (an enemy whose body comes within value pixels of the mage is struck by its embers as if it stood
## in the torch's light: the light's damage and pierce, and the dark no longer shields it), first_pierce (the first
## ember it fires each night goes through every enemy), flare (a hit that costs it hp bursts round it: value
## damage to every enemy within reach, thrown back by push of a blow's knockback).
const CAMP_CHARACTERS := {
	"knight": {
		"sweep": { "name": "휘도는 칼", "levels": [
			{ "cost": 50, "text": "마무리 피해 +5", "value": 5 },
			{ "cost": 120, "text": "마무리 피해 +10", "value": 10 }] },
		"long_arm": { "name": "긴 팔", "levels": [
			{ "cost": 45, "text": "베기 거리 +3", "value": 3.0 }, { "cost": 110, "text": "베기 거리 +6", "value": 6.0 }] },
		"vigil": { "name": "불침번", "levels": [
			{ "cost": 50, "text": "새벽에 체력 20 더 회복", "value": 20 },
			{ "cost": 130, "text": "새벽에 체력 40 더 회복", "value": 40 }] },
		"ward": { "name": "횃불의 가호", "levels": [
			{ "cost": 150, "text": "밤마다 첫 타격을 막음", "value": 1 }] },
		"bane": { "name": "보스 사냥꾼", "levels": [
			{ "cost": 70, "text": "보스 베기 5번마다 피해 +20", "value": 5, "damage": 20 },
			{ "cost": 160, "text": "보스 베기 4번마다 피해 +20", "value": 4, "damage": 20 }] },
	},
	"woodcutter": {
		"dry_wood": { "name": "나무 보는 눈", "levels": [
			{ "cost": 50, "text": "장작 연료 +2", "value": 2.0 }, { "cost": 120, "text": "장작 연료 +4", "value": 4.0 }] },
		"wide_chop": { "name": "넓은 도끼날", "levels": [
			{ "cost": 45, "text": "찍기 반경 +2", "value": 2.0 }, { "cost": 110, "text": "찍기 반경 +4", "value": 4.0 }] },
		"quick_chop": { "name": "손에 익은 도끼", "levels": [
			{ "cost": 50, "text": "도끼질 간격 -5%", "value": 0.95 },
			{ "cost": 130, "text": "도끼질 간격 -10%", "value": 0.9 }] },
		"ember_axe": { "name": "숯 도끼", "levels": [
			{ "cost": 150, "text": "도끼 처치마다 연료 +2", "value": 2.0 }] },
		"log_guard": { "name": "장작 방패", "levels": [
			{ "cost": 70, "text": "들고 맞으면 체력 대신 장작을 잃음 (밤마다 1번)", "value": 1 },
			{ "cost": 160, "text": "들고 맞으면 체력 대신 장작을 잃음 (밤마다 2번)", "value": 2 }] },
	},
	"mage": {
		"big_splash": { "name": "번지는 불", "levels": [
			{ "cost": 50, "text": "터지는 반경 +2", "value": 2.0 }, { "cost": 120, "text": "터지는 반경 +4", "value": 4.0 }] },
		"far_ember": { "name": "멀리 쏘기", "levels": [
			{ "cost": 45, "text": "불씨 거리 +8", "value": 8.0 }, { "cost": 110, "text": "불씨 거리 +15", "value": 15.0 }] },
		"hand_lamp": { "name": "손등불", "levels": [
			{ "cost": 50, "text": "곁의 적은 빛 밖에서도 빛 안처럼 맞음 (반경 16)", "value": 16.0 },
			{ "cost": 130, "text": "곁의 적은 빛 밖에서도 빛 안처럼 맞음 (반경 24)", "value": 24.0 }] },
		"first_pierce": { "name": "꿰뚫는 첫 발", "levels": [
			{ "cost": 150, "text": "밤마다 처음 쏜 불씨는 모든 적을 꿰뚫음", "value": 1 }] },
		"flare": { "name": "불꽃 터뜨리기", "levels": [
			{ "cost": 70, "text": "맞으면 곁의 적을 밀치고 피해 20 (반경 22)", "value": 20, "reach": 22.0, "push": 1.5 },
			{ "cost": 160, "text": "맞으면 곁의 적을 밀치고 피해 20 (반경 30)", "value": 20, "reach": 30.0, "push": 1.5 }] },
	},
}


## The rubble of the ruins (REGIONS' rubble): count broken walls, each one of sizes (either way round), laid from the
## run's seed wholly on the field at least edge pixels in from it, keep_away from the torch and apart from each other.
## The keeper and what walks cannot pass through one (World.push_out); what walks goes round it (World.detour); what
## flies goes over; an arrow breaks on it. Logs and berries never fall on one. around: pixels past a wall's corner
## (beyond the walker's body) that a detour aims for; there: this close to that corner it counts as there (more than
## the bot's dead zone); skin: a straight way to a corner may pass this close to the wall past the walker's body.
const RUBBLE := { "around": 4.0, "there": 3.0, "skin": 0.5 }

## The ground of each journey region (src/sim/terrain.gd): one of its layouts, drawn from the run's seed, says where the
## torch stands and what blocks the way. Endless has none and draws nothing. Every obstacle is a wall (World.walls):
## the keeper and what walks cannot pass it and walk round it (Realm.push_out, detour), what flies goes over it.
## kinds: the obstacles drawn from a sprite (src/art/sprites.gd's ob_<kind>, its footprint size and a shadow row more
## under it): size is what blocks; turn: it may lie the other way round too (half of them do); parts: the walls of
## one that is several (an arch's two pillars; the way between them is open), from its top-left. low: kinds that an
## arrow flies over (water, a fissure), not into. The others (rubble, ridge, water, fissure, rampart) are laid at the
## size their layout gives and painted to it (src/art/terrain_painter.gd).
## A layout row: torch (where it stands) and jitter (how far either way, seeded); then any of grove (a Rect2: the
## forest's edge, where grove_share of the logs fall), line (a broken line of one kind across the field: x or y, the
## kind, width, gaps, gap: how wide each gap is, sway: how far its place may move; near_side: its torch's side is the
## grove), bog (mud pools, as REGIONS' bog:
## count, radius, keep_away), ring (pools round the torch: count, radius, at: how far out, open: how many left out),
## court (rubble walls round the torch: half (its half size), gate (each side's gap), corner (how far open each
## corner is)), colonnade (pillars in rows: rows (y off the torch), from, to, step), rubble (REGIONS.ruins.rubble's count),
## scatter (kind -> count, each placed keep_away from the torch, apart from the rest, edge in from the field),
## grove_scatter (the same, inside the grove). near: how far past tonight's arena a wall is still one that what
## walks there goes round (World.walls_near).
const TERRAIN := {
	"near": 120.0, "grove_share": 0.5, "keep_away": 46.0, "apart": 26.0, "edge": 14.0, "tries": 30, "start": Vector2(0.0, 30.0),
	"kinds": {
		"log": { "size": Vector2(38.0, 8.0), "turn": true },
		"bush": { "size": Vector2(16.0, 10.0) },
		"rock": { "size": Vector2(15.0, 10.0) },
		"reeds": { "size": Vector2(22.0, 10.0) },
		"stump": { "size": Vector2(12.0, 10.0) },
		"pillar": { "size": Vector2(10.0, 14.0) },
		"arch": { "size": Vector2(44.0, 14.0), "parts": [Rect2(0.0, 0.0, 7.0, 14.0), Rect2(37.0, 0.0, 7.0, 14.0)] },
		"crystal": { "size": Vector2(12.0, 15.0) },
	},
	"low": ["water", "fissure"],
	"layouts": {
		"forest": [
			{ "id": "glade", "torch": Vector2(240.0, 135.0), "jitter": Vector2(16.0, 10.0),
				"scatter": { "log": 3, "bush": 4, "rock": 2 } },
			{ "id": "edge", "torch": Vector2(272.0, 138.0), "jitter": Vector2(10.0, 10.0), "grove": Rect2(350.0, 8.0, 122.0, 254.0),
				"grove_scatter": { "bush": 5, "rock": 1 }, "scatter": { "log": 2, "bush": 2, "rock": 1 } },
			{ "id": "ridge", "torch": Vector2(205.0, 135.0), "jitter": Vector2(12.0, 12.0),
				"line": { "x": 352.0, "kind": "ridge", "width": 14.0, "gaps": 3, "gap": 34.0, "sway": 10.0, "near_side": true },
				"scatter": { "log": 2, "bush": 2, "rock": 1 } },
		],
		"swamp": [
			{ "id": "pools", "torch": Vector2(240.0, 135.0), "jitter": Vector2(16.0, 10.0),
				"bog": { "count": 6, "radius": [13.0, 22.0], "keep_away": 34.0 }, "scatter": { "reeds": 3, "stump": 3 } },
			{ "id": "river", "torch": Vector2(200.0, 135.0), "jitter": Vector2(12.0, 12.0),
				"line": { "x": 352.0, "kind": "water", "width": 26.0, "gaps": 2, "gap": 36.0, "sway": 10.0, "near_side": true },
				"bog": { "count": 3, "radius": [12.0, 18.0], "keep_away": 40.0 }, "scatter": { "reeds": 2, "stump": 2 } },
			{ "id": "isle", "torch": Vector2(240.0, 135.0), "jitter": Vector2(14.0, 8.0),
				"ring": { "count": 6, "radius": [13.0, 17.0], "at": 88.0, "open": 2 }, "scatter": { "reeds": 3, "stump": 3 } },
		],
		"ruins": [
			{ "id": "scatter", "torch": Vector2(240.0, 135.0), "jitter": Vector2(12.0, 8.0), "rubble": 5,
				"scatter": { "pillar": 3, "arch": 1 } },
			{ "id": "hall", "torch": Vector2(240.0, 135.0), "jitter": Vector2(10.0, 6.0), "rubble": 2,
				"colonnade": { "rows": [-64.0, 54.0], "from": 64.0, "to": 420.0, "step": 64.0, "skip": 40.0 } },
			{ "id": "court", "torch": Vector2(240.0, 135.0), "jitter": Vector2(14.0, 8.0),
				"court": { "half": Vector2(104.0, 74.0), "gate": 40.0, "corner": 58.0, "width": 9.0 },
				"scatter": { "pillar": 3, "arch": 1 } },
		],
	},
}

## The heart is a climb up the castle road (src/sim/climb.gd): a map taller than the view, the camera following the
## keeper. Each torch night is kept at an outpost further up the road (outposts: their y, the first at the foot, in the
## ruined village; sway: how far from the middle each may stand, seeded); the last night is the throne room's at the
## top, through the castle gate (gate: the wall's y and depth, how wide its gate is), where the finale is as it always
## was: the throne room is exactly the one-screen field, the torch at TORCH.pos. Tonight's arena is the field's size
## round its outpost, as on one screen. At each dawn the keeper carries the torch up to the next one (travel): reach is
## how near its stand it must come, or else past its line up the road (Climb.arrived); on the way lie logs and berries
## (a log picked up goes into the carried torch) and foes wait (count by the leg, from 1, drawn from kinds at the
## night's tier). Nothing burns on the way and no clock runs. Along each leg a block (one wall across the road, open at one end, seeded) must be walked round; crystals and
## fissures stand off the road, and the village's houses (rubble) round the foot.
const CLIMB := {
	"map": Vector2(480.0, 1600.0),
	"outposts": [1460.0, 1130.0, 800.0, 470.0], "sway": 60.0,
	"gate": { "y": 270.0, "depth": 16.0, "gap": 48.0 },
	"reach": 36.0,
	"travel": { "count": [3, 4, 4, 5], "kinds": { "slime": 0.4, "archer": 0.2, "shieldman": 0.2, "leech": 0.2 },
		"logs": 2, "berries": 1, "from": 0.25, "to": 0.85 },
	"block": { "kind": "fissure", "depth": 12.0, "open": 70.0 },
	"crystals": 3, "fissures": 2, "fissure": [Vector2(60.0, 10.0), Vector2(100.0, 12.0)],
	"village": { "count": 5, "sizes": [Vector2(40.0, 9.0), Vector2(9.0, 30.0), Vector2(26.0, 18.0)] },
	"road": 26.0, # the road's half width as painted, for keeping things off it
}

## The last night of a journey with finale (the heart): the night lord's. When it comes it walks to the torch and
## swallows it (intro: the speed it walks at, then roar seconds it stands): from then the torch is gone, its fuel 0,
## and the night is lost only when the keeper falls. The keeper carries a lantern: lantern.time seconds from full to
## empty, lighting radius[0] (empty) to radius[1] (full) round it, grow more for each brazier ever lit. Empty, the
## keeper loses starve_hp every starve seconds. Each blow that lands on the lord spills embers (a glow of glow.radius
## for glow.life seconds) and refills hit of the lantern; standing in a lit brazier's ring refills ring a second.
## braziers: where they stand; carrying logs into reach of one lights it (lit already, feeds it full again), fills
## the lantern, and staggers the lord for stagger seconds, when blows do stagger_mult. A lit brazier lights ring
## pixels round it at its strength (a drain wave dims it, at 0 it is out). The lord's core lights core pixels round
## it. Beating the lord brings the torch back at its starting fuel.
const FINALE := {
	"intro": { "speed": 70.0, "roar": 1.5 },
	"lantern": { "time": 45.0, "radius": [26.0, 62.0], "grow": 8.0, "starve": 4.0, "starve_hp": 20, "hit": 0.05, "ring": 0.1 },
	"braziers": [Vector2(122.0, 118.0), Vector2(358.0, 118.0), Vector2(240.0, 226.0)],
	"brazier": { "reach": 14.0, "ring": 42.0 },
	"glow": { "radius": 18.0, "life": 1.2 },
	"core": 34.0,
	"stagger": 3.5, "stagger_mult": 2,
}

## The night lord's patterns (ENEMY_TYPES' reign), each marked on the ground before it lands (src/sim/boss.gd).
## phases: the shares of its hp below which the second and third phase begin; a value given as [a, b, c] is per
## phase. Between patterns it walks toward the keeper for rest seconds, stopping keep pixels off its body. pools:
## the patterns each phase draws from, on the world's rng, never the same twice in a row. slam: count circles of
## radius, the first on the keeper, the others spread round it; a keeper whose body is in one as it lands is hurt.
## sweep: a sector of radius, half radians each side of the line to the keeper. charge: a band its body wide to where
## the keeper stood (dist at most), run at speed; after it, it stands staggered for stagger seconds (blows do
## FINALE.stagger_mult). summon: count of kinds called round it. drain: a wave out from it at speed pixels a second;
## reaching a keeper outside every lit brazier's ring, it takes lantern of the lantern and dim of each lit
## brazier's strength. snuff: a line to a lit brazier, then it is out. slam_sweep: both at once; charge_slam: a
## charge, then circles round its end. roar: at each new phase it stands roaring for time, throws back what is within
## reach (push of a blow's knockback) and summons.
const REIGN := {
	"phases": [0.66, 0.33], "rest": [1.4, 1.0, 0.7], "keep": 22.0,
	"pools": [["slam", "sweep", "charge", "summon", "drain"], ["slam", "sweep", "charge", "summon", "drain", "snuff"],
		["slam_sweep", "charge_slam", "sweep", "summon", "drain", "snuff"]],
	"slam": { "warn": [1.1, 0.95, 0.85], "radius": 22.0, "count": [1, 3, 4], "spread": 44.0 },
	"sweep": { "warn": [1.0, 0.85, 0.8], "radius": 66.0, "half": 1.0 },
	"charge": { "warn": [1.1, 0.95, 0.85], "speed": 210.0, "dist": 240.0, "stagger": 1.8 },
	"summon": { "warn": 0.8, "kinds": ["archer", "shieldman", "leech"], "count": [2, 3, 3] },
	"drain": { "warn": 1.8, "speed": 240.0, "lantern": 0.4, "dim": 0.5 },
	"snuff": { "warn": 1.3 },
	"roar": { "time": 1.5, "reach": 70.0, "push": 2.0 },
}

## Equipment (장비, src/sim/gear.gd): what a keeper wears into a journey, chosen before it departs; unlike the camp it
## is a trade, every item an upside and a downside. Three slots (GEAR_SLOTS): a weapon (its character's own, who), the
## clothes and a trinket (every keeper's). Each character's starting weapon (GEAR_STARTERS, starter) is always owned,
## does nothing and cannot be raised. An item is found at +0 and raised to +5 (GEAR_RAISE); its upside grows with the
## level (up: the level's values, from +0 to +5; shown: the number up's words show at that level), its downside (down)
## stays, and at +3 its special (special) wakes. rarity: 1 흔함, 2 드묾, 3 귀함 (what chests draw by, GEAR_CHESTS).
## region: the region whose first clear guarantees it. look: the weapon sprite it is drawn as (src/art/sprites.gd).
## What each other key does is in src/sim/gear.gd (apply), by item. Journey runs only: endless never wears gear.
const GEAR_SLOTS := { "weapon": "무기", "clothes": "옷", "trinket": "장신구" }
const GEAR_STARTERS := { "knight": "knight_sword", "woodcutter": "woodcutter_axe", "mage": "mage_hand" }
const GEAR_RARITY := ["", "흔함", "드묾", "귀함"]
const GEAR := {
	"knight_sword": { "name": "곧은 칼", "slot": "weapon", "who": "knight", "starter": true, "rarity": 1, "look": "sword",
		"up": "늘 쓰던 칼", "down": "없음", "special": "" },
	"woodcutter_axe": { "name": "벌목 도끼", "slot": "weapon", "who": "woodcutter", "starter": true, "rarity": 1, "look": "axe",
		"up": "늘 쓰던 도끼", "down": "없음", "special": "" },
	"mage_hand": { "name": "맨손 불씨", "slot": "weapon", "who": "mage", "starter": true, "rarity": 1, "look": "",
		"up": "늘 쓰던 손", "down": "없음", "special": "" },
	"spear": { "name": "긴 창", "slot": "weapon", "who": "knight", "rarity": 2, "look": "spear",
		"up": "베기 거리 +%s", "values": [6.0, 7.0, 8.0, 9.0, 10.0, 11.0], "shown": [6, 7, 8, 9, 10, 11],
		"down": "베기 범위가 좁음 (앞쪽만)", "arc": 0.65,
		"special": "창끝에 맞은 적은 피해 +20", "tip": 10.0, "tip_damage": 20 },
	"rapier": { "name": "가벼운 세검", "slot": "weapon", "who": "knight", "rarity": 1, "look": "rapier",
		"up": "베기 간격 -%s%%", "values": [0.82, 0.8, 0.78, 0.76, 0.74, 0.72], "shown": [18, 20, 22, 24, 26, 28],
		"down": "베기 거리 -3, 덜 밀침", "reach": -3.0, "push": 0.4,
		"special": "처치하면 다음 베기 피해 +20", "charge_damage": 20 },
	"heavy_axe": { "name": "무거운 도끼", "slot": "weapon", "who": "woodcutter", "rarity": 2, "look": "heavy_axe",
		"up": "피해 +50%%, 찍기 반경 +%s", "damage_share": 0.5, "values": [4.0, 5.0, 6.0, 7.0, 8.0, 9.0], "shown": [4, 5, 6, 7, 8, 9],
		"down": "도끼질 간격 +25%", "slow": 1.25,
		"special": "찍으면 충격파: 곁의 적에게 피해 20", "quake": { "reach": 34.0, "damage": 20, "push": 1.2 } },
	"hatchet": { "name": "날랜 손도끼", "slot": "weapon", "who": "woodcutter", "rarity": 1, "look": "hatchet",
		"up": "도끼질 간격 -%s%%", "values": [0.76, 0.74, 0.72, 0.7, 0.68, 0.66], "shown": [24, 26, 28, 30, 32, 34],
		"down": "찍기 반경 -5", "radius": -5.0,
		"special": "도끼질 4번마다 한 바퀴 휘두름", "spin_every": 4 },
	"long_staff": { "name": "긴 지팡이", "slot": "weapon", "who": "mage", "rarity": 1, "look": "long_staff",
		"up": "불씨 거리 +%s", "values": [24.0, 28.0, 32.0, 36.0, 40.0, 44.0], "shown": [24, 28, 32, 36, 40, 44],
		"down": "빛 안에서도 꿰뚫지 않음", "lit_pierce": 0,
		"special": "불씨가 어디서나 적 하나를 꿰뚫음" },
	"cinder_rod": { "name": "숯불 홀", "slot": "weapon", "who": "mage", "rarity": 2, "look": "cinder_rod",
		"up": "터지는 반경 +%s", "values": [6.0, 7.0, 8.0, 9.0, 10.0, 11.0], "shown": [6, 7, 8, 9, 10, 11],
		"down": "불씨 거리 -25", "range": -25.0,
		"special": "불씨로 처치한 적이 한 번 더 터짐" },
	"bog_boots": { "name": "늪지 장화", "slot": "clothes", "rarity": 1, "region": "swamp",
		"up": "진흙 무시, 걷기 +%s%%", "values": [1.03, 1.04, 1.05, 1.06, 1.07, 1.08], "shown": [3, 4, 5, 6, 7, 8],
		"down": "드는 장작 -1 (하나뿐이면 들고 걷기 -8%)", "carry_slow": 0.92,
		"special": "독에 느려지지 않음" },
	"wind_cloak": { "name": "바람 망토", "slot": "clothes", "rarity": 1, "region": "forest",
		"up": "걷기 +%s%%", "values": [1.07, 1.08, 1.09, 1.1, 1.11, 1.12], "shown": [7, 8, 9, 10, 11, 12],
		"down": "최대 체력 -20%", "hp_share": -0.2,
		"special": "맞은 뒤 무적 동안 걷기 +30%", "hurt_haste": 1.3 },
	"iron_mail": { "name": "쇠미늘 갑옷", "slot": "clothes", "rarity": 2, "region": "ruins",
		"up": "최대 체력 +20%%, 맞은 뒤 무적 +%s%%", "values": [1.1, 1.15, 1.2, 1.25, 1.3, 1.35], "shown": [10, 15, 20, 25, 30, 35], "hp_share": 0.2,
		"down": "걷기 -7%", "slow": 0.93,
		"special": "맞아도 밀리거나 멈칫하지 않음" },
	"shadow_cloak": { "name": "그림자 망토", "slot": "clothes", "rarity": 3, "region": "heart",
		"up": "빛 밖 걷기 +%s%%", "values": [1.12, 1.14, 1.16, 1.18, 1.2, 1.22], "shown": [12, 14, 16, 18, 20, 22],
		"down": "빛 안 걷기 -10%", "lit": 0.9,
		"special": "빛 밖에서는 장작을 들어도 느려지지 않음" },
	"carrier_vest": { "name": "짐꾼 조끼", "slot": "clothes", "rarity": 1,
		"up": "장작 들고 걷기 +%s%%", "values": [1.14, 1.16, 1.18, 1.2, 1.22, 1.25], "shown": [14, 16, 18, 20, 22, 25],
		"down": "빈손 걷기 -8%", "slow": 0.92,
		"special": "장작 연료 +3", "log_bonus": 3.0 },
	"hungry_ring": { "name": "빛 먹는 반지", "slot": "trinket", "rarity": 3,
		"up": "빛 반경 +%s%%", "values": [1.12, 1.14, 1.16, 1.18, 1.2, 1.22], "shown": [12, 14, 16, 18, 20, 22],
		"down": "연료 소모 +15%", "burn": 1.15,
		"special": "횃불이 5초마다 빛 안의 적을 쏨", "spark_every": 5.0 },
	"fang_necklace": { "name": "송곳니 목걸이", "slot": "trinket", "rarity": 2,
		"up": "처치 %s번에 체력 20%% 회복 (밤마다 1번)", "values": [14, 13, 12, 11, 10, 9], "shown": [14, 13, 12, 11, 10, 9], "most": 1, "heal_share": 0.2,
		"down": "열매가 나지 않음",
		"special": "보스를 쓰러뜨리면 체력 전부 회복" },
	"feather": { "name": "바람 깃털", "slot": "trinket", "rarity": 1,
		"up": "%s초마다 돌진 (Shift·K)", "values": [3.5, 3.3, 3.1, 2.9, 2.7, 2.5], "shown": ["3.5", "3.3", "3.1", "2.9", "2.7", "2.5"],
		"down": "맞은 뒤 무적 -20%", "invuln": 0.8,
		"special": "돌진 끝에 곁의 적을 밀침", "shove": { "reach": 30.0, "push": 1.6 } },
	"glass_charm": { "name": "유리 부적", "slot": "trinket", "rarity": 3,
		"up": "피해 +35%%, 공격 간격 -%s%%", "values": [0.97, 0.95, 0.93, 0.91, 0.89, 0.87], "shown": [3, 5, 7, 9, 11, 13], "damage_share": 0.35,
		"down": "받는 피해 +50%", "hurt_share": 0.5,
		"special": "쓰러질 타격을 버팀 (밤마다 1번)" },
}

## Raising an item (src/meta.gd): from +n to +n + 1 it takes shards[n] ember shards and copies[n] more of the same item
## (found in chests: a chest that holds an item already owned adds a copy). special: the level its special wakes at.
const GEAR_RAISE := { "most": 5, "special": 3, "shards": [40, 70, 110, 160, 230], "copies": [1, 1, 2, 2, 3] }

## Chests (상자): at the end of a journey run, one choice of three for every boss it killed (at most most), the last
## of a cleared run its clear's. Each chest holds one item of its character's (its weapons, the shared clothes and
## trinkets, never a starter), of a rarity drawn by weights (1, 2, 3) at the run's mastery; the clear's draws at the
## next mastery up (clear_lift). The first clear of a region puts its item (GEAR's region) in the clear's first chest.
## Drawn from the run's seed, region, keeper, mastery and the chest's number alone (src/sim/gear.gd chests), never from
## the run's own rng, so the run plays the same with or without them.
const GEAR_CHESTS := {
	"size": 3, "most": 3, "clear_lift": 1,
	"weights": [[0.7, 0.25, 0.05], [0.55, 0.33, 0.12], [0.42, 0.38, 0.2], [0.3, 0.42, 0.28], [0.2, 0.42, 0.38],
		[0.12, 0.4, 0.48], [0.06, 0.36, 0.58]],
}
