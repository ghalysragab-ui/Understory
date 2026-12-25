extends RefCounted
## One attempt per animal. Navigation gets only a sighting, never a
## continuously sampled destination from the prey's live transform.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
# Hunger threshold and ambush distance in metres.
const FISHERS := [H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER]
const COILED := [H.VIPER, H.PYTHON]
const PROFILE := {
	H.GOLIATH: Vector2(.57, .91),
	H.PURPLE: Vector2(.6, .54),
	H.SADDLE: Vector2(.54, .95),
	H.DARTER: Vector2(.52, .42),
	H.GIANT_GENET: Vector2(.54, 1.97),
	H.VIPER: Vector2(.62, .49),
	H.MAMBA: Vector2(.6, 1.42),
	H.GREEN_SNAKE: Vector2(.54, .75),
	H.WATER_SNAKE: Vector2(.52, .65),
	H.COBRA: Vector2(.57, .96),
	H.PYTHON: Vector2(.67, 1.19),
	H.MONITOR: Vector2(.52, 1.48),
	H.LEOPARD: Vector2(.38, 3.65),
	H.GOLDEN_CAT: Vector2(.4, 2.8),
	H.GENET: Vector2(.48, 1.8),
	H.CIVET: Vector2(.64, 1.66),
	H.MONGOOSE: Vector2(.65, 1.45),
	H.CHIMP: Vector2(.82, 4.6)
}
var quarry: Node3D
var seen := Vector3.INF
var fresh := 0.
var deadline := 0.
var rushing := false
var rest := 0.
var body: Node3D
var portion := 0.
var duration := 0.
var paused := false
var _observed := -INF
var _velocity := Vector3.ZERO
var _approach := Vector3.INF
var _flank := 0.
var _pause_until := -INF


func seeking(a) -> bool:
	if a.kind == H.CHIMP and not seen.is_finite() and (not a.party or a.leader):
		return false
	return (
		a.kind in PROFILE
		and a.visible
		and not a.young
		and rest <= 0.
		and duration <= 0.
		and (seen.is_finite() or a._hunger >= PROFILE[a.kind].x)
	)


func abandon():
	if seen.is_finite():
		rest = maxf(rest, 8. if rushing else 3.)
	quarry = null
	seen = Vector3.INF
	rushing = false
	paused = false
	_observed = -INF
	_velocity = Vector3.ZERO
	_approach = Vector3.INF
	_flank = 0.
	_pause_until = -INF
	body = null
	duration = 0.


func active(a) -> bool:
	return (
		a._age < minf(deadline, fresh)
		and a.visible
		and is_instance_valid(quarry)
		and not quarry.dead
		and Diet.prey(a.kind, quarry.kind, Diet.small_young(quarry))
		and quarry.visible
		and not quarry.is_queued_for_deletion()
		and quarry in a.forest.wildlife.active
	)


# One short recruitment opportunity per encounter. The companion
# needs its own clear view and takes its own checked route.
func _invite(a, other) -> bool:
	if a.position.distance_to(other.position) > PROFILE[H.CHIMP].y or a.party.separated(a):
		return false
	rest = 24.
	if a._rng.randf() > .16:
		return false
	for b in a.party.members:
		if (
			b == a
			or b.young
			or b.dead
			or not b.visible
			or b._hunger < .5
			or b.state not in [b.REST, b.FORAGE]
			or b.mind.hunt.rest > 0.
			or b.mind.hunt.seen.is_finite()
		):
			continue
		if a.position.distance_to(b.position) > 4. or not b.mind._attention(b, other._ear()):
			continue
		rest = 0.
		b.mind.hunt.sight(b, other, true)
		return true
	return false


# Estimate motion only between consecutive sightings. A long gap, implausible
# displacement, or sharp reversal destroys confidence in a projected crossing.
func _sample(a, other):
	var elapsed: float = a._age - _observed
	var next := Vector3.ZERO
	if elapsed > .025 and elapsed < .88 and seen.is_finite():
		var change: Vector3 = other.position - seen
		change.y = 0.
		if change.length() < elapsed * H.BURST[other.kind] * 1.12:
			next = change / elapsed
			if next.dot(_velocity) < 0.:
				next *= .18
	_velocity = next
	_observed = a._age
	seen = other.position


# The eyes stay on the last sighting. The feet can aim ahead of it.
func destination(a) -> Vector3:
	if not rushing:
		# Return to the last patch once the glimpse is stale. A cat
		# should not keep edging around the side of an empty clearing.
		return _approach if a._age - _observed < .88 else seen
	if _velocity.is_zero_approx() or a.kind in FISHERS or a.kind in COILED:
		return seen
	var distance: float = a.position.distance_to(seen)
	var time := maxf(distance - a._reach(), 0.) / maxf(a.speed, .53 * H.BURST[a.kind])
	var horizon := .31 if a.kind in [H.LEOPARD, H.GOLDEN_CAT] else .18
	if a.kind == H.CHIMP and a.leader:
		# The recruited adult cuts farther ahead, leaving the closer
		# approach to the troop leader.
		horizon = .43
		time *= 1.45
	# Steer across the path. Projecting down it too would send a cat
	# charging through the last known location when the quarry stops.
	var axis: Vector3 = a.position.direction_to(seen)
	var lateral := _velocity - axis * _velocity.dot(axis)
	var lead := lateral * minf(horizon, time + minf(.1, a._age - _observed))
	var intercept: Vector3 = a._floor(seen + lead.limit_length(.46 * distance))
	return intercept if a._acceptable(intercept) else seen


# Called only after the observer has a clear ray and is within sight range.
# A lookout can pick out a stalker. A close approach or a rush breaks cover.
func concealed_from(a, observer, distance_squared: float) -> bool:
	if rushing or distance_squared <= 4. or (observer.party and observer.party.lookout(observer)):
		return false
	var facing: float = (-observer.basis.z).dot(observer.position.direction_to(a.position))
	if distance_squared > 11. and facing < -.3:
		return true
	if a.kind not in [H.LEOPARD, H.GOLDEN_CAT] or not a.forest.flora:
		return false
	var height: float = H.HEIGHT[a.kind] * a.size * .69
	var cover: float = a.forest.flora.cover_at(a.position, a.position.y + height)
	var reveal := 3.6 + 2. * maxf(0., facing) - 1.8 * cover
	return cover > .4 and distance_squared > reveal * reveal


# Compare body-height foliage on a short direct approach and two flanks.
# Retain a side when cover is tied. The ordinary route solver still checks
# every step, including a turn around a tree or a leap over a low root.
func _screened_step(a) -> Vector3:
	var axis: Vector3 = seen - a.position
	axis.y = 0.
	var step := minf(1.8, axis.length() * .42)
	var target := seen
	var best := 0.
	var side := 0.
	var height: float = H.HEIGHT[a.kind] * a.size * .69
	for angle in [0., .68, -.68]:
		var line := axis.normalized().rotated(Vector3.UP, angle)
		var spot: Vector3 = a._floor(a.position + line * step)
		if not a._acceptable(spot) or a._avoidance(spot) > .37:
			continue
		var score: float = a.forest.flora.cover_at(spot, spot.y + height)
		if angle == 0.:
			best = score + .2
		elif score > 0.:
			if angle == _flank:
				score += .12
			if score > best and not a._blocked(spot):
				best = score
				side = angle
				target = spot
	_flank = side
	return target


# One committed strike. The quarry can evade it by leaving reach during
# the turn. Neither a coiled snake nor a fishing bird follows the target.
func _poised(a, other) -> bool:
	if seen.is_finite() or a._hop or a._arc > 0.:
		return false
	if a.state == a.FORAGE and a.kind in COILED:
		a.nav.invalidate()
		a._rest()
	if a.state != a.REST:
		return false
	var reach: float = a._reach() + H.WIDTH[other.kind] * other.size + .055
	var distance: float = a.position.distance_to(other.position)
	a.mind.turn = a._heading(other.position - a.position)
	a.mind.inspection = .38
	if a.kind in COILED or distance < reach * 2.:
		a._wait = maxf(a._wait, .92)
	return distance <= reach


func sight(a, other, invited := false):
	var stationary: bool = a.kind in FISHERS or a.kind in COILED
	if stationary and not _poised(a, other):
		return
	var start := not seen.is_finite()
	if start:
		if a.kind == H.CHIMP and not invited and not _invite(a, other):
			return
		a.mind.meal = ""
		a.mind.feeding_time = 0.
		quarry = other
		deadline = a._age + 17.
	_sample(a, other)
	_approach = seen
	fresh = a._age + 3.4
	var range_m: float = PROFILE[a.kind].y * a.natural_size
	var distance: float = a.position.distance_to(seen)
	var launch: bool = (
		not rushing
		and (
			a.kind == H.CHIMP
			or stationary
			or distance <= range_m
			or (other.state == other.FLEE and distance <= 1.6 * range_m)
		)
	)
	if launch:
		rushing = true
		deadline = a._age + H.ENDURANCE[a.kind]
		a.mind.inspection = 0.
	if rushing:
		# A quarry pulling away beyond even the best remaining sprint
		# cannot be caught. Save the last part of the run for recovery.
		var reach: float = a._reach() + H.WIDTH[other.kind] * other.size + .055
		var available: float = (deadline - a._age) * H.BURST[a.kind] * a.natural_size
		if distance > reach + available and _velocity.dot(a.position.direction_to(seen)) > 0.:
			_miss(a)
			return
		fresh = a._age + .68
	elif a.kind in [H.LEOPARD, H.GOLDEN_CAT] and a.forest.flora:
		_approach = _screened_step(a)
	a.mind._set_goal(a.Mind.STALK, destination(a), minf(fresh, deadline) - a._age)
	# Hold briefly if the quarry looks back. Resume after it reacts.
	paused = not rushing and a._age < _pause_until
	if (
		not rushing
		and a._age > _pause_until + 2.
		and (-other.basis.z).dot(seen.direction_to(a.position)) > .56
	):
		paused = true
		_pause_until = a._age + .6
		a.mind.turn = a._heading(seen - a.position)
		a.mind.inspection = .62
		if a.state == a.FORAGE and not a._hop:
			a._target = a.position
		elif a.state == a.REST:
			a._wait = .64
		return
	if stationary:
		a.mind.inspection = .31 if a.kind in FISHERS else .24
		return
	if a.state == a.REST:
		if a.mind.inspection <= 0.:
			a._wait = minf(a._wait, 0. if rushing else .2)
	elif (
		not a._hop
		and a._arc <= 0.
		and (start or launch or (rushing and a.mind.goal.distance_to(a._target) > a._reach() + .12))
	):
		a._choose(false)


func speed_scale(a) -> float:
	if rushing:
		return .97 * H.BURST[a.kind] / H.PACE[a.kind]
	return .63 if a.kind in [H.LEOPARD, H.GOLDEN_CAT] else .85


func _miss(a):
	var last := seen
	var direction := _velocity
	a.mind.cancel()
	if a._hop or a._arc > 0. or a.state not in [a.REST, a.FORAGE]:
		return
	a.nav.invalidate()
	a._target = a.position
	if a.state == a.FORAGE:
		a._rest()
	# After losing a trail, turn toward the last likely way out. Leave
	# the animal free to respond immediately to a new threat.
	var look: Vector3 = last + direction.limit_length(1.25) - a.position
	if look.length_squared() > .01:
		a.mind.turn = a._heading(look)
		a.mind.inspection = .86
		a._wait = maxf(a._wait, 1.12)


func advance(a):
	if not active(a):
		_miss(a)
		return
	if paused and a._age >= _pause_until:
		paused = false
	var stationary: bool = a.kind in FISHERS or a.kind in COILED
	if stationary and a.mind.inspection > .14:
		return
	if (
		not rushing
		or a._hop
		or a._arc > 0.
		or quarry._arc > 0.
		or (quarry._hop and quarry._hop.phase >= 0.)
	):
		if stationary:
			_miss(a)
		return
	# The only check against a live position is physical contact. A log
	# can obstruct the muzzle even when the two heads remain in sight.
	var offset: Vector3 = quarry.position - a.position
	var radius: float = H.WIDTH[quarry.kind] * quarry.size
	var reach: float = a._reach() + radius + .055
	if (
		offset.length_squared() > reach * reach
		or -a.basis.z.dot(offset.normalized()) < .77
		or a._occluded(a._ear(), quarry._ear())
		or a._occluded(a.position + Vector3.UP * .12, quarry.position + Vector3.UP * .06)
	):
		if stationary:
			_miss(a)
		return
	var odds := .93 if quarry.state not in [quarry.WATCH, quarry.FLEE] else .71
	odds -= .22 * smoothstep(0., float(H.BURST[quarry.kind]), quarry.speed)
	if a._rng.randf() > odds or not a.forest.wildlife.capture(a, quarry):
		_miss(a)
		return
	var caught := quarry
	a.mind.cancel()
	body = caught
	# A small rodent is a snack to a cat, a more substantial meal to a genet.
	portion = clampf(.2 + radius / (H.WIDTH[a.kind] * a.size), .26, 1.)
	duration = 2.1 + 5. * portion
	rest = 12. + 45. * portion
	a.state = a.REST
	a.speed = 0.
	a._target = a.position
	a._wait = duration + .55
	a._supply = 1.
	a.mind.meal = H.IDS[body.kind]
	a.feeding_started.emit()


func eating(a, delta: float) -> bool:
	if (
		not is_instance_valid(body)
		or not body.dead
		or not body.visible
		or body.is_queued_for_deletion()
		or a.position.distance_to(body.position) > a._reach() + H.WIDTH[body.kind] * body.size + .16
	):
		a._supply = 0.
		a.mind.cancel()
		return false
	a.rotation.y = rotate_toward(
		a.rotation.y, a._heading(body.position - a.position), H.TURN[a.kind] * delta
	)
	a.mind.feeding_time += delta
	if a.mind.feeding_time >= duration:
		a._supply = 0.
		a.mind.cancel()
		return false
	return true
