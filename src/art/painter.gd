## How the world looks. It reads the world and paints it with the sprites; it never writes to the world (D4).
## main.gd calls paint() from its _draw, which the night and the torch light then shade, and paint_overlay() from a
## node on a layer above that nothing shades: things that glow by themselves, and the HUD pictures.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Effects := preload("res://src/art/effects.gd")
const Looks := preload("res://src/art/looks.gd")
const Gear := preload("res://src/sim/gear.gd")
const Juice := preload("res://src/art/juice.gd")
const RealmPainter := preload("res://src/art/realm_painter.gd")
const BossPainter := preload("res://src/art/boss_painter.gd")
const Motion := preload("res://src/art/motion.gd")
const Pixels := preload("res://src/art/pixels.gd")
const Numbers := preload("res://src/art/numbers.gd")
const TerrainPainter := preload("res://src/art/terrain_painter.gd")
const Foes := preload("res://src/sim/foes.gd")
const ClimbGuide := preload("res://src/art/climb_guide.gd")
const T := Config.TORCH

const VIEW: Vector2 = Config.VIEW
const GROUND := Color("#253f2d")
const NIGHT := Color("#15132a") # what the night leaves of every colour out of the light: next to nothing
const DAWN := Color("#ffe9cf")
const DAWN_FROM := 0.85 # the sky starts to lighten at this share of the night
const DUSK_TIME := 2.5 # seconds the day takes to fade once a night begins

## Anchors: the pixel of a sprite that lands on its simulation position. Enemies have theirs in looks.gd.
const BODY := Vector2(8.0, 10.0) # the keeper
const TORCH_ANCHOR := Vector2(8.0, 3.0) # the middle of the bowl
const LOG_ANCHOR := Vector2(7.0, 4.0)
const BERRY_ANCHOR := Vector2(4.0, 6.0)
const CARRY := Vector2(0.0, -11.0) # a carried log rides on the keeper's raised hands, over the hair
const THIEF_CARRY := Vector2(0.0, -9.0) # and on a thief's back
const SHADOW := Vector2(-6.0, 1.0) # where the keeper's shadow's top-left sits, from the keeper's position
const GHOST := 0.45 # how solid an enemy looks while the dark protects it from blows

## Simulation steps per animation frame. Enemies have theirs in looks.gd.
const WALK_STEPS := 8
const FLAME_STEPS := 6
const FLAME_SIZES := [[0.6, "l"], [0.25, "m"], [0.0, "s"]] # the flame is this big from this share of fuel up

## Small things on the ground, laid out once per seed: one roll per cell, [sprite, share of cells that get it].
const SCENERY_CELL := Vector2(20.0, 18.0)
const SCENERY := [["tuft_a", 0.3], ["tuft_b", 0.26], ["flower_a", 0.05], ["flower_b", 0.04], ["pebble", 0.05], ["mushroom", 0.02]]
## How each place's ground looks (a region's look in Config.REGIONS; the forest is endless's too): its colour, the
## things scattered on it (as SCENERY), the clearing's dirt (PALETTE keys: [speck, edge, ground]), and the mud of
## its bogs (disc_image's keys: speckles, then the rim).
const LOOKS := {
	"forest": { "ground": GROUND, "scenery": SCENERY, "dirt": [":", ";", ","] },
	"swamp": { "ground": Color("#2b3020"), "dirt": ["N", "+", "*"], "bog": { "fill": "=", "edge": "+", "rim": "N", "speck": "-", "edge_width": 3.0, "specks": 5 },
		"scenery": [["reed_a", 0.15], ["reed_b", 0.12], ["tuft_b", 0.12], ["pool", 0.07], ["lily", 0.03], ["pebble", 0.03], ["mushroom", 0.02]] },
	"ruins": { "ground": Color("#34352e"), "dirt": ["!", "$", ","],
		"scenery": [["flagstone_a", 0.12], ["flagstone_b", 0.1], ["rubble_bits", 0.1], ["bones", 0.03], ["tuft_b", 0.05], ["pebble", 0.04]] },
	"heart": { "ground": Color("#271e30"), "dirt": ["#", "/", ">"],
		"scenery": [["vein_a", 0.1], ["vein_b", 0.1], ["ember_crack", 0.06]] },
}
## The swamp's fog: soft puffs of pale mist drifting across the field, too faint to hide anything (the fog that
## matters is the smaller light, Config.REGIONS.swamp.light_mult). Each puff is a few stacked bars, widest in the
## middle; puffs: [middle x, y, width, pixels a second].
const FOG := { "colour": Color("#c8d6c4"), "alpha": 0.06, "layers": [[1.0, 3], [0.7, 2], [0.4, 2]],
	"puffs": [[40.0, 60.0, 90.0, 3.0], [300.0, 40.0, 120.0, 2.0], [180.0, 150.0, 110.0, -2.5], [420.0, 200.0, 90.0, 3.5],
		[90.0, 230.0, 130.0, -2.0], [250.0, 110.0, 70.0, 4.0]] }
## A bog's rim also shows out in the dark, faintly, on the layer the night does not shade: the mud slows you there too.
const BOG_RIM := { "fill": ".", "edge": ".", "rim": "~", "speck": ".", "edge_width": 0.0, "specks": 0 }
const BOG_RIM_ALPHA := 0.22
const BOG_DENTS := [0, 1, 2, 1, 0, 0, 1, 1, 0, 0, 1, 2, 2, 1, 0, 0] # pixels a bog's edge sits inside its circle, round it by sixteenths of a turn (bog_image)
const BOG_SHORE := [0, 1, 3, 2, 0, 0, 1, 3, 3, 1, 0, 1, 2, 3, 1, 0] # pixels further in its water starts, the same way round
const BOG_SHADE := "u" # the line of shade on the water under its top bank
const BOG_GLINT := "~" # a glint on the water along its bottom bank, on BOG_GLINTS of a hundred pixels there
const BOG_GLINTS := 22
const BOG_MUD_SPECK := "*"
const BOG_MUD_SPECKS := 18
const BOG_RIPPLES := 24 # of a hundred places three pixels long on every third row of its water: a ripple
const PUDDLE := { "fill": "P", "edge": "p", "rim": "q", "speck": "g", "edge_width": 2.0, "specks": 8 } # a poison puddle (disc_image)
const PUDDLE_FADE := 1.0 # seconds before it dries that it fades out
const POISON_BUBBLE := "g" # the bubbles that rise off a poisoned keeper
const POISON_BUBBLES := 3
const POISON_RISE := 30 # steps a bubble takes to rise
const CLEARING := Vector2i(60, 38) # the bare earth around the torch
const CLEARING_DROP := Vector2(0.0, 5.0)
const WAY_COLOUR := "Y" # the arrow to the next outpost on the climb's road (way_mark)
const WAY_TOP := 30.0 # pixels it keeps below the top edge, clear of the HUD

## The sword. The swing sweeps the arc the simulation hits (world.swing_half()), always turning the same way, and the
## picture runs through four stages, as shares of the keeper's attack_time (World.stats): it winds up past the start of the arc,
## strikes across it (the blow starts landing at PLAYER.attack_hit_at, in the middle of this), holds at the end while
## the trail fades, and goes back to rest in the hand. The trail shows until the blow stops landing
## (attack_hit_until: _hold()), so while it is on screen, whatever it covers is struck. The woodcutter's axe chops
## instead (CHOP_* below; it sweeps like this only on a spin). Looks.CHARACTERS says which weapon a character holds;
## the mage holds none and shoots embers.
const SWING_WIND := 0.18
const SWING_STRIKE := 0.46
const WIND_BACK := 0.5 # radians the blade is pulled back past the start of the arc
const OVERSHOOT := 0.25 # radians it flies past the end before it settles
## The combo's thrust (Config.COMBO turn 0): the hand drawn back this far ahead of the shoulder while it winds up,
## driven this far past arm's length as the blow lands, over this share of the swing. Its flash is a streak along
## the stab (thrust_streak), not across the arc.
const THRUST_COCK := 1.0
const THRUST_OUT := 3.0
const THRUST_DRIVE := 0.08
const THRUST_KEYS := ["W", "W", "a", "A"] # the streak's colours from its head back (PALETTE keys)
const SHOULDER := Vector2(0.0, 0.5) # the sword hand turns around this point of the keeper
const ARM := 5.0 # pixels from the shoulder to the hand while swinging
## At rest the sword hangs from the hand on the side the swing starts from, pointing down and a little ahead.
const REST_HAND := Vector2(3.5, 1.0) # where that hand is, along the side and down from it
const REST_DROP := Vector2(0.0, 2.5)
const REST_LENGTH := 0.7 # how long the sword looks at rest, hanging toward the viewer, against its length out
const REST_POINT := [0.7, 0.7, 0.8] # the rest direction: this much of the hand side, the facing, and down
const BEHIND := -0.25 # the sword is painted behind the keeper while it points up more than this (sine of its angle)

## The swing's trail: arcs just inside the reach, each [pixels inside the reach, share of the sweep it trails, colour].
## Each line is [share of the sweep it trails, PALETTE key], outermost first. The upgrades that change the swing
## show in it: the fire blade, where it does its extra damage (in the light), burns the trail and the blade; the
## long blade adds a cold gleam at the reach; the wide swing draws every line twice as thick.
const SLASH := [[1.0, "W"], [0.7, "a"], [0.4, "A"]]
const SLASH_FIRE := [[1.0, "f"], [0.85, "F"], [0.65, "F"], [0.45, "x"], [0.25, "X"]]
const SLASH_GLEAM := [0.6, "l"] # the outermost line, at the reach, with the long blade
const WIDE_LINE := 2.0 # pixels per trail line with the wide swing
## Under the trail's lines, the smear: filled bands from the reach inward, widest at the blade and thinning to its
## tail, each [pixels wide at the blade, share of the sweep it trails, PALETTE key, alpha], widest first; steps: the
## facets along it (the axe's few and chunky, the sword's smooth). A burning blade's bands burn (SMEAR_FIRE keys in
## order); the wide swing widens them by SMEAR_WIDE. Like the lines, every band lies inside world.in_swing() and its
## outer edge is the reach (tools/rules_test.gd), so the smear shows exactly what the blow covers.
const SMEAR := {
	"sword": { "bands": [[6.0, 0.9, "A", 0.55], [4.0, 0.7, "a", 0.8], [2.0, 0.45, "W", 1.0]], "steps": 12 },
	"axe": { "bands": [[11.0, 1.0, "T", 0.85], [8.0, 0.85, "A", 0.95], [5.0, 0.6, "a", 1.0], [2.0, 0.35, "W", 1.0]], "steps": 5 },
}
const SMEAR_FIRE := ["X", "x", "F", "f"]
const SMEAR_WIDE := 1.4
const SMEAR_TAIL := 0.35 # a band's width at its tail, as a share of its width at the blade
const SMEAR_HEAD := 2.0 # the bright pixel square at the blade's end of the smear, while it strikes
const SMEAR_DITHER := 0.2 # the share of the widest band from its tail that is dithered out, every other pixel
const GLINTS := 3 # sparkles left along the tail, winking out from the tail on as the swing holds
const SWORD := "%s%s%s" # the weapon + "_long" with the long blade, + "_fire" while the fire blade burns
## A chop (World stats attack "chop", unless the swing is a spin): the axe turns in the upright plane of the facing,
## seen from above, so going up it shortens and climbs the screen. As shares of the time to the blow
## (attack_hit_at): it rises behind and over the head (CHOP_UP radians back from pointing ahead along the ground)
## until CHOP_RAISE, then falls, faster and faster, flat on the ground ahead by the blow, its head on the middle of the
## round the simulation strikes (world.chop_centre()). It stays bitten in, quivering a pixel for CHOP_QUIVER steps,
## while the blow lands, then goes back to rest. The keeper raises its arms (the _raise sprite) and leans back a
## pixel while the axe goes up, and lunges a pixel into the blow.
const CHOP_UP := 2.1
const CHOP_RAISE := 0.72
const CHOP_HEIGHT := 0.8 # how much of the axe's height above the ground shows as up on the screen
const CHOP_QUIVER := 3
const AXE_HEAD := 4.0 # pixels from the end of an axe sprite back to the middle of its head
## A staff (the gear's, Looks.WEAPONS' staff): at rest it leans STAFF_REST radians off upright toward the facing; a
## cast brings it out by CAST_OUT of the attack's time and holds it there until CAST_HOLD, then back.
const STAFF_REST := 0.25
const STAFF_SIDE := 7.0 # pixels to the side of the keeper's middle its hand holds it at rest, clear of the body
const CAST_OUT := 0.12
const CAST_HOLD := 0.4
## Where the chop comes down (chop_marks()): while the blow lands, a dent with cracks running out from the middle
## (CHOP_CRACKS of them, each of CRACK_JOINTS bends, reaching CRACK_REACH of the radius) and a ring of thrown dust whose
## outer edge is the round's edge, world.chop_radius(); both fade over the blow. Effects adds dust flying out to the
## same edge and chips. A burning axe's ring and cracks glow.
const CHOP_CRACKS := 5
const CRACK_JOINTS := 3
const CRACK_REACH := 0.85
const CRACK_BEND := 0.35 # radians a crack wanders at each bend
const CHOP_DENT := ["N", 0.45] # PALETTE key and alpha of the dent
const CHOP_RING := ["w", "F"] # the dust ring, and a burning axe's
const CHOP_RING_WIDE := 2.0 # pixels wide for the first half of the blow (its outer edge stays the radius)
const CHOP_CRACK := ["k", "x"]
const SWORD_FLAMES := 4 # flames shed along the trail of a burning blade
const FLAME_RISE := 7.0 # pixels they rise while the swing holds
const FLAME_STEPS_FAST := 3 # simulation steps per frame of the flames on the blade

## The HUD sits on three dark panels so it reads over grass, light and day alike: top left (health, fuel, upgrades),
## top middle (the clock until dawn, which main.gd writes, over the night's progress) and top right (the night and the
## score, written by main.gd, which tells the painter how wide its words are).
const HUD_PANEL := Color(0.08, 0.06, 0.12, 0.62)
const HUD_PAD := 3.0 # panel edge to what it holds
const HUD_LEFT := 5.0 # the panel's first column: the small heart and the small flame before their bars
## The keeper's health: a bar as long as the fuel bar's least (it does not grow with max hp: the words say how much),
## a notch every Config.HEART hp (every few, when they would stand closer than HP_NOTCH pixels), the fill in the
## hearts' red with a lighter top row as the fuel's has; main.gd's ui writes "체력 hp/max" just past its end.
const HUD_HP := Rect2(15.0, 6.0, 60.0, 6.0)
const HP_NOTCH := 6.0
const HP_FILL := "i"
const HP_SHINE := "0"
const HP_NOTCH_ALPHA := 0.55
const HUD_FUEL := Rect2(15.0, 17.0, 60.0, 6.0) # main.gd writes how long the fuel lasts just past its end
const HUD_FUEL_TEXT := 4.0 # from the end of the fuel bar to those words
const HUD_LOW := 0.25 # the fuel bar turns red and blinks below this share
const HUD_LOW_SECONDS := 10.0 # ... or when it would go out within this many seconds
const HUD_BLINK_STEPS := 10
## The upgrades you hold: each on a tile, one row per side (looks.gd's SIDES: the torch's, then the keeper's), in the
## order first taken. A tile's colour says the side; under the icon a pip per level it can reach, the reached ones
## gold; a tile at its last level gets a gold edge. main.gd's ui names them on the pause and end screens. A row is
## as long as its side has slots (Config.BUILD.slots), the empty ones drawn hollow, so what room is left shows.
const HUD_PICKS := Vector2(5.0, 28.0) # the first tile's top-left
const TILE := Vector2(15.0, 16.0) # an 11x11 icon with a pixel of the side's colour round it, the pips under it
const TILE_STEP := Vector2(16.0, 18.0) # tile to tile along a row, row to row
const TILE_ICON := Vector2(2.0, 2.0) # the icon's top-left in its tile
const ICON_SIZE := 11.0 # every icon is 11x11 (check A5)
const TILE_PIP := Vector2(3.0, 2.0) # a level pip, its row this far from the tile's top
const TILE_PIP_Y := 13.0 # just under the icon's outline
const TILE_BACK := { "torch": Color("#43281a"), "keeper": Color("#1f2d4a") }
const TILE_EDGE := { "torch": Color("#8a5430"), "keeper": Color("#46619a") }
const TILE_FULL := "Y" # PALETTE key of a reached pip, and of the edge of a tile at its last level
const TILE_EMPTY := "K"
const TILE_EMPTY_EDGE := 0.55 # how solid the edge of an empty slot is
const TILE_FREE := 3.0 # pixels between a row's last slot and the tiles of upgrades that take no slot
const TILE_FLASH := 3.0 # pixels the white ring grows out from a tile that just got its upgrade
## Logs and berries keep a lit ring the night does not dim (Sprites.rim), stronger in the dark, breathing, with a glint
## now and then, so they read on the dark grass; a berry also bobs. Each thing has its own phase, from where it lies.
const LOG_RIM := "F"
const BERRY_RIM := "W"
const RIM_DARK := [0.45, 0.9] # its alpha out of the light, as it breathes
const RIM_LIT := [0.3, 0.55] # and in the light, where the thing shows anyway
const RIM_BREATH := 0.09 # radians per step
const SELF_LIT := 0.7 # out of the light the thing itself is also painted unlit, this much of the ring's alpha
const GLINT_EVERY := 150 # steps between two glints on one thing
const GLINT_STEPS := 14 # how long one lasts
const BERRY_BOB_STEPS := 20 # steps per half bob
## The dim over the field while a box asks something (main.gd's ui sets how strong).
const SCRIM := Color(0.03, 0.02, 0.07)
## The night's progress towards dawn, under the clock that main.gd writes at the top in the middle.
const NIGHT_BAR := Rect2(195.0, 18.0, 90.0, 3.0)
const CLOCK_PANEL := Rect2(185.0, 1.0, 110.0, 28.0)
## On the climb's road the clock's panel is its one line of words (as wide as main.gd's ui writes in clock_line) and
## this high: the clock's full panel, empty under the line, hid the next outpost's stand at the top of the view.
const CLIMB_PANEL_HEIGHT := 15.0
## The run's goal under the night's bar: a pip per dawn up to the one that wins (World.goal), the dawns seen in
## gold, tonight's in orange, the last one taller.
const GOAL_PIP := Vector2(4.0, 3.0)
const GOAL_GAP := 2.0
const GOAL_TOP := 24.0
const GOAL_MOST := int(CLOCK_PANEL.size.x / (GOAL_PIP.x + GOAL_GAP)) # as many as lie side by side inside the clock's panel; a goal past it shows none
const BOSS_BAR := Rect2(120.0, 254.0, 180.0, 5.0) # the first boss's health, along the bottom, its hp clear of the touch dash button; the ui writes its name left of it
const BOSS_BAR_STEP := 12.0 # each next boss's bar is this much higher: they stack up from the bottom, a name's line apart
const BOSS_BAR_COLOUR := "i"

## The dash: copies of the keeper trail behind while it dashes, fading, this far apart along the dash.
const DASH_GHOSTS := 3
const DASH_GHOST_GAP := 6.0
const DASH_GHOST := Color(0.65, 0.85, 1.0, 0.45)
## The haste a kill gives (World.haste_until): fewer, warmer copies trail behind the keeper while it walks faster.
const HASTE_GHOSTS := 2
const HASTE_GHOST := Color(1.0, 0.82, 0.4, 0.4)
const SPARK_TAIL := [[0.012, "F"], [0.024, "x"], [0.036, "X"]] # pixels behind a spark: [seconds back along its flight, colour]
## The keeper's embers (a shooter's bolts): a disc as big as what it hits (World.bolt_radius, World.in_bolt), brighter
## in the torch's light where it burns harder, with its core and a tail of [pixels back along its flight, colour].
const BOLT_DISC := Color("#f58230")
const BOLT_DISC_LIT := Color("#ffc94a")
const BOLT_TAIL := [[3.0, "F"], [5.0, "x"]] # effects.gd sheds the sparks further back
const BOLT_CORES := ["bolt", "bolt_c", "bolt_b", "bolt_c", "bolt", "bolt_b"] # the core's flicker, a frame a step
const BOLT_INNER := [0.55, 0.7, 0.5, 0.65] # the hot middle's radius as a share of the disc's, flickering
const BOLT_GLOW := 0.55 # how solid the disc (what it hits) is; the hot middle is solid
## The embers light the dark around them as they fly, and a burst flares where one stops, so the mage sees what it
## shoots at out past the torch. Only to see by, like the keeper's ember: the rules' light is the torch's alone
## (world.in_light), so the lit bonus and the shade's dark are not changed by it. main.gd puts a light at each.
const BOLT_LIGHT := 30.0 # pixels an ember in flight lights around it
const BOLT_LIGHT_ENERGY := [0.75, 0.95] # flickering between these
const BURST_LIGHT := 20.0 # pixels past the burst's radius its flare lights, fading as the ring goes out
const BURST_LIGHT_ENERGY := 1.2
const MAX_LIGHTS := 8 # main.gd keeps this many lights for embers and bursts; past it the newest are not lit
const STACK_STEP := Vector2(0.0, -3.0) # each more log a keeper carries sits this far above the one under it

## An enemy faster in the dark (looks.gd's dark_glow) streaks its burning eyes behind it: this many copies, this many
## pixels apart, the nearest this solid.
const DARK_STREAK := 3
const DARK_STREAK_GAP := 3.0
const DARK_STREAK_FADE := 0.7

## The torch's light, as main.gd's lights show it: full at the torch and falling away to nothing at the edge, which is
## exactly world.light_radius() out at its furthest. The edge is a ring of tongues, and two such rings turn against
## each other, so it wavers like a flame without ever reaching past the radius the rules use. The whole light also
## flickers a little.
const LIGHT_SIZE := 128 # pixels across the light's picture
const LIGHT_FALL := 2.0 # how late the light falls off toward its edge: 1 is a straight slope
const LIGHT_RINGS := [[5, 0.45], [7, -0.3]] # [tongues round the edge, radians per second the ring turns]
const LIGHT_LICK := 0.1 # how far in from the radius the edge dips between two tongues, as a share of it
## The light is not a smooth falloff but four steps (src/art/night.gdshader). A light's share at a pixel is 1 at its
## middle and 0 at its radius, falling as LIGHT_FALL says; LIGHT_STEPS_FROM is the share each step starts at and
## LIGHT_STEPS how bright it is; where two steps meet, LIGHT_SEAM of share either side is checkered between them.
## Below the first step there is no light at all: from 0.95 of the radius out, and everywhere past it, the night is
## the sky's colour alone (NIGHT), so what the rules call dark looks dark.
const LIGHT_STEPS_FROM := Vector4(0.10, 0.32, 0.58, 0.84)
const LIGHT_STEPS := Vector4(0.14, 0.38, 0.68, 1.0)
const LIGHT_SEAM := 0.035
const LIGHT_FLICKER := [[0.37, 0.04], [0.83, 0.03]] # [radians per step, share of the brightness] added up
## A torch about to go out (fuel_low) gutters: in LOW_GUTTER[0] of every hundred spells of LOW_GUTTER[1] steps its
## light drops to LOW_GUTTER[2] of itself and the flame shrinks a size; between them it wavers LOW_WAVER more.
const LOW_GUTTER := [24, 4, 0.55]
const LOW_WAVER := 0.1
## A fed torch flares: its flame grows by FLARE_GROW at the feeding, dips a little under its size and settles, as
## Effects.flare runs down, with a warm glow (FLARE_GLOW: [radius in pixels, more at the feeding, alpha]) round it.
const FLARE_GROW := 0.6
const FLARE_GLOW := [14.0, 14.0, 0.5]
const FLARE_COLOUR := Color("#ffc94a")
## What stands in the light throws a long shadow away from the torch: its own shape laid on the ground from its
## feet, longer the further out it stands, gone at the edge of the light, where everything is dark anyway.
const CAST := Color(0.02, 0.01, 0.06, 0.5)
const CAST_LENGTH := [0.9, 2.4] # times the thing's height: at the torch, at the edge of the light
const CAST_FADE := [0.75, 1.1] # it fades out between these shares of the light's radius
const CAST_NEAR := 6.0 # pixels: closer to the torch than this the shadow has no direction, so none is thrown
## The keeper's ember: fire taken from the torch to see by. It catches only at the torch itself, as close as a log
## is fed from (world.gd), keeps what it has anywhere in the torch's light, and cools out of it, lighting less and
## less around the keeper and turning from gold to red. Walking back into the light does not bring it back: the
## keeper has to go and touch the torch. It is only for seeing: the rules' light is the torch's alone
## (world.in_light), so the ember is small and red where the torch's light is wide and warm.
const EMBER_COOL := 10.0 # seconds out of the torch's light until it has cooled all the way
const EMBER_KINDLE := 0.4 # seconds at the torch until it burns full again
const EMBER_REACH := [13.0, 46.0] # pixels it lights around the keeper: cooled, full
const EMBER_GLOW := [0.4, 0.85] # how bright that light is: cooled, full
const EMBER_COLOUR := ["X", "F"] # PALETTE keys of its light: cooled, full
const EMBER_AT := Vector2(6.0, -4.0) # where it floats: this far to the side away from the sword hand, and up
const EMBER_BOB_STEPS := 24 # steps per half bob
const EMBER_HOT := 0.6 # it is drawn as the big ember above this share, the small one below
const EMBER_DIM := 0.6 # how solid the ember itself looks when cooled
const EMBER_CATCH := 0.7 # reaching the torch cooler than this share, it flares as it catches
const EMBER_FLARE := 0.35 # seconds that flare lasts
const EMBER_FLARE_GLOW := 0.6 # how much brighter its light is at the start of the flare

## A boss's pattern, warned before it strikes (src/sim/enemy.gd). The slime king's marked landing (mark_radius(): the
## shock): the king's shadow grows on the ground from the middle to the shock as it falls, cracks run out through it,
## a dashed ring at the shock turns, and dust trickles down inside it; the king crouches and flashes while it waits
## and is lifted off its shadow in the air. The shade lord, about to rush, flashes and lays a dashed line from itself
## to the torch.
const MARK := "i" # PALETTE key of the marked landing and the rush line
const MARK_RING := Color("#ff7a5c") # the turning ring at the shock: warm, softer than the hearts' red
const MARK_SHADOW := Color("#0b0814") # the falling king's shadow
const MARK_SHADOW_MOST := 0.9 # how dark its pixels (every other one: a checkerboard) are as the king lands
const MARK_SHADOW_FROM := 0.25 # share of the shock the shadow starts at
const MARK_DASHES := 12 # dashes round the ring
const MARK_TURN := 1.5 # radians per second the ring turns
const MARK_CRACKS := 6 # cracks running out from the middle
const MARK_CRACK_KINKS := 3 # bends in each
const MARK_CRACK := Color("#2a1e18")
const MARK_DUST := 5 # dust pixels trickling inside the ring
const MARK_BLINK_STEPS := 4
const LEAP_HEIGHT := 26.0 # pixels the king rises at the top of its leap
const RUSH_DASH := 4.0 # pixels per dash of the rush line, and per gap
## The shade lord about to split: it flashes inside a turning dashed ring, and as many wisps of smoke as it will have
## decoys (a little turning ring of smoke pixels each) slide round from it along its ring to where they will appear.
const SPLIT_SMOKE := "7"
const SPLIT_WISP := 8 # smoke pixels in each wisp
## A charger about to charge (Config.ENEMY_TYPES.boar.charge): it flashes and paws (shuffles a pixel to and fro,
## kicking up dust) on a soft warm band laid from itself to where the charge ends, as wide as the charge hurts
## (charge_band: Enemy.lane_half() each side of its line, round at the ends): outside the band is safe, and its edge
## line is the strongest part of it. The band fills from the boar toward its end as the wind-up runs out, chevrons
## slide along it toward the end (faster as the wind-up runs out: chevrons()), and stays under the charge, which
## leaves a trail of dust; where it stops it skids in a puff. Dazed after, stars turn over its head.
const LANE := Color("#e8956a") # a soft warm orange: a warning, not a wall of red
const LANE_FILL := 0.24 # how solid the band's pixels are: every other one as it is laid, all of the filled part
const LANE_STEP := 12.0 # pixels the fill grows by at a time (and the band's back end moves by under the charge)
const LANE_EDGE := 0.7 # its outline, blinking down to 0.7 of this
const LANE_ROUND := 8 # points on each round end
const LANE_LEAST := 4.0 # pixels: the shortest band the engine can fill (charge_band)
const CHEVRON_GAP := 12.0 # pixels between chevrons along the band
const CHEVRON_SIZE := 3.0 # pixels from a chevron's tip back to its arms
const CHEVRON_SPEED := [12.0, 70.0] # pixels a second they slide: as the wind-up starts, as it ends
const CHEVRON := 0.8 # how solid they are
const PAW_DUST := 3 # dust pixels kicked up behind it while it paws
const TRAIL_DUST := 10 # dust pixels left along the way behind it while it charges
const TRAIL_LENGTH := 28.0 # pixels behind it the trail reaches
const DUST := ["m", "M", "c"] # PALETTE keys of dust thrown up off the ground
const PAW_STEPS := 3 # simulation steps per shuffle while it paws
const DAZED_AT := Vector2(-3.0, -13.0) # the stars' top-left, from the charger's position
const DAZED_STEPS := 8 # simulation steps per turn of the stars
const PANT_STEPS := 6 # simulation steps per frame of a winded boss's breath (Effects.POOF, then two frames' pause)
## A spitter about to spit: it flashes, a dashed line runs from it along its line as far as the blob will fly, and
## the blob swells at its mouth; then the blob flies, drawn as the disc it hurts with (its radius), a pale middle and
## drips behind it. It glows, so the night does not dim it.
const SPIT := Effects.SPIT
const SPIT_DARK := Effects.SPIT_DARK
const SPIT_DRIPS := [[3.0, 0.8], [6.0, 0.55], [9.0, 0.3]] # [pixels behind it, how solid]
## A drummer: a dashed ring at its drum's reach, bright on each beat and faint between, and a mark hopping over each
## enemy that hears it (the "drummed" sprite), so you see whom it drives.
const DRUM := Color("#ffd84a")
const DRUM_RING := [0.75, 0.25] # how solid the ring is: on the beat, between beats
const DRUM_DASHES := 12 # dashes round the ring
const DRUMMED_AT := Vector2(-2.0, -15.0) # the mark's top-left, from the enemy's position
## A boss on its way: Config.BOSS.warn seconds ahead, the edge it comes from glows and an arrow there points out at it.
const COMING_BAND := Vector2(70.0, 4.0) # along the edge, into the field
const COMING_ARROW := 7.0 # pixels from the arrow's tip to its back
const COMING_IN := 12.0 # from the edge to the arrow's tip
const COMING_CLEAR := 2.0 # under a HUD panel at the top, the mark starts this far below it (coming_spot)
const COMING_SMOKE := 14 # smoke pixels curling in over the edge it comes from
const COMING_SMOKE_KEY := "A" # half of them pale, so they show on the black past the light
const COMING_BLINK_STEPS := 8
## An enemy coming in from beyond the field (under the treetops, or not yet on screen): a small arrow on that edge,
## inside the treetops, points out at it until it is on the field.
const EDGE_ARROW := 4.0 # pixels from the tip to the back
const EDGE_ARROW_IN := 11.0 # from the screen edge to the tip
const EDGE_ARROW_COLOUR := "W"
const EDGE_ARROW_ALPHA := 0.75

## The dash upgrade's cooldown: a bar under the keeper that fills while the dash is not ready, gone once it is; the
## dash icon in the HUD is shaded over the share still to wait.
const DASH_BAR := Rect2(-5.0, 8.0, 10.0, 2.0) # from the keeper's position: just under its feet
const DASH_BAR_COLOUR := "l"
const ICON_WAIT := Color(0.0, 0.0, 0.0, 0.6)

## How upgrades show in the world. The rest show only as their icon.
const WARMED := Color(1.0, 0.74, 0.5) # tint of an enemy the warm glow is slowing
## A gargoyle that is stone right now (Foes.watched): its own shape in its white picture, tinted this grey, so it
## turns to stone where it stands and the night shades it like any body (not a square laid over it on the layer the
## night does not shade, which out in the dark showed as a pale square with two eyes).
const STONE := Color(0.64, 0.64, 0.69)
## A struck enemy squashes (SQUASH wider and as much shorter, on its feet) while it flashes (Config.ENEMY.flash), springs
## past its shape into a stretch and settles; a boss by BOSS_SQUASH of that. It is drawn RECOIL pixels along the way
## its knockback throws it at the blow, back on its place as the flash ends. Its hit marks stay where it was struck.
const SQUASH := 0.28
const BOSS_SQUASH := 0.5
const RECOIL := 1.5
## The red edge of danger (Juice.danger): how far in it reaches (pixels) and its colour; the white of a boss's fall.
const DANGER_EDGE := 56.0
const DANGER := Color("#d42a2a")
const WHITE_MOST := 0.55
const EMBERS := 14 # embers in the ember ring
const EMBER_TURN := 0.4 # radians per second the ring drifts round
const EMBER_PULSE := 0.2 # seconds the embers flare after the ring burns what is inside it

var fuel_text_width := 0.0 # set by main.gd: the words after the fuel bar, 0 when they are hidden
var hp_text_width := 0.0 # set by main.gd: the words after the health bar
var numbers := Numbers.new() # the numbers that rise off a blow and the struck enemies' bars (src/art/numbers.gd)
var effects # short-lived pictures that answer what happens in the world
var scenery: Array = [] # [texture, top-left]
var clearing: Texture2D
var look: Dictionary = LOOKS.forest # how this place's ground looks (set_look)
var look_id := "forest"
var _bogs_laid: Array = [] # the bogs the scenery keeps off
var _laid = null # the world whose ground the scenery and the ground map were laid for (set_look), null before
var _ground_for := "" # what _ground_tex was made for
var _ground_tex: Texture2D = null # the ground map as a texture, for the flat ground (no paper)
var terrain := TerrainPainter.new() # the regions' obstacles, borders, grove, road and stands (src/art/terrain_painter.gd)
var cast_layer: Texture2D = null # set by src/art/night.gd: the long shadows' picture, a pixel a game pixel; null where nothing shows them
var cast_from := Vector2.ZERO # set by src/art/night.gd: the world's point at that picture's top left
var clock_line := 0.0 # set by the ui: how wide the clock's line of words is with its margins (CLIMB_PANEL_HEIGHT)
var cam := Vector2.ZERO # set by main.gd: the world's point at the view's top-left (camera()); 0 on a one-screen map
var _seed := 1
var _bogs_for := "" # the bogs the textures below were made for
var _bog_textures: Array = [] # [texture, rim texture, top-left] for each of the world's bogs
var _puddle_textures := {} # a puddle's place and size -> its picture
var realm := RealmPainter.new() # the ruins' and the heart's things (src/art/realm_painter.gd)
var paper := false
var shake := Vector2.ZERO # set by main.gd: how far the field is drawn off its place right now (src/art/juice.gd)
var danger := 0.0 # set by main.gd: how solid the red edge is (Juice.danger)
var white := 0.0 # set by main.gd: how white the field is after a boss's fall (Juice.white)
static var _danger_tex: Texture2D = null # the red edge's picture, made the first time it shows
static var _glow_tex: Texture2D = null
static var _arrows := {} # an arrow's sprite -> for each of the eight ways, [it turned that way, its tip in it] (_arrow)
var scrim := 0.0 # set by main.gd's ui: how dark the dim over the field is, 0 to 1
var hud_shown := true # set by the ui: false while a screen is in front (Ui.front), which hides the HUD under it
var hidden_pick := "" # set by the ui: an upgrade whose icon is still flying to its tile, drawn empty until it lands
var flash_pick := "" # set by the ui: the tile that just got its upgrade, ringed while flash runs from 1 to 0
var flash := 0.0
var ember := 1.0 # how much of the keeper's ember is left, 1 full to 0 cooled
var ember_flare := 0.0 # seconds left of the flare of an ember that just caught again
var ember_at_torch := true # whether the keeper touched the torch on the last step
var score_panel := Vector2.ZERO # set by the ui: the size of the night and score words, top right
var _kinds := {} # enemy kind -> its pictures, found once (see _kind): a crowd paints hundreds every frame
## What every pass over the enemies needs to know about each, worked out once per world step (_crowd): its kind's
## pictures, which walking frame it shows, whether it is drawn mirrored, whether it stands in the light.
var _crowd_for := []
var _picture: Array = []
var _frame := PackedInt32Array()
var _mirror := PackedInt32Array()
var _lit := PackedByteArray()


func _init(seed_value: int) -> void:
	effects = Effects.new(seed_value)
	# The clearing and the treetops go into the sprites' atlas too, and so do the eyes that show in the dark, so the
	# whole field is drawn from one texture (src/art/sprites.gd).
	var pictures := {}
	for id in LOOKS:
		pictures["clearing_" + id] = _clearing_image(LOOKS[id].dirt)
	Sprites.pack(pictures)
	clearing = Sprites.picture("clearing_forest")
	var eyes := []
	for kind in Config.ENEMY_TYPES:
		var look := Looks.enemy(kind)
		if not look.in_dark.is_empty():
			for frame in Looks.FRAMES:
				for flip in [false, true]:
					eyes.append([frame % kind, look.in_dark[0], flip])
	Sprites.prepare_only(eyes)
	lay_ground(seed_value)


## The ground for a world's place (its region's look; the forest for endless), laid out again from the run's seed:
## main.gd calls it whenever a run starts, after lay_ground. Endless looks as it always has.
func set_look(w) -> void:
	look_id = w.R.get("look", "forest")
	look = LOOKS[look_id]
	clearing = Sprites.picture("clearing_" + look_id)
	_bogs_laid = w.bogs
	_laid = w
	lay_ground(_seed)


## Lays the ground's scenery out from a run's seed, in place of what lay there, with a generator of its own, so it
## never draws from world.rng: the things of this place's look (set_look), none in the clearing nor on a bog.
func lay_ground(seed_value: int) -> void:
	_seed = seed_value
	var id: String = look_id
	var bogs: Array = _bogs_laid
	var stands: Array = clearings(_laid) if _laid != null else [T.pos]
	var walls: Array = _laid.walls if _laid != null else []
	scenery = []
	var rng := SimRng.new(seed_value)
	var cells := Vector2i(((_laid.map_size if _laid != null else VIEW) / SCENERY_CELL).ceil())
	for cy in cells.y:
		for cx in cells.x:
			var roll: float = rng.next()
			var at := (Vector2(cx, cy) + Vector2(rng.next(), rng.next())) * SCENERY_CELL
			for s in LOOKS[id].scenery:
				roll -= s[1]
				if roll < 0.0:
					var off_clearings: bool = stands.all(func(t): return ((at - t - CLEARING_DROP) / (Vector2(CLEARING) / 2.0)).length() > 1.0)
					if off_clearings and not bogs.any(func(b): return at.distance_to(b.pos) < b.radius + 4.0) and not walls.any(func(r): return r.grow(4.0).has_point(at)):
						scenery.append([Sprites.texture(s[0]), at.round()])
					break


## Where the world has a clearing of bare earth: round its torch, and on the heart's climb round every outpost's stand.
static func clearings(w) -> Array:
	if w.climb.is_empty():
		return [w.torch]
	return w.climb.stands


## The world's point at the top-left of the view: the keeper in the middle, but never past the map's edge nor, on a
## night whose field is smaller than the map (the throne room's), past the field's own edge (and its border's).
static func camera(w) -> Vector2:
	var lo: Vector2 = (w.field.position - Config.FIELD.position).clamp(Vector2.ZERO, w.map_size - VIEW)
	var hi: Vector2 = (w.field.end + Config.FIELD.position - VIEW).clamp(lo, w.map_size - VIEW)
	return (w.player.pos - VIEW / 2.0).clamp(lo, hi).round()


## The world's rect the view shows now, grown by margin.
func view_rect(margin := 0.0) -> Rect2:
	return Rect2(cam, VIEW).grow(margin)


func icon(upgrade: String, alone := false, who := "knight") -> Texture2D:
	var name := Looks.icon(upgrade, who)
	return Sprites.alone(name) if alone else Sprites.texture(name)


## Call once after each world.step(), so the effects can answer what the step did.
func step(w) -> void:
	effects.view = Rect2(camera(w) + Config.FIELD.position, Config.FIELD.size)
	effects.step(w)
	numbers.step(w)
	var at_torch: bool = w.fuel > 0.0 and not w.travel and w.player.pos.distance_to(w.torch) < T.reach + Config.PLAYER.radius
	if at_torch and not ember_at_torch and ember < EMBER_CATCH:
		ember_flare = EMBER_FLARE
	ember_at_torch = at_torch
	if at_torch:
		ember = minf(1.0, ember + Config.STEP / EMBER_KINDLE)
	elif not w.in_light(w.player.pos) or w.fuel <= 0.0:
		ember = maxf(0.0, ember - Config.STEP / EMBER_COOL)
	ember_flare = maxf(0.0, ember_flare - Config.STEP)


## How far the keeper's ember lights around them right now, in pixels. main.gd sizes the keeper's light with it.
func ember_reach() -> float:
	return lerpf(EMBER_REACH[0], EMBER_REACH[1], ember)


## How bright that light is, and its colour.
func ember_glow(w) -> float:
	if w.player.dead:
		return 0.0
	return lerpf(EMBER_GLOW[0], EMBER_GLOW[1], ember) + EMBER_FLARE_GLOW * ember_flare / EMBER_FLARE


func ember_colour() -> Color:
	return Sprites.PALETTE[EMBER_COLOUR[0]].lerp(Sprites.PALETTE[EMBER_COLOUR[1]], ember)


## How much brighter the torch burns right now because it was just fed, 1 fading to 0. main.gd adds it to the light.
func flare() -> float:
	return effects.flare


## How far the night has turned to day, 0 to 1. main.gd tints the sky and dims the lights with it.
func daylight(w) -> float:
	if (w.phase == "pick" and w.time == 0.0) or w.travel:
		return 1.0 # dusk: it is still day while the torch makes its offer for the night; and the climb's walk at dawn
	return maxf(1.0 - smoothstep(0.0, DUSK_TIME, w.time), smoothstep(DAWN_FROM, 1.0, w.time / Config.NIGHT.length))


func sky(w) -> Color:
	return NIGHT.lerp(DAWN, daylight(w))


## The picture of a light: a round one, or with tongues round its edge that dip in by lick (a share of the radius).
static func light_image(tongues := 0, lick := 0.0) -> Image:
	var img := Image.create_empty(LIGHT_SIZE, LIGHT_SIZE, false, Image.FORMAT_RGBA8)
	var mid := Vector2(LIGHT_SIZE, LIGHT_SIZE) / 2.0
	for y in LIGHT_SIZE:
		for x in LIGHT_SIZE:
			var d := (Vector2(x, y) + Vector2(0.5, 0.5) - mid) / mid
			var edge := 1.0 - lick * (0.5 + 0.5 * sin(d.angle() * tongues))
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 - pow(minf(d.length() / edge, 1.0), LIGHT_FALL)))
	return img


## How far ring i of the torch's light has turned by now, in radians.
static func light_turn(w, i: int) -> float:
	return w.steps * Config.STEP * LIGHT_RINGS[i][1]


## How bright the flame is on this step, around 1.
static func flicker(w) -> float:
	var out := 1.0
	for f in LIGHT_FLICKER:
		out += sin(w.steps * f[0]) * f[1]
	if w.fuel > 0.0 and fuel_low(w):
		out += sin(w.steps * 1.9) * LOW_WAVER
		if guttering(w):
			out *= LOW_GUTTER[2]
	return out


func paint(c: CanvasItem, w) -> void:
	_crowd(w)
	var view := view_rect(SCENERY_CELL.x)
	if paper:
		for strip in margin_strips(w.map_size):
			c.draw_rect(strip, Sprites.PALETTE["u"])
	elif w.map_size == VIEW and w.grove == null:
		c.draw_rect(Rect2(Vector2.ZERO, VIEW).grow(Juice.MARGIN), Sprites.PALETTE["u"])
		c.draw_rect(Rect2(Vector2.ZERO, VIEW), look.ground)
		c.draw_texture(clearing, clearing_at(w.torch))
	else: # a map with more on its ground (a grove, the climb's road): the ground map itself
		c.draw_rect(Rect2(Vector2.ZERO, w.map_size).grow(Juice.MARGIN), Sprites.PALETTE["u"])
		var key := "%s/%s/%s" % [look_id, w.map_size, clearings(w)]
		if key != _ground_for:
			_ground_for = key
			_ground_tex = ImageTexture.create_from_image(ground_map(look_id, w))
		c.draw_texture(_ground_tex, Vector2.ZERO)
	_bogs(c, w)
	for s in scenery:
		if view.has_point(s[1]):
			c.draw_texture(s[0], s[1])
	_puddles(c, w)
	terrain.ground(c, w, view)
	_ember_ring(c, w)
	_shadows(c, w)
	_chop_ground(c, w)
	var standing := _standing(w)
	standing.sort()
	for s in standing:
		if s[2] == null:
			_sword(c, w)
		elif s.size() > 6: # the keeper, its head risen or sunk (Motion): [.., null, rise]
			Motion.draw(c, s[2], s[3], s[4], s[6])
		elif s.size() > 5: # squashed or grown: [.., size]
			c.draw_texture_rect(s[2], Rect2(s[3], s[5]), false, s[4])
		else:
			c.draw_texture(s[2], s[3], s[4])
	_poisoned(c, w)
	_fliers(c, w)
	_fog(c, w)
	terrain.border(c, w, look_id, view_rect(Juice.MARGIN))


func paint_overlay(c: CanvasItem, w) -> void:
	_crowd(w)
	_bog_rims(c, w)
	terrain.rims(c, w, daylight(w), view_rect(SCENERY_CELL.x), shake - cam)
	c.draw_set_transform(shake - cam) # what glows in the field shakes with it (main.gd moves the field); the HUD does not
	_telegraphs(c, w)
	realm.overlay(c, w, daylight(w))
	ClimbGuide.paint(c, w) # on the climb's road at dawn: the way to the next outpost and the ring round its stand
	BossPainter.overlay(c, w)
	effects.paint(c)
	_chop_ring(c, w)
	_slash(c, w)
	var night := 1.0 - daylight(w)
	for i in w.enemies.size():
		var e = w.enemies[i]
		var k: Dictionary = _picture[i]
		var look: Dictionary = k.look
		var at: Vector2 = e.pos + _bob(w, i, look) + _lift(e) - look.anchor
		if k.glow != null:
			c.draw_texture(k.glow, at.round())
		var dark: bool = _lit[i] == 0
		if dark and k.dark_glow != null:
			_dark_glow(c, e, k.dark_glow, at)
		if dark and not k.eyes.is_empty(): # its eyes, on the frame and facing it is drawn in
			var eyes: Texture2D = k.eyes[_frame[i]][_mirror[i]]
			c.draw_texture(eyes, (at + _paw(w, e)).round(), Color(k.eye_colour, night))
		if e.spent():
			var stars := Sprites.texture("dazed", (w.steps / DAZED_STEPS) % 2 == 1)
			var over: Vector2 = e.pos + DAZED_AT * (e.T.radius / Config.ENEMY_TYPES.boar.radius) # higher over a bigger body
			c.draw_texture(stars, Vector2(over.x, maxf(over.y, 1.0)).round())
			var puff: int = (w.steps / PANT_STEPS) % (Effects.POOF.size() + 2)
			if e.T.charge.has("winded") and puff < Effects.POOF.size():
				c.draw_texture(Sprites.texture(Effects.POOF[puff]), (e.pos + Vector2(signf(e.aim.x) * (e.T.radius + 5.0), 1.0) - Effects.POOF_ANCHOR).round(), Color(1.0, 1.0, 1.0, 0.7))
		if e.drum != null:
			c.draw_texture(Sprites.texture("drummed"), (e.pos + DRUMMED_AT + Vector2(0.0, -1.0 if e.drum_t > e.drum.T.drum.beat * 0.5 else 0.0)).round())
	numbers.paint(c, w)
	_dash_bar(c, w)
	_ember(c, w)
	_beacons(c, w)
	_flare_glow(c, w)
	c.draw_set_transform(Vector2.ZERO)
	if white > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, VIEW).grow(Juice.MARGIN), Color(1.0, 1.0, 1.0, WHITE_MOST * white))
	if danger > 0.0:
		c.draw_texture_rect(danger_texture(), Rect2(Vector2.ZERO, VIEW), false, Color(1.0, 1.0, 1.0, danger))
	if scrim > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, VIEW).grow(Juice.MARGIN), Color(SCRIM, scrim))
	if hud_shown:
		_hud(c, w)
	_sparks(c, w)
	_bolts(c, w)
	_blobs(c, w)
	if not hud_shown:
		return
	_coming(c, w)
	_boss_bar(c, w)
	BossPainter.bar(c, w)
	_night_bar(c, w)
	_edge_arrows(c, w) # over the HUD panels, so one under the top corners still shows


## The HUD's panels, the health and fuel bars and the upgrades' tiles.
func _hud(c: CanvasItem, w) -> void:
	_hud_panels(c, w)
	_hp_bar(c, w)
	var share: float = clampf(w.fuel / w.max_fuel(), 0.0, 1.0) if not w.dark else w.lantern # in the finale's dark: the lantern
	var low: bool = fuel_low(w)
	var bar := fuel_bar(w)
	c.draw_texture(Sprites.texture("flame_s_a"), Vector2(HUD_LEFT, HUD_FUEL.position.y - 1.0))
	c.draw_rect(bar.grow(1.0), Sprites.PALETTE["k"])
	c.draw_rect(bar, Sprites.PALETTE["K"])
	if not (low and (w.steps / HUD_BLINK_STEPS) % 2 == 0):
		var fill := Rect2(bar.position, Vector2(ceilf(bar.size.x * share), bar.size.y))
		c.draw_rect(fill, Sprites.PALETTE["X" if low else "x"])
		c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1.0)), Sprites.PALETTE["x" if low else "F"])
	for slot in empty_slots(w):
		c.draw_rect(Rect2(slot[0], TILE), Color(TILE_EDGE[slot[1]], TILE_EMPTY_EDGE))
		c.draw_rect(Rect2(slot[0] + Vector2.ONE, TILE - Vector2(2.0, 2.0)), Sprites.PALETTE["k"])
	var tiles := tiles(w)
	for id in tiles:
		_tile(c, w, id, tiles[id])


## The keeper's health (HUD_HP): the small heart, the bar in its ring of k, the share of max hp left, the notches.
func _hp_bar(c: CanvasItem, w) -> void:
	var bar := HUD_HP
	c.draw_texture(Sprites.texture("heart_s"), Vector2(HUD_LEFT, bar.position.y))
	c.draw_rect(bar.grow(1.0), Sprites.PALETTE["k"])
	c.draw_rect(bar, Sprites.PALETTE["K"])
	var most: int = maxi(1, w.max_hp())
	var fill := Rect2(bar.position, Vector2(ceilf(bar.size.x * clampf(float(w.player.hp) / most, 0.0, 1.0)), bar.size.y))
	c.draw_rect(fill, Sprites.PALETTE[HP_FILL])
	c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1.0)), Sprites.PALETTE[HP_SHINE])
	for x in hp_notches(most):
		c.draw_rect(Rect2(Vector2(x, bar.position.y), Vector2(1.0, bar.size.y)), Color(Sprites.PALETTE["k"], HP_NOTCH_ALPHA))


## Where the health bar's notches stand (screen x): one every Config.HEART hp of most, or every few hearts' worth when
## one each would stand closer than HP_NOTCH pixels; none at the bar's ends.
static func hp_notches(most: int) -> Array:
	var step: int = Config.HEART
	while HUD_HP.size.x * step / most < HP_NOTCH:
		step += Config.HEART
	var out := []
	for hp in range(step, most, step):
		out.append(HUD_HP.position.x + roundf(HUD_HP.size.x * hp / most))
	return out


## The warm glow round a torch just fed, fading as its flame settles (FLARE_GLOW).
func _flare_glow(c: CanvasItem, w) -> void:
	var f: float = effects.flare
	if f <= 0.0 or w.fuel <= 0.0:
		return
	if _glow_tex == null:
		_glow_tex = ImageTexture.create_from_image(light_image())
	var r: float = FLARE_GLOW[0] + FLARE_GLOW[1] * f
	var mid: Vector2 = w.torch + Vector2(0.0, -6.0)
	c.draw_texture_rect(_glow_tex, Rect2((mid - Vector2(r, r)).round(), Vector2(r, r) * 2.0), false, Color(FLARE_COLOUR, FLARE_GLOW[2] * f))


## The red edge's picture (made once): DANGER, solid at the screen's edge and gone DANGER_EDGE pixels in, drawn at
## half size in 2x2 blocks like the rest of the art.
static func danger_texture() -> Texture2D:
	if _danger_tex == null:
		var half := (VIEW / 2.0)
		var img := Image.create_empty(int(half.x), int(half.y), false, Image.FORMAT_RGBA8)
		var reach := DANGER_EDGE / 2.0
		for y in int(half.y):
			for x in int(half.x):
				var e := minf(minf(x + 0.5, half.x - x - 0.5), minf(y + 0.5, half.y - y - 0.5))
				var corner := Vector2(minf(x + 0.5, half.x - x - 0.5), minf(y + 0.5, half.y - y - 0.5)).length() # rounder in the corners
				var k := clampf(1.0 - minf(e, corner * 0.8) / reach, 0.0, 1.0)
				img.set_pixel(x, y, Color(DANGER, k * k * 0.85))
		_danger_tex = ImageTexture.create_from_image(img)
	return _danger_tex


## The upgrades held, each once, in the order first taken.
static func held(w) -> Array:
	var out := []
	for id in w.picks:
		if not out.has(id):
			out.append(id)
	return out


## Where each held upgrade's tile is: id -> top-left. One row per side: the upgrades that fill its slots
## (Config.BUILD.slots) from the left in the order taken, then, past the last slot and TILE_FREE further, those that
## take none.
static func tiles(w) -> Dictionary:
	var out := {}
	for row in Looks.SIDES.size():
		var ids := held(w).filter(func(id): return Looks.side(id) == Looks.SIDES[row])
		var slotted := ids.filter(func(id): return w.takes_slot(id))
		var free := ids.filter(func(id): return not w.takes_slot(id))
		for i in slotted.size():
			out[slotted[i]] = _tile_at(i, row)
		for i in free.size():
			out[free[i]] = _tile_at(w.slots(Looks.SIDES[row]) + i, row) + Vector2(TILE_FREE, 0.0)
	return out


## The slots still empty: [top-left, side] each, after the filled ones of its side's row.
static func empty_slots(w) -> Array:
	var out := []
	for row in Looks.SIDES.size():
		var side: String = Looks.SIDES[row]
		for i in range(w.slots_used(side), w.slots(side)):
			out.append([_tile_at(i, row), side])
	return out


static func _tile_at(i: int, row: int) -> Vector2:
	return HUD_PICKS + Vector2(i * TILE_STEP.x, row * TILE_STEP.y)


## The middle of an upgrade's icon on its tile, where the ui flies a picked card's icon to.
static func icon_spot(w, id: String) -> Vector2:
	return tiles(w).get(id, HUD_PICKS) + TILE_ICON + Vector2(ICON_SIZE, ICON_SIZE) / 2.0


## The lowest pixel of the HUD's top-left panel, so a box in the middle can keep clear of it.
static func hud_bottom(w) -> float:
	return _tile_at(0, Looks.SIDES.size() - 1).y + TILE.y + HUD_PAD


## The right edge of the HUD's top-left panel.
func hud_right(w) -> float:
	var right := fuel_bar(w).end.x + (HUD_FUEL_TEXT + fuel_text_width if fuel_text_width > 0.0 else 0.0)
	right = maxf(right, HUD_HP.end.x + (HUD_FUEL_TEXT + hp_text_width if hp_text_width > 0.0 else 0.0))
	for at in tiles(w).values() + empty_slots(w).map(func(s): return s[0]):
		right = maxf(right, at.x + TILE.x)
	return right + HUD_PAD


## One held upgrade on its tile: the side's colour, the icon, a pip per level it can reach (the reached ones gold),
## a gold edge at its last level, the dash's wait shaded over it, and a white ring growing off it when just taken.
func _tile(c: CanvasItem, w, id: String, at: Vector2) -> void:
	var level: int = w.level(id)
	var most: int = w.max_level(id)
	var side := Looks.side(id)
	c.draw_rect(Rect2(at, TILE).grow(1.0), Sprites.PALETTE["k"])
	c.draw_rect(Rect2(at, TILE), Sprites.PALETTE[TILE_FULL] if level >= most else TILE_EDGE[side])
	c.draw_rect(Rect2(at + Vector2.ONE, TILE - Vector2(2.0, 2.0)), TILE_BACK[side])
	if id != hidden_pick:
		c.draw_texture(icon(id, false, w.character), at + TILE_ICON)
		if id == "dash" and w.player.dash_wait > 0.0: # shaded over the share of the wait still to go
			var left: float = w.player.dash_wait / w.mod("dash_every", 1.0)
			c.draw_rect(Rect2(at + TILE_ICON, Vector2(ICON_SIZE, ceilf(ICON_SIZE * left))), ICON_WAIT)
	var pips_w := most * TILE_PIP.x + (most - 1)
	var x0 := at.x + floorf((TILE.x - pips_w) / 2.0)
	for d in most:
		c.draw_rect(Rect2(Vector2(x0 + d * (TILE_PIP.x + 1.0), at.y + TILE_PIP_Y), TILE_PIP), Sprites.PALETTE[TILE_FULL if d < level else TILE_EMPTY])
	if id == flash_pick and flash > 0.0:
		var ring := Rect2(at, TILE).grow(1.0 + TILE_FLASH * (1.0 - flash))
		c.draw_rect(ring, Color(1.0, 1.0, 1.0, flash), false, 1.0)
		c.draw_rect(Rect2(at + Vector2.ONE, TILE - Vector2(2.0, 2.0)), Color(1.0, 1.0, 1.0, 0.5 * flash * flash))


## The lit ring round each log and berry on the ground (and each log a thief carries off), and now and then a glint.
func _beacons(c: CanvasItem, w) -> void:
	var day := daylight(w)
	var things := []
	for l in w.logs:
		things.append(["log", l - LOG_ANCHOR, LOG_RIM])
	for e in w.enemies:
		if e.carrying:
			things.append(["log", e.pos + THIEF_CARRY - LOG_ANCHOR, LOG_RIM])
	for b in w.berries:
		things.append(["berry", b - BERRY_ANCHOR + _berry_bob(w, b), BERRY_RIM])
	for t in things:
		var at: Vector2 = t[1].round()
		var phase := _hash(int(at.x), int(at.y))
		var breath: float = 0.5 + 0.5 * sin(w.steps * RIM_BREATH + phase % 64 * 0.1)
		var lit: bool = w.in_light(at)
		var band: Array = RIM_LIT if lit else RIM_DARK
		var alpha: float = lerpf(band[0], band[1], breath) * (1.0 - day * 0.7)
		if not lit: # out in the dark the thing itself glows a little too, so it keeps its colour, not just a ring
			c.draw_texture(Sprites.texture(t[0]), at, Color(1.0, 1.0, 1.0, alpha * SELF_LIT))
		c.draw_texture(Sprites.rim(t[0]), at - Vector2.ONE, Color(Sprites.PALETTE[t[2]], alpha))
		var since: int = (w.steps + phase) % GLINT_EVERY
		if since < GLINT_STEPS:
			var glint := Sprites.texture("glint_b" if since > GLINT_STEPS / 4 and since < GLINT_STEPS * 3 / 4 else "glint_a")
			var size := Sprites.texture(t[0]).get_size()
			c.draw_texture(glint, (at + Vector2(size.x - 2.0, -1.0) - glint.get_size() / 2.0).round())


## A berry's bob: up a pixel every other half beat, each on its own beat.
static func _berry_bob(w, b: Vector2) -> Vector2:
	return Vector2(0.0, -1.0 if ((w.steps + _hash(int(b.x), int(b.y)) % 40) / BERRY_BOB_STEPS) % 2 == 0 else 0.0)


## The dark panels behind the HUD. The words' widths come from main.gd, which writes them.
func _hud_panels(c: CanvasItem, w) -> void:
	for panel in hud_rects(w):
		c.draw_rect(panel, HUD_PANEL)


## Where the HUD's dark panels are, all along the top: the hearts, fuel and upgrades on the left, the clock in the
## middle during a night, the score on the right.
func hud_rects(w) -> Array:
	var left := HUD_LEFT - HUD_PAD
	var out := [Rect2(left, 1.0, hud_right(w) - left, hud_bottom(w) - 1.0)]
	if w.phase == "night" and w.travel and clock_line > 0.0: # on the climb's road: one line, no pips under it
		out.append(Rect2(roundf((VIEW.x - clock_line) / 2.0), CLOCK_PANEL.position.y, clock_line, CLIMB_PANEL_HEIGHT))
	elif w.phase == "night":
		out.append(CLOCK_PANEL)
	if score_panel.x > 0.0:
		out.append(Rect2(VIEW.x - score_panel.x - 4.0 - HUD_PAD * 2.0, 1.0, score_panel.x + HUD_PAD * 2.0 + 2.0, score_panel.y))
	return out


## Whether anything is smothering the torch right now, so its fuel runs out faster.
static func smothered(w) -> bool:
	for e in w.enemies:
		if e.at_torch and not e.dead:
			return true
	return false


## Where the fuel bar is: a big torch has a longer one.
static func fuel_bar(w) -> Rect2:
	return Rect2(HUD_FUEL.position, Vector2(roundf(HUD_FUEL.size.x * w.max_fuel() / T.max_fuel), HUD_FUEL.size.y))


## Seconds until the torch goes out at the rate it burns right now (smothering included).
static func fuel_left(w) -> float:
	var rate: float = w.burn_rate()
	return w.fuel / rate if rate > 0.0 else INF


## Whether the fuel is low enough to warn about: under a quarter of the tank, or out before ten seconds pass.
static func fuel_low(w) -> bool:
	return w.fuel / w.max_fuel() < HUD_LOW or fuel_left(w) < HUD_LOW_SECONDS


func _night_bar(c: CanvasItem, w) -> void:
	if w.phase != "night" or w.travel: # on the climb's road no clock runs
		return
	var share := clampf(w.time / Config.NIGHT.length, 0.0, 1.0)
	if not w.torchless(): # the finale's night runs toward no dawn: its panel holds the order and the goal's pips
		c.draw_rect(NIGHT_BAR.grow(1.0), Sprites.PALETTE["k"])
		c.draw_rect(NIGHT_BAR, Sprites.PALETTE["K"])
		c.draw_rect(Rect2(NIGHT_BAR.position, Vector2(ceilf(NIGHT_BAR.size.x * share), NIGHT_BAR.size.y)), Sprites.PALETTE["Y"])
	var pips := goal_pips(w)
	for i in pips.size():
		var pip: Rect2 = pips[i]
		c.draw_rect(pip.grow(1.0), Sprites.PALETTE["k"])
		c.draw_rect(pip, Sprites.PALETTE["Y" if i < w.night - 1 else "x" if i == w.night - 1 else "K"])


## Where the goal's pips are, the first dawn's first: none when the row would not fit (GOAL_MOST).
static func goal_pips(w) -> Array:
	var out := []
	var n: int = w.goal_night()
	if n > GOAL_MOST:
		return out
	var left := roundf(NIGHT_BAR.get_center().x - (n * GOAL_PIP.x + (n - 1) * GOAL_GAP) / 2.0)
	for i in n:
		var last := i == n - 1
		out.append(Rect2(left + i * (GOAL_PIP.x + GOAL_GAP), GOAL_TOP - (1.0 if last else 0.0), GOAL_PIP.x, GOAL_PIP.y + (1.0 if last else 0.0)))
	return out


## The embers the spark upgrade fires: they glow, so they are painted where the night does not dim them.
func _sparks(c: CanvasItem, w) -> void:
	var tex := Sprites.texture("spark")
	c.draw_set_transform(-cam)
	for sp in w.sparks:
		for t in SPARK_TAIL:
			c.draw_rect(Rect2((sp.pos - sp.vel * t[0]).round(), Vector2.ONE), Sprites.PALETTE[t[1]])
		c.draw_texture(tex, (sp.pos - tex.get_size() / 2.0).round())
	c.draw_set_transform(Vector2.ZERO)


## What the spitters spat, in flight: each the disc it hurts with, drips behind it.
func _blobs(c: CanvasItem, w) -> void:
	c.draw_set_transform(shake - cam)
	for b in w.blobs:
		for d in SPIT_DRIPS:
			c.draw_rect(Rect2((b.pos - b.dir * d[0]).round(), Vector2.ONE), Color(SPIT_DARK, d[1]))
		Pixels.disc(c, b.pos, b.radius, SPIT_DARK)
		Pixels.disc(c, b.pos, b.radius - 1.0, SPIT)
		c.draw_rect(Rect2(b.pos.round() - Vector2.ONE, Vector2.ONE), Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)


## The keeper's embers right now, as [middle, radius, lit]: the disc each is drawn as, the same as what it hits.
static func bolt_discs(w) -> Array:
	return w.bolts.map(func(b): return [b.pos, b.radius, w.in_light(b.pos)])


## The keeper's embers glow where the night does not dim them: a disc of what they hit, a hot middle that flickers
## inside it, a flickering core and a short tail; effects.gd adds the sparks they shed, their pop and their fizzle.
func _bolts(c: CanvasItem, w) -> void:
	c.draw_set_transform(shake - cam)
	for i in w.bolts.size():
		var b: Dictionary = w.bolts[i]
		var disc: Array = bolt_discs(w)[i]
		var beat: int = w.steps + i * 3
		for t in BOLT_TAIL:
			c.draw_rect(Rect2((b.pos - b.dir * t[0]).round(), Vector2.ONE), Sprites.PALETTE[t[1]])
		var hot: Color = BOLT_DISC_LIT if disc[2] else BOLT_DISC
		Pixels.disc(c, disc[0], disc[1], Color(hot, BOLT_GLOW))
		Pixels.disc(c, disc[0], disc[1] * BOLT_INNER[beat % BOLT_INNER.size()], Color(hot.lightened(0.25), 0.9))
		var core := Sprites.texture(BOLT_CORES[beat % BOLT_CORES.size()])
		c.draw_texture(core, (b.pos - core.get_size() / 2.0).round())
	c.draw_set_transform(Vector2.ZERO)


## The lights the embers carry right now, as [middle, radius, energy]: one per ember in flight, one per burst while
## its ring goes out, at most MAX_LIGHTS.
func ember_lights(w) -> Array:
	var out := BossPainter.lights(w) # the finale's dark: the lantern, the braziers, the night lord first
	for i in w.bolts.size():
		var beat: float = 0.5 + 0.5 * sin((w.steps + i * 7) * 0.9)
		out.append([w.bolts[i].pos, BOLT_LIGHT, lerpf(BOLT_LIGHT_ENERGY[0], BOLT_LIGHT_ENERGY[1], beat)])
	for r in effects.rings:
		if r.kind == "burst":
			var k := float(r.age) / Effects.RINGS.burst[0]
			out.append([r.pos, r.radius + BURST_LIGHT, BURST_LIGHT_ENERGY * (1.0 - k)])
	return out.slice(0, MAX_LIGHTS)


## The bosses on the field (not their decoys), in the order they came.
static func bosses(w) -> Array:
	return w.enemies.filter(func(e): return e.T.get("boss", false) and not e.dead and not e.decoy and not e.T.get("final", false)) # the night lord's bar is across the top (BossPainter)


## Where the bar of the i-th boss on the field goes: stacked up from BOSS_BAR.
static func boss_bar(i: int) -> Rect2:
	return Rect2(BOSS_BAR.position - Vector2(0.0, BOSS_BAR_STEP * i), BOSS_BAR.size)


func _boss_bar(c: CanvasItem, w) -> void:
	var list := bosses(w)
	for i in list.size():
		var b = list[i]
		var bar := boss_bar(i)
		c.draw_rect(bar.grow(2.0), HUD_PANEL)
		c.draw_rect(bar.grow(1.0), Sprites.PALETTE["k"])
		c.draw_rect(bar, Sprites.PALETTE["K"])
		c.draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * float(b.hp) / b.full_hp), bar.size.y)), Sprites.PALETTE[BOSS_BAR_COLOUR])


## The shadows on the ground: the small one under each thing, and over them the long ones the torch throws, which
## are one picture (cast_layer, painted by paint_casts into src/art/night.gd's own pixels) laid down in the shadows'
## one flat colour: where two long shadows cross they are one shade, not a darker patch.
func _shadows(c: CanvasItem, w) -> void:
	for i in w.enemies.size():
		c.draw_texture(_picture[i].shadow, (w.enemies[i].pos + _picture[i].look.shadow_at).round())
	if _keeper_shows(w) and not w.player.dead:
		c.draw_texture(Sprites.texture("shadow"), (w.player.pos + SHADOW).round())
	if cast_layer != null and casting(w):
		c.draw_texture(cast_layer, cast_from, Color(CAST, CAST.a * (1.0 - daylight(w))))


## Whether the torch throws long shadows right now: while it burns, until the day is whole.
func casting(w) -> bool:
	return w.fuel > 0.0 and daylight(w) < 1.0


## The long shadows, painted for src/art/night.gd into its picture (whose top left is the world's point cast_from):
## one behind each thing that stands within CAST_FADE's end of the light. Out past it, where most of a crowd stands,
## none shows, and none is worked out.
func paint_casts(c: CanvasItem, w) -> void:
	if not casting(w):
		return
	_crowd(w)
	var light: float = w.light_radius()
	for i in w.enemies.size():
		var e = w.enemies[i]
		var k: Dictionary = _picture[i]
		if not k.look.flies and e.move != "air" and (e.pos - w.torch).length() / light < CAST_FADE[1]:
			_cast(c, w, k.frames[_frame[i]][_mirror[i]], k.feet[_frame[i]], e.pos, k.look.anchor)
	if _keeper_shows(w) and not w.player.dead:
		var keeper := _keeper(w)
		_cast(c, w, Sprites.texture(keeper[0], keeper[1]), Sprites.foot(keeper[0]), w.player.pos, BODY)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The long shadow the torch throws behind one standing thing: its sprite's shape turned to lie away from the torch
## with its feet where they are drawn, longer the further from the torch it stands. anchor is the pixel of the
## sprite that sits on pos. Its alpha is how much of it is left as it fades toward the edge of the light: the
## picture's shader (cast.gdshader) thins it out by that on a checkered pattern.
func _cast(c: CanvasItem, w, sprite: Texture2D, foot_row: int, pos: Vector2, anchor: Vector2) -> void:
	var from: Vector2 = pos - w.torch
	var share: float = from.length() / w.light_radius()
	var left: float = 1.0 - smoothstep(CAST_FADE[0], CAST_FADE[1], share)
	if left <= 0.0 or from.length() < CAST_NEAR:
		return
	var away := from.normalized()
	var length: float = lerpf(CAST_LENGTH[0], CAST_LENGTH[1], clampf(share, 0.0, 1.0))
	var foot := float(foot_row)
	var feet := pos + Vector2(0.0, foot - 1.0 - anchor.y)
	c.draw_set_transform_matrix(Transform2D(away.rotated(PI / 2.0), -away * length, feet.round() - cast_from))
	c.draw_texture(sprite, Vector2(-anchor.x, -foot), Color(1.0, 1.0, 1.0, left))


## The ember ring upgrade: embers on the ground around the torch at the distance it burns, flaring each time it does.
func _ember_ring(c: CanvasItem, w) -> void:
	var radius: float = w.mod("ember_radius", 0.0)
	if radius <= 0.0 or w.fuel <= 0.0:
		return
	var since_burn: float = w.mod("ember_every", 1.0) - (w.next_ember - w.time)
	var ember := Sprites.texture("ember_hot" if since_burn < EMBER_PULSE else "ember")
	for i in EMBERS:
		var at: Vector2 = w.torch + Vector2.from_angle(TAU * i / EMBERS + w.time * EMBER_TURN) * radius
		c.draw_texture(ember, (at - ember.get_size() / 2.0).round())


## True while the warm glow upgrade is held: enemies inside the torch's light are slowed, and shown warmed.
func _warms(w) -> bool:
	return w.mod("glow_slow", 1.0) < 1.0


## How an enemy is tinted: warmed while the warm glow slows it, half there while the dark protects it from blows.
func _tint(e, lit: bool, warms: bool) -> Color:
	var tint := WARMED if warms and lit else Color.WHITE
	if e.T.get("dark_proof", false) and not lit:
		tint.a = GHOST
	return tint


## Everything that stands on the ground, as [depth, texture, top-left, tint]. paint() draws it back to front, so
## what is nearer the bottom of the screen covers what is behind it.
func _standing(w) -> Array:
	var out := []
	var p = w.player
	var warms := _warms(w)
	TerrainPainter.stands(w, out) # the climb's other outposts, and the torch carried up the road
	if not w.travel:
		_put(out, w.torch.y + 7.0, "torch" if w.fuel > 0.0 else "torch_out", w.torch, TORCH_ANCHOR)
	if w.fuel > 0.0 and not w.travel:
		var share: float = w.fuel / T.max_fuel
		var sizes: Array = FLAME_SIZES.filter(func(s): return share >= s[0])
		if guttering(w) and sizes.size() > 1:
			sizes = sizes.slice(1)
		var size: String = sizes[0][1]
		var beat: int = (w.steps / FLAME_STEPS) % 4 # a, b, then both mirrored
		var flame := "flame_%s_%s" % [size, "a" if beat % 2 == 0 else "b"]
		var tex := Sprites.texture(flame, beat >= 2)
		var grow := flame_scale(effects.flare)
		var drawn := (tex.get_size() * grow).round()
		out.append([w.torch.y + 7.1, out.size(), tex, (w.torch - Vector2(drawn.x / 2.0, drawn.y)).round(), Color.WHITE, drawn])
	for l in w.logs:
		_put(out, l.y + 2.0, "log", l, LOG_ANCHOR)
	for l in w.thrown: # a thrown log (Config.THROW) arcs up and comes down over its flight
		var lift: float = sin(PI * clampf(1.0 - l.left / Config.THROW.range, 0.0, 1.0)) * Config.THROW.lift
		_put(out, l.pos.y + 2.0, "log", l.pos - Vector2(0.0, lift), LOG_ANCHOR)
	for b in w.berries:
		_put(out, b.y + 2.0, "berry", b + _berry_bob(w, b), BERRY_ANCHOR)
	for i in w.enemies.size():
		var e = w.enemies[i]
		var k: Dictionary = _picture[i]
		var look: Dictionary = k.look
		if look.flies:
			continue
		var stone := stone(e, w)
		var white: bool = stone or e.flash > 0.0 or (e.move in ["warn", "split"] and (w.steps / MARK_BLINK_STEPS) % 2 == 0)
		var tex: Texture2D = k.frames[_frame[i]][_mirror[i] + (2 if white else 0)]
		var foot: Vector2 = e.pos + _lift(e) + _paw(w, e)
		var tint: Color = STONE if stone else _tint(e, _lit[i] == 1, warms)
		if e.flash > 0.0:
			var r := squashed(e, foot, look.anchor, tex.get_size())
			out.append([e.pos.y + 4.0, out.size(), tex, r.position, tint, r.size])
		else:
			out.append([e.pos.y + 4.0, out.size(), tex, (foot - look.anchor).round(), tint])
		if e.carrying:
			_put(out, e.pos.y + 4.1, "log", e.pos + THIEF_CARRY, LOG_ANCHOR)
	var me: Dictionary = Looks.character(w.character)
	var pose := Motion.keeper(self, w, effects.dead_steps)
	if p.dead: # it hops as it falls, flashing (Motion.DEATH_HOP)
		_put(out, p.pos.y + 5.0, me.sprite + "_dead", p.pos + pose.at, BODY, false, effects.dead_steps < Motion.DEATH_FLASH)
	elif _keeper_shows(w):
		var look := _keeper(w)
		var dashing: bool = p.dash_t > 0.0
		var trail: Vector2 = p.dash_dir if dashing else p.vel.normalized() if w.time < w.haste_until else Vector2.ZERO
		var ghosts: int = DASH_GHOSTS if dashing else HASTE_GHOSTS
		for g in ghosts if trail != Vector2.ZERO else 0:
			var ghost := DASH_GHOST if dashing else HASTE_GHOST
			ghost.a *= 1.0 - float(g) / ghosts
			_put(out, p.pos.y + 4.8, look[0], p.pos - trail * DASH_GHOST_GAP * (g + 1), BODY, look[1], true, ghost)
		var at: Vector2 = p.pos + pose.at
		out.append([p.pos.y + 5.0, out.size(), Sprites.texture(look[0], look[1], p.hurt_t > 0.0), (at - BODY).round(), Color.WHITE, null, pose.rise]) # paint() draws it with Motion.draw
		if w.mod("thorns", 0) > 0 and me.cloak: # the thorn cloak: behind the keeper, except seen from behind
			_put(out, p.pos.y + (5.05 if look[2] == "up" else 4.95), "thorns_%s" % look[2], at, BODY, look[1], p.hurt_t > 0.0)
		if p.carrying: # held overhead, a stack one on another, pressing down with the head (Motion's load)
			for i in p.held:
				_put(out, p.pos.y + 5.1 + i * 0.001, "log", p.pos + pose.load + CARRY + STACK_STEP * i, LOG_ANCHOR)
		elif _weapon(w) != "":
			var behind: bool = sin(_blade(w)[1]) < BEHIND
			out.append([p.pos.y + (4.9 if behind else 5.2), out.size(), null]) # the sword: paint() draws it at this depth
	return out


## Whether an enemy is drawn as stone: a gargoyle the keeper is looking at (Foes.watched), not while a blow flashes it.
static func stone(e, w) -> bool:
	return e.pattern == "statue" and e.flash <= 0.0 and not e.dead and Foes.watched(e, w)


## Where a struck enemy is drawn and how big, while it flashes: squashed on its feet (foot: its anchor's place), then
## springing back through a stretch (SQUASH), and pushed RECOIL pixels along its knockback. Whole pixels.
static func squashed(e, foot: Vector2, anchor: Vector2, size: Vector2) -> Rect2:
	var s: float = clampf(e.flash / Config.ENEMY.flash, 0.0, 1.0) # 1 as it is struck, 0 as the flash ends
	var q: float = SQUASH * s * cos((1.0 - s) * PI * 1.5) * (BOSS_SQUASH if e.T.get("boss", false) else 1.0)
	var k := Vector2(1.0 + q, 1.0 - q)
	var back: Vector2 = e.knock.normalized() * RECOIL * s if e.knock != Vector2.ZERO else Vector2.ZERO
	var drawn := (size * k).round()
	var at := foot + back - Vector2(anchor.x / size.x * drawn.x, anchor.y / size.y * drawn.y)
	return Rect2(at.round(), drawn)


## How big the flame is drawn, as Effects.flare runs from 1 (just fed) to 0: grown, a dip under its size, settled.
static func flame_scale(flare: float) -> float:
	return 1.0 + FLARE_GROW * flare * flare * cos((1.0 - flare) * PI * 1.5)


## Whether the torch gutters on this step (LOW_GUTTER): only while it is low.
static func guttering(w) -> bool:
	return w.fuel > 0.0 and fuel_low(w) and _hash(w.steps / LOW_GUTTER[1], 31) % 100 < LOW_GUTTER[0]


## Whether an enemy is drawn mirrored: one that turns, heading left (or lined up that way to charge).
static func _turned(e, look: Dictionary) -> bool:
	var heading: Vector2 = e.aim if e.move in ["warn", "charge", "rest"] else e.vel
	return look.turns and heading.x < 0.0


## How far a leaping boss is lifted off the ground (and off its shadow) right now.
static func _lift(e) -> Vector2:
	if e.move != "air":
		return Vector2.ZERO
	var air: float = e.hop().air
	var k: float = clampf(1.0 - e.move_t / air, 0.0, 1.0)
	return Vector2(0.0, -roundf(sin(k * PI) * LEAP_HEIGHT * air / e.T.leap.air)) # a hop is lower than a leap


## Where a boss is about to strike: the slime king's marked landing, the shade lord's line to the torch.
func _telegraphs(c: CanvasItem, w) -> void:
	var colour: Color = Sprites.PALETTE[MARK]
	var blink: bool = (w.steps / MARK_BLINK_STEPS) % 2 == 0
	for e in w.enemies:
		if e.T.has("leap") and e.move in ["warn", "air"]:
			_landing_mark(c, w, e)
		elif e.T.has("lunge") and e.move == "warn":
			_dashes(c, e.pos, e.move_to, Color(colour, 0.9 if blink else 0.5))
		elif e.move == "split": # wisps of smoke spread out from it toward where its decoys will stand
			var k: float = clampf(1.0 - e.split_t / e.T.split.warn, 0.0, 1.0)
			var smoke: Color = Sprites.PALETTE[SPLIT_SMOKE]
			for i in e.T.split.count:
				var at: Vector2 = w.torch + (e.pos - w.torch).rotated(TAU * (i + 1) / (e.T.split.count + 1) * k)
				_wisp(c, w, at, e.T.radius * (0.6 + 0.6 * k), Color(smoke, 0.5 + 0.4 * k), i)
			_dashed_ring(c, e.pos.round(), e.T.radius + 4.0 + 4.0 * k, w.steps * Config.STEP * MARK_TURN, Color(MARK_RING, 0.9 if blink else 0.55))
		elif e.T.has("spit") and e.move == "warn":
			var k: float = clampf(1.0 - e.move_t / e.T.spit.warn, 0.0, 1.0)
			_dashes(c, e.pos, e.move_to, Color(SPIT, 0.95 if blink else 0.55))
			Pixels.disc(c, e.pos + e.aim * e.T.radius, 1.0 + e.T.spit.radius * k, Color(SPIT, 0.9))
		elif e.T.has("drum") and e.bounds.has_point(e.pos):
			var since: float = 1.0 - clampf(e.move_t / e.T.drum.beat, 0.0, 1.0)
			var ring := Color(DRUM, lerpf(DRUM_RING[0], DRUM_RING[1], minf(1.0, since * 3.0)))
			Pixels.dashed_ring(c, e.pos, e.T.drum.radius, ring, DRUM_DASHES)
		elif e.T.has("charge") and e.move in ["warn", "charge"]:
			_charge_mark(c, w, e, blink)
		elif e.T.has("charge") and e.move == "rest" and skid_frame(e) >= 0:
			c.draw_texture(Sprites.texture(Effects.POOF[skid_frame(e)]), (e.pos + e.aim * 4.0 - Effects.POOF_ANCHOR).round(), Color(1.0, 0.92, 0.8, 0.8))


## Which frame of the skid puff (Effects.POOF) shows where a charger has just stopped: from the first as its stop
## begins, -1 once the puff has cleared.
static func skid_frame(e) -> int:
	var since: int = roundi((e.rest_time() - e.move_t) / Config.STEP)
	return since / Effects.POOF_STEPS if since >= 0 and since < Effects.POOF.size() * Effects.POOF_STEPS else -1


## The radius the slime king's marked landing is drawn at: the shock of the leap (or hop) under way, where it hurts.
static func mark_radius(e) -> float:
	return e.hop().shock


## The marked landing: the king's shadow growing to the shock as it falls, cracks running out through it, a dashed
## ring turning at the shock (mark_radius) and dust trickling down inside it.
func _landing_mark(c: CanvasItem, w, e) -> void:
	var L: Dictionary = e.hop()
	var left: float = e.move_t + (L.air if e.move == "warn" else 0.0)
	var k: float = clampf(1.0 - left / (L.warn + L.air), 0.0, 1.0) # 0 when marked, 1 as it lands
	var at: Vector2 = e.move_to.round()
	var r := mark_radius(e)
	Pixels.disc(c, at, r * lerpf(MARK_SHADOW_FROM, 1.0, k), Color(MARK_SHADOW, MARK_SHADOW_MOST * (0.4 + 0.6 * k)), true)
	var seed_ := _hash(int(at.x), int(at.y))
	for i in MARK_CRACKS:
		var a := TAU * (i + (seed_ % 7) / 7.0) / MARK_CRACKS
		var from := at
		for j in MARK_CRACK_KINKS:
			var bend := ((_hash(seed_ + i, j) % 9) - 4) * 0.08
			var to := at + Vector2.from_angle(a + bend) * r * k * 0.9 * (j + 1) / MARK_CRACK_KINKS
			Pixels.stroke(c, from, to, Color(MARK_CRACK, 0.85))
			from = to
	var blink: bool = (w.steps / MARK_BLINK_STEPS) % 2 == 0
	_dashed_ring(c, at, r, w.steps * Config.STEP * MARK_TURN, Color(MARK_RING, 0.95 if blink else 0.65))
	for i in MARK_DUST: # dust shaken loose, falling a few pixels and starting again
		var h := _hash(seed_ + 31 * i, w.steps / 12)
		var spot := at + Vector2.from_angle(TAU * (h % 64) / 64.0) * r * (0.3 + 0.6 * (h % 10) / 10.0)
		var fall := float((w.steps + i * 5) % 12) / 2.0
		c.draw_rect(Rect2((spot + Vector2(0.0, fall - 6.0)).round(), Vector2.ONE), Color(Sprites.PALETTE[DUST[i % DUST.size()]], 0.8))


## A ring of dashes (whole pixels, Pixels.dashed_ring) at radius r round at, turned by turn radians.
static func _dashed_ring(c: CanvasItem, at: Vector2, r: float, turn: float, colour: Color) -> void:
	Pixels.dashed_ring(c, at, r, colour, MARK_DASHES, turn)


## A little turning ring of smoke pixels at at, radius r.
static func _wisp(c: CanvasItem, w, at: Vector2, r: float, colour: Color, i: int) -> void:
	var turn: float = w.steps * Config.STEP * (2.0 + i)
	for j in SPLIT_WISP:
		var p := at + Vector2.from_angle(turn + TAU * j / SPLIT_WISP) * r * (0.8 + 0.2 * (j % 2))
		var size := 2.0 if j % 3 == 0 else 1.0
		c.draw_rect(Rect2(p.round(), Vector2(size, size)), colour)


## A charger's band, in whole pixels (Pixels.area): see-through as a checkerboard with its edge (where safe begins) a
## solid line, the clearest part; the checkerboard's other half is laid from the charger toward the band's end as the
## wind-up runs out, so the band fills solid; chevrons slide along it toward the end; dust at its feet while it paws,
## and behind it while it charges. The band's pictures are made when it is laid and kept, the fill's every LANE_STEP
## pixels it grows; under the charge itself the band's back end follows the charger LANE_STEP pixels at a time.
func _charge_mark(c: CanvasItem, w, e, blink: bool) -> void:
	if charge_band(e).is_empty():
		return
	var edge := Color(LANE, LANE_EDGE if blink else LANE_EDGE * 0.7)
	var end: Vector2 = e.charge_end()
	var length: float = e.pos.distance_to(end)
	if e.move == "charge":
		var back: float = minf(ceilf(length / LANE_STEP) * LANE_STEP, length + LANE_STEP)
		Pixels.area(c, lane(end - e.aim * back, end, e.aim, e.lane_half()), Color(LANE, LANE_FILL), edge, -1)
	else:
		var k: float = clampf(1.0 - e.move_t / e.T.charge.warn, 0.0, 1.0) # 0 when lined up, 1 as it goes
		Pixels.area(c, charge_band(e), Color(LANE, LANE_FILL), edge)
		Pixels.area(c, charge_band(e, floorf(k * length / LANE_STEP) * LANE_STEP / length), Color(LANE, LANE_FILL), Color(LANE, 0.0), 1)
	var side: Vector2 = e.aim.orthogonal()
	var mark: Array = Pixels.chevron_picture(e.aim, CHEVRON_SIZE)
	for tip in chevrons(e):
		c.draw_texture(mark[0], tip.round() - mark[1], Color(LANE, CHEVRON))
	var seed_ := _hash(int(e.move_to.x), int(e.move_to.y))
	if e.move == "warn":
		for i in PAW_DUST:
			var h := _hash(seed_ + i, w.steps / PAW_STEPS)
			var rise := float((w.steps + i * 2) % (PAW_STEPS * 3))
			var spot: Vector2 = e.pos - e.aim * (e.T.radius + 1.0 + h % 4) + side * ((h % 9) - 4.0) + Vector2(0.0, 3.0 - rise)
			c.draw_rect(Rect2(spot.round(), Vector2.ONE), Color(Sprites.PALETTE[DUST[h % DUST.size()]], 0.85))
	else:
		for i in TRAIL_DUST:
			var h := _hash(seed_ + i, w.steps / 2)
			var back := TRAIL_LENGTH * (i + 0.5) / TRAIL_DUST
			var spot: Vector2 = e.pos - e.aim * back + side * ((h % 7) - 3.0) + Vector2(0.0, 3.0 - (h % 3))
			c.draw_rect(Rect2(spot.round(), Vector2.ONE * (2.0 if i < 3 else 1.0)), Color(Sprites.PALETTE[DUST[h % DUST.size()]], 0.8 * (1.0 - back / TRAIL_LENGTH)))


## Where the chevrons on a charger's band are right now, by their tips: CHEVRON_GAP apart along its line from the
## charger to where its band ends, sliding toward the end at CHEVRON_SPEED (from the first to the second as the
## wind-up runs out; none under the charge itself), each well inside the band (its arms reach CHEVRON_SIZE to the sides).
static func chevrons(e) -> PackedVector2Array:
	var out := PackedVector2Array()
	var length: float = e.pos.distance_to(e.charge_end())
	if e.move != "warn": # under the charge itself the dust trail says enough
		return out
	var s: Array = CHEVRON_SPEED
	var warn: float = e.T.charge.warn
	var t: float = warn - e.move_t
	var gone: float = s[0] * t + 0.5 * (s[1] - s[0]) * t * t / warn # how far they have slid since the band was laid
	var first := fmod(gone, CHEVRON_GAP) + CHEVRON_SIZE
	var d := first
	while d <= length:
		out.append(e.pos + e.aim * d)
		d += CHEVRON_GAP
	return out

## Where a charger's charge hurts, as a polygon: a band from it to Enemy.charge_end(), Enemy.lane_half() each side
## of its line, round at both ends (every point within lane_half of the line it runs). share: only the first part of
## it, from the charger, for the fill that grows as the wind-up runs out. Empty for a band shorter than LANE_LEAST.
static func charge_band(e, share := 1.0) -> PackedVector2Array:
	var a: Vector2 = e.pos
	var b: Vector2 = a.lerp(e.charge_end(), share)
	if a.distance_to(b) < LANE_LEAST:
		return PackedVector2Array()
	return lane(a, b, e.aim, e.lane_half())


## A band r each side of the line from a to b (along: its direction), round at both ends.
static func lane(a: Vector2, b: Vector2, along: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in LANE_ROUND + 1: # round the far end, from one side to the other
		out.append(b + along.rotated(-PI / 2.0 + PI * i / LANE_ROUND) * r)
	for i in LANE_ROUND + 1: # and back round the near one
		out.append(a + along.rotated(PI / 2.0 + PI * i / LANE_ROUND) * r)
	return out


## A dashed line from a to b, in whole pixels.
static func _dashes(c: CanvasItem, a: Vector2, b: Vector2, colour: Color) -> void:
	Pixels.dashes(c, a, b, colour, int(RUSH_DASH), int(RUSH_DASH))


## A charger pawing the ground before it charges shuffles a pixel back and forth along its line.
static func _paw(w, e) -> Vector2:
	if e.move != "warn" or not e.T.has("charge"):
		return Vector2.ZERO
	return (e.aim * (1.0 if (w.steps / PAW_STEPS) % 2 == 0 else -1.0)).round()


## Enemies beyond the field, coming in: a small arrow on their edge, pointing out at each, so you see where they come
## from before they step out of the trees. One leaving the field (a thief with a log) gets none.
func _edge_arrows(c: CanvasItem, w) -> void:
	if w.phase != "night":
		return
	for arrow in edge_arrows(w, cam):
		_arrow(c, "arrow_edge", arrow, Color(Sprites.PALETTE[EDGE_ARROW_COLOUR], EDGE_ARROW_ALPHA))
	var to = way_mark(w, cam)
	if to != null: # on the road at dawn: where the next outpost is, while it is out of sight
		var on: bool = (w.steps / COMING_BLINK_STEPS) % 2 == 0
		_arrow(c, "arrow_coming", to, Color(Sprites.PALETTE[WAY_COLOUR], 1.0 if on else 0.6))


## An arrow (a triangle, tip first, as edge_arrows, way_mark and coming_arrow give them) is painted as a sprite with
## the shared outline, its tip on the triangle's tip: the one drawn pointing up (name) or up and to the right
## (name + "_d"), turned to the nearest of the eight ways. The sprites are white inside, tinted here.
static func _arrow(c: CanvasItem, name: String, arrow: PackedVector2Array, colour: Color) -> void:
	if not _arrows.has(name):
		var ways := []
		for way in 8: # 0 right, 2 down, 4 left, 6 up
			var img: Image = Sprites.image(name + "_d" if way % 2 == 1 else name)
			if way % 2 == 1:
				if way == 1 or way == 3:
					img.flip_y()
				if way == 3 or way == 5:
					img.flip_x()
			elif way == 2:
				img.flip_y()
			elif way != 6:
				img.rotate_90(CLOCKWISE if way == 0 else COUNTERCLOCKWISE)
			var to := Vector2.from_angle(way * PI / 4.0).round()
			ways.append([ImageTexture.create_from_image(img), ((to + Vector2.ONE) / 2.0 * (Vector2(img.get_size()) - Vector2.ONE)).floor()])
		_arrows[name] = ways
	var out: Vector2 = arrow[0] - (arrow[1] + arrow[2]) / 2.0
	var kept: Array = _arrows[name][posmod(roundi(out.angle() / (PI / 4.0)), 8)]
	c.draw_texture(kept[0], arrow[0] - kept[1], colour)


## The arrows on the view's edge, in screen pixels, for the enemies out of sight: past the field's edge on one
## screen, past the view's on a map the camera scrolls over (at_cam: the view's top-left in the world). Each points
## out at its enemy, tip first. One leaving with a log (a thief) or up in the air gets none.
static func edge_arrows(w, at_cam: Vector2) -> Array:
	var f := Rect2(at_cam + Config.FIELD.position, Config.FIELD.size)
	var lo := Vector2(EDGE_ARROW_IN, EDGE_ARROW_IN)
	var out_arrows := []
	for e in w.enemies:
		if f.has_point(e.pos) or e.carrying or e.move == "air":
			continue
		var out := Vector2(1.0 if e.pos.x > f.end.x else (-1.0 if e.pos.x < f.position.x else 0.0),
			1.0 if e.pos.y > f.end.y else (-1.0 if e.pos.y < f.position.y else 0.0)).normalized()
		var tip: Vector2 = (e.pos - at_cam).clamp(lo, VIEW - lo)
		var back: Vector2 = tip - out * EDGE_ARROW
		var side: Vector2 = out.orthogonal() * EDGE_ARROW * 0.75
		out_arrows.append(PackedVector2Array([tip.round(), (back + side).round(), (back - side).round()]))
	return out_arrows


## On the climb's road at dawn, while the next outpost is out of sight: a bigger arrow on the view's edge pointing at
## it, in screen pixels; null otherwise.
static func way_mark(w, at_cam: Vector2):
	if not w.travel:
		return null
	var stand: Vector2 = w.climb.stands[w.climb.leg + 1]
	var f := Rect2(at_cam + Config.FIELD.position, Config.FIELD.size)
	if f.has_point(stand):
		return null
	var out: Vector2 = (stand - (at_cam + VIEW / 2.0)).normalized()
	var lo := Vector2(COMING_IN, COMING_IN + WAY_TOP)
	var tip: Vector2 = (VIEW / 2.0 + out * VIEW.length()).clamp(lo, VIEW - Vector2(COMING_IN, COMING_IN))
	var back: Vector2 = tip - out * COMING_ARROW
	var side: Vector2 = out.orthogonal() * COMING_ARROW * 0.7
	return PackedVector2Array([tip.round(), (back + side).round(), (back - side).round()])


## The ember floating at the keeper's side, away from the sword hand: big and gold while it is hot, small and
## dimmer as it cools.
func _ember(c: CanvasItem, w) -> void:
	var p = w.player
	if p.dead or not _keeper_shows(w):
		return
	var side: float = -1.0 if p.face.rotated(PI / 2.0).x > 0.0 else 1.0
	var bob := Vector2(0.0, -1.0 if (w.steps / EMBER_BOB_STEPS) % 2 == 0 else 0.0)
	var tex := Sprites.texture("ember_hot" if ember > EMBER_HOT or ember_flare > 0.0 else "ember")
	var at: Vector2 = p.pos + Vector2(EMBER_AT.x * side, EMBER_AT.y) + bob - tex.get_size() / 2.0
	c.draw_texture(tex, at.round(), Color(1.0, 1.0, 1.0, lerpf(EMBER_DIM, 1.0, ember)))


## The dash's cooldown under the keeper, while it is not ready.
func _dash_bar(c: CanvasItem, w) -> void:
	var p = w.player
	var every: float = w.dash_every()
	if every <= 0.0 or p.dash_wait <= 0.0 or p.dead or w.phase != "night":
		return
	var bar := Rect2((p.pos + DASH_BAR.position).round(), DASH_BAR.size)
	c.draw_rect(bar.grow(1.0), Sprites.PALETTE["k"])
	c.draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * (1.0 - p.dash_wait / every)), bar.size.y)), Sprites.PALETTE[DASH_BAR_COLOUR])


## A boss or a pack on its way: the edge it will come from glows and an arrow points at it, blinking. Each on its
## way has its own.
func _coming(c: CanvasItem, w) -> void:
	if w.phase != "night":
		return
	for b in w.bosses_coming() + w.surges_coming():
		_coming_at(c, w, b.from - cam) # in the view's pixels: the field's edge it comes over is the view's


## Which edge something coming from f (a point past an edge) comes over: the way out of the field there.
static func coming_out(f: Vector2) -> Vector2:
	if f.x < Config.FIELD.position.x: return Vector2.LEFT
	if f.x > Config.FIELD.end.x: return Vector2.RIGHT
	return Vector2.UP if f.y < Config.FIELD.position.y else Vector2.DOWN


## Where the mark for something coming from f is put: on that edge of the view, or, where a HUD panel (hud_rects)
## would lie over its arrow, moved in from the edge to just past that panel, so the arrow, its band and its smoke
## show clear of the HUD wherever it comes from.
func coming_spot(w, f: Vector2) -> Vector2:
	var out := coming_out(f)
	var spot: Vector2 = f.clamp(Vector2.ZERO, VIEW)
	for panel in hud_rects(w):
		if not panel.grow(COMING_ARROW + COMING_CLEAR).has_point(_coming_tip(spot, out)):
			continue
		if out == Vector2.UP: spot.y = panel.end.y + COMING_CLEAR
		elif out == Vector2.LEFT: spot.x = panel.end.x + COMING_CLEAR
		elif out == Vector2.RIGHT: spot.x = panel.position.x - COMING_CLEAR
	return spot


static func _coming_tip(spot: Vector2, out: Vector2) -> Vector2:
	return (spot - out * COMING_IN).clamp(Vector2(COMING_IN, COMING_IN), VIEW - Vector2(COMING_IN, COMING_IN))


## The arrow that points at what is coming from f, tip first.
func coming_arrow(w, f: Vector2) -> PackedVector2Array:
	var out := coming_out(f)
	var tip := _coming_tip(coming_spot(w, f), out)
	var back: Vector2 = tip - out * COMING_ARROW
	var side: Vector2 = out.orthogonal() * COMING_ARROW * 0.7
	return PackedVector2Array([tip.round(), (back + side).round(), (back - side).round()])


func _coming_at(c: CanvasItem, w, f: Vector2) -> void:
	var out := coming_out(f)
	var spot: Vector2 = coming_spot(w, f)
	var on: bool = (w.steps / COMING_BLINK_STEPS) % 2 == 0
	var colour: Color = Sprites.PALETTE[MARK]
	var band_size := COMING_BAND if out.y != 0.0 else Vector2(COMING_BAND.y, COMING_BAND.x)
	var band_at := spot - band_size / 2.0 - out * band_size / 2.0
	var band := Rect2(band_at, band_size).intersection(Rect2(Vector2.ZERO, VIEW))
	c.draw_rect(band, Color(colour, 0.85 if on else 0.4))
	var along := out.orthogonal()
	for i in COMING_SMOKE: # smoke curling in over the edge where it will break through
		var h := _hash(int(f.x) + i * 13, w.steps / 6)
		var drift := float((w.steps + i * 7) % 30) / 30.0
		var p: Vector2 = spot - out * (2.0 + drift * 14.0) + along * (((h % 41) - 20.0) * COMING_BAND.x / 45.0)
		c.draw_rect(Rect2(p.round(), Vector2.ONE * (2.0 if h % 3 == 0 else 1.0)), Color(Sprites.PALETTE[COMING_SMOKE_KEY if h % 2 == 0 else SPLIT_SMOKE], 0.8 * (1.0 - drift)))
	_arrow(c, "arrow_coming", coming_arrow(w, f), Color(colour, 1.0 if on else 0.6))


## What flies is painted above everything that stands, bobbing.
func _fliers(c: CanvasItem, w) -> void:
	var warms := _warms(w)
	for i in w.enemies.size():
		var e = w.enemies[i]
		var k: Dictionary = _picture[i]
		var look: Dictionary = k.look
		if look.flies:
			var tex: Texture2D = k.frames[_frame[i]][2 if e.flash > 0.0 else 0]
			var at: Vector2 = e.pos + _bob(w, i, look)
			if e.flash > 0.0:
				c.draw_texture_rect(tex, squashed(e, at, look.anchor, tex.get_size()), false, _tint(e, _lit[i] == 1, warms))
			else:
				c.draw_texture(tex, (at - look.anchor).round(), _tint(e, _lit[i] == 1, warms))


## How far a flier is lifted off its place on this step; nothing for what stands.
static func _bob(w, i: int, look: Dictionary) -> Vector2:
	return Vector2(0.0, roundf(sin((w.steps + i * 9) * 0.2))) if look.flies else Vector2.ZERO


## An enemy that hunts faster in the dark: its eyes burn while it is out there, streaking behind it as it moves.
func _dark_glow(c: CanvasItem, e, eyes: Texture2D, at: Vector2) -> void:
	var back: Vector2 = -e.vel.normalized() if e.vel != Vector2.ZERO else Vector2.ZERO
	for g in range(DARK_STREAK, 0, -1):
		c.draw_texture(eyes, (at + back * DARK_STREAK_GAP * g).round(), Color(1.0, 1.0, 1.0, DARK_STREAK_FADE * (1.0 - float(g) / (DARK_STREAK + 1))))
	c.draw_texture(eyes, at.round())


## False on the frames a just-hurt keeper blinks away.
func _keeper_shows(w) -> bool:
	var p = w.player
	return p.dead or not (p.invuln > 0.0 and int(p.invuln * 16.0) % 2 == 0)


## Which keeper sprite to show, whether to mirror it, and which way it faces: [sprite, flip, "down"/"up"/"side"].
func _keeper(w) -> Array:
	var p = w.player
	var dir := "down"
	if absf(p.face.x) >= absf(p.face.y):
		dir = "side"
	elif p.face.y < 0.0:
		dir = "up"
	var sprite: String = Looks.character(w.character).sprite
	if _swinging(w):
		var pose := "raise" if _chopping(w) and _swing_share(w) < _blow(w) else "atk"
		return ["%s_%s_%s" % [sprite, dir, pose], dir == "side" and p.face.x < 0.0, dir]
	var walking: bool = p.vel.length() > 1.0 and p.hurt_t <= 0.0
	var beat: int = (w.steps / WALK_STEPS) % 4 if walking else 0 # stand, step, stand, other step
	var frame := "b" if beat % 2 == 1 else "a"
	var flip: bool = p.face.x < 0.0 if dir == "side" else beat == 3
	return ["%s_%s%s_%s" % [sprite, dir, "_lift" if p.carrying else "", frame], flip, dir]


func _swinging(w) -> bool:
	return w.player.attack_t >= 0.0 and not w.player.dead


## How far into the swing it is, 0 to 1, or -1 when the keeper is not swinging.
func _swing_share(w) -> float:
	return clampf(w.player.attack_t / w.stat("attack_time"), 0.0, 1.0) if _swinging(w) else -1.0


## The share of the swing at which the blow stops landing: the trail is gone by then.
static func _hold(w) -> float:
	return w.stat("attack_hit_until") / w.stat("attack_time")


## The share of the swing at which the blow starts landing.
static func _blow(w) -> float:
	return w.stat("attack_hit_at") / w.stat("attack_time")


## Whether the keeper's attack under way (or the next) is a chop, drawn as one: an axe that comes down in front
## (attack "chop"); a spin still sweeps round.
static func _chopping(w) -> bool:
	return w.stats.attack == "chop" and not w.player.spin and _weapon(w) != ""


## The weapon the keeper swings ("sword", "axe", or the gear's it wears: Config.GEAR's look), and the pixel of its
## sprite held in the fist.
static func _weapon(w) -> String:
	var worn := Gear.look(w.stats)
	return worn if worn != "" else Looks.character(w.character).weapon


## Whether the keeper's weapon is a staff (Looks.WEAPONS' staff): held, pointed where it casts, never swung.
static func _staff(w) -> bool:
	return Looks.WEAPONS.get(_weapon(w), {}).get("staff", false)


## Whether no swing is drawn: no weapon, or a staff.
static func _swingless(w) -> bool:
	return _weapon(w) == "" or _staff(w)


## The smear the weapon's swing leaves (SMEAR): its own, or the one its look borrows.
static func _smear(w) -> String:
	return Looks.WEAPONS[_weapon(w)].get("smear", _weapon(w))


static func _grip(w) -> Vector2:
	return Looks.WEAPONS[_weapon(w)].grip


## Where along a stage of the swing k is, 0 to 1.
func _stage(k: float, from: float, to: float) -> float:
	return clampf((k - from) / (to - from), 0.0, 1.0)


## Where the keeper's body is drawn off its place right now (src/art/motion.gd: its lunge into a blow, its bob as it
## walks): the hand and the weapon move with it.
func _lean(w) -> Vector2:
	return Motion.keeper(self, w, effects.dead_steps if effects != null else 0).at


## The angles of the swing: [start of the arc, end of the arc, wound up]. The plain sweep turns counter-clockwise on
## the screen and starts on the hand side, the side the facing turned a quarter clockwise points to; the combo's
## other blows (Config.COMBO's turn) turn back the other way, or thrust straight ahead (wound up along the facing).
func _arc(w) -> Array:
	var half: float = w.swing_half() # a spin goes all the way round
	var face: float = w.player.face.angle()
	if _thrusting(w):
		return [face + half, face - half, face]
	var turn: float = w.combo_blow().turn
	var start: float = face + half * turn
	return [start, start - 2.0 * half * turn, start + WIND_BACK * turn]


## Whether the swing under way is the combo's thrust (Config.COMBO turn 0): drawn as a stab, not a sweep (a spin
## still goes round).
static func _thrusting(w) -> bool:
	return w.stats.attack == "swing" and w.combo_blow().turn == 0 and not w.player.spin


## The way the swing under way turns: 1 as the plain sweep, -1 for a backhand.
static func _turn(arc: Array) -> float:
	return 1.0 if arc[0] >= arc[1] else -1.0


## An angle held inside the swing's arc, whichever way it turns.
static func _on_arc(a: float, arc: Array, inset := 0.0) -> float:
	var lo: float = minf(arc[0], arc[1]) + inset
	return clampf(a, lo, maxf(lo, maxf(arc[0], arc[1]) - inset))


## Whether the blade flows on from one blow of the combo into the next without going back to rest: the next blow
## was pressed for in time (Player.queued) and does not start on the far side from where this one ends (two sweeps
## the same way do: the blade goes back to rest between them), so the blade stays out (flows_out) and the next winds
## up from where this one left it (flows_in, Player.chained, _end_angle).
static func _flows(w, blow: int, next: int) -> bool:
	var blows: Array = Config.COMBO.blows
	return w.stats.attack == "swing" and not w.player.spin and (blows[blow].turn != blows[next].turn or blows[blow].turn == 0)


func _flows_out(w) -> bool:
	var p = w.player
	return p.queued and _flows(w, p.blow, (p.blow + 1) % Config.COMBO.blows.size())


func _flows_in(w) -> bool:
	var p = w.player
	return p.chained and _flows(w, _last_blow(w), p.blow)


static func _last_blow(w) -> int:
	var n: int = Config.COMBO.blows.size()
	return (w.player.blow + n - 1) % n


## The angle the combo's blow before the one under way left the blade at: the end of its arc, or ahead for a thrust.
static func _end_angle(w) -> float:
	var row: Dictionary = Config.COMBO.blows[_last_blow(w)]
	var half: float = acos(clampf(w.stats.arc + w.mod("arc_bonus", 0.0) + row.arc, -1.0, 1.0))
	return w.player.face.angle() - half * row.turn


## Where the sword rests: [hand position, angle], the angle unwound to lie near near_angle.
func _rest(w, near_angle: float) -> Array:
	var p = w.player
	var side: Vector2 = p.face.rotated(PI / 2.0)
	var point: Vector2 = side * REST_POINT[0] + p.face * REST_POINT[1] + Vector2.DOWN * REST_POINT[2]
	var hand: Vector2 = p.pos + _lean(w) + REST_DROP + side * REST_HAND
	return [hand, near_angle + wrapf(point.angle() - near_angle, -PI, PI)]


## Where the sword is now: [hand position, angle, how far the hand is out from rest, 0 to 1]. The hand goes from its resting place out to ARM from the
## shoulder while winding up, and back while recovering.
func _blade(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	var arc := _arc(w)
	if _staff(w):
		return _cast_blade(w)
	if k < 0.0:
		return _rest(w, arc[0]) + [0.0]
	if _chopping(w):
		return _chop_blade(w)
	if _thrusting(w):
		return _thrust_blade(w)
	var shoulder: Vector2 = p.pos + _lean(w) + SHOULDER
	var a: float
	var out := 1.0 # how far the hand is from rest toward the arm's length out
	var over: float = OVERSHOOT * _turn(arc)
	if k < SWING_WIND and _flows_in(w): # straight on from the last blow's end: out already, pulled back past it
		var from: float = _end_angle(w)
		a = lerpf(from, from + wrapf(arc[2] - from, -PI, PI), ease(_stage(k, 0.0, SWING_WIND), 0.4))
	elif k < SWING_WIND:
		var rest := _rest(w, arc[2])
		out = ease(_stage(k, 0.0, SWING_WIND), 0.4)
		a = lerpf(rest[1], arc[2], out)
	elif k < SWING_STRIKE:
		a = lerpf(arc[2], arc[1] - over, smoothstep(0.0, 1.0, _stage(k, SWING_WIND, SWING_STRIKE)))
	elif k < _hold(w) or _flows_out(w): # the next blow comes from here: the blade stays out
		a = lerpf(arc[1] - over, arc[1], ease(_stage(k, SWING_STRIKE, _hold(w)), 0.5))
	else:
		var rest := _rest(w, arc[1])
		out = 1.0 - smoothstep(0.0, 1.0, _stage(k, _hold(w), 1.0))
		a = lerpf(rest[1], arc[1], out)
	var rest_hand: Vector2 = _rest(w, a)[0]
	return [rest_hand.lerp(shoulder + Vector2.from_angle(a) * ARM, out), a, out]


## Where the sword is in the combo's thrust: [hand position, angle, how far the hand is out from rest, 0 to 1]. It
## turns to point along the facing and the hand is drawn back to the body (cocked) while winding up, is driven out
## past arm's length as the blow lands (THRUST_OUT more), stays out while it holds and goes back to rest.
func _thrust_blade(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	var face: float = p.face.angle()
	var shoulder: Vector2 = p.pos + _lean(w) + SHOULDER
	var cocked: Vector2 = shoulder + p.face * THRUST_COCK
	var driven: Vector2 = shoulder + p.face * (ARM + THRUST_OUT)
	var blow := _blow(w)
	if k < SWING_WIND:
		var t := ease(_stage(k, 0.0, SWING_WIND), 0.4)
		var from: Array = [cocked, _end_angle(w)] if _flows_in(w) else _rest(w, face)
		var a: float = lerpf(from[1], from[1] + wrapf(face - from[1], -PI, PI), t)
		return [(from[0] as Vector2).lerp(cocked, t), a, 1.0 if _flows_in(w) else t]
	if k < blow:
		return [cocked, face, 1.0]
	if k < _hold(w) or _flows_out(w):
		return [cocked.lerp(driven, ease(_stage(k, blow, minf(_hold(w), blow + THRUST_DRIVE)), 0.3)), face, 1.0]
	var rest := _rest(w, face)
	var out := 1.0 - smoothstep(0.0, 1.0, _stage(k, _hold(w), 1.0))
	return [rest[0].lerp(driven, out), lerpf(rest[1], face, out), out]


## Where the axe is in a chop: [hand position, angle, how far the hand is out from rest, 0 to 1, x scale of the
## sprite]. phi is the axe's angle up from lying flat ahead; its screen direction is ahead (from the hand down flat to
## world.chop_centre(), about the facing) times cos(phi) and up times CHOP_HEIGHT sin(phi), so its sprite is drawn
## that much shorter (at most its full length). Down flat, its head lies on the centre.
func _chop_blade(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	var blow := _blow(w)
	var phi := 0.0
	var out := 1.0
	if k < blow * CHOP_RAISE:
		out = ease(_stage(k, 0.0, blow * CHOP_RAISE), 0.4)
		phi = CHOP_UP
	elif k < blow:
		phi = lerpf(CHOP_UP, 0.0, ease(_stage(k, blow * CHOP_RAISE, blow), 2.2)) # falling faster and faster
	elif k >= _hold(w):
		out = 1.0 - smoothstep(0.0, 1.0, _stage(k, _hold(w), 1.0))
	var shoulder: Vector2 = p.pos + _lean(w) + SHOULDER
	var sword := _sword_texture(w)
	var to: Vector2 = w.chop_centre(p.pos, p.face) - (shoulder + p.face * ARM) # from the hand, down flat, to the centre
	var ahead: Vector2 = to.normalized()
	var seen: Vector2 = ahead * cos(phi) + Vector2.UP * CHOP_HEIGHT * sin(phi)
	var length := minf(1.0, seen.length())
	var a: float = seen.angle()
	var hand: Vector2 = shoulder + seen.normalized() * ARM * length
	var since: int = floori((p.attack_t - w.stat("attack_hit_at")) / Config.STEP + 0.0001)
	if since >= 0 and since < CHOP_QUIVER and k < _hold(w): # bitten into the ground: it quivers
		hand += (p.face.orthogonal() * (1.0 if since % 2 == 0 else -1.0)).round()
	var head: float = Looks.WEAPONS[_weapon(w)].get("head", AXE_HEAD)
	var chop: float = maxf(0.1, to.length() / (sword.get_width() - head - _grip(w).x)) * length
	var rest := _rest(w, a)
	var rest_scale := _stretch(w, sword, 0.0)
	return [rest[0].lerp(hand, out), lerpf(rest[1], a, out), out, lerpf(rest_scale, chop, out)]


## Where a staff is (_staff()): [hand position, angle, how far the hand is out from rest, 0 to 1]. At rest it stands
## upright in the hand beside the keeper (STAFF_SIDE; leaning STAFF_REST toward the facing); as the cast begins the hand comes out toward
## the facing and the staff swings down to point along it, its tip where the ember leaves, and goes back as the cast ends.
func _cast_blade(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	var back := -1.0 if p.face.x > 0.1 else 1.0 # it stands beside the keeper, on its back's side seen from the side
	var hand: Vector2 = p.pos + _lean(w) + REST_DROP + Vector2(STAFF_SIDE * back, 0.0)
	var up: float = -PI / 2.0 + STAFF_REST * signf(p.face.x)
	if k < 0.0 or p.dead:
		return [hand, up, 0.0]
	var out: float = minf(1.0, k / CAST_OUT) * (1.0 - smoothstep(CAST_HOLD, 1.0, k))
	var shoulder: Vector2 = p.pos + _lean(w) + SHOULDER
	var aim: float = up + wrapf(p.face.angle() - up, -PI, PI)
	return [hand.lerp(shoulder + p.face * ARM, out), lerpf(up, aim, out), out]


## The x scale the weapon sprite is drawn at for blade (_blade()): a chop's own, a staff's own length, or the stretch
## toward the reach.
func _scale(w, sword: Texture2D, blade: Array) -> float:
	if _staff(w):
		return 1.0
	return blade[3] if blade.size() > 3 else _stretch(w, sword, blade[2])


## Where the chop comes down, while its blow lands (from attack_hit_at to attack_hit_until): { centre, radius (the
## dust ring's outer edge), cracks (polylines from the middle), fade (0 as it lands, toward 1 as the blow ends) }, or
## empty. The centre and radius are the simulation's (world.chop_centre(), world.chop_radius()), and every crack lies
## inside the round, so what the dent covers is struck (tools/rules_test.gd).
func chop_marks(w) -> Dictionary:
	var p = w.player
	var k := _swing_share(w)
	if p.dead or p.carrying or not _chopping(w) or k < 0.0 or p.attack_t < w.stat("attack_hit_at") or p.attack_t > w.stat("attack_hit_until"):
		return {} # exactly while World.melee() strikes
	var centre: Vector2 = w.chop_centre(p.pos, p.face)
	var r: float = w.chop_radius()
	var fade := _stage(k, _blow(w), _hold(w))
	var spread := minf(1.0, 0.55 + fade * 2.0) # the cracks run out quickly
	var cracks := []
	for i in CHOP_CRACKS:
		var a: float = p.face.angle() + TAU * (i + 0.5 * (_hash(p.swings, i) % 256) / 255.0) / CHOP_CRACKS
		var line := PackedVector2Array([centre])
		for j in range(1, CRACK_JOINTS + 1):
			var bend: float = CRACK_BEND * ((_hash(p.swings * 7 + j, i) % 3) - 1)
			line.append(centre + Vector2.from_angle(a + bend) * r * CRACK_REACH * spread * j / CRACK_JOINTS)
		cracks.append(line)
	return { "centre": centre, "radius": r, "cracks": cracks, "fade": fade }


## The dent and its cracks, on the ground under everything that stands (the night darkens them as the ground).
func _chop_ground(c: CanvasItem, w) -> void:
	var m := chop_marks(w)
	if m.is_empty():
		return
	var burning := _burning(w)
	var left: float = 1.0 - m.fade * m.fade
	Pixels.disc(c, m.centre, m.radius - 1.0, Color(Sprites.PALETTE[CHOP_DENT[0]], CHOP_DENT[1] * left))
	var crack := Color(Sprites.PALETTE[CHOP_CRACK[1 if burning else 0]], left)
	for line in m.cracks:
		for i in line.size() - 1:
			Pixels.line(c, line[i], line[i + 1], [crack])


## The ring of thrown dust at the round's edge, in the overlay so it reads out of the light too.
func _chop_ring(c: CanvasItem, w) -> void:
	var m := chop_marks(w)
	if m.is_empty():
		return
	var colour: Color = Sprites.PALETTE[CHOP_RING[1 if _burning(w) else 0]]
	var width := int(CHOP_RING_WIDE) if m.fade < 0.5 else 1 # thick as it lands, thinning as the dust settles
	Pixels.ring(c, m.centre, floorf(m.radius), Color(colour, 0.9 * (1.0 - m.fade * m.fade)), width)


## True while the fire blade does its extra damage: it is held and the keeper stands in the light.
func _burning(w) -> bool:
	return w.mod("lit_damage", 0) > 0 and w.in_light(w.player.pos)


func _sword_texture(w) -> Texture2D:
	if _staff(w):
		return Sprites.texture(_weapon(w))
	return Sprites.texture(SWORD % [_weapon(w), "_long" if w.mod("reach_bonus", 0.0) > 0.0 else "", "_fire" if _burning(w) else ""])


## How much the weapon sprite is stretched along its length, so that at full length its tip reaches as far past the
## base weapon's as world.reach() goes past the keeper's base reach, and it looks shorter at rest.
func _stretch(w, sword: Texture2D, out: float) -> float:
	var grip := _grip(w)
	var base := Sprites.texture(_weapon(w)).get_width() - grip.x
	var stretch: float = (w.reach() - w.stat("reach") + base) / (sword.get_width() - grip.x)
	return stretch * lerpf(REST_LENGTH, 1.0, out)


func _sword(c: CanvasItem, w) -> void:
	var blade := _blade(w)
	var sword := _sword_texture(w)
	c.draw_set_transform(blade[0].round(), blade[1], Vector2(_scale(w, sword, blade), 1.0))
	c.draw_texture(sword, -_grip(w))
	c.draw_set_transform(Vector2.ZERO)


## The trail follows the blade through the strike at the reach the simulation hits (world.reach()), then shrinks
## into the blade and fades while the swing holds. It is drawn round the keeper's position, the point the simulation
## measures from, and only over the arc it hits: the blade winds up before the arc and flies past its end, but its
## trail stays inside (world.in_swing() strikes every body it covers). A burning blade sheds flames that rise off it.
## The trail's lines right now, outermost first: [radius, from angle, to angle, PALETTE key, width]. None outside
## the strike, while carrying, or once the keeper is down. tools/rules_test.gd holds every one inside world.in_swing().
func slash_lines(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	if p.dead or p.carrying or _swingless(w) or _chopping(w) or _thrusting(w) or k < SWING_WIND or k >= _hold(w):
		return []
	var arc := _arc(w)
	var a: float = _on_arc(_blade(w)[1], arc)
	var hold := _stage(k, SWING_STRIKE, _hold(w))
	var lines: Array = (SLASH_FIRE if _burning(w) else SLASH).duplicate()
	if w.mod("reach_bonus", 0.0) > 0.0:
		lines.push_front(SLASH_GLEAM)
	var width: float = WIDE_LINE if _wide(w) or Looks.character(w.character).heavy else 1.0
	var out := []
	for i in lines.size():
		var tail: float = _on_arc(lerpf(a, arc[2], lines[i][0] * (1.0 - hold)), arc)
		if absf(tail - a) > 0.05:
			out.append([w.reach() - (i + 0.5) * width + 0.5, tail, a, lines[i][1], width])
	return out


## The combo's thrust's streak right now: [field pixel, colour] for each pixel, drawn instead of a sweep's trail (a
## sweep's flash runs across the arc and would read as a cut). It lies along the facing from the keeper, its head at
## the reach as the blow lands, shooting back toward the hand and fading as the swing holds: a line along the stab,
## brightest at its head, with the head's two side pixels for a glint while it strikes. None outside the strike,
## while carrying, or once the keeper is down. tools/rules_test.gd holds every pixel inside world.in_swing().
func thrust_streak(w) -> Array:
	var p = w.player
	var k := _swing_share(w)
	if p.dead or p.carrying or _swingless(w) or not _thrusting(w) or k < _blow(w) or k >= _hold(w):
		return []
	var hold := _stage(k, _blow(w), _hold(w))
	var fade := 1.0 - hold * hold
	var centre: Vector2 = p.pos.round()
	var head: float = w.reach() - 1.0
	var tail: float = lerpf(ARM + 1.0, head - 2.0, hold) # the streak draws in toward its head as it fades
	var out := []
	var seen := {}
	var d := head
	while d >= tail:
		var at: Vector2 = (centre + p.face * d).round()
		if not seen.has(at):
			seen[at] = true
			var share: float = (head - d) / maxf(1.0, head - ARM - 1.0)
			var key: String = THRUST_KEYS[mini(int(share * THRUST_KEYS.size()), THRUST_KEYS.size() - 1)]
			out.append([at, Color(Sprites.PALETTE[key], fade)])
		d -= 0.5
	if hold <= 0.0:
		var tip: Vector2 = centre + p.face * (head - 1.0)
		for side in [-1.0, 1.0]:
			out.append([(tip + p.face.orthogonal() * side).round(), Color(Sprites.PALETTE["a"], fade)])
	return out


## Whether the swing under way is drawn wide: with the wide swing, or the combo's sweep (a wider arc).
static func _wide(w) -> bool:
	return w.mod("arc_bonus", 0.0) < 0.0 or w.combo_blow().arc < 0.0


## The smear's bands right now: { centre, reach, head (the blade's angle), bands: [tail angle, width at the head,
## colour], widest first, glint: the head's bright square's middle while the blade strikes, or null }, or empty where
## slash_lines() has none. smear() makes them polygons; _slash() paints them as whole pixels (Pixels.sweep).
func smear_bands(w) -> Dictionary:
	var p = w.player
	var k := _swing_share(w)
	if p.dead or p.carrying or _swingless(w) or _chopping(w) or _thrusting(w) or k < SWING_WIND or k >= _hold(w):
		return {}
	var look: Dictionary = SMEAR[_smear(w)]
	var arc := _arc(w)
	var a: float = _on_arc(_blade(w)[1], arc)
	var hold := _stage(k, SWING_STRIKE, _hold(w))
	var grow: float = SMEAR_WIDE if _wide(w) else 1.0
	var r: float = w.reach()
	var burning := _burning(w)
	var bands := []
	for i in look.bands.size():
		var band: Array = look.bands[i]
		var tail: float = _on_arc(lerpf(a, arc[2], band[1] * (1.0 - hold)), arc)
		if absf(tail - a) < 0.08:
			continue
		var width: float = minf(band[0] * grow * (1.0 - 0.6 * hold), r - 2.0)
		var key: String = SMEAR_FIRE[mini(i, SMEAR_FIRE.size() - 1)] if burning else band[2]
		bands.append([tail, width, Color(Sprites.PALETTE[key], band[3] * (1.0 - hold * hold))])
	if bands.is_empty():
		return {}
	var glint = null
	if hold <= 0.0:
		var h := SMEAR_HEAD / 2.0
		var mid := r - h - 0.5
		var inset := h * 1.5 / mid # the square's corners stay inside the arc's ends too
		glint = p.pos.round() + Vector2.from_angle(_on_arc(a, arc, inset)) * mid
	return { "centre": p.pos.round(), "reach": r, "head": a, "bands": bands, "glint": glint, "hold": hold, "steps": look.steps }


## The smear right now, widest band first: [polygon in field pixels, colour], the last the head's glint while the
## blade strikes. None where slash_lines() has none. tools/rules_test.gd holds every one inside world.in_swing(), and
## the pixels _slash() paints lie inside these.
func smear(w) -> Array:
	var s := smear_bands(w)
	if s.is_empty():
		return []
	var out := []
	for band in s.bands:
		var steps: int = s.steps
		var poly := PackedVector2Array()
		for j in steps + 1:
			poly.append(s.centre + Vector2.from_angle(lerpf(band[0], s.head, float(j) / steps)) * s.reach)
		for j in range(steps, -1, -1):
			var t := float(j) / steps
			poly.append(s.centre + Vector2.from_angle(lerpf(band[0], s.head, t)) * (s.reach - band[1] * lerpf(SMEAR_TAIL, 1.0, t)))
		out.append([poly, band[2]])
	if s.glint != null:
		var h := SMEAR_HEAD / 2.0
		var at: Vector2 = s.glint
		out.append([PackedVector2Array([at + Vector2(-h, -h), at + Vector2(h, -h), at + Vector2(h, h), at + Vector2(-h, h)]), Sprites.PALETTE["W"]])
	return out


## The blade's trail as whole pixels: the smear's bands (the widest's tail dithered out), the outermost trail line as
## a bright edge at the reach, the head's glint, and GLINTS sparkles left along the tail that wink out as it holds.
## A burning blade licks a flame at its tip and sheds flames along the trail.
func _slash(c: CanvasItem, w) -> void:
	var p = w.player
	if p.dead or p.carrying or _swingless(w):
		return
	var burning := _burning(w)
	var blade := _blade(w)
	if burning: # a flame licks the tip whenever the blade burns, swinging or not
		var sword := _sword_texture(w)
		var tip: Vector2 = blade[0] + Vector2.from_angle(blade[1]) * (sword.get_width() - _grip(w).x - 1.0) * _scale(w, sword, blade)
		var lick := Sprites.texture("flame_s_%s" % ("a" if (w.steps / FLAME_STEPS_FAST) % 2 == 0 else "b"))
		c.draw_texture(lick, (tip - Vector2(3.0, 5.0)).round())
	for px in thrust_streak(w): # the thrust: a streak along the stab, not a sweep's flash
		c.draw_rect(Rect2(px[0], Vector2.ONE), px[1])
	var s := smear_bands(w)
	var lines := slash_lines(w)
	if s.is_empty() or lines.is_empty():
		return
	var hold: float = s.hold
	var fade := Color(1.0, 1.0, 1.0, 1.0 - hold * hold)
	var bands: Array = s.bands.duplicate()
	var edge: Array = lines[0] # the outermost line: a crisp edge at the reach, a pixel wide (two with the wide swing)
	bands.append([edge[1], edge[4], Sprites.PALETTE[edge[3]] * fade])
	Pixels.sweep(c, s.centre, s.reach, s.head, bands, SMEAR_TAIL, SMEAR_DITHER)
	if s.glint != null:
		c.draw_rect(Rect2((s.glint - Vector2.ONE * SMEAR_HEAD / 2.0).round(), Vector2.ONE * SMEAR_HEAD), Sprites.PALETTE["W"])
	var tail: float = s.bands[0][0]
	for j in GLINTS:
		var share: float = (j + 0.5) / GLINTS
		if hold > share: # they wink out from the tail on as the swing holds
			continue
		var depth := 1.0 + float(_hash(p.swings, j) % 3)
		var spot: Vector2 = s.centre + Vector2.from_angle(lerpf(tail, s.head, share * 0.8)) * (s.reach - depth)
		c.draw_rect(Rect2(spot.round(), Vector2.ONE), Sprites.PALETTE["F" if burning else ("W" if (w.steps + j) % 2 == 0 else "a")])
	var arc := _arc(w)
	var a: float = _on_arc(blade[1], arc)
	var r: float = w.reach()
	var at: Vector2 = p.pos.round()
	if burning:
		for j in SWORD_FLAMES:
			var share := (j + 1.0) / (SWORD_FLAMES + 1.0)
			var spot: float = _on_arc(lerpf(a, arc[2], share * (1.0 - hold * 0.5)), arc)
			var flame := Sprites.texture("flame_s_%s" % ("a" if (w.steps / FLAME_STEPS_FAST + j) % 2 == 0 else "b"))
			var rise := Vector2(0.0, -FLAME_RISE * hold - j)
			c.draw_texture(flame, (at + Vector2.from_angle(spot) * (r - 3.0) + rise - Vector2(3.0, 5.0)).round(), fade)


## Adds one thing to _standing()'s list. The second field keeps the order things were added in among equal depths, so
## paint() can sort the list with Array.sort() (no callback per comparison) and never compares the textures.
func _put(list: Array, depth: float, sprite: String, at: Vector2, anchor: Vector2, flip := false, white := false, tint := Color.WHITE) -> void:
	list.append([depth, list.size(), Sprites.texture(sprite, flip, white), (at - anchor).round(), tint])


## Fills _picture, _frame, _mirror and _lit for the world as it is; again only once the world has moved on.
func _crowd(w) -> void:
	var key := [w.steps, w.time, w.night, w.enemies.size(), w.fuel, w.picks.size()]
	if key == _crowd_for:
		return
	_crowd_for = key
	var n: int = w.enemies.size()
	_picture.resize(n)
	_frame.resize(n)
	_mirror.resize(n)
	_lit.resize(n)
	var light: float = w.light_radius()
	for i in n:
		var e = w.enemies[i]
		var looks_as: String = Looks.DECOYS[e.kind] if e.decoy else e.kind
		var k := _kind(looks_as, e.tier)
		_picture[i] = k
		_frame[i] = Looks.frame_index(looks_as, w.steps, i)
		_mirror[i] = 1 if _turned(e, k.look) else 0
		_lit[i] = 1 if e.pos.distance_to(w.torch) <= light else 0 # w.in_light(e.pos)


## An enemy kind's pictures at a tier: each walking frame [as is, mirrored, white, mirrored white] in the tier's
## colours, where its feet are on each frame, its eyes for the dark on each frame [as is, mirrored] and their colour,
## its shadow and its glows (a tier has its kind's shape, so these are the same at every tier).
func _kind(kind: String, tier: int = 1) -> Dictionary:
	var key := Looks.thing(kind, tier)
	if _kinds.has(key):
		return _kinds[key]
	var look := Looks.enemy(kind)
	var k := { "look": look, "frames": [], "feet": [], "eyes": [], "eye_colour": Color.WHITE,
		"shadow": Sprites.texture(look.shadow),
		"glow": Sprites.texture(look.glow) if look.glow != "" else null,
		"dark_glow": Sprites.texture(look.dark_glow) if look.dark_glow != "" else null }
	for frame in Looks.FRAMES:
		var name: String = frame % kind
		var coloured := Sprites.tiered(name, tier)
		k.frames.append([Sprites.texture(coloured), Sprites.texture(coloured, true), Sprites.texture(name, false, true), Sprites.texture(name, true, true)])
		k.feet.append(Sprites.foot(name))
		if not look.in_dark.is_empty():
			k.eyes.append([Sprites.only(name, look.in_dark[0]), Sprites.only(name, look.in_dark[0], true)])
	if not look.in_dark.is_empty():
		k.eye_colour = Sprites.PALETTE[look.in_dark[1]]
	_kinds[key] = k
	return k


## The world's bogs, each painted at exactly its size (disc_image), made once for the bogs of the run.
func _bogs(c: CanvasItem, w) -> void:
	if w.bogs.is_empty():
		return
	var key := str(w.bogs)
	if key != _bogs_for:
		_bogs_for = key
		_bog_textures = []
		for b in w.bogs:
			var img := bog_image(b, look.get("bog", LOOKS.swamp.bog))
			_bog_textures.append([ImageTexture.create_from_image(img), ImageTexture.create_from_image(bog_rim(img)), Vector2(disc_rect(b).position)])
	for t in _bog_textures:
		c.draw_texture(t[0], t[2])


## The bogs' faint rims over the night (paint_overlay), so the mud can be seen coming in the dark.
func _bog_rims(c: CanvasItem, w) -> void:
	if w.bogs.is_empty() or _bogs_for != str(w.bogs):
		return
	for t in _bog_textures:
		c.draw_texture(t[1], t[2] + shake - cam, Color(1.0, 1.0, 1.0, BOG_RIM_ALPHA * (1.0 - daylight(w))))


## Poison puddles, each at exactly its size, fading out in its last PUDDLE_FADE seconds.
func _puddles(c: CanvasItem, w) -> void:
	if w.puddles.is_empty():
		if not _puddle_textures.is_empty():
			_puddle_textures = {}
		return
	for pd in w.puddles:
		var key := "%s/%s" % [pd.pos, pd.radius]
		if not _puddle_textures.has(key):
			_puddle_textures[key] = ImageTexture.create_from_image(disc_image(pd, PUDDLE))
		c.draw_texture(_puddle_textures[key], Vector2(disc_rect(pd).position), Color(1.0, 1.0, 1.0, clampf(pd.life / PUDDLE_FADE, 0.0, 1.0)))


## Bubbles rising off a poisoned keeper.
func _poisoned(c: CanvasItem, w) -> void:
	if w.player.poison_t <= 0.0 or w.player.dead:
		return
	for i in POISON_BUBBLES:
		var k := float((w.steps + i * POISON_RISE / POISON_BUBBLES) % POISON_RISE) / POISON_RISE
		var at: Vector2 = w.player.pos + Vector2((i - 1) * 3.0, -14.0 - 6.0 * k) + shake
		c.draw_rect(Rect2(at.round(), Vector2.ONE), Color(Sprites.PALETTE[POISON_BUBBLE], 1.0 - k))


## The swamp's drifting mist (FOG), none elsewhere.
func _fog(c: CanvasItem, w) -> void:
	if not w.R.has("light_mult"):
		return
	var t: float = w.steps * Config.STEP
	var mist := Color(FOG.colour, FOG.alpha)
	for puff in FOG.puffs:
		var x: float = fposmod(puff[0] + t * puff[3], VIEW.x + puff[2]) - puff[2] / 2.0
		var y: float = puff[1] + cam.y
		var middle: Array = FOG.layers[0]
		c.draw_rect(Rect2(Vector2(x - puff[2] * middle[0] / 2.0, y - middle[1] / 2.0).round(), Vector2(puff[2] * middle[0], middle[1]).round()), mist)
		var up: float = middle[1] / 2.0
		for layer in FOG.layers.slice(1): # narrower bars above and below the widest
			var wide: float = puff[2] * layer[0]
			c.draw_rect(Rect2(Vector2(x - wide / 2.0, y - up - layer[1]).round(), Vector2(wide, layer[1]).round()), mist)
			c.draw_rect(Rect2(Vector2(x - wide / 2.0, y + up).round(), Vector2(wide, layer[1]).round()), mist)
			up += layer[1]


## A round patch of the world (a bog's mud, a poison puddle: { pos, radius }) as a picture, and where its top-left
## goes on the field: exactly the pixels whose middles are within radius of pos are painted, the same test the
## simulation makes (World.in_bog, World.in_puddle), so what you see is what slows you. keys: the PALETTE keys it is
## painted in: rim (its last pixel and a half), edge (edge_width pixels in from there), fill (the middle), with specks
## of speck (that many in a hundred of the middle's pixels, by a hash of the pixel).
static func disc_rect(patch: Dictionary) -> Rect2i:
	var r: float = patch.radius
	var from := Vector2i(floori(patch.pos.x - r), floori(patch.pos.y - r))
	var to := Vector2i(ceili(patch.pos.x + r), ceili(patch.pos.y + r))
	return Rect2i(from, to - from)


## A bog as it is painted: the circle that slows (patch) with its edge dented in by hand (BOG_DENTS, by sixteenths
## of a turn, never out: what looks like mud is mud). From the outside in: a lip of mud, lit along the top of the
## bog and dark along the bottom (the light falls from the top, A8); the mud bank, speckled; where the water starts
## (BOG_SHORE further in, so the shore wanders) a line of shade under the top bank and a paler line along the bottom
## one with a glint here and there; the water with short ripples; two tufts of reed on its rim and a lily on the
## water (src/art/terrain_tiles.gd's TUFTS), placed by the bog's own position. Everything stays near the bog's
## colours: it is walked through.
static func bog_image(patch: Dictionary, keys: Dictionary) -> Image:
	var box := disc_rect(patch)
	var img := Image.create_empty(maxi(1, box.size.x), maxi(1, box.size.y), false, Image.FORMAT_RGBA8)
	var n := BOG_DENTS.size()
	for y in box.size.y:
		for x in box.size.x:
			var gx: int = box.position.x + x
			var gy: int = box.position.y + y
			var off: Vector2 = Vector2(gx, gy) + Vector2(0.5, 0.5) - patch.pos
			var d: float = off.length()
			var turn: float = fposmod(off.angle() / TAU, 1.0) * n
			var i := int(turn) % n
			var j := (i + 1) % n
			var outer: float = patch.radius - lerpf(BOG_DENTS[i], BOG_DENTS[j], turn - floorf(turn))
			if d >= outer:
				continue
			var shore: float = outer - 1.5 - keys.edge_width - lerpf(BOG_SHORE[i], BOG_SHORE[j], turn - floorf(turn))
			var h := _hash(gx, gy)
			var key: String = keys.fill
			if d > outer - 1.5:
				key = keys.rim if off.y < 0.0 else keys.edge
			elif d > shore:
				key = BOG_MUD_SPECK if h % 100 < BOG_MUD_SPECKS else keys.edge
			elif d > shore - 1.5:
				key = BOG_SHADE if off.y < -1.0 else (keys.speck if off.y < outer * 0.4 else (BOG_GLINT if h % 100 < BOG_GLINTS else keys.speck))
			elif gy % 3 == 0 and _hash(gx / 3, gy) % 100 < BOG_RIPPLES:
				key = keys.speck
			img.set_pixel(x, y, Sprites.PALETTE[key])
	var seed_ := _hash(int(patch.pos.x), int(patch.pos.y))
	var grows := [["tuft_a", TAU * (0.56 + 0.2 * ((seed_ % 16) / 16.0)), 0.74], ["tuft_b", TAU * (0.86 + 0.12 * ((seed_ / 16 % 16) / 16.0)), 0.76],
		["lily", TAU * ((seed_ / 256 % 16) / 16.0), 0.28]] # [what, the way from the middle, how far out as a share of the radius]
	for g in grows:
		var tuft: Image = TerrainPainter.Tiles.image(TerrainPainter.Tiles.TUFTS[g[0]])
		var at: Vector2 = patch.pos + Vector2.from_angle(g[1]) * patch.radius * g[2] - Vector2(box.position) - Vector2(tuft.get_size()) / 2.0
		img.blend_rect(tuft, Rect2i(Vector2i.ZERO, tuft.get_size()), Vector2i(at.round()).clamp(Vector2i.ZERO, box.size - tuft.get_size()))
	return img


## A bog's rim for the dark: the outermost pixels of its picture, in BOG_RIM's colour.
static func bog_rim(img: Image) -> Image:
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a < 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or img.get_pixelv(q).a < 0.5:
					out.set_pixel(x, y, Sprites.PALETTE[BOG_RIM.rim])
					break
	return out


static func disc_image(patch: Dictionary, keys: Dictionary) -> Image:
	var box := disc_rect(patch)
	var img := Image.create_empty(maxi(1, box.size.x), maxi(1, box.size.y), false, Image.FORMAT_RGBA8)
	for y in box.size.y:
		for x in box.size.x:
			var at := Vector2(box.position.x + x, box.position.y + y) + Vector2(0.5, 0.5)
			var d: float = at.distance_to(patch.pos)
			if d >= patch.radius:
				continue
			var key: String = keys.fill
			if d > patch.radius - 1.5:
				key = keys.rim
			elif d > patch.radius - 1.5 - keys.edge_width:
				key = keys.edge
			elif _hash(box.position.x + x, box.position.y + y) % 100 < keys.specks:
				key = keys.speck
			img.set_pixel(x, y, Sprites.PALETTE[key])
	return img


## Where the clearing's top-left is on the field.
static func clearing_at(torch: Vector2 = T.pos) -> Vector2:
	return (torch + CLEARING_DROP - Vector2(CLEARING) / 2.0).round()


## The ground's colour for each game pixel of the view, for src/art/ground.gdshader to draw its strokes in: a look's
## ground (LOOKS; the forest's is GROUND), with its clearing where paint() puts it.
static func ground_map(id := "forest", w = null) -> Image:
	var size: Vector2 = w.map_size if w != null else VIEW
	var img := Image.create_empty(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	img.fill(LOOKS[id].ground)
	if w != null:
		TerrainPainter.paint_ground(img, w) # the forest's grove, the heart's road
	for at in clearings(w) if w != null else [T.pos]:
		img.blend_rect(_clearing_image(LOOKS[id].dirt), Rect2i(Vector2i.ZERO, CLEARING), Vector2i(clearing_at(at)))
	return img


## The four strips just past the view, where the paper ground does not reach: the hedge goes on there, for a shake.
static func margin_strips(size: Vector2 = VIEW) -> Array:
	var m: float = Juice.MARGIN
	return [Rect2(-m, -m, size.x + 2.0 * m, m), Rect2(-m, size.y, size.x + 2.0 * m, m), Rect2(-m, 0.0, m, size.y), Rect2(size.x, 0.0, m, size.y)]


## Bare earth with a wobbly edge and a few specks, made from the dirt colours. The same picture every time.
static func _clearing_image(dirt: Array = [":", ";", ","]) -> Image: # the forest's dirt (LOOKS) unless told
	var img := Image.create_empty(CLEARING.x, CLEARING.y, false, Image.FORMAT_RGBA8)
	var mid := Vector2(CLEARING) / 2.0
	for y in CLEARING.y:
		for x in CLEARING.x:
			var d := (Vector2(x, y) + Vector2(0.5, 0.5) - mid) / mid
			var a := d.angle()
			var edge := 0.86 + 0.07 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 7.0 + 2.1)
			if d.length() > edge:
				continue
			var speck := _hash(x, y) % 100
			var colour: String = dirt[2]
			if d.length() > edge - 0.1:
				colour = dirt[1]
			elif speck < 5:
				colour = dirt[0]
			elif speck < 9:
				colour = dirt[1]
			img.set_pixel(x, y, Sprites.PALETTE[colour])
	return img


static func _hash(x: int, y: int) -> int:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)
