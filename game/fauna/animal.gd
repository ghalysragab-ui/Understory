extends Node3D
## A disturbance carries a location and a limited memory. Escape planning
## uses only that evidence, the forest geometry and the animal's companions.
signal state_changed(previous: int, current: int)
const H := preload("res://fauna/habitats.gd")
const Small := preload("res://fauna/small.gd")
const Birds := preload("res://fauna/birds.gd")
const Large := preload("res://fauna/ungulates.gd")
const Shadow := preload("res://fauna/shadow.gdshader")
enum { REST, FORAGE, WATCH, FLEE, SHELTER, RECHECK, RETURNING }

var forest
var kind: int
var leader: Node3D
var group := []
var accumulated := 0.0
var _last_yaw := INF
var rig: Node3D
var home := Vector3.ZERO
var state := REST:
	set(value):
		if state == value:
			return
		var previous := state
		state = value
		state_changed.emit(previous, value)
var speed := 0.0
var size := 1.0
var temper := 1.0
var alarm := 0.0
var _age := 0.0
var _phase := 0.0
var _wait := 0.0
var _scan := 0.0
var _target := Vector3.ZERO
var _threat := Vector3.ZERO
var _memory := 0.0
var _warning := Vector3.ZERO
var _warning_in := -1.0
var _shelter_range := 0.0
var _retreat := 0.0
var _budget := 0.0
var _covered := false
var _turn_after := 0.0
var _wayback := PackedVector3Array()
var _pause := 0.0
var _attempts := 0
var _last_warned := -100.0
var _perches := PackedVector3Array()
var _departure := Vector3.ZERO
var _arc := 0.0
var _flight := 0.0
var _lane := 0
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _shade: MeshInstance3D
var _probe := PhysicsShapeQueryParameters3D.new()


func setup(
	world, species: int, anchor: Vector3, perches: PackedVector3Array, individual: int, member: int
) -> bool:
	forest = world
	kind = species
	_perches = perches
	_rng.seed = individual
	_age = _rng.randf_range(0, 29)
	_phase = _rng.randf_range(0, TAU)
	_scan = _rng.randf_range(0.03, 0.14)
	_wait = _rng.randf_range(1.2, 4.3)
	size = _rng.randf_range(0.94, 1.04)
	temper = _rng.randf_range(0.86, 1.16)
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	var shape := SphereShape3D.new()
	shape.radius = H.WIDTH[kind] * size
	_probe.shape = shape
	_probe.collision_mask = 1
	if kind in [H.HORNBILL, H.SQUIRREL]:
		if perches.size() < 2:
			return false
		_lane = 1 if kind == H.SQUIRREL else 0
		home = perches[_lane]
		rotation.y = _heading(perches[1 - _lane] - home)
	else:
		var spot := Vector3.INF
		for attempt in 28:
			var length := (member * 0.96 + _rng.randf_range(0.10, 0.54)) + 0.15 * attempt
			var radial := Vector2.from_angle(_rng.randf_range(0, TAU)) * length
			var candidate := _floor(anchor + Vector3(radial.x, 0, radial.y))
			if _acceptable(candidate) and not _blocked(candidate):
				spot = candidate
				break
		if not spot.is_finite():
			return false
		home = spot
		rotation.y = _rng.randf_range(-PI, PI)
		_shadow()
	position = home
	_target = home
	rig = model(kind)
	rig.scale *= size
	add_child(rig)
	rig.animate(_age, _phase, 0, 0, 0)
	return true


static func model(species: int) -> Node3D:
	var actor
	if species <= H.SQUIRREL:
		actor = Small.new()
	elif species in [H.GUINEAFOWL, H.IBIS, H.HORNBILL]:
		actor = Birds.new()
	else:
		actor = Large.new()
	actor.prepare(H.IDS[species])
	return actor


func _shadow():
	_shade = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.1, 5.5) * H.WIDTH[kind] * size
	var ink := ShaderMaterial.new()
	ink.shader = Shadow
	plane.material = ink
	_shade.mesh = plane
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.position.y = 0.009
	add_child(_shade)


# Match the two triangles in each half-metre terrain square, especially for
# animals only a few centimetres high. Never ground a mouse on a canopy.
func _floor(at: Vector3) -> Vector3:
	var cell := (Vector2(at.x, at.z) * 2.0).floor() * 0.5
	var f := (Vector2(at.x, at.z) - cell) * 2.0
	var mid := cell + (Vector2.RIGHT if f.x > f.y else Vector2.DOWN) * 0.5
	at.y = forest.height_at(cell.x, cell.y) * (1 - maxf(f.x, f.y))
	at.y += forest.height_at(mid.x, mid.y) * absf(f.x - f.y)
	at.y += forest.height_at(cell.x + 0.5, cell.y + 0.5) * minf(f.x, f.y)
	return at


func _acceptable(p: Vector3) -> bool:
	if maxf(absf(p.x), absf(p.z)) > 195.0:
		return false
	if absf(p.x) < 2.42 and absf(p.z - 31.25) < 3.48:
		return false
	return p.y > (-0.04 if kind == H.IBIS else 0.022)


func _blocked(p: Vector3) -> bool:
	for other in group:
		if other != self and p.distance_squared_to(other.position) < pow(2.75 * H.WIDTH[kind], 2):
			# Give neighbours room, but let two close animals separate.
			if (
				not rig
				or (
					position.distance_squared_to(other.position)
					>= p.distance_squared_to(other.position)
				)
			):
				return true
	var clearance := maxf(H.HEIGHT[kind] * 0.65, H.WIDTH[kind] * 1.15) * size
	_probe.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * clearance)
	return not get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


func _occluded(start: Vector3, end: Vector3) -> bool:
	_ray.from = start
	_ray.to = end
	return not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _ear() -> Vector3:
	return position + Vector3.UP * H.HEIGHT[kind] * size


func hear(at: Vector3, volume: float):
	var reach: float = volume * H.HEAR[kind] * temper
	var d := position.distance_to(at)
	if d > reach:
		return
	if _occluded(_ear(), at + Vector3.UP * 0.18):
		reach *= 0.41
	if d < reach:
		# A footfall gives a rough direction, not the live position.
		_notice(at + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2)) * d)


func _warn_group():
	if H.WARN_RANGE[kind] <= 0 or _age - _last_warned < 2.5:
		return
	_last_warned = _age
	for other in group:
		if other == self or other.state in [WATCH, FLEE] or other._warning_in >= 0.:
			continue
		var d := position.distance_to(other.position)
		if d > H.WARN_RANGE[kind]:
			continue
		# A companion can infer a sector, not the original source position.
		var away := position.direction_to(_threat).rotated(
			Vector3.UP, _rng.randf_range(-0.39, 0.39)
		)
		other._warning = position + away * minf(2.1, position.distance_to(_threat))
		other._warning_in = 0.12 + 0.061 * d + _rng.randf_range(0.02, 0.34)


func _notice(where: Vector3, indirect := false):
	var d := position.distance_to(where)
	_warning_in = -1.
	_memory = H.RECOVER[kind] * temper + H.RECHECK[kind] + H.ENDURANCE[kind]
	_threat = where
	if state == WATCH:
		return
	if _arc > 0.0:
		# Keep the checked flight path and respond audibly before landing.
		state = FLEE
		return
	if state == FLEE:
		# A pursuer closing from another side can change the next leg of
		# the escape, without repeating the initial orienting animation.
		var line := position.direction_to(_target)
		var ahead := line.dot(position.direction_to(where))
		if _perches.is_empty() and ahead > 0.08 and (_turn_after <= 0. or ahead > 0.78):
			_covered = false
			_target = position
			_turn_after = 0.36
		if d < maxf(1., H.SIGHT[kind] * 0.52):
			_wait = maxf(_wait, H.ENDURANCE[kind] * 0.82)
			_budget = maxf(_budget, _retreat + H.BURST[kind] * _wait * 0.7)
		return
	if state in [SHELTER, RECHECK]:
		if d > maxf(0.82, H.SIGHT[kind] * 0.45) and d > _shelter_range * 0.78:
			# Keep watching a distant or stationary threat from safety.
			if state == RECHECK:
				state = SHELTER
			_wait = maxf(_wait, H.RECHECK[kind])
			return
		if not _perches.is_empty() and _perches[1 - _lane].distance_to(where) <= d:
			state = SHELTER
			_wait = maxf(_wait, H.RECHECK[kind])
			return
	var surprised := state in [SHELTER, RECHECK, RETURNING]
	state = WATCH
	_wait = H.DELAY[kind] / temper * (0.44 if surprised else 1.) + _rng.randf_range(0, 0.085)
	speed = 0.0
	if not indirect:
		_warn_group()


func _sense(eye: Vector3, movement: float, light: float, traces: Array[Vector4]):
	var d := _ear().distance_to(eye)
	var facing := (-basis.z).dot(_ear().direction_to(eye))
	if state in [FLEE, SHELTER, RECHECK]:
		facing = maxf(facing, -0.28)
	var sight: float = H.SIGHT[kind] * temper * (0.54 + 0.48 * clampf(light, 0, 1))
	if H.PERIOD[kind] == H.NIGHT:
		sight = H.SIGHT[kind] * temper * (1.0 - 0.16 * light)
	var motion := smoothstep(0.1, 2.0, movement)
	sight *= (0.52 + motion * 0.61) * (0.57 + 0.43 * smoothstep(-0.85, 0.12, facing))
	# Look at body height as well as the head so tiny mammals can see close movement.
	var lower := eye - Vector3.UP * 0.84
	if (
		(_ear().distance_to(lower) < maxf(sight, 0.88) or d < sight)
		and (not _occluded(_ear(), lower) or not _occluded(_ear(), eye))
	):
		_notice(eye)
		return
	if H.SCENT[kind] <= 0 or (_memory > H.RECOVER[kind] and state in [FLEE, WATCH]):
		return
	for trace in traces:
		var source := Vector3(trace.x, trace.y, trace.z)
		if position.distance_to(source) < H.SCENT[kind] * trace.w * 0.42 * temper:
			_notice(source)
			return


func _heading(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


# Probe the same rooted plants and sizes used by the leaf contact system.
# A low rosette hides a mouse, while a hog needs a much taller screen.
func _cover(p: Vector3) -> float:
	var head: Vector3 = p + Vector3.UP * H.HEIGHT[kind] * size
	if _occluded(head, _threat + Vector3.UP * 0.12):
		return 1.0
	return forest.flora.cover_at(p, head.y)


func _step_clear(at: Vector3, from: Vector3, length: float) -> bool:
	return _acceptable(at) and absf(at.y - from.y) <= length * 0.56 + 0.003 and not _blocked(at)


# Score a fan of short, physically traversable paths. Favour lateral moves
# around roots over stopping at the first obstacle or charging the threat.
func _choose(flee: bool):
	var destination := home
	if state == RETURNING and not _wayback.is_empty():
		destination = _wayback[-1]
	elif leader and position.distance_to(leader.position) > 1.65:
		destination = leader.position
	var dir := position - _threat if flee else destination - position
	dir.y = 0
	var distance: float
	if flee:
		distance = minf(maxf(0.4, _budget - _retreat), 1.1 + 0.68 * H.BURST[kind])
	elif state == RETURNING:
		distance = minf(dir.length(), H.RETURN_PACE[kind] * _rng.randf_range(2.8, 4.6))
	else:
		distance = H.PACE[kind] * _wait
		if dir.length() < 1.2:
			dir = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf_range(-PI, PI))
	if dir.is_zero_approx():
		dir = -basis.z
	var best := -INF
	_target = position
	_covered = false
	var flip := -1.0 if _rng.randf() < 0.5 else 1.0
	var danger := position.distance_to(_threat)
	var steps := maxi(1, ceili(distance / clampf(H.WIDTH[kind] * 1.6, 0.12, 0.28)))
	var step := distance / steps
	for turn in [0.0, 0.54, -0.54, 1.08, -1.08, 1.55, -1.55, 1.94, -1.94, PI]:
		if flee and absf(turn) > 1.6 and best > 0.:
			break
		var line := dir.normalized().rotated(Vector3.UP, turn * flip)
		var last := position
		for i in steps:
			var ground := _floor(position + line * (i + 1) * step)
			if not _step_clear(ground, last, step):
				break
			if flee and ground.distance_to(_threat) < danger - minf(0.16, danger * 0.09):
				break
			last = ground
		var travel := position.distance_to(last)
		if travel < 0.04:
			continue
		var score := travel * (1.0 - absf(turn) * 0.24)
		var cover := 0.
		if flee:
			var gain := last.distance_to(_threat) - danger
			cover = _cover(last)
			score = gain * 0.72 + travel * 0.36 + cover * minf(travel, distance) * 0.91
			if forest.path_distance(last.x, last.z) < 1.36:
				score -= travel * 0.15
			if leader and leader.state in [FLEE, SHELTER]:
				score += (
					0.21 * (position.distance_to(leader._target) - last.distance_to(leader._target))
				)
		elif state == RETURNING:
			score = position.distance_to(destination) - last.distance_to(destination)
		if score > best:
			best = score
			_target = last
			_covered = cover > 0.5
		if best > distance * (1.67 if flee else 0.90):
			break


func _swoop(start: Vector3, end: Vector3, t: float) -> Vector3:
	var at := start.lerp(end, t)
	at.y += sin(PI * t) * minf(2.35, start.distance_to(end) * 0.33)
	return at


func _clear_flight(end: Vector3) -> bool:
	var start := position
	var n := maxi(4, ceili(position.distance_to(end) / 0.55))
	var clearance: float = H.HEIGHT[kind] * size * 0.56
	var wing := position.direction_to(end).cross(Vector3.UP).normalized() * 0.39 * size
	for i in n:
		var next := _swoop(position, end, (i + 1.) / n)
		if next.y + 0.04 < forest.height_at(next.x, next.z):
			return false
		# Check the chest and both wings against solid trunks and boulders.
		for side in [-1., 0., 1.]:
			var offset: Vector3 = Vector3.UP * clearance + wing * side
			if _occluded(start + offset, next + offset):
				return false
		start = next
	return true


func _ibis_escape() -> bool:
	# Take a rising arc across low vegetation or water. Require a dry or
	# shallow landing and a clear approach through the actual trees.
	var away := position - _threat
	away.y = 0
	if away.is_zero_approx():
		away = -basis.z
	for angle in [0., 0.55, -0.55, 1.13, -1.13]:
		var line := away.normalized().rotated(Vector3.UP, angle)
		for fraction in [1., 0.68, 0.43]:
			var end := _floor(position + line * _budget * fraction)
			if not _acceptable(end) or _blocked(end) or not _clear_flight(end):
				continue
			_target = end
			_departure = position
			_arc = 0.001
			return true
	return false


func _perch(destination: int) -> bool:
	if destination == _lane:
		return false
	var end := _perches[destination]
	if kind == H.HORNBILL:
		if not _clear_flight(end):
			return false
		_departure = position
		_arc = 0.001
	_lane = destination
	_target = end
	return true


func _depart(flee: bool):
	state = FLEE if flee else FORAGE
	_wait = H.ENDURANCE[kind] * temper if flee else _rng.randf_range(0.8, 2.7)
	_pause = 0.
	_attempts = 0
	if not _perches.is_empty():
		var next := 0 if flee and kind == H.SQUIRREL else 1 - _lane
		var exposed := (
			flee
			and kind == H.HORNBILL
			and _perches[next].distance_to(_threat) + 0.18 < position.distance_to(_threat)
		)
		if exposed or not _perch(next):
			_rest()
		return
	if flee:
		_retreat = 0.
		_budget = H.BURST[kind] * _wait * 0.82 * size
		if kind == H.IBIS and _ibis_escape():
			_remember_turn()
			return
		_escape_leg()
	else:
		_choose(false)


func _remember_turn():
	if _wayback.is_empty() or _wayback[-1].distance_to(position) > 0.24:
		_wayback.append(position)
		if _wayback.size() > 18:
			_wayback.remove_at(0)


func _escape_leg():
	_remember_turn()
	_choose(true)
	if _target == position:
		_rest()


func _rest():
	speed = 0.0
	if state == FLEE:
		state = SHELTER
		_wait = H.RECOVER[kind] * temper
		_shelter_range = position.distance_to(_threat)
		_memory = _wait + H.RECHECK[kind] + 1.2
	else:
		state = REST
		_wayback.clear()
		_wait = _rng.randf_range(1.65, 5.6)
		if kind == H.HORNBILL:
			_wait *= 2.9


func _return_leg():
	if not _perches.is_empty():
		if not _perch(0 if kind == H.HORNBILL else 1):
			_rest()
		return
	while not _wayback.is_empty() and _wayback[-1].distance_to(position) < 0.22:
		_wayback.remove_at(_wayback.size() - 1)
	# Reuse each previously cleared arc when an ibis has crossed open
	# water, even when a second disturbance interrupted its first escape.
	if kind == H.IBIS and not _wayback.is_empty():
		var roost := _wayback[-1]
		if position.distance_to(roost) > 2. and _clear_flight(roost) and not _blocked(roost):
			_target = roost
			_departure = position
			_arc = 0.001
			return
	if _wayback.is_empty() and home.distance_to(position) < 0.62:
		_rest()
		return
	_choose(false)
	if position.distance_to(_target) < 0.05:
		_attempts += 1
		_pause = _rng.randf_range(0.32, 0.66)
	else:
		_attempts = 0
	if _attempts >= 3:
		_rest()


func _arrived():
	if state == FLEE and _perches.is_empty():
		if (
			_wait > 0.
			and _retreat < _budget - 0.05
			and (not _covered or _retreat < H.ESCAPE[kind] * _budget)
		):
			_escape_leg()
			return
	if state == RETURNING and _perches.is_empty():
		_pause = _rng.randf_range(0.31, 0.85)
		speed = 0.
		_return_leg()
	else:
		_rest()


func _travel(delta: float):
	var dir := _target - position
	if dir.length() < 0.006 and _arc <= 0.0:
		_arrived()
		return
	var heading := _heading(dir)
	rotation.y = rotate_toward(rotation.y, heading, H.TURN[kind] * delta)
	if absf(angle_difference(rotation.y, heading)) > 0.42:
		speed = 0.0
		return
	var pace: float = H.BURST[kind] if state == FLEE or _arc > 0.0 else H.PACE[kind]
	if state == RETURNING and _arc <= 0.:
		pace = H.RETURN_PACE[kind]
	speed = move_toward(speed, pace * size, delta * H.ACCEL[kind])
	var before := position
	if _arc > 0.0:
		var span := maxf(_departure.distance_to(_target), 0.01)
		_arc = minf(1.0, _arc + delta * speed / span)
		position = _swoop(_departure, _target, _arc)
		_flight = smoothstep(0.0, 0.12, _arc) * (1.0 - smoothstep(0.88, 1.0, _arc))
		if _arc >= 1.0:
			_arc = 0
			if state == RETURNING:
				_arrived()
			else:
				_rest()
	elif not _perches.is_empty():
		position = position.move_toward(_target, delta * speed)
	else:
		# Even infrequent distant ticks must not skip a thin root.
		var remaining := delta * speed
		while remaining > 0.0001:
			var step := minf(remaining, 0.10)
			var next := _floor(position.move_toward(_target, step))
			if not _step_clear(next, position, step):
				_covered = false
				_arrived()
				return
			position = next
			remaining -= step
		if state == FLEE:
			_retreat += position.distance_to(before)
			if _wait <= 0.0 or _retreat >= _budget:
				_rest()
	_phase += (
		position.distance_to(before)
		* TAU
		/ (H.STRIDE[kind] * size * (1.6 if state == FLEE else 1.0))
	)


func _look_back(delta: float, wide: bool):
	var center := _heading(_threat - position)
	var arc := (0.94 if wide else 0.21) * sin(_age * TAU / H.RECHECK[kind])
	rotation.y = rotate_toward(rotation.y, center + arc, H.TURN[kind] * delta * 0.49)


func tick(delta: float, eye: Vector3, movement: float, light: float, traces: Array[Vector4]):
	_age += delta
	_wait -= delta
	_scan -= delta
	_turn_after -= delta
	_pause -= delta
	_memory = maxf(0., _memory - delta)
	if _memory <= 0. and state in [REST, FORAGE, RETURNING]:
		_threat = Vector3.ZERO
	if _warning_in >= 0.:
		_warning_in -= delta
		if _warning_in <= 0.:
			_notice(_warning, true)
	if _scan <= 0.0:
		_scan = 0.125
		_sense(eye, movement, light, traces)
	if state in [FORAGE, FLEE, RETURNING]:
		if state == RETURNING and _wait <= 0. and _arc <= 0. and _perches.is_empty():
			_rest()
		elif state == RETURNING and _pause > 0.:
			if _memory > 0.:
				_look_back(delta, false)
		else:
			_travel(delta)
	elif state == WATCH:
		rotation.y = rotate_toward(rotation.y, _heading(_threat - position), H.TURN[kind] * delta)
		if _wait <= 0:
			_depart(true)
	elif state == SHELTER:
		_look_back(delta, false)
		if _wait <= 0.:
			state = RECHECK
			_wait = H.RECHECK[kind]
	elif state == RECHECK:
		_look_back(delta, true)
		if _wait <= 0.:
			state = RETURNING
			_wait = 9. + 2.5 * position.distance_to(home) / H.RETURN_PACE[kind]
			_return_leg()
	elif _wait <= 0.0:
		if _rng.randf() < H.activity(kind, forest.clock.hour) * (1.0 - 0.50 * forest.weather.rain):
			_depart(false)
		else:
			_wait = _rng.randf_range(2.5, 6.5)
	var vigilance := 1.0 if state in [WATCH, FLEE, SHELTER, RECHECK] else 0.0
	if state == RETURNING:
		var fading := clampf(_memory / H.RECHECK[kind], 0., 1.)
		vigilance = (0.73 if _pause > 0.0 else 0.40) + 0.26 * fading
	alarm = move_toward(alarm, vigilance, delta * 7.)
	if _shade:
		_shade.visible = _arc <= 0 and position.y > 0.0
		if speed > 0.0 or _last_yaw != rotation.y:
			_last_yaw = rotation.y
			var reach: float = H.WIDTH[kind] * 1.7
			var front := _floor(position - basis.z * reach)
			var back := _floor(position + basis.z * reach)
			var left := _floor(position - basis.x * reach)
			var right := _floor(position + basis.x * reach)
			rotation.x = atan2(front.y - back.y, reach * 2)
			rotation.z = atan2(right.y - left.y, reach * 2)
	var motion := clampf(speed / H.BURST[kind], 0, 1)
	if speed > 0:
		motion = 0.28 + 0.72 * motion
	rig.animate(_age, _phase, motion, alarm, _flight)
