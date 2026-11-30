## The ruins' and the heart's enemies, what each does differently (Config.ENEMY_TYPES): kept out of enemy.gd, which
## asks here by its row's pattern. Static functions over an enemy and the world; pure data (S1).
## archer (bow): it keeps between near and far of the keeper, backing off flee times as fast when the keeper comes
## nearer (so it must be cornered against a wall or the edge, or dashed at), and every every seconds there it draws
## for warn seconds along a line fixed at the keeper, or at the torch while the keeper is further than torch_from, and
## looses an arrow (World.arrows) that flies speed pixels a second for reach: it hurts the keeper it touches, knocks
## fuel out of the torch it reaches, breaks on a wall and under a blow.
## shieldman (shield): it hurts only with its bash (its row is harmless to touch). Its shield faces where it turns to, turn radians a second toward the keeper at most, so the
## keeper can circle round it. A blow that comes from within its front, where the cosine to the shield's facing is
## above arc, is blocked ("blocked" event); an ember burns past the wooden shield (World._damage's fire). Every every seconds with the keeper within range it
## braces for warn seconds, then bashes dist pixels along its line at speed, and stands open for open seconds after:
## its shield is down and blows land from any side.
## gargoyle (statue): a stone that walks to the torch only while the keeper is not looking at it: within range of the
## keeper and where the cosine between the keeper's facing and the way to it is above look, it stands still as stone.
## leech (cling): it flies at the keeper and clings to it; each one clinging makes the keeper walk slow times as fast
## (least at the slowest, however many), and after bite seconds it bites (a hurt) and drops off. It hurts nothing by
## touching, and a blow kills it as it clings (it is pressed against the keeper, World.in_swing).
extends RefCounted

const Config := preload("res://src/sim/config.gd")


## Where an archer heads: away from a keeper nearer than near, toward one further than far, nowhere between.
static func bow_goal(e, w) -> Vector2:
	var p = w.player
	var away: Vector2 = e.pos - p.pos
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	if away.length() < e.T.bow.near:
		var back: Vector2 = e.pos + away.normalized() * Config.FIELD.size.x
		return back.clamp(Config.FIELD.position, Config.FIELD.end)
	return p.pos


## Whether an archer stands where it is: on the field, the keeper between near and far, or it is drawing.
static func bow_holds(e, w) -> bool:
	var d: float = e.pos.distance_to(w.player.pos)
	return Config.FIELD.has_point(e.pos) and d >= e.T.bow.near and d <= e.T.bow.far


## Whether it is backing off (it does so flee times as fast).
static func bow_flees(e, w) -> bool:
	return e.pos.distance_to(w.player.pos) < e.T.bow.near


## The archer's draw and shot.
static func bow(e, w) -> void:
	var B: Dictionary = e.T.bow
	var p = w.player
	if e.move == "":
		e.move_t = maxf(0.0, e.move_t - Config.STEP)
		if e.move_t <= 0.0 and not p.dead and Config.FIELD.has_point(e.pos) and e.pos.distance_to(p.pos) <= B.far:
			e.move = "warn"
			e.move_t = B.warn
			var at: Vector2 = p.pos
			if not w.dark and w.fuel > 0.0 and e.pos.distance_to(p.pos) > B.torch_from:
				at = Config.TORCH.pos
			e.aim = (at - e.pos).normalized() if at != e.pos else Vector2.RIGHT
			e.move_to = e.pos + e.aim * B.reach
			w.events.append({ "kind": "warn", "pos": e.pos, "at": e.move_to, "enemy": e.kind })
	elif e.move == "warn":
		e.move_t -= Config.STEP
		e.move_to = e.pos + e.aim * B.reach
		if e.move_t <= 0.0:
			e.move = ""
			e.move_t = B.every
			w.arrows.append({ "pos": e.pos, "dir": e.aim, "left": B.reach, "radius": B.radius, "speed": B.speed, "fuel": B.fuel })
			w.events.append({ "kind": "loosed", "pos": e.pos, "enemy": e.kind })


## The shieldman: its shield turns toward the keeper, and now and then it bashes.
static func shield(e, w) -> void:
	var S: Dictionary = e.T.shield
	var p = w.player
	if e.guard == Vector2.ZERO:
		e.guard = (p.pos - e.pos).normalized() if p.pos != e.pos else Vector2.DOWN
	if e.move in ["", "warn"]:
		var want: Vector2 = (p.pos - e.pos).normalized() if p.pos != e.pos else e.guard
		var turn: float = clampf(e.guard.angle_to(want), -S.turn * Config.STEP, S.turn * Config.STEP)
		e.guard = e.guard.rotated(turn)
	match e.move:
		"":
			e.move_t = maxf(0.0, e.move_t - Config.STEP)
			if e.move_t <= 0.0 and not p.dead and e.pos.distance_to(p.pos) <= S.range:
				e.move = "warn"
				e.move_t = S.warn
				w.events.append({ "kind": "warn", "pos": e.pos, "at": e.pos + e.guard * S.dist, "enemy": e.kind })
		"warn":
			e.move_t -= Config.STEP
			e.aim = e.guard
			e.move_to = e.pos + e.aim * S.dist
			if e.move_t <= 0.0:
				e.move = "bash"
				e.move_t = S.dist / S.speed
		"bash": # only its bash hurts: pressing against its shield does not
			e.move_t -= Config.STEP
			if e.touches(p):
				p.hurt(e.pos)
			if e.move_t <= 0.0:
				e.move = "open"
				e.move_t = S.open
		"open":
			e.move_t -= Config.STEP
			if e.move_t <= 0.0:
				e.move = ""
				e.move_t = S.every


## Whether a shieldman's shield takes a blow struck from from: it is up (not bashing or open) and from is in front.
static func blocks(e, from: Vector2) -> bool:
	if e.move in ["bash", "open"] or from == e.pos:
		return false
	return e.guard.dot((from - e.pos).normalized()) > e.T.shield.arc


## Whether a gargoyle stands as stone: the keeper is within range and looking its way.
static func watched(e, w) -> bool:
	var p = w.player
	var to: Vector2 = e.pos - p.pos
	if p.dead or to.length() > e.T.statue.range or to == Vector2.ZERO:
		return false
	return p.face.dot(to.normalized()) > e.T.statue.look


## A leech that touches the keeper clings to it; one clinging bites when its time is up, and drops off.
static func leech(e, w) -> void:
	var p = w.player
	if not e.clinging:
		if not p.dead and e.pos.distance_to(p.pos) < e.T.radius + Config.PLAYER.radius:
			e.clinging = true
			e.cling_at = e.pos - p.pos
			e.move_t = e.T.cling.bite
			w.clung += 1
		return
	e.pos = p.pos + e.cling_at
	e.move_t -= Config.STEP
	if e.move_t <= 0.0 or p.dead:
		p.hurt(e.pos)
		unclings(e, w)
		e.gone = true
		w.events.append({ "kind": "faded", "pos": e.pos, "enemy": e.kind })


## A leech is off the keeper (bitten, or killed as it clung).
static func unclings(e, w) -> void:
	if e.clinging:
		e.clinging = false
		w.clung = maxi(0, w.clung - 1)


## What the leeches clinging make of the keeper's speed.
static func cling_slow(w) -> float:
	var C: Dictionary = Config.ENEMY_TYPES.leech.cling
	return maxf(C.least, pow(C.slow, w.clung))
