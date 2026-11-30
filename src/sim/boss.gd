## The night lord (Config.ENEMY_TYPES.night_lord, its patterns Config.REIGN): the heart's last boss. Enemy.step hands
## it here every step. It comes in, walks to the torch and swallows it (Realm.swallow), roars, and from then on
## walks toward the keeper between patterns and draws the next from its phase's pool. Every pattern is marked on
## the ground for its warn seconds before it lands, and the marks are the very shapes that hurt (slam_hits,
## sweep_hits, band_hits: src/art/boss_painter.gd draws them, the bot steps out of them). Below each share of its
## hp in REIGN.phases a new phase begins with a roar. After a charge, and whenever a brazier is lit
## (Realm.feed_brazier), it stands staggered and blows do FINALE.stagger_mult. Its body hurts nothing to touch (its
## row is harmless) except while it charges: only what it marks hurts.
## e.move: "intro", "roar", "" (walking), "slam", "sweep", "slam_sweep", "charge_warn", "charge", "stagger",
## "summon", "drain" (the wave gathering), "wave" (it rolls out), "snuff". e.act is the pattern drawn last.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Realm := preload("res://src/sim/realm.gd")
const R := Config.REIGN
const F := Config.FINALE


static func step(e, w) -> void:
	e.flash = maxf(0.0, e.flash - Config.STEP)
	var p = w.player
	e.vel = Vector2.ZERO
	match e.move:
		"intro":
			var to: Vector2 = Config.TORCH.pos - e.pos
			if to.length() <= Config.TORCH.reach + e.T.radius:
				Realm.swallow(w)
				_roar(e, w, F.intro.roar, false)
			else:
				e.vel = to.normalized() * F.intro.speed
		"roar", "stagger":
			e.move_t -= Config.STEP
			if e.move_t <= 0.0:
				_rest(e)
		"":
			var to: Vector2 = p.pos - e.pos
			if to.length() > e.T.radius + Config.PLAYER.radius + R.keep:
				e.vel = to.normalized() * e.T.speed
			e.move_t -= Config.STEP
			if e.move_t <= 0.0 and not p.dead:
				if e.phase_n < R.phases.size() and float(e.hp) / e.full_hp < R.phases[e.phase_n]:
					e.phase_n += 1
					_roar(e, w, R.roar.time, true)
				else:
					_begin(e, w, _draw(e, w))
		"slam", "sweep", "slam_sweep", "summon", "snuff":
			e.move_t -= Config.STEP
			if e.move_t <= 0.0:
				_land(e, w)
		"charge_warn":
			e.move_t -= Config.STEP
			if e.move_t <= 0.0:
				e.move = "charge"
		"charge":
			var go: float = R.charge.speed * Config.STEP
			var left: float = e.pos.distance_to(e.move_to)
			if left <= go:
				e.pos = e.move_to
				if e.act == "charge_slam":
					_mark_slam(e, w, e.pos, R.slam.warn[e.phase_n])
				else:
					stagger(e, w, R.charge.stagger)
			else:
				e.vel = e.aim * R.charge.speed
			if e.touches(p): # only its marks hurt: its body only while it charges along its band
				p.hurt(e.pos)
		"drain":
			e.move_t -= Config.STEP
			if e.move_t <= 0.0:
				e.move = "wave"
				e.wave_r = 0.0
		"wave":
			var d: float = p.pos.distance_to(e.pos)
			var was: float = e.wave_r
			e.wave_r += R.drain.speed * Config.STEP
			if was < d and e.wave_r >= d and not Realm.in_ring(w, p.pos):
				w.lantern = maxf(0.0, w.lantern - R.drain.lantern)
				for b in w.braziers:
					if b.lit > 0.0:
						Realm.dim_brazier(w, b, R.drain.dim)
				w.events.append({ "kind": "drained", "pos": p.pos })
			if e.wave_r > Config.VIEW.length():
				_rest(e)
	e.pos = (e.pos + e.vel * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)


## Stand staggered for t seconds: what it was doing is dropped. Not while it comes in or roars.
static func stagger(e, w, t: float) -> void:
	if e.dead or e.move in ["intro", "roar"]:
		return
	e.move = "stagger"
	e.move_t = t
	e.marks = []
	w.events.append({ "kind": "staggered", "pos": e.pos, "enemy": e.kind })


static func _rest(e) -> void:
	e.move = ""
	e.move_t = R.rest[e.phase_n]
	e.marks = []


## It roars for t: with shove, what is near is thrown back and it summons its phase's adds.
static func _roar(e, w, t: float, shove: bool) -> void:
	e.move = "roar"
	e.move_t = t
	e.marks = []
	w.events.append({ "kind": "boss", "enemy": e.kind, "pos": e.pos })
	if shove:
		w.events.append({ "kind": "wave", "pos": e.pos, "radius": R.roar.reach, "ring": "smoke" })
		if e.pos.distance_to(w.player.pos) < R.roar.reach and not w.player.dead:
			w.player.vel = (w.player.pos - e.pos).normalized() * Config.PLAYER.hurt_knock * R.roar.push
			w.player.hurt_t = Config.PLAYER.hurt_time
		_summon(e, w)


## The next pattern: one roll over its phase's pool, not the one just done, nor a snuff with no brazier lit.
static func _draw(e, w) -> String:
	var lit: bool = w.braziers.any(func(b): return b.lit > 0.0)
	var pool: Array = R.pools[e.phase_n].filter(func(id): return id != e.act and (id != "snuff" or lit))
	return pool[w.rng.index(pool.size())]


static func _begin(e, w, act: String) -> void:
	e.act = act
	var p = w.player
	var at: Vector2 = p.pos
	e.aim = (p.pos - e.pos).normalized() if p.pos != e.pos else Vector2.DOWN
	match act:
		"slam":
			_mark_slam(e, w, p.pos, R.slam.warn[e.phase_n])
		"sweep", "slam_sweep":
			e.move = act
			e.move_t = R.sweep.warn[e.phase_n]
			e.marks = _slam_spots(e, w, p.pos) if act == "slam_sweep" else []
		"charge", "charge_slam":
			e.move = "charge_warn"
			e.move_t = R.charge.warn[e.phase_n]
			e.move_to = (e.pos + (p.pos - e.pos).limit_length(R.charge.dist)).clamp(Config.FIELD.position, Config.FIELD.end)
			at = e.move_to
		"summon":
			e.move = "summon"
			e.move_t = R.summon.warn
		"drain":
			e.move = "drain"
			e.move_t = R.drain.warn
			e.wave_r = 0.0
		"snuff":
			e.move = "snuff"
			e.move_t = R.snuff.warn
			e.target = _brazier_to_snuff(e, w)
			at = w.braziers[e.target].pos
	w.events.append({ "kind": "warn", "pos": e.pos, "at": at, "enemy": e.kind })


## Its slam marked: circles round at (the first on it), landing after warn.
static func _mark_slam(e, w, at: Vector2, warn: float) -> void:
	e.move = "slam"
	e.move_t = warn
	e.marks = _slam_spots(e, w, at)


static func _slam_spots(e, w, at: Vector2) -> Array:
	var out := [at.clamp(Config.FIELD.position, Config.FIELD.end)]
	var n: int = R.slam.count[e.phase_n]
	var turn: float = w.rng.next() * TAU
	for i in n - 1:
		out.append((at + Vector2.from_angle(turn + TAU * i / (n - 1)) * R.slam.spread).clamp(Config.FIELD.position, Config.FIELD.end))
	return out


## The lit brazier nearest it.
static func _brazier_to_snuff(e, w) -> int:
	var best := 0
	for i in w.braziers.size():
		if w.braziers[i].lit > 0.0 and (w.braziers[best].lit <= 0.0 or e.pos.distance_to(w.braziers[i].pos) < e.pos.distance_to(w.braziers[best].pos)):
			best = i
	return best


## What was marked lands.
static func _land(e, w) -> void:
	var p = w.player
	match e.move:
		"slam", "slam_sweep":
			for m in e.marks:
				w.events.append({ "kind": "landed", "pos": m, "enemy": e.kind, "shock": R.slam.radius })
			if slam_hits(e, p.pos) or (e.move == "slam_sweep" and sweep_hits(e, p.pos)):
				p.hurt(e.pos)
		"sweep":
			w.events.append({ "kind": "wave", "pos": e.pos, "radius": R.sweep.radius, "ring": "dust" })
			if sweep_hits(e, p.pos):
				p.hurt(e.pos)
		"summon":
			_summon(e, w)
		"snuff":
			if e.target >= 0 and e.target < w.braziers.size():
				Realm.dim_brazier(w, w.braziers[e.target], 1.0)
	_rest(e)


## Its adds, round it: its phase's count of REIGN.summon's kinds, one roll each.
static func _summon(e, w) -> void:
	var kinds: Array = R.summon.kinds
	var n: int = R.summon.count[e.phase_n]
	for i in n:
		var at: Vector2 = e.pos + Vector2.from_angle(TAU * i / n) * (e.T.radius + Config.ENEMY.summon_gap)
		w.born.append(e.get_script().new(kinds[w.rng.index(kinds.size())], at.clamp(Config.FIELD.position, Config.FIELD.end)))


## Whether a keeper at p is in one of the slam's marked circles (its body touching it).
static func slam_hits(e, p: Vector2) -> bool:
	for m in e.marks:
		if p.distance_to(m) < R.slam.radius + Config.PLAYER.radius:
			return true
	return false


## Whether a keeper at p is in the marked sweep: within its radius (its body touching it), inside the sector.
static func sweep_hits(e, p: Vector2) -> bool:
	var to: Vector2 = p - e.pos
	var d := to.length()
	if d < e.T.radius + Config.PLAYER.radius:
		return true
	if d >= R.sweep.radius + Config.PLAYER.radius:
		return false
	return absf(to.angle_to(e.aim)) <= R.sweep.half + asin(minf(1.0, Config.PLAYER.radius / d))


## How far each side of a charge's line it hurts: its body and the keeper's touch.
static func band_half(e) -> float:
	return e.T.radius + Config.PLAYER.radius


## Whether a keeper at p is in the marked band of a charge lined up or under way.
static func band_hits(e, p: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(p, e.pos, e.move_to).distance_to(p) < band_half(e)


## Whether a keeper at p stands in any of this lord's marks now.
static func marked(e, p: Vector2) -> bool:
	match e.move:
		"slam":
			return slam_hits(e, p)
		"sweep":
			return sweep_hits(e, p)
		"slam_sweep":
			return slam_hits(e, p) or sweep_hits(e, p)
		"charge_warn", "charge":
			return band_hits(e, p)
	return false


## The share of its hp it is at, for the bar.
static func share(e) -> float:
	return clampf(float(e.hp) / e.full_hp, 0.0, 1.0)
