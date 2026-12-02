## A simple deterministic player for the replay test, balance runs and `--bot` demo runs: fights what is close, otherwise hauls logs.
## It plays every character (Config.CHARACTERS): a swinger stands off and swings as soon as its last swing is done (as
## a person mashing the key does, so each keeper is measured at its own pace: docs/DECISIONS.md); a chopper stands off
## as a swinger does, but never so close that the foe is
## short of its round, and chops only when the blow would strike (World.foe_in_reach); a shooter keeps its distance and
## shoots; one that can carry several logs picks up more on the way when the torch can wait.
## It reads the world and returns the InputFrame a player would produce; it never changes the world.
extends RefCounted

const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Boss := preload("res://src/sim/boss.gd")
const Realm := preload("res://src/sim/realm.gd")
const Climb := preload("res://src/sim/climb.gd")

const FIGHT_RANGE := 26.0
const DEADZONE := 2.0
const KEEP := 2.0 # how far outside a foe's touch the bot stands while it fights it
const CHOP_INSIDE := 2.0 # a chopper stands at least this far inside the near edge of its round from the foe's body
const DASH_FROM := 60.0 # with the dash upgrade, the bot dashes toward a goal at least this far away
const THROW_FROM := 30.0 # the woodcutter throws a log on the fire from further than this (nearer, it walks the rest)
const THROW_AIM := 0.6 # and only if the throw's line passes this share of the torch's reach from its middle
const HUNGRY := 40 # the bot goes for a berry at this hp or less (two Config.HEART); above it, hauling logs matters more
const CLEAR_OF := 6.0 # how far past a marked landing's shock, or a charge's lane, the bot steps to be out of it
const SHOOT_FROM := 70.0 # a shooter fights what comes this close
const KITE := 46.0 # and backs off to keep it this far away
const KITE_HOME := 0.6 # backing off leans this much toward the torch, so it does not back into a corner
const SHOOT_DROP := 22.0 # a shooter carrying logs drops them to fight only what comes this close
const SHOOT_HUNGRY := 0.75 # below this share of a full tank, with logs about, it does not stop to fight: it shoots on its way to the wood
const STACK_NEAR := 60.0 # one that can carry more goes for another log this close, on its way to the torch
const STACK_FUEL := 0.45 # while the torch holds at least this share of a full tank

const ESCAPE := [12.0, 22.0, 34.0, 48.0, 64.0, 84.0] # how far the bot looks for ground out of the night lord's marks
const ESCAPE_TURNS := 16 # directions it looks in
const MARK_LOOK := 10.0 # pixels ahead on its way it looks for a lord's mark it would walk into
const ARROW_SOON := 0.9 # seconds ahead an arrow on its way counts
const SIDESTEP := 14.0 # pixels aside from an arrow's line
const FLANK := 1.9 # radians off a shieldman's shield the bot circles to
const LOG_WANT := 0.6 # in the dark, below this much lantern (or with a brazier out or dimmed) it fetches a log
const WALL_CLEAR := 2.0 # pixels past its body off a wall the bot aims for, so a way round the wall's square corner gets there

var pick := 1 # which offer slot this bot always takes


func _init(pick_slot: int = 1) -> void:
	pick = pick_slot


func frame(w) -> InputFrame:
	var f := InputFrame.new()
	if w.phase == "pick":
		f.pressed["pick_%d" % mini(pick, w.offer.size())] = true # the last few offers have fewer slots than its usual one
		return f
	if w.phase != "night":
		return f
	var p = w.player
	var goal: Vector2 = Climb.heading(w, p.pos) if w.travel else w.torch # on the climb at dawn: up the road
	var real: Array = w.enemies.filter(func(e): return not e.decoy) # a decoy hurts nothing: leave it be
	var foe = _nearest(p.pos, real)
	var smotherer = _nearest(p.pos, real.filter(func(e): return e.at_torch))
	var landing = _landing(w, p.pos)
	var lane = _lane(w, p.pos)
	var rush: bool = real.any(func(e): return e.T.has("lunge") and e.move in ["warn", "lunge"])
	var shooter: bool = w.stats.attack == "shoot"
	var chopper: bool = w.stats.attack == "chop"
	var lord = _lord(w)
	var arrow = _arrow(w, p.pos)
	var flank = foe if foe != null and not p.carrying and foe.pattern == "shield" and not foe.move in ["bash", "open"] and p.pos.distance_to(foe.pos) < FIGHT_RANGE else null
	if lord != null and Boss.marked(lord, p.pos):
		goal = _escape(w, p.pos, lord) # the night lord's mark is under it: the nearest ground out of every mark
	elif lord != null and lord.move in ["drain", "wave"] and w.braziers.any(func(b): return b.lit > 0.0):
		goal = _safe_ring(w, p.pos) # its drain wave gathers: into a lit brazier's ring
	elif arrow != null:
		var across: Vector2 = arrow.dir.orthogonal()
		if across.dot(p.pos - arrow.pos) < 0.0:
			across = -across
		goal = p.pos + across * SIDESTEP # an arrow on its way: aside from its line
	elif w.clung > 0 and not p.carrying:
		goal = p.pos
		f.pressed["attack"] = true # a leech on it: cut it off
	elif lord != null and w.dark and p.carrying:
		goal = _brazier_for(w, p.pos) # a log in the dark: to a brazier
	elif lord != null and w.dark and not p.carrying and lord.move != "stagger" and not w.logs.is_empty() and _wants_log(w):
		goal = _nearest_point(p.pos, w.logs)
	elif lord != null and lord.move != "intro" and (foe == lord or lord.move == "stagger" or p.pos.distance_to(lord.pos) < lord.T.radius + FIGHT_RANGE * 2.0):
		goal = _at_lord(w, p, lord, f)
	elif flank != null:
		var side: Vector2 = flank.guard.rotated(FLANK)
		if side.dot(p.pos - flank.pos) < flank.guard.rotated(-FLANK).dot(p.pos - flank.pos):
			side = flank.guard.rotated(-FLANK)
		goal = flank.pos + side * (flank.T.radius + Config.PLAYER.radius + KEEP)
		if p.attack_t < 0.0 and not shooter:
			f.pressed["attack"] = true
	elif landing != null:
		# a leap is marked on it: step out of the shock sideways to the leap, on the torch's side (not into a fence)
		var side: Vector2 = (landing.move_to - landing.pos).normalized().orthogonal()
		if side == Vector2.ZERO:
			side = Vector2.DOWN
		if side.dot(w.torch - landing.move_to) < 0.0:
			side = -side
		var out: Vector2 = p.pos - landing.move_to
		if out.length() < 1.0:
			out = side
		goal = landing.move_to + out.normalized() * (landing.hop().shock + Config.PLAYER.radius + CLEAR_OF)
	elif lane != null:
		# a charge is lined up at it: step out of the lane sideways, on the side it already leans to (the torch's
		# side when it stands right on the line)
		var on: Vector2 = lane.pos + lane.aim * maxf(0.0, (p.pos - lane.pos).dot(lane.aim))
		var out: Vector2 = p.pos - on
		if out.length() < 1.0:
			out = lane.aim.orthogonal()
			if out.dot(w.torch - p.pos) < 0.0:
				out = -out
		goal = on + out.normalized() * (_lane_width(lane) + CLEAR_OF)
	elif shooter and foe != null and not _hungry_fire(w) and p.pos.distance_to(foe.pos) < (SHOOT_DROP if p.carrying else SHOOT_FROM):
		goal = _kite(w, p, foe, f)
	elif foe != null and p.pos.distance_to(foe.pos) < FIGHT_RANGE and foe.T.get("dark_proof", false) and not w.in_light(foe.pos):
		pass # blows pass through it out here: walk back to the torch (the goal already) and fight it in the light
	elif not shooter and foe != null and p.pos.distance_to(foe.pos) < FIGHT_RANGE:
		var away: Vector2 = (p.pos - foe.pos).normalized()
		var off: float = foe.T.radius + Config.PLAYER.radius + KEEP # stand off instead of walking into it
		if chopper: # not so close that the foe is short of the round the axe comes down on (a long haft's)
			off = maxf(off, w.chop_ahead() - w.chop_radius() - foe.T.radius + CHOP_INSIDE)
		goal = foe.pos + away * off
		if p.carrying:
			f.pressed["attack"] = true # put the log down: the same press swings
		elif p.attack_t < 0.0: # the last swing is done (a quicker one with swift)
			if not chopper or w.foe_in_reach(p.pos): # a chop only where it would strike (World.foe_in_reach)
				f.pressed["attack"] = true
	elif smotherer != null and shooter and not p.carrying:
		goal = _kite(w, p, smotherer, f) # shoot it off the torch from a step away
	elif smotherer != null:
		goal = smotherer.pos # something is on the torch: that comes before logs and berries
	elif rush:
		pass # the shade lord is about to rush the torch, where it can be cut: be there (the goal already)
	elif not p.carrying and p.hp <= HUNGRY and not w.berries.is_empty():
		goal = _nearest_point(p.pos, w.berries)
	elif p.held < w.carry() and not w.logs.is_empty() and (not p.carrying or _stack_more(w, p)):
		goal = _nearest_point(p.pos, w.logs)
		if goal == p.dropped: # still standing on the log it put down: step off, then come back for it
			var off := Vector2(Config.PLAYER.grab * 2.0, 0.0)
			if not w.walls.is_empty() and goal != w.torch: # toward the torch, where no wall is in the way
				off = (w.torch - goal).normalized() * Config.PLAYER.grab * 2.0
			goal += off
	elif not p.carrying and foe != null:
		goal = foe.pos
	if shooter and not p.carrying and foe != null and p.pos.distance_to(foe.pos) < SHOOT_FROM:
		f.pressed["attack"] = true # a shooter shoots on its way, whatever it is doing (never while carrying: that drops the logs)
	if lord != null and not Boss.marked(lord, p.pos) and Boss.marked(lord, p.pos + (goal - p.pos).limit_length(MARK_LOOK)):
		goal = p.pos # out of the lord's marks: wait there until they land instead of walking back into them
	if not w.walls.is_empty(): # what blocks the way: round it, to where its body can stand (a log dropped by a wall is in reach from there)
		goal = w.detour(p.pos, w.push_out(goal, Config.PLAYER.radius + WALL_CLEAR), Config.PLAYER.radius, true)
	var d: Vector2 = goal - p.pos
	var clear: bool = foe == null or p.pos.distance_to(foe.pos) > FIGHT_RANGE * 2.0
	var throws: bool = p.P.get("move", "dash") == "throw"
	if w.dash_every() > 0.0 and clear and d.length() > DASH_FROM and not throws:
		f.pressed["dash"] = true # a long way to go and nothing close: dash (it waits for the dash to be ready)
	if d.x > DEADZONE: f.held["right"] = true
	if d.x < -DEADZONE: f.held["left"] = true
	if d.y > DEADZONE: f.held["down"] = true
	if d.y < -DEADZONE: f.held["up"] = true
	if throws and w.dash_every() > 0.0 and p.carrying and goal == w.torch and not w.dark:
		var way := Vector2(float(f.held.has("right")) - float(f.held.has("left")), float(f.held.has("down")) - float(f.held.has("up"))).normalized()
		var to: Vector2 = w.torch - p.pos
		var miss: float = Geometry2D.get_closest_point_to_segment(w.torch, p.pos, p.pos + way * Config.THROW.range).distance_to(w.torch)
		if to.length() > THROW_FROM and to.length() < Config.THROW.range and miss < Config.TORCH.reach * THROW_AIM:
			f.pressed["dash"] = true # a log on its way to the torch, the torch in range and in line: throw it on
	return f


## A shooter's fight with foe: shoot at it (World.aim turns the shot to the nearest), dropping what it carries first,
## and keep KITE away, backing off toward the torch. Returns where to go.
static func _kite(w, p, foe, f: InputFrame) -> Vector2:
	var away: Vector2 = p.pos - foe.pos
	var d := away.length()
	f.pressed["attack"] = true # pressed while a shot is under way, it does nothing
	if d >= KITE:
		if d > w.bolt_range(): # out of its embers' reach: closer first, or it would stand and shoot at nothing
			return foe.pos
		return p.pos if not p.carrying else w.torch
	var home: Vector2 = (w.torch - p.pos).normalized() * KITE_HOME
	return p.pos + ((away / maxf(d, 0.01)) + home).normalized() * (KITE - d + CLEAR_OF)


## Whether the torch wants wood more than a shooter wants to stand and shoot: low, with logs on the ground.
static func _hungry_fire(w) -> bool:
	return not w.logs.is_empty() and w.fuel < SHOOT_HUNGRY * w.max_fuel()


## Whether one already carrying a log should pick up another (a nearby one, while the torch can wait).
static func _stack_more(w, p) -> bool:
	return p.pos.distance_to(_nearest_point(p.pos, w.logs)) < STACK_NEAR and w.fuel >= STACK_FUEL * w.max_fuel()


## A boss's marked landing (a leap's or a hop's) whose shock would reach the bot where it stands, or null.
static func _landing(w, at: Vector2):
	for e in w.enemies:
		if e.T.has("leap") and e.move in ["warn", "air"] and at.distance_to(e.move_to) < e.hop().shock + Config.PLAYER.radius + CLEAR_OF:
			return e
	return null


## A charger lined up at the bot or charging, whose lane (its body's width along the rest of its line) the bot stands
## in, or null.
static func _lane(w, at: Vector2):
	for e in w.enemies:
		if not (e.T.has("charge") and e.move in ["warn", "charge"]):
			continue
		var along: float = (at - e.pos).dot(e.aim)
		if along < -e.T.radius or along > e.pos.distance_to(e.move_to) + e.T.radius:
			continue
		if absf((at - e.pos).dot(e.aim.orthogonal())) < _lane_width(e):
			return e
	return null


static func _lane_width(e) -> float:
	return e.lane_half() + 2.0


static func _nearest(from: Vector2, enemies: Array):
	var best = null
	for e in enemies:
		if best == null or from.distance_to(e.pos) < from.distance_to(best.pos):
			best = e
	return best


static func _nearest_point(from: Vector2, points: Array) -> Vector2:
	var best: Vector2 = points[0]
	for q in points:
		if from.distance_to(q) < from.distance_to(best):
			best = q
	return best



## The night lord on the field, or null.
static func _lord(w):
	for e in w.enemies:
		if e.pattern == "reign" and not e.dead:
			return e
	return null


## The nearest ground, on the field and off the rubble, that none of the lord's marks covers (with CLEAR_OF to
## spare), looking out ESCAPE far in ESCAPE_TURNS ways; where it stands when there is none.
static func _escape(w, at: Vector2, lord) -> Vector2:
	for r in ESCAPE:
		var best = null
		for i in ESCAPE_TURNS:
			var d := Vector2.from_angle(TAU * i / ESCAPE_TURNS)
			var q: Vector2 = at + d * r
			if not w.field.has_point(q) or Boss.marked(lord, q) or Boss.marked(lord, q + d * CLEAR_OF):
				continue
			if best == null or q.distance_to(lord.pos) > best.distance_to(lord.pos):
				best = q
		if best != null:
			return best
	return at


## An arrow on its way that would touch the bot within ARROW_SOON seconds where it stands, or null.
static func _arrow(w, at: Vector2):
	for a in w.arrows:
		var rel: Vector2 = at - a.pos
		var along: float = rel.dot(a.dir)
		if along > 0.0 and along < a.speed * ARROW_SOON and absf(rel.dot(a.dir.orthogonal())) < a.radius + Config.PLAYER.radius + CLEAR_OF:
			return a
	return null


## The middle of the lit brazier ring nearest it (where it stands when none is lit).
static func _safe_ring(w, at: Vector2) -> Vector2:
	var best = null
	for b in w.braziers:
		if b.lit > 0.0 and (best == null or at.distance_to(b.pos) < at.distance_to(best)):
			best = b.pos
	return best if best != null else at


## Where to take a log in the dark: the nearest unlit brazier, else the dimmest.
static func _brazier_for(w, at: Vector2) -> Vector2:
	var best = null
	for b in w.braziers:
		if best == null or b.lit < best.lit or (b.lit == best.lit and at.distance_to(b.pos) < at.distance_to(best.pos)):
			best = b
	return best.pos if best != null else at


## Whether, in the dark, a log is worth fetching now: a brazier out or dimmed, or the lantern low.
static func _wants_log(w) -> bool:
	return w.lantern < LOG_WANT or w.braziers.any(func(b): return b.lit < 1.0)


## Fighting the lord: stand just off its body (on its far side from nothing in particular: where the bot already is)
## and strike when it is in reach; a shooter keeps its distance and shoots.
static func _at_lord(w, p, lord, f: InputFrame) -> Vector2:
	var away: Vector2 = (p.pos - lord.pos).normalized() if p.pos != lord.pos else Vector2.DOWN
	if w.stats.attack == "shoot":
		f.pressed["attack"] = not p.carrying
		return lord.pos + away * maxf(KITE, lord.T.radius + KITE * 0.5)
	if p.pos.distance_to(lord.pos) < lord.T.radius + w.attack_range():
		if p.carrying:
			f.pressed["attack"] = true
		elif p.attack_t < 0.0:
			f.pressed["attack"] = true
	return lord.pos + away * (lord.T.radius + Config.PLAYER.radius + KEEP)
