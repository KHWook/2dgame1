## The player, seen from above: walks in 8 directions with the keys (any of Config.STICK_DIRECTIONS with the touch
## stick), attacks in the facing direction (a swing, or an ember it shoots: its character's attack), carries logs (as
## many as its character can). With the dash upgrade it can dash (the mage blinks instead, the woodcutter throws a log); with the spin upgrade every few swings go all the
## way round (or, for a shooter, every few shots are a fan). A sword chains its swings into a combo (Config.COMBO):
## a cut, a long thrust, a wide turning sweep that steps into the blow. Its numbers are Config.PLAYER with its character's
## stats over them (World.stats), handed in when it is made.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Realm := preload("res://src/sim/realm.gd")
const Foes := preload("res://src/sim/foes.gd")
const Gear := preload("res://src/sim/gear.gd")

var P: Dictionary # its numbers: Config.PLAYER with its character's stats merged over
var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN
var hp: int
var invuln := 0.0
var invuln_for: float # how long a hit keeps it from the next one tonight (World.keeper_invuln())
var hurt_t := 0.0
var dead := false
var attack_t := -1.0 # time into the swing, or -1 when not swinging
var struck: Array = [] # the enemies this swing has hit: each is hit once per swing
var carrying := false # holding at least one log
var held := 0 # how many logs it holds, at most World.carry()
var swings := 0 # swings started so far, for the spin upgrade
var spin := false # this swing goes all the way round
var blow := 0 # which of Config.COMBO's blows the swing under way (or the last) is
var link_t := 0.0 # time left after a swing ends in which the next carries the combo on
var queued := false # attack was pressed late in the swing under way: the next blow starts as soon as it ends
var chained := false # the swing under way started straight from such a kept press (the painter's blade flows on)
var dash_t := 0.0 # time left in a dash, or 0
var dash_wait := 0.0 # time until the next dash is ready
var dash_dir := Vector2.DOWN
var dashed: Array = [] # the enemies this dash has hurt (World._trample): each once a dash
var dropped = null # where the log you just put down lies, until you step off it; null otherwise
var poison_t := 0.0 # time it stays poisoned (Config.POISON): it walks slower meanwhile
var wards := 0 # hits still to be turned aside tonight (the knight's camp ward): it does not lose hp to them
var log_guards := 0 # hits tonight that a log it carries can still take instead of its hp (the woodcutter's camp log guard)
var last_stands := 0 # felling hits it can still stand tonight (the gear's glass charm, its special)


func _init(stats: Dictionary = Config.PLAYER) -> void:
	P = stats
	pos = P.start
	hp = P.hp
	invuln_for = P.invuln
	wards = P.get("ward", 0)
	log_guards = P.get("log_guard", 0)
	last_stands = P.get("last_stand", 0)


func step(world, inp) -> void:
	invuln = maxf(0.0, invuln - Config.STEP)
	dash_wait = maxf(0.0, dash_wait - Config.STEP)
	poison_t = maxf(0.0, poison_t - Config.STEP)
	link_t = maxf(0.0, link_t - Config.STEP)
	if dead:
		vel = Vector2.ZERO
	elif dash_t > 0.0:
		dash_t -= Config.STEP
		vel = dash_dir * P.dash_speed
		if dash_t <= 0.0:
			Gear.dash_ended(world, self)
	elif hurt_t > 0.0:
		hurt_t -= Config.STEP
	else:
		var dir := Vector2(
			(1.0 if inp.is_held("right") else 0.0) - (1.0 if inp.is_held("left") else 0.0),
			(1.0 if inp.is_held("down") else 0.0) - (1.0 if inp.is_held("up") else 0.0)).normalized()
		if inp.stick >= 0: # the touch stick, at full speed whichever way it points
			dir = Vector2.from_angle(TAU * inp.stick / Config.STICK_DIRECTIONS)
		var slow: bool = carrying and not world.mod("carry_full", false) and not Gear.carries_free(world, self)
		var lit: float = world.mod("lit_speed_mult", 1.0) if world.in_light(pos) else 1.0 # the bright fire upgrade
		var haste: float = world.mod("haste", 1.0) if world.time < world.haste_until else 1.0
		vel = dir * (carry_speed() if slow else P.speed) * lit * haste * Gear.walk(world, self)
		if poison_t > 0.0 and not P.get("poison_proof", false):
			vel *= Config.POISON.slow
		if not world.bogs.is_empty() and not P.get("mud_proof", false): # a region's mud (not in the gear's bog boots)
			vel *= world.ground_speed(pos)
		if world.clung > 0: # leeches clinging (src/sim/foes.gd)
			vel *= Foes.cling_slow(world)
		if dir != Vector2.ZERO and attack_t < 0.0:
			face = dir
		var every: float = world.dash_every()
		var move: String = P.get("move", "dash")
		if inp.is_pressed("dash") and every > 0.0 and dash_wait <= 0.0 and (move != "throw" or held > 0):
			dash_dir = dir if dir != Vector2.ZERO else face
			dash_wait = every
			if move == "blink": # the mage: gone, and standing blink pixels on at once
				_blink(world)
			elif move == "throw": # the woodcutter: one log it holds flies (Config.THROW)
				held -= 1
				carrying = held > 0
				world.throw_log(pos, dash_dir)
			else:
				dash_t = P.dash_time
				dashed = []
				vel = dash_dir * P.dash_speed
		# swift's last level attacks by itself: ready, holding nothing, an enemy in reach (Config auto_attack)
		var auto: bool = attack_t < 0.0 and not carrying and world.mod("auto_attack", false) and world.foe_in_reach(pos)
		var press: bool = inp.is_pressed("attack")
		if press or auto:
			if carrying: # every log held goes down where it stands, and the same press attacks
				for i in held:
					world.drop_log(pos)
				held = 0
				carrying = false
				dropped = pos
		if press and attack_t >= 0.0 and P.attack == "swing" and attack_t >= world.stat("attack_time") - Config.COMBO.buffer:
			queued = true # pressed late in the swing: kept for the next blow of the combo
		if attack_t < 0.0 and (press or auto or queued):
			chained = queued
			queued = false
			var combo: bool = P.attack == "swing" and link_t > 0.0
			blow = (blow + 1) % Config.COMBO.blows.size() if combo else 0
			attack_t = 0.0
			struck = []
			face = world.aim(pos, face)
			swings += 1
			var spin_every: int = world.mod("spin_every", P.get("spin_every", 0)) # the upgrade, or the gear's
			spin = spin_every > 0 and swings % spin_every == 0
	if attack_t >= 0.0:
		var was := attack_t
		attack_t += Config.STEP
		var hit_at: float = world.stat("attack_hit_at") # its attack's times as the upgrades have them (swift)
		var lunge: float = world.combo_blow().step
		if lunge > 0.0 and was < hit_at and not dead and hurt_t <= 0.0: # stepping into the blow as it winds up
			var to: Vector2 = pos + face * lunge * (minf(attack_t, hit_at) - was) / hit_at
			if world.clear_of_foes(to, P.radius + Config.COMBO.clear):
				pos = to
		if was < hit_at and attack_t >= hit_at and world.combo_blow().heavy: # the finisher lands: the ground shakes round it
			world.tremor(pos)
		if P.attack == "shoot":
			if was < hit_at and attack_t >= hit_at:
				world.shoot(self)
		elif attack_t >= hit_at and attack_t <= world.stat("attack_hit_until"):
			world.melee(self)
		if attack_t >= world.stat("attack_time"):
			attack_t = -1.0
			spin = false
			link_t = Config.COMBO.link
	pos = (pos + vel * Config.STEP).clamp(world.field.position, world.field.end)
	if not world.walls.is_empty(): # what blocks the way (src/sim/terrain.gd): it cannot be walked through
		pos = Realm.push_out(world.walls, pos, P.radius) # every wall: the keeper may walk anywhere on the map


## The blink: it stands P.blink pixels on along dash_dir, on the field and out of every wall, unhurt for a moment.
func _blink(world) -> void:
	var from := pos
	pos = (pos + dash_dir * P.blink).clamp(world.field.position, world.field.end)
	if not world.walls.is_empty():
		pos = Realm.push_out(world.walls, pos, P.radius)
	invuln = maxf(invuln, P.blink_invuln)
	world.blinked(from, pos)


## How fast it walks carrying what it holds: carry_speed with one log, carry_slow less for each more.
func carry_speed() -> float:
	return P.carry_speed - P.carry_slow * maxi(0, held - 1)


## Takes one more log into its arms. False when they are full: they hold most logs (World.carry()).
func take_log(most: int) -> bool:
	if held >= most:
		return false
	held += 1
	carrying = true
	return true


## Gives up one log (to a thief). False when it holds none.
func lose_log() -> bool:
	if held <= 0:
		return false
	held -= 1
	carrying = held > 0
	return true


## Take a hit from something at from_pos: it costs hurt_hp (and the glass charm's hurt_more). Returns false while
## invulnerable, dashing or dead. It knocks you back and stuns you for a moment, but a swing already under way still lands.
func hurt(from_pos: Vector2) -> bool:
	if invuln > 0.0 or dash_t > 0.0 or dead:
		return false
	if wards > 0: # turned aside: no hp lost, no knockback, but the time unhurt after a hit all the same
		wards -= 1
		invuln = invuln_for
		return false
	if log_guards > 0 and held > 0: # a log it carries takes the hit: it is lost, and the time unhurt follows as after a hit
		log_guards -= 1
		lose_log()
		invuln = invuln_for
		return false
	var cost: int = P.hurt_hp + P.get("hurt_more", 0) # the glass charm: a hit costs more
	if last_stands > 0 and hp <= cost: # the glass charm's special: a hit that would fell it, once a night
		last_stands -= 1
		invuln = invuln_for
		return false
	hp -= cost
	invuln = invuln_for
	queued = false # a hit breaks the combo: the next swing starts it over
	link_t = 0.0
	if not P.get("steady", false): # the iron mail's special: no knockback, no stagger
		hurt_t = P.hurt_time
		vel = (pos - from_pos).normalized() * P.hurt_knock # a swing under way goes on: the blow you started still lands
	if hp <= 0:
		dead = true
	return true
