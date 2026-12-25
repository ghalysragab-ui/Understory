extends RefCounted
## Choices made between steps. An objective can span several locally
## checked legs, so a detour need not erase the reason for travelling.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
enum { EXPLORE, APPROACH, REJOIN, STALK, COVER, FOLLOW }
const HUNTERS := [H.LEOPARD, H.GOLDEN_CAT, H.GENET, H.CIVET, H.MONGOOSE, H.CUSIMANSE]
var purpose := EXPLORE
var goal := Vector3.INF
var meal := ""
var feeding_time := 0.
var remaining := 0.
var inspection := 0.
var turn := 0.
var _checking := 0.
var _next_observation := 0.
var _found_prey := Vector3.INF
var _fresh := 0.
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
		"memory": _memory,
		"when": a._age - _success_age,
		"bites": a._bites.duplicate(),
		"heading": a._last_heading
	}


func restore(data: Dictionary, a):
	a._hunger = data.hunger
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
	_found_prey = Vector3.INF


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
	if a.party and a.party.lookout(a):
		view *= 1.26
	return eye.distance_squared_to(w) < view * view and not a._occluded(eye, w)


# Neighbours come from the streamed population. No knowledge of an
# unseen pursuer, just a short memory of the last visible position.
func observe(a):
	if a._age < _next_observation or a.branches or not "wildlife" in a.forest:
		return
	_next_observation = a._age + 0.38 + 0.18 * a.temper
	var hungry: bool = a.kind in HUNTERS and a._hunger > 0.3
	var nearest := INF
	for other in a.forest.wildlife.active:
		if other == a or other.kind == a.kind or other.branches or not other.visible:
			continue
		var danger: bool = other.kind in HUNTERS and Diet.prey(other.kind, a.kind)
		if not danger and (not hungry or not Diet.prey(a.kind, other.kind)):
			continue
		var d: float = a.position.distance_squared_to(other.position)
		if d > 256. or (not danger and d >= nearest):
			continue
		if not _attention(a, other._ear()):
			continue
		if danger:
			a._notice(other.position)
			return
		nearest = d
		_found_prey = other.position
		_fresh = a._age + 3.4
		# Freeze when watched. Close the distance on a later approach.
		if (-other.basis.z).dot(other.position.direction_to(a.position)) > 0.56:
			turn = a._heading(other.position - a.position)
			inspection = maxf(inspection, 0.62)
			if a.state == a.FORAGE and not a._hop:
				a._target = a.position
			if a.state == a.REST:
				a._wait = maxf(a._wait, 0.64)
		if a.state == a.REST and a._wait > 0.64:
			a._wait = 0.64
		if purpose == STALK and a.state == a.FORAGE and not a._hop and d < 1.55:
			a._target = a.position


func waiting_for_party(a) -> bool:
	if not a.party or a.leader or a.branches:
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
	if _fresh > a._age and _found_prey.is_finite():
		var approach: Vector3 = _found_prey.direction_to(a.position)
		_set_goal(STALK, _found_prey + approach * maxf(0.72, a._reach() + 0.4), 2.4)
		return
	if purpose in [APPROACH, COVER] and remaining > 0. and a._avoidance(goal) < 0.35:
		return
	if a.forest.weather.rain > 0.58 and a.kind not in H.BANK and a._hunger < 0.66 and a.forest.flora:
		var roof := _cover(a)
		if roof.is_finite():
			_set_goal(COVER, roof, 8.)
			return
	if a._hunger > 0.25:
		var place := _select_food(a)
		if place.is_finite():
			_set_goal(
				APPROACH, place, clampf(2.3 * place.distance_to(a.position) / H.PACE[a.kind], 6., 22.)
			)
			return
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
	_set_goal(EXPLORE, a.position + heading * 4., 4.)


func travel(a, length: float) -> float:
	var d: float = a.position.distance_to(goal)
	if purpose == APPROACH:
		d -= a._reach()
	if purpose == STALK:
		length *= 0.65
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
	elif purpose == COVER:
		if a.position.distance_to(goal) < 0.6:
			a._wait += 5.
			cancel()
		else:
			a._wait = 0.39
	elif purpose == STALK:
		a._wait = a._rng.randf_range(0.6, 1.45)


func check_meal(a) -> String:
	if a.branches:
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
	if a.state != a.REST or a.alarm > 0.1 or a._hunger <= 0.12 or inspection > 0.:
		return false
	if a.party and (a.party.separated(a) or a.party.lookout(a)):
		return false
	if purpose in [COVER, REJOIN, STALK] or a._supply <= 0.22:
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
	if a.party and not a.leader:
		a.party.record(a.position)
	if a.state not in [a.REST, a.FORAGE]:
		return
	if a.state == a.REST and inspection > 0.:
		a.rotation.y = rotate_toward(a.rotation.y, turn, H.TURN[a.kind] * dt)
		inspection -= dt
		if inspection <= 0.:
			a._supply = a._suitability(a.position, -a.basis.z)
	if a.party and a.party.separated(a) and a.state == a.REST and a._memory <= 0.:
		a._wait = minf(a._wait, 0.38)


func look(a, dt: float):
	# Preserve the species' own head motion. Add a separate glance toward
	# nearby companions, a moving prey animal or a patch under inspection.
	if not _head:
		return
	var delta := 0.
	if a.state in [a.REST, a.FORAGE] and a._feeding < 0.08 and a._arc <= 0.:
		var gaze := Vector3.ZERO
		if a.party and a.party.lookout(a):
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
