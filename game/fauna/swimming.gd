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
var exhausted := Vector3.INF
var recover_at := -1.
var snag := Vector3.ZERO
var snag_until := -1.

enum { SUBMERGED, ASCENDING, BREATH, DESCENDING }
var air_leg := SUBMERGED
var surface_at := INF
var linger_until := 0.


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
		# Stagger the first trips to the surface without changing spawn rolls.
		surface_at = a._age + (16. if a.kind == H.SOFTSHELL else 6.) + 2. * a._phase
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
	return _patch(a, p, a._floor(p).y)


func _patch(a, p: Vector3, bed: float) -> float:
	if bed > -2. * _margin(a):
		return 0.
	var local := .5 + .25 * cos(p.x * 1.75 + p.z * .89) + .25 * sin(p.z * 1.73 - .88 * p.x)
	if a._age < recover_at:
		local *= smoothstep(.12, .72, p.distance_to(exhausted))
	var height := clampf(p.y / bed, 0., 1.)
	return local * (1. - absf(height - stratum))


func _school(a) -> Vector3:
	var pull := Vector3.ZERO
	var repel := Vector3.ZERO
	var align := Vector3.ZERO
	var feeding_pull := Vector3.ZERO
	var count := 0
	for fish in a.group:
		if fish == a or fish.dead or not fish.visible:
			continue
		var d: Vector3 = fish.position - a.position
		var gap := d.length()
		if gap > 4.:
			continue
		if gap < .53:
			repel -= d.normalized() * (1. - gap / .53)
		# Fish close to a feeding neighbour can turn towards the patch.
		# Keep separate at the bite itself. A shoal under attack instead
		# opens out in a fan, so a frightened school can split at a bank.
		if (
			.58 < gap and gap < 2.2 and a.state == a.FORAGE and a._hunger > .49
			and fish._feeding > .35 and a.mind._attention(a, fish.position)
		):
			feeding_pull += d.normalized()
		pull += d
		align -= fish.basis.z
		count += 1
	if count == 0:
		return Vector3.ZERO
	if a.state == a.FLEE:
		return 4.5 * repel + .53 * align / count + .24 * pull / count
	return 3.4 * repel + .66 * align / count + .74 * pull / count + feeding_pull.limit_length(1.12)


func _steer(a):
	var line: Vector3 = -a.basis.z
	if a.state == a.FLEE:
		var away: Vector3 = a.position - a._threat
		away.y = 0.
		line = away.normalized() * 3.1
		if a.kind in H.FISH:
			line = line.rotated(Vector3.UP, .36 * sin(float(a.life.individual % 127)))
	elif a.state == a.RETURNING and a._avoidance(a.home) < .27:
		line += 1.22 * a.position.direction_to(a.home)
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
		# Reject a dry tongue of land even when there is water beyond.
		if run > .75 and a._floor(a.position.lerp(p, .5)).y > -2.3 * pad:
			continue
		var score: float = forward.dot(line) + a._rng.randf_range(-.3, .3)
		if a._age < snag_until:
			score -= 2.4 * smoothstep(.25, .96, forward.dot(snag))
		if a.state == a.FLEE:
			score += .83 * minf(1., -bed)
		else:
			p.y = lerpf(-pad, bed + pad, stratum)
			score += 1.6 * a._hunger * _patch(a, p, bed) - 2. * a._avoidance(p)
		if score > best:
			best = score
			aim = forward
	bearing = aim
	reconsider = .18 if a.state == a.FLEE else a._rng.randf_range(.31, .64)


# Clawed frogs and the softshell make short breathing trips. Keep a body
# margin under the surface and check the vertical path like any other move.
# A warning preempts the whole routine, including the pause under the film.
func _breathe(a, dt: float) -> bool:
	if a.state not in [a.REST, a.FORAGE] or a._memory > 0.:
		if air_leg != SUBMERGED:
			air_leg = SUBMERGED
			surface_at = a._age + 9.
			a.rotation.x = 0.
		return false
	if air_leg == SUBMERGED:
		if a._age < surface_at or feeding > 0.:
			return false
		air_leg = ASCENDING
		a.state = a.FORAGE
		reconsider = 0.
	if air_leg == BREATH:
		a.speed = 0.
		a.rotation.x = rotate_toward(a.rotation.x, .1, dt * 1.8)
		if a._age >= linger_until:
			air_leg = DESCENDING
		return true
	var pad := _margin(a)
	var height := -pad - .002
	if air_leg == DESCENDING:
		height = lerpf(-pad, a._floor(a.position).y + pad, stratum)
	var p: Vector3 = a.position
	var pace: float = H.BURST[a.kind] * a.natural_size * (.44 if air_leg == ASCENDING else .32)
	p.y = move_toward(p.y, height, pace * dt)
	if not fits(a, p) or a._blocked(p, a.position):
		# An overhanging root or another swimmer blocked this spot.
		air_leg = SUBMERGED
		surface_at = a._age + 4.
		a.rotation.x = 0.
		a._wait = 2.
		reconsider = 0.
		return false
	var tilt := .61 if air_leg == ASCENDING else -.52
	tilt *= smoothstep(0., pace * .38, absf(p.y - height))
	a.rotation.x = rotate_toward(a.rotation.x, tilt, dt * 2.4)
	a.speed = pace
	a._phase += TAU * dt * pace / H.STRIDE[a.kind]
	a.position = p
	a._target = p
	if absf(p.y - height) < .00001:
		if air_leg == ASCENDING:
			air_leg = BREATH
			linger_until = a._age + (2.2 if a.kind == H.SOFTSHELL else .78) * a.temper
		else:
			air_leg = SUBMERGED
			surface_at = a._age + (46. if a.kind == H.SOFTSHELL else 21.) * a.temper
			a.rotation.x = 0.
			a._rest()
	return true


func advance(a, dt: float):
	if a.kind not in H.FISH and _breathe(a, dt):
		return
	if a._wait <= 0.:
		match a.state:
			a.WATCH:
				a.state = a.FLEE
				a._start_run()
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
			# Remember the obstructed direction while turning away. Overwriting
			# it every tick can make a swimmer reverse the same turn repeatedly.
			if a._age >= snag_until or bearing.dot(-a.basis.z) > .99:
				snag = -a.basis.z
				snag_until = a._age + .75
				reconsider = 0.
			a.speed = 0.
			break
		if a.state == a.FLEE:
			a._retreat += a.position.distance_to(p)
		a.position = p
	a._target = a.position + bearing
	a._phase += TAU * dt * a.speed / H.STRIDE[a.kind]


func graze(a, dt: float) -> bool:
	if a.state != a.REST or a.alarm > .04 or a._hunger < .24 or a._age < a.mind.needs.wary_until:
		feeding = 0.
		a.mind.meal = ""
		a.mind.feeding_time = 0.
		return false
	if feeding <= 0.:
		if a._age < probing or a._supply < .35 or supply(a, a.position) < .35:
			return false
		probing = a._age + 7.
		a.mind.meal = "small aquatic prey" if a.kind not in H.FISH else "drifting invertebrates"
		feeding = .89
		a.feeding_started.emit()
	a.mind.feeding_time += dt
	feeding -= dt
	if feeding <= 0.:
		exhausted = a.position
		recover_at = a._age + 14.
		a._wait = minf(a._wait, .45)
		a.mind.feeding_time = 0.
		a.mind.meal = ""
	return true
