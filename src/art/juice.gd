## How hard the last step hit: a short hold of the whole game when the keeper's own blow lands, on a kill or when
## the keeper is hurt (hit-stop), a slowed moment after a boss falls, a small shake of the field for a boss's fall
## and the slime king's landing only (no blow moves the view: the keeper's body and weapon carry a blow,
## src/art/motion.gd), the run of kills told as a combo, the red edge of danger and the white of a boss's fall, and
## which sounds to play (src/audio/sfx.gd) and how high. It reads world.events, and the keeper's health, swing and
## upgrades, which no event tells.
## View only (D4): it reads the world and never writes to it. main.gd asks gate() every physics frame whether to step
## the world, and does not step it while it is held, the way it waits for the demo bot to read an offer: the world
## never knows, so a held step is the same step a moment later, with the same input (what was pressed while it was
## held is kept for it, D6), and the replay, the bot's runs and the balance tool (which never run main.gd) are
## untouched. Nothing catches up after a hold: the run is that many frames longer in real time, never two steps in
## one frame, so a phone that already runs late is not made to run later. Its own seeded generator keeps D1.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Effects := preload("res://src/art/effects.gd")
const ENDS := ["dead", "out"] # the world's phases that end a run badly (World._end_or_offer)

## Frames the game holds still after a thing happens. The largest wins; they do not add up.
const STOP := { "kill": 3, "hurt": 5, "boss": 6, "boss_kill": 7, "landed": 4 }
## Frames it holds when the keeper's own blow first lands in a swing (once a swing, however many it strikes): the
## sword's quick cut (0.03 s), the axe's heavy chop (0.07 s), an ember bursting (the mage's, once a cast).
const STOP_HIT := { "knight": 2, "woodcutter": 4, "mage": 2 }
## The sword combo's finisher (Config.COMBO heavy) holds longer than the axe's chop: the end of the combo is felt.
const STOP_FINISHER := 5
## And its swish is pitched down, a heavier blade through the air; the thrust's (Config.COMBO turn 0) up, a quick
## stab: each blow of the combo sounds its own.
const FINISHER_PITCH := 0.75
const THRUST_PITCH := 1.25
## Frames between two kill holds. Only the keeper's own blows hold the game (a kill while the swing is under way):
## on a late night the ember ring, the sparks and the thorns kill several times a second, and holding for each of
## those froze the game three frames in every eighteen, which read as stutter, not as a hit.
const KILL_STOP_APART := 40
## What the holds of blows and kills may take: at most MOST frames in hand, BUDGET[1] more each second (60 frames).
## A crowd struck blow on blow so never stutters: over any second the blows hold the game at most MOST + refill
## frames, and the long run at most refill. The holds of big events (STOP's hurt, boss, boss_kill, landed) are not
## cut, but spend from it too, so blows right after them do not stack on.
const BUDGET := { "most": 6.0, "refill": 6.0 }
## After a boss's hold, the game runs at half speed for this many frames (a step every other frame): a moment to see
## it fall. The effects run on steps, so they slow with it.
const SLOW := { "boss_kill": 36 }
## How far the field shakes (pixels, at its start) and for how long (frames). Whole pixels only, at 480x270. Only a
## boss falling and the slime king coming down shake it, and a little: players found the field wobbling on every chop
## too much, and later the view's kick on every blow and cast and the shake on three kills at once still too much.
## The weight of a blow is in the hit-stop, the keeper's own body (src/art/motion.gd), the struck enemy's flash and
## squash, and the sparks; three kills at once throw a ring of light instead (src/art/effects.gd's crush). Each kind
## shakes again only after SHAKE_APART frames. tools/checks.gd (J1) holds every row to SHAKE_KINDS, SHAKE_MOST pixels
## and SHAKE_LONGEST frames.
const SHAKE := { "boss_kill": [2.0, 18], "landed": [1.0, 12] }
const SHAKE_APART := { "boss_kill": 60, "landed": 90 }
const SHAKE_KINDS := ["boss_kill", "landed"] # the only things that may shake the field: none comes every few seconds
const SHAKE_MOST := 2.0
const SHAKE_LONGEST := 20
## The run of kills: one after another, each within COMBO_STEPS simulation steps (1.2 s) of the last. Shown from
## COMBO_SHOWN kills on (src/ui.gd); each kill of the run sounds COMBO_PITCH higher than the last, at most
## COMBO_PITCH_MOST steps up.
const COMBO_STEPS := 72
const COMBO_SHOWN := 3
const COMBO_PITCH := 0.03
const COMBO_PITCH_MOST := 8
const COMBO_SOUNDS := ["kill", "squelch"]
## The red edge of the screen: it pulses while the keeper has LOW_HP hp or fewer (PULSE: [least, most alpha,
## frames per beat]), and flashes for HURT_FLASH frames (from HURT_MOST) when they are hurt.
const LOW_HP := 20
const PULSE := [0.18, 0.42, 66]
const HURT_FLASH := 24
const HURT_MOST := 0.6 # how solid the hurt's red edge is as it strikes
## Frames the white of a boss's fall takes to fade.
const WHITEOUT := 14
## Which sound a keeper's swing starts with, by who keeps the torch. The mage's is its "cast" event, one for the fan.
const SWING := { "knight": "swing", "woodcutter": "axe" }
## Which sound a blow makes while the keeper's swing is under way (its own blow); any other hit (the torch's sparks,
## the rings, the thorns) is the plain "hit".
const BLOW := { "knight": "slash", "woodcutter": "chop", "mage": "hit" }
## Enemies whose death is a squelch rather than a puff.
const SLIMY := ["slime", "big_slime", "slime_king", "poison_slime", "leech"]
## What each event sounds like when it is the same for everything (the others are worked out in step()).
const EVENT_SOUNDS := {
	"fed": "fed", "boss": "boss", "dawn": "dawn", "won": "victory", "landed": "landed", "boss_coming": "coming",
	"pack_coming": "coming", "burned": "sizzle", "spat": "spit", "splat": "splat", "beat": "drum", "cast": "cast",
	"burst": "burst", "faded": "fizzle", "passed": "fizzle", "healed": "heal", "revived": "heal", "took": "pick", "blink": "dash", "threw": "dash",
	# the ruins' and the heart's (src/sim/foes.gd, realm.gd, boss.gd): an arrow loosed, a shield taking a blow, a
	# brazier lit, the night lord staggered, swallowing the torch and giving it back, its drain reaching the keeper
	"loosed": "swing", "blocked": "hit", "kindled": "fed", "staggered": "landed", "swallowed": "boss", "relit": "fed",
	"drained": "sizzle",
}
const SHAKE_EVERY := 2 # frames between new shake offsets: every frame is a buzz, this is a jolt
const MARGIN := 4.0 # painter.gd paints the edge this far past the view, so a shake never shows the void

var rng
var hold := 0 # frames left to hold the world still
var slow := 0 # frames left of the slowed moment
var budget: float = BUDGET.most # frames of blow and kill holds there are to spend
var since_kill_stop := KILL_STOP_APART
var shake_size := 0.0
var shake_left := 0
var shake_frames := 1
var since_shake := {} # SHAKE kind -> frames since it last shook
var offset := Vector2.ZERO # where the field is drawn, against the HUD which stays put: the shake
var sounds: Array = [] # what the last step sounded like, each once: names of src/audio/sfx.gd's SOUNDS
var pitches := {} # sound -> how high it plays for the last step, for those that are not at 1 (COMBO_SOUNDS, the finisher's swish)
var stings: Array = [] # the music's sting for the last step, if any (src/audio/music.gd's STINGS): a dawn's, or the win's in its place
var combo := 0 # kills in the run going on (0 once it has ended)
var combo_left := 0 # steps left for the next kill to carry it on
var combo_grew := false # the last step added to it
var hurt_flash := 0 # frames left of the hurt's red edge
var whiteout := 0 # frames left of a boss's fall's white
var danger := 0.0 # how solid the red edge is this frame, 0 to 1 (painter.gd draws it)
var frames := 0 # physics frames seen, for the pulse
var last_hp := 0
var low_hp := false # the keeper is down to LOW_HP, at night
var swinging := false
var swing_stopped := false # this swing's blow has already held the game
var last_held := 0 # logs in hand
var last_dash := 0.0
var last_phase := ""
var last_offers := 0 # how many of tonight's offers have come (World.picks_done)
var last_low := false
var last_charging := 0 # enemies running a charge
var last_poison := 0.0
var last_puddles := 0
var _kept := {} # what was pressed while the world was held, for the step that comes next


func _init(seed_value: int) -> void:
	rng = SimRng.new(seed_value)
	for kind in SHAKE:
		since_shake[kind] = SHAKE_APART[kind]


## Take the world as it is as the starting point, without answering anything (after --skip, or at the start).
## low: whether the torch is low enough to warn about (Painter.fuel_low, which main.gd asks: Painter reads this file).
func seen(w, low := false) -> void:
	last_hp = w.player.hp
	swinging = w.player.attack_t >= 0.0
	last_held = w.player.held
	last_dash = w.player.dash_t
	last_phase = w.phase
	last_offers = w.picks_done
	last_low = low
	last_charging = _charging(w)
	last_poison = w.player.poison_t
	last_puddles = w.puddles.size()
	low_hp = w.phase == "night" and not w.player.dead and w.player.hp <= LOW_HP


## Call every physics frame instead of stepping the world straight away: the presses to step it with (what was kept
## from held frames, and these), or null while it is held (they are kept). Runs frame() either way.
func gate(pressed: Dictionary):
	var held := hold > 0
	if not held and slow > 0:
		slow -= 1
		held = slow % 2 == 1
	frame()
	if held:
		_kept.merge(pressed)
		return null
	var out := _kept
	out.merge(pressed)
	_kept = {}
	return out


## Call once after each world.step(). low: as for seen().
func step(w, low := false) -> void:
	sounds = []
	stings = []
	pitches = {}
	combo_grew = false
	var p = w.player
	var stop := 0
	var budgeted := 0 # of stop, what blows and kills ask for (BUDGET)
	var heavy: bool = p.attack_t >= 0.0 and w.combo_blow().heavy # the combo's finisher under way
	var hit_stop: int = STOP_FINISHER if heavy else STOP_HIT.get(w.character, 0)
	if p.attack_t >= 0.0 and not swinging:
		swing_stopped = false
		if SWING.has(w.character):
			_sound(SWING[w.character])
			if heavy:
				pitches[SWING[w.character]] = FINISHER_PITCH
			elif w.stats.attack == "swing" and w.combo_blow().turn == 0:
				pitches[SWING[w.character]] = THRUST_PITCH
	if p.hp < last_hp:
		_sound("hurt")
		stop = maxi(stop, STOP.hurt)
		hurt_flash = HURT_FLASH
	if p.poison_t > 0.0 and last_poison <= 0.0:
		_sound("poison")
	if w.puddles.size() > last_puddles:
		_sound("puddle")
	if p.held > last_held:
		_sound("log")
	if p.dash_t > 0.0 and last_dash <= 0.0:
		_sound("dash")
	if low and not last_low and w.phase == "night":
		_sound("low")
	if w.phase == "pick" and last_phase != "pick":
		_sound("deal")
	if w.picks_done > last_offers:
		_sound("midnight") # the night's own offer comes at its middle (Config.NIGHT.picks_at); dusk's comes with the dawn
	if ENDS.has(w.phase) and not ENDS.has(last_phase):
		_sound("over")
	if w.phase == "clear" and last_phase != "clear":
		_sound("journey")
	var charging := _charging(w)
	if charging > last_charging:
		_sound("rush")
	var burst: bool = w.events.any(func(ev): return ev.kind == "burst")
	combo_left -= 1
	if combo_left < 0: # COMBO_STEPS steps went by with no kill: the run is over
		combo = 0
	for ev in w.events:
		if EVENT_SOUNDS.has(ev.kind):
			_sound(EVENT_SOUNDS[ev.kind])
		match ev.kind:
			"burst":
				if not swing_stopped and STOP_HIT.has(w.character):
					budgeted = maxi(budgeted, STOP_HIT[w.character])
					swing_stopped = true
			"hit":
				_sound(BLOW.get(w.character, "hit") if p.attack_t >= 0.0 else "hit")
				if not swing_stopped and ev.has("dir") and Effects.blow(w, ev):
					budgeted = maxi(budgeted, hit_stop)
					swing_stopped = true
			"kill":
				_sound("squelch" if SLIMY.has(ev.enemy) else "kill")
				combo += 1
				combo_left = COMBO_STEPS
				combo_grew = true
				var mine: bool = burst or (ev.has("dir") and Effects.blow(w, ev))
				if mine:
					if not swing_stopped:
						budgeted = maxi(budgeted, hit_stop)
						swing_stopped = true
				if Config.ENEMY_TYPES[ev.enemy].get("boss", false):
					stop = maxi(stop, STOP.boss_kill)
					slow = SLOW.boss_kill
					whiteout = WHITEOUT
					_shake("boss_kill")
				elif since_kill_stop >= KILL_STOP_APART and p.attack_t >= 0.0:
					budgeted = maxi(budgeted, STOP.kill)
					since_kill_stop = 0
			"boss":
				stop = maxi(stop, STOP.boss)
			"dawn":
				stings = ["dawn"]
			"won": # told right after its dawn
				stings = ["win"]
			"warn": # a boss is about to strike, or a boar paws the ground before its charge
				var paws: bool = Config.ENEMY_TYPES[ev.enemy].has("charge")
				_sound("windup" if paws else "warn")
			"landed":
				stop = maxi(stop, STOP.landed)
				_shake("landed")
	if combo >= 2:
		var up := COMBO_PITCH * mini(combo - 1, COMBO_PITCH_MOST)
		for name in COMBO_SOUNDS:
			if sounds.has(name):
				pitches[name] = 1.0 + up
	budgeted = mini(budgeted, int(budget))
	if stop > 0 or budgeted > 0:
		hold = maxi(hold, maxi(stop, budgeted))
		budget = maxf(0.0, budget - maxi(stop, budgeted))
	swinging = p.attack_t >= 0.0
	seen(w, low)


## Call once every physics frame, held or not (gate() does): the shake and the red edge run on while the world holds
## still.
func frame() -> void:
	frames += 1
	hold = maxi(0, hold - 1)
	since_kill_stop += 1
	budget = minf(BUDGET.most, budget + BUDGET.refill / 60.0)
	for kind in since_shake:
		since_shake[kind] += 1
	hurt_flash = maxi(0, hurt_flash - 1)
	whiteout = maxi(0, whiteout - 1)
	var beat := 0.0
	if low_hp:
		beat = lerpf(PULSE[0], PULSE[1], 0.5 - 0.5 * cos(TAU * frames / PULSE[2]))
	var hurt := float(hurt_flash) / HURT_FLASH
	danger = maxf(beat, HURT_MOST * hurt * hurt)
	if shake_left <= 0:
		offset = Vector2.ZERO
		return
	if shake_left % SHAKE_EVERY == 0:
		var a := roundf(shake_size * shake_left / shake_frames)
		offset = Vector2(roundf(rng.range_f(-a, a)), roundf(rng.range_f(-a, a)))
	shake_left -= 1
	if shake_left <= 0:
		offset = Vector2.ZERO


## How solid the white of a boss's fall is this frame, 0 to 1.
func white() -> float:
	var k := float(whiteout) / WHITEOUT
	return k * k


static func _charging(w) -> int:
	return w.enemies.reduce(func(n, e): return n + (1 if e.move == "charge" else 0), 0)


func _sound(name: String) -> void:
	if not sounds.has(name):
		sounds.append(name)


func _shake(kind: String) -> void:
	if since_shake[kind] < SHAKE_APART[kind]:
		return
	since_shake[kind] = 0
	var s: Array = SHAKE[kind]
	if s[0] * s[1] >= shake_size * shake_left: # a bigger shake takes over; a smaller one does not cut it short
		shake_size = s[0]
		shake_left = s[1]
		shake_frames = s[1]
