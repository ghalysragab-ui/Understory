extends RefCounted
## Choices made between steps. An objective can span several locally
## checked legs, so a detour need not erase the reason for travelling.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
enum { EXPLORE, APPROACH, REJOIN, STALK, COVER, FOLLOW, DRINK, BASK }
var needs := preload("res://fauna/needs.gd").new()
var hunt := preload("res://fauna/hunt.gd").new()
var purpose := EXPLORE
var goal := Vector3.INF
var meal := ""
var feeding_time := 0.
var remaining := 0.
var inspection := 0.
var turn := 0.
var _checking := 0.
var _next_observation := 0.
var _found_prey: Vector3:
	get:
		return hunt.seen
var _rejected := PackedVector3Array()
var _memory := Vector3.INF
var _success_age := -1000.
var _head: Node3D
var _head_yaw := 0.
var _surround := 0.


func save(a) -> Dictionary:
	return {
		"individual": a._rng.seed,
		"young": a.young,
		"yaw": a.rotation.y,
		"home": a.home,
		"hunger": a._hunger,
		"needs": Vector3(needs.thirst, needs.warmth, needs.rest_due),
		"recovery": hunt.rest,
		"memory": _memory,
		"when": a._age - _success_age,
		"bites": a._bites.duplicate(),
		"heading": a._last_heading
	}


func restore(data: Dictionary, a):
	a._hunger = data.hunger
	if data.has("needs"):
		needs.thirst = data.needs.x
		needs.warmth = data.needs.y
		needs.rest_due = data.needs.z
	hunt.rest = data.get("recovery", 0.)
	_memory = data.memory
	_success_age = a._age - data.when
	a._bites = data.bites
	a._last_heading = data.heading
	a._supply = a._suitability(a.position, -a.basis.z)


func cancel():
	purpose = EXPLORE
	goal = Vector3.INF
	remaining = 0.
	meal = ""
	feeding_time = 0.
	inspection = 0.
	hunt.abandon()


func _recent(a, point: Vector3) -> bool:
	for bad in _rejected:
		if bad.distance_squared_to(point) < 0.65:
			return true
	for eaten in a._bites:
		if eaten.distance_squared_to(point) < pow(maxf(0.39, a._reach() * 0.68), 2):
			return true
	return false


func _give_up():
	if goal.is_finite():
		_rejected.append(goal)
		if _rejected.size() > 4:
			_rejected.remove_at(0)
	cancel()


func _attention(a, w: Vector3) -> bool:
	var eye: Vector3 = a._ear()
	var face: float = (-a.basis.z).dot(eye.direction_to(w))
	var view: float = H.SIGHT[a.kind] * a.temper * (0.60 + 0.40 * smoothstep(-0.60, 0.5, face))
	if a._age < needs.wary_until or (a.party and a.party.lookout(a)):
		view *= 1.26
	return eye.distance_squared_to(w) < view * view and not a._occluded(eye, w)


# Neighbours come from the streamed population. No knowledge of an
# unseen pursuer, just a short memory of the last visible position.
func observe(a):
	if a._age < _next_observation or not "wildlife" in a.forest:
		return
	_next_observation = a._age + (.105 if hunt.rushing else .38 + .18 * a.temper)
	if a.branches:
		a.branches.watch(a)
		return
	var hungry: bool = hunt.seeking(a)
	var best := 0.
	var selected: Node3D
	var most_urgent: Node3D
	var urgency := 0.
	needs.crowd = Vector3.ZERO
	for other in a.forest.wildlife.active:
		if (
			other == a
			or (other.kind == a.kind and a.party and a.party == other.party)
			or other.branches
			or other.dead
			or not other.visible
			or other.is_queued_for_deletion()
		):
			continue
		# Beyond the sensory limit, no diet or prey lookup can change the result.
		var d: float = a.position.distance_squared_to(other.position)
		if d > 324.:
			continue
		if d < 9. and (not a.party or a.party != other.party):
			var gap := sqrt(d)
			var comfort: float = .55 + 2.4 * (H.WIDTH[a.kind] + H.WIDTH[other.kind])
			if gap < comfort and a._age >= needs.wary_until:
				needs.crowd += other.position.direction_to(a.position) * (1. - gap / comfort)
		if not hungry:
			needs.witness(a, other, d)
		var danger: bool = not other.young and Diet.prey(other.kind, a.kind, Diet.small_young(a))
		if other.kind == H.CHIMP:
			danger = danger and other.mind.hunt.quarry == a
		if (
			not danger
			and (not hungry or (hunt.seen.is_finite() and other != hunt.quarry) or other._arc > 0.)
		):
			continue
		var weight := (
			Diet.preference(a.kind, other.kind, Diet.small_young(other)) if not danger else 1.
		)
		if weight <= 0.:
			continue
		if not _attention(a, other._ear()):
			continue
		if danger:
			if other.kind in [H.VIPER, H.PYTHON] and not other.mind.hunt.rushing and d > .62:
				continue
			# A crouching cat approaching from behind is hard to spot until
			# it commits. An alert lookout can warn the whole group earlier.
			if (
				other.mind.purpose == STALK
				and not other.mind.hunt.rushing
				and d > 11.
				and (-a.basis.z).dot(a.position.direction_to(other.position)) < -.3
				and not (a.party and a.party.lookout(a))
			):
				continue
			# The closest animal may be passing by while another is rushing.
			# Resolve every visible threat before considering a potential meal.
			var rush: bool = other.mind.hunt.rushing and other.mind.hunt.quarry == a
			var priority := (3.6 if rush else 1.) / (.36 + sqrt(d))
			if priority > urgency:
				urgency = priority
				most_urgent = other
			continue
		var cover: float = (
			a.forest.flora.cover_at(other.position, other._ear().y) if a.forest.flora else 0.
		)
		if d > 4. and cover > .8:
			continue
		var score := weight * (1. - .45 * cover) / (1. + .32 * sqrt(d))
		if score > best:
			selected = other
			best = score
	if most_urgent:
		a._notice(most_urgent.position)
		if most_urgent.mind.hunt.rushing and a.state == a.WATCH:
			a._wait = minf(a._wait, .07 + .02 * a.position.distance_to(most_urgent.position))
		return
	if selected:
		hunt.sight(a, selected)
		if hunt.rushing:
			_next_observation = a._age + .105


func waiting_for_party(a) -> bool:
	if hunt.duration > 0. or hunt.seen.is_finite():
		return false
	if not a.party or a.leader or (a.branches and a.kind not in H.PRIMATES):
		return false
	var straggler: Vector3 = a.party.straggler()
	if not straggler.is_finite():
		_checking = 0.
		return false
	# A separated leader pauses and checks back before turning to meet
	# its group. This keeps the two halves from drifting farther apart.
	if _checking <= 0.:
		_checking = a._age + 2.7
		turn = a._heading(straggler - a.position)
		inspection = 0.85
	if a._age >= _checking:
		_checking = 0.
		return false
	a._wait = 0.44
	return true


func _set_goal(why: int, point: Vector3, lifetime: float):
	purpose = why
	goal = point
	remaining = lifetime


func _cover(a) -> Vector3:
	var best := 0.28
	var spot := Vector3.INF
	for i in 7:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4 + a._phase)
		var p: Vector3 = a._floor(a.position + direction * (1.4 + 0.36 * i))
		if not a._acceptable(p):
			continue
		var score: float = (
			a.forest.flora.cover_at(p, p.y + H.HEIGHT[a.kind] * a.size * 0.72) - a._avoidance(p)
		)
		if score > best:
			best = score
			spot = p
	return spot


func _select_food(a) -> Vector3:
	var radius: float = clampf(2.5 + H.PACE[a.kind] * 9.5, 3., 11.)
	var best := -INF
	var selected := Vector3.INF
	var candidates := Diet.targets(a.forest, a.kind, a.position, radius)
	for p in candidates:
		var d: float = a.position.distance_to(p)
		if _recent(a, p) or d < a._reach() * 0.55 or a._avoidance(p) > 0.38:
			continue
		if a.party and a.leader and p.distance_to(a.leader.position) > a.party.spacing * 2.75:
			continue
		var score := 1. - d / radius
		score += .57 * needs.crowd.dot(a.position.direction_to(p))
		score += a._last_heading.dot(a.position.direction_to(p)) * 0.17
		if a.party:
			score += a.party.fit(a, p) * 0.53
		if score > best:
			best = score
			selected = p
		# Preserve the species preferences supplied by the diet search.
		if best > 0.6:
			break
	return selected


func plan(a):
	if hunt.seen.is_finite():
		if hunt.active(a):
			_set_goal(STALK, hunt.seen, minf(hunt.deadline, hunt.fresh) - a._age)
			return
		cancel()
	if hunt.duration > 0.:
		cancel()
	meal = ""
	feeding_time = 0.
	if a.party:
		if a.party.separated(a):
			_set_goal(REJOIN, a.party.rally(a), 5.)
			return
		if not a.leader:
			var lag: Vector3 = a.party.straggler()
			if lag.is_finite() and a._avoidance(lag) < 0.28:
				_set_goal(REJOIN, lag, 4.)
				return
		if (
			a.leader
			and (a.young or a.leader.speed > 0.)
			and a.position.distance_to(a.leader.position) > a.party.spacing * 1.14
		):
			_set_goal(FOLLOW, a.party.rally(a), 4.)
			return
	if purpose in [APPROACH, COVER, DRINK, BASK] and remaining > 0. and a._avoidance(goal) < 0.35:
		return
	if a.kind == H.CHIMP and a.party and a.party.council.decide(a):
		return
	var place := _select_food(a) if a._hunger > .25 else Vector3.INF
	if needs.choose(a, place):
		return
	if a._hunger > .25:
		# A known productive area can be worth revisiting after the
		# immediate resources have had time to replenish.
		var elapsed: float = a._age - _success_age
		if (
			_memory.is_finite()
			and elapsed > 26.
			and elapsed < 94.
			and a._avoidance(_memory) < 0.18
			and a.position.distance_to(_memory) > 2.
		):
			_set_goal(APPROACH, _memory, 8.)
			_success_age = -1000.
			return
	if a.leader and a.party:
		_set_goal(FOLLOW, a.party.rally(a), 5.)
		return
	var line: Vector3 = a._last_heading
	if line.length_squared() < 0.2:
		line = -a.basis.z
	var heading: Vector3 = line.rotated(Vector3.UP, a._rng.randf_range(-1.17, 1.17))
	var away := needs.crowd.limit_length(1.2)
	heading = (heading + away * 1.7).normalized()
	_set_goal(EXPLORE, a.position + heading * (4. + 2. * away.length()), 4.)


func travel(a, length: float) -> float:
	var d: float = a.position.distance_to(goal)
	if purpose == APPROACH:
		d -= a._reach()
	if purpose == STALK:
		d -= a._reach() * .96
		if hunt.rushing:
			length = minf(length, .34 * H.BURST[a.kind])
	if purpose == REJOIN:
		length *= 1.9
	return minf(length, maxf(0.09, d))


func arrived(a):
	meal = ""
	feeding_time = 0.
	inspection = 0.
	if a.branches:
		return
	if purpose == APPROACH and goal.is_finite():
		var near: float = a.position.distance_to(goal)
		if near < a._reach() + 0.36:
			var d: Vector3 = goal - a.position
			turn = atan2(-d.x, -d.z)
			inspection = 0.44
			_rejected.append(goal)
			if _rejected.size() > 4:
				_rejected.remove_at(0)
			goal = Vector3.INF
			purpose = EXPLORE
			a._wait = a._rng.randf_range(2.7, 5.2)
		elif remaining > 0.:
			a._wait = a._rng.randf_range(0.12, 0.44)
		else:
			_give_up()
	elif purpose in [REJOIN, FOLLOW] and a.party and a.party.separated(a):
		a._wait = 0.22
	elif purpose in [DRINK, BASK]:
		if a.position.distance_to(goal) < .44:
			a._wait = 3.4 if purpose == DRINK else 7.8
			remaining = a._wait
		elif remaining > 0.:
			a._wait = .12
		else:
			needs.backoff = 8.
			_give_up()
	elif purpose == COVER:
		if a.position.distance_to(goal) < 0.6:
			a._wait += 5.
			needs.pause = 9.
			cancel()
		else:
			a._wait = 0.39
	elif purpose == STALK:
		a._wait = .01 if hunt.rushing else (.6 if hunt.paused else .12)


func check_meal(a) -> String:
	if a.branches:
		if _recent_bite(a, a.position):
			return ""
		return Diet.canopy_name(a.forest, a.kind, a.position, a.branches.support.kind)
	var p: Vector3 = a._muzzle(a.position, -a.basis.z)
	if _recent_bite(a, p):
		return ""
	return Diet.food_name(a.forest, a.kind, p)


func _recent_bite(a, p: Vector3) -> bool:
	for seen in a._bites:
		if seen.distance_squared_to(p) < 0.13:
			return true
	return false


func eat(a, dt: float) -> bool:
	if hunt.duration > 0.:
		if a.state != a.REST or a.alarm > .1:
			cancel()
			return false
		return hunt.eating(a, dt)
	if a.state != a.REST or a.alarm > 0.1 or a._hunger <= 0.12 or inspection > 0.:
		return false
	if a.party and (a.party.separated(a) or a.party.lookout(a)):
		return false
	if (
		purpose in [COVER, REJOIN, STALK, DRINK, BASK]
		or a._age < needs.wary_until
		or a._supply <= 0.22
	):
		return false
	# Confirm that the specific food is still at the muzzle. Another
	# member can take the last fruit during the approach.
	if meal.is_empty():
		if a._age < _surround:
			return false
		_surround = a._age + 0.59
		meal = check_meal(a)
		if meal.is_empty():
			return false
		a.feeding_started.emit()
		_memory = a.position
		_success_age = a._age
	elif a._age >= _surround:
		_surround = a._age + 0.42
		if meal != check_meal(a):
			meal = ""
			feeding_time = 0.
			a._supply = 0.
			return false
	feeding_time += dt
	if feeding_time >= 1.08 + minf(1.3, H.HEIGHT[a.kind] * 0.61):
		var at: Vector3 = a.position if a.branches else a._muzzle(a.position, -a.basis.z)
		if not a.branches and "wildlife" in a.forest:
			a.forest.wildlife.foraging.spend(at, meal)
		a._bites.append(at)
		if a._bites.size() > 4:
			a._bites.pop_front()
		a._supply = 0.
		meal = ""
		feeding_time = 0.
	return true


func update(a, dt: float):
	remaining -= dt
	needs.progress(a, dt)
	if purpose in [DRINK, BASK]:
		needs.settle(a, dt)
	hunt.rest = maxf(0., hunt.rest - dt)
	if hunt.seen.is_finite():
		hunt.advance(a)
	if a.party and not a.leader:
		a.party.record(a.position)
	if a.state not in [a.REST, a.FORAGE]:
		return
	if a.state == a.REST and inspection > 0.:
		a.rotation.y = rotate_toward(a.rotation.y, turn, H.TURN[a.kind] * dt)
		inspection -= dt
		if inspection <= 0.:
			a._supply = a._suitability(a.position, -a.basis.z)
	if (
		hunt.duration <= 0.
		and a.party
		and a.party.separated(a)
		and a.state == a.REST
		and a._memory <= 0.
	):
		a._wait = minf(a._wait, 0.38)


func look(a, dt: float):
	# Preserve the species' own head motion. Add a separate glance toward
	# nearby companions, a moving prey animal or a patch under inspection.
	if not _head:
		return
	var delta := 0.
	if a.state in [a.REST, a.FORAGE] and a._feeding < 0.08 and a._arc <= 0.:
		var gaze := Vector3.ZERO
		if a._age < needs.wary_until:
			gaze = needs.glance - a.position
		elif a.party and a.party.lookout(a):
			gaze = a.party.scans_toward(a)
		elif purpose == STALK and _found_prey.is_finite():
			gaze = _found_prey - a.position
		elif a.leader:
			gaze = a.leader.position - a.position
		elif goal.is_finite():
			gaze = goal - a.position
		if gaze.length_squared() > 0.02:
			delta = clampf(angle_difference(a.rotation.y, atan2(-gaze.x, -gaze.z)), -0.46, 0.46)
	_head_yaw = move_toward(_head_yaw, delta, dt * 1.72)
	_head.rotation.y += _head_yaw


func hunger_change(a, delta: float) -> void:
	# Charge only an actual mouthful. The decaying animation at the
	# end of feeding does not continue to award food.
	var need := .023
	if a.kind in H.REPTILES:
		need = .004
	if a.kind in [H.LEOPARD, H.GOLDEN_CAT]:
		need = .005
	elif a.kind in [H.GENET, H.CIVET, H.MONGOOSE]:
		need = .011
	if a.young:
		need *= 1.2
	var intake := 0.
	if feeding_time > 0. and not meal.is_empty():
		intake = (hunt.portion / hunt.duration if hunt.duration > 0. else .148) * a._feeding
	a._hunger = clampf(a._hunger + delta * (need - intake), 0., 1.)


func pursuit_speed(a) -> float:
	return hunt.speed_scale(a)
