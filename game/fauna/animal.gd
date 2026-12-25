extends Node3D
## A resident remembers a disturbance and chooses a retreat once. The
## fleeing animal cannot keep tracking a hidden player through the forest.
const H := preload("res://fauna/habitats.gd")
const Small := preload("res://fauna/small.gd")
const Birds := preload("res://fauna/birds.gd")
const Large := preload("res://fauna/ungulates.gd")
const Shadow := preload("res://fauna/shadow.gdshader")
enum { REST, FORAGE, WATCH, FLEE, SHELTER }

var forest
var kind: int
var leader: Node3D
var group := []
var accumulated := 0.0
var _last_yaw := INF
var rig: Node3D
var home := Vector3.ZERO
var state := REST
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
	if absf(p.x) < 2.42 and absf(p.z - 31.25) < 3.48:
		return false
	return p.y > (-0.04 if kind == H.IBIS else 0.022)


func _blocked(p: Vector3) -> bool:
	for other in group:
		if other != self and p.distance_squared_to(other.position) < pow(2.75 * H.WIDTH[kind], 2):
			# Give neighbours room, but let two close animals separate.
			if (
				not rig
				or position.distance_squared_to(other.position) >= p.distance_squared_to(other.position)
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
	if state in [FLEE, WATCH] or _arc > 0.0:
		return
	var reach: float = volume * H.HEAR[kind] * temper
	var d := position.distance_to(at)
	if d > reach:
		return
	if _occluded(_ear(), at + Vector3.UP * 0.18):
		reach *= 0.41
	if d < reach:
		# A footfall gives a rough direction, not the live position.
		_notice(at + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2)) * d)


func _notice(where: Vector3):
	if state == SHELTER and position.distance_to(where) > H.SIGHT[kind] * 0.56:
		return
	state = WATCH
	_threat = where
	_wait = H.DELAY[kind] / temper + _rng.randf_range(0, 0.085)
	speed = 0.0


func _sense(eye: Vector3, movement: float, light: float, traces: Array[Vector4]):
	if state in [FLEE, WATCH] or _arc > 0.0:
		return
	var d := _ear().distance_to(eye)
	var facing := (-basis.z).dot(_ear().direction_to(eye))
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
	if H.SCENT[kind] <= 0:
		return
	for trace in traces:
		var source := Vector3(trace.x, trace.y, trace.z)
		if position.distance_to(source) < H.SCENT[kind] * trace.w * 0.42 * temper:
			_notice(source)
			return


func _heading(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _choose(flee: bool):
	var dir := position - _threat if flee else home - position
	dir.y = 0
	if not flee and leader and leader.position.distance_to(position) > 1.55:
		dir = leader.position - position
		dir.y = 0
	elif not flee and dir.length() < 1.2:
		dir = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf_range(-PI, PI))
	if dir.is_zero_approx():
		dir = -basis.z
	var distance: float = H.BURST[kind] * _wait * 0.83 if flee else H.PACE[kind] * _wait
	var best := 0.0
	_target = position
	var flip := -1.0 if _rng.randf() < 0.5 else 1.0
	for turn in [0.0, 0.48, -0.48, 1.0, -1.0, 1.53, -1.53, 2.15, -2.15, PI]:
		var line := dir.normalized().rotated(Vector3.UP, turn * flip)
		var last := position
		var step := maxf(0.12, minf(0.36, distance / 6))
		for i in ceili(distance / step):
			var ground := _floor(position + line * (i + 1) * step)
			if not _acceptable(ground) or absf(ground.y - last.y) > step * 0.47:
				break
			if _blocked(ground):
				break
			last = ground
		var score := position.distance_to(last) * (1.0 - absf(turn) * 0.24)
		if flee and forest.path_distance(last.x, last.z) > 1.45:
			score *= 1.32
		if score > best:
			best = score
			_target = last
		if best > 0.83 * distance:
			break


func _depart(flee: bool):
	state = FLEE if flee else FORAGE
	_wait = H.ENDURANCE[kind] * temper if flee else _rng.randf_range(0.8, 2.7)
	if not _perches.is_empty():
		_lane = 1 - _lane
		_target = _perches[_lane]
		_wait = 9.0
	else:
		_choose(flee)
	if kind == H.HORNBILL or (kind == H.IBIS and flee and position.distance_to(_target) > 2.0):
		_departure = position
		_arc = 0.001


func _rest():
	speed = 0.0
	if state == FLEE:
		state = SHELTER
		_wait = H.RECOVER[kind] * temper
	else:
		state = REST
		_wait = _rng.randf_range(1.65, 5.6)
		if kind == H.HORNBILL:
			_wait *= 2.9


func _travel(delta: float):
	var dir := _target - position
	var distance := dir.length()
	if distance < 0.006 and _arc <= 0.0:
		_rest()
		return
	var heading := _heading(dir)
	rotation.y = rotate_toward(rotation.y, heading, H.TURN[kind] * delta)
	if absf(angle_difference(rotation.y, heading)) > 0.42:
		speed = 0.0
		return
	var pace: float = H.BURST[kind] if state == FLEE or _arc > 0.0 else H.PACE[kind]
	speed = move_toward(speed, pace * size, delta * H.ACCEL[kind])
	var before := position
	if _arc > 0.0:
		var span := maxf(_departure.distance_to(_target), 0.01)
		_arc = minf(1.0, _arc + delta * speed / span)
		position = _departure.lerp(_target, _arc)
		position.y += sin(PI * _arc) * minf(2.35, span * 0.33)
		_flight = smoothstep(0.0, 0.12, _arc) * (1.0 - smoothstep(0.88, 1.0, _arc))
		if _arc >= 1.0:
			_arc = 0
			_rest()
	elif not _perches.is_empty():
		position = position.move_toward(_target, delta * speed)
	else:
		var next := _floor(position.move_toward(_target, delta * speed))
		if _blocked(next) or not _acceptable(next):
			_rest()
			return
		position = next
	_phase += position.distance_to(before) * TAU / (H.STRIDE[kind] * size * (1.6 if state == FLEE else 1.0))


func tick(delta: float, eye: Vector3, movement: float, light: float, traces: Array[Vector4]):
	_age += delta
	_wait -= delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.125
		_sense(eye, movement, light, traces)
	if state in [FORAGE, FLEE]:
		_travel(delta)
	elif state == WATCH:
		rotation.y = rotate_toward(rotation.y, _heading(_threat - position), H.TURN[kind] * delta)
		if _wait <= 0:
			_depart(true)
	elif _wait <= 0.0:
		if state == SHELTER:
			_rest()
		elif _rng.randf() < H.activity(kind, forest.clock.hour) * (1.0 - 0.50 * forest.weather.rain):
			_depart(false)
		else:
			_wait = _rng.randf_range(2.5, 6.5)
	alarm = move_toward(alarm, 1.0 if state in [WATCH, FLEE] else 0.0, delta * 7.0)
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
