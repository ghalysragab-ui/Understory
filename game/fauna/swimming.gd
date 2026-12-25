extends RefCounted
## Short-range steering for barbs, clawed frogs and softshells. A shoal has
## no fixed slots. Local neighbours influence a heading, never a transform.
const H := preload("res://fauna/habitats.gd")
const Country := preload("res://forest/country.gd")
var bearing := Vector3.ZERO
var reconsider := 0.
var stratum := .33
var feeding := 0.
var probing := 0.


func _margin(a) -> float:
	return .009 + .57 * H.HEIGHT[a.kind] * a.size


func fits(a, p: Vector3) -> bool:
	var pad := _margin(a)
	return maxf(absf(p.x), absf(p.z)) < Country.LIMIT and p.y < -pad and p.y > a._floor(p).y + pad


func place(a, at: Vector3, member: int) -> Vector3:
	# Vertical niches from mid-current to bottom. Keep a full body submerged.
	if a.kind in H.FISH:
		stratum = [.42, .26, .61, .49][a.kind - H.EPULU]
	else:
		stratum = .64 if a.kind == H.SOFTSHELL else .77
	stratum += .06 * sin(a._phase)
	var pad := _margin(a)
	for i in 28:
		var radius := (.18 if member == 0 else .59) + .085 * i
		var p: Vector3 = at + Vector3.FORWARD.rotated(Vector3.UP, a._phase + 2.4 * i) * radius
		var bed: float = a._floor(p).y
		if bed > -2.4 * pad:
			continue
		p.y = lerpf(-pad, bed + pad, stratum)
		if a.staged:
			p.y = maxf(-pad * 1.4 - .055, p.y)
		if not fits(a, p) or a._blocked(p):
			continue
		var clear := true
		for other in a.group:
			if other.position.distance_squared_to(p) < .086:
				clear = false
				break
		if clear:
			return p
	return Vector3.INF


func supply(a, p: Vector3) -> float:
	var bed: float = a._floor(p).y
	if bed > -2. * _margin(a):
		return 0.
	var local := .5 + .25 * cos(p.x * 1.75 + p.z * .89) + .25 * sin(p.z * 1.73 - .88 * p.x)
	var height := p.y / bed
	return local * (1. - absf(height - stratum))


func _school(a) -> Vector3:
	var pull := Vector3.ZERO
	var repel := Vector3.ZERO
	var align := Vector3.ZERO
	var count := 0
	for fish in a.group:
		if fish == a or fish.dead:
			continue
		var d: Vector3 = fish.position - a.position
		var gap := d.length()
		if gap > 4.:
			continue
		if gap < .53:
			repel -= d.normalized() * (1. - gap / .53)
		pull += d
		align -= fish.basis.z
		count += 1
	if count == 0:
		return Vector3.ZERO
	return 3.4 * repel + .66 * align / count + .74 * pull / count


func _steer(a):
	var line: Vector3 = -a.basis.z
	if a.state == a.FLEE:
		line = a._threat.direction_to(a.position) * 3.1
	elif a._avoidance(a.position) > .18:
		line += a.home.direction_to(a.position) * .23
	elif a.position.distance_to(a.home) > 8.:
		line += 1.35 * a.position.direction_to(a.home)
	if a.kind in H.FISH:
		line += _school(a)
	line.y = 0.
	if line.length_squared() < .01:
		line = -a.basis.z
	line = line.normalized()
	var best := -INF
	var aim := Vector3.ZERO
	var run: float = .4 + .43 * a.speed
	var pad := _margin(a)
	for offset in [0., -.57, .57, -1.34, 1.34, PI]:
		var forward := line.rotated(Vector3.UP, offset)
		var p: Vector3 = a.position + forward * run
		var bed: float = a._floor(p).y
		if bed > -2.5 * pad or maxf(absf(p.x), absf(p.z)) >= Country.LIMIT:
			continue
		var score: float = forward.dot(line) + a._rng.randf_range(-.3, .3)
		if a.state == a.FLEE:
			score += .46 * minf(1., -bed)
		else:
			score += a._hunger * supply(a, p) - 2. * a._avoidance(p)
		if score > best:
			best = score
			aim = forward
	bearing = aim
	reconsider = .18 if a.state == a.FLEE else a._rng.randf_range(.31, .64)


func advance(a, dt: float):
	if a._wait <= 0.:
		match a.state:
			a.WATCH:
				a.state = a.FLEE
				a._wait = a._escape_time()
				reconsider = 0.
			a.FLEE:
				a._rest()
			a.SHELTER:
				a.state = a.RECHECK
				a._wait = H.RECHECK[a.kind]
			a.RECHECK:
				a.state = a.RETURNING
				a._wait = 1.45
			a.RETURNING, a.FORAGE:
				a._rest()
				a._wait *= .43 if a.kind in H.FISH else 1.
			a.REST:
				a.state = a.FORAGE
				a._wait = a._rng.randf_range(1.4, 4.6)
				reconsider = 0.
	if a.state not in [a.FLEE, a.FORAGE, a.RETURNING]:
		a.speed = 0.
		return
	reconsider -= dt
	if reconsider <= 0.:
		_steer(a)
	if bearing.is_zero_approx():
		a.speed = 0.
		return
	a.rotation.y = rotate_toward(a.rotation.y, a._heading(bearing), H.TURN[a.kind] * dt)
	var pace: float = H.BURST[a.kind] if a.state == a.FLEE else H.PACE[a.kind]
	if a.state != a.FLEE:
		pace *= .62 + .44 * H.activity(a.kind, a.forest.clock.hour)
	a.speed = move_toward(a.speed, pace * a.natural_size, dt * H.ACCEL[a.kind])
	var length: float = dt * a.speed
	var steps := maxi(1, ceili(length / .14))
	for i in steps:
		var p: Vector3 = a.position - a.basis.z * (length / steps)
		var bed: float = a._floor(p).y
		var depth := .79 if a.state == a.FLEE else stratum + .05 * sin(a._age * 1.8)
		p.y = move_toward(p.y, lerpf(-_margin(a), bed + _margin(a), depth), .46 * length / steps)
		if not fits(a, p) or a._blocked(p, a.position):
			a.speed = 0.
			reconsider = 0.
			break
		a.position = p
	a._target = a.position + bearing
	a._phase += TAU * dt * a.speed / H.STRIDE[a.kind]


func graze(a, dt: float) -> bool:
	if a.state != a.REST or a.alarm > .04 or a._hunger < .24:
		feeding = 0.
		a.mind.meal = ""
		a.mind.feeding_time = 0.
		return false
	if feeding <= 0.:
		if a._age < probing or a._supply < .35:
			return false
		probing = a._age + 7.
		a.mind.meal = "small aquatic prey" if a.kind not in H.FISH else "drifting invertebrates"
		feeding = .89
		a.feeding_started.emit()
	a.mind.feeding_time += dt
	feeding -= dt
	if feeding <= 0.:
		a.mind.feeding_time = 0.
		a.mind.meal = ""
	return true
