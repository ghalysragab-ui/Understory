extends RefCounted
## One attempt per animal. Navigation gets only a sighting, never a
## continuously sampled destination from the prey's live transform.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
# Hunger threshold and ambush distance in metres.
const FISHERS := [H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER]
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


func sight(a, other, invited := false):
	if a.kind in FISHERS:
		if seen.is_finite():
			# Commit to a single jab. New sightings must not restart the windup.
			return
		# Do not pathfind over deep water. Watch from the bank, then jab if
		# the fish passes within bill reach, and allow a startled fish to turn.
		if a.state != a.REST:
			return
		var reach: float = a._reach() + H.WIDTH[other.kind] + .05
		a.mind.turn = a._heading(other.position - a.position)
		a.mind.inspection = .38
		if a.position.distance_to(other.position) > reach:
			if a.position.distance_to(other.position) < reach * 2.:
				a._wait = maxf(a._wait, .63)
			return
		a.rotation.y = rotate_toward(a.rotation.y, a.mind.turn, .51)
	if a.kind in [H.VIPER, H.PYTHON] and a.position.distance_to(other.position) > PROFILE[a.kind].y:
		# Stay coiled until a warm target passes within striking range.
		if a.state == a.REST:
			a._wait = maxf(a._wait, .92)
			a.mind.inspection = .43
			a.mind.turn = a._heading(other.position - a.position)
		return
	var start := not seen.is_finite()
	if start:
		if a.kind == H.CHIMP and not invited and not _invite(a, other):
			return
		a.mind.meal = ""
		a.mind.feeding_time = 0.
		quarry = other
		deadline = a._age + 17.
	seen = other.position
	fresh = a._age + 3.4
	var range_m: float = PROFILE[a.kind].y * a.natural_size
	var distance: float = a.position.distance_to(seen)
	var launch: bool = (
		not rushing
		and (
			a.kind == H.CHIMP
			or a.kind in FISHERS
			or distance <= range_m
			or (other.state == other.FLEE and distance <= 1.6 * range_m)
		)
	)
	if launch:
		rushing = true
		deadline = a._age + H.ENDURANCE[a.kind]
		a.mind.inspection = 0.
	if rushing:
		fresh = a._age + .68
	a.mind._set_goal(a.Mind.STALK, seen, minf(fresh, deadline) - a._age)
	# Hold briefly if the quarry looks back. Resume after it reacts.
	if not rushing and not paused and (-other.basis.z).dot(seen.direction_to(a.position)) > .56:
		paused = true
		a.mind.turn = a._heading(seen - a.position)
		a.mind.inspection = .62
		if a.state == a.FORAGE and not a._hop:
			a._target = a.position
		elif a.state == a.REST:
			a._wait = .64
		return
	if a.kind in FISHERS:
		a._wait = maxf(a._wait, .76)
		a.mind.inspection = .31
		return
	if a.state == a.REST:
		if a.mind.inspection <= 0.:
			a._wait = minf(a._wait, 0. if rushing else .2)
	elif (
		not a._hop
		and a._arc <= 0.
		and (start or launch or (rushing and seen.distance_to(a._target) > a._reach() + .12))
	):
		a._choose(false)


func speed_scale(a) -> float:
	if rushing:
		return .97 * H.BURST[a.kind] / H.PACE[a.kind]
	return .63 if a.kind in [H.LEOPARD, H.GOLDEN_CAT] else .85


func _miss(a):
	a.mind.cancel()
	if a.state == a.FORAGE and not a._hop:
		a._target = a.position


func advance(a):
	if not active(a):
		_miss(a)
		return
	if a.kind in FISHERS and a.mind.inspection > .14:
		return
	if (
		not rushing
		or a._hop
		or a._arc > 0.
		or quarry._arc > 0.
		or (quarry._hop and quarry._hop.phase >= 0.)
	):
		return
	# The only check against a live position is physical contact. A log
	# can obstruct the muzzle even when the two heads remain in sight.
	var offset: Vector3 = quarry.position - a.position
	var radius: float = H.WIDTH[quarry.kind] * quarry.size
	var reach: float = a._reach() + radius + .055
	if offset.length_squared() > reach * reach or -a.basis.z.dot(offset.normalized()) < .77:
		return
	if (
		a._occluded(a._ear(), quarry._ear())
		or a._occluded(a.position + Vector3.UP * .12, quarry.position + Vector3.UP * .06)
	):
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
