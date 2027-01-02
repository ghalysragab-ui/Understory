extends Node3D
## A persistent crew owns its four character rigs and health records.
## Vehicles and walking paths can change independently of those slots.
const Ranger := preload("res://forest/ranger_art.gd")
const Health := preload("res://forest/ranger_health.gd")
const Lodge := preload("res://forest/lodge.gd")
const Routes := preload("res://forest/patrol_routes.gd")
const COUNT := 8
const CREW := 4
const MAX_HP := int(Health.MAX_HP)
const NEAR := 72.
const FOOT_SPEED := 6.25
const INVESTIGATION_SPEED := 3.7
const SEARCH_SPEED := 4.5
const FOLLOW_GAP := [.78, 1.4, 1.7, 2.8]
const FOLLOW_SIDE := [0., 1.5, -1.5, .25]
const OPEN_SIDE := [0., 1.85, -1.85, .45]
const SEARCH_AREA := 100.
# Leave room for the rearmost passenger beyond the 200 m car horizon.
const DEPARTURE := 204.
enum { DRIVING, INVESTIGATING, PURSUING, RETURNING, APPROACH, TRACKING, RECOVERING }


class Walker:
	var at: Vector3
	var forward: Vector3
	var door: Vector3
	var goal: Vector3
	var speed := 0.
	var steer := 1.
	var wait := 0.
	var blocked := Vector3.ZERO


class Patrol:
	var id: int
	var enabled := true
	var departing := false
	var mode := DRIVING
	var path: Curve2D
	var length: float
	var cruise: float
	var cursor: float
	var at: Vector3
	var forward: Vector3
	var speed: float
	var check_road := 0.
	var remaining := 0.
	var sectors := PackedVector3Array()
	var origin := Vector3.ZERO
	var arranged := false
	var timer := 0.
	var focus := Vector3.ZERO
	var linger := 0.
	var closest := 20000.
	var extended := false
	var sweep := PackedVector3Array()
	var crew: Array[Walker] = []
	# Seats survive boarding, dismounting and the replacement of visual rigs.
	var conditions: Array[Health] = []
	var models: Array[Ranger] = []
	var fallen := PackedVector3Array()
	var taken := false
	var road := 0
	var detour := PackedVector2Array()

	func _init() -> void:
		models.resize(CREW)
		fallen.resize(CREW)
		for i in CREW:
			conditions.append(Health.new())

	func on_duty() -> bool:
		for state in conditions:
			if state.hp > 0.:
				return true
		return false

	func sample(metres: float) -> Vector3:
		var d := length - absf(length - fposmod(metres, length * 2.))
		var p := path.sample_baked(d)
		return Vector3(p.x, 0., p.y)


var day := 0
var _seed := 0
var _roads: Array = []
var _routes := Routes.new()
var pursuing := -1
var elapsed := 0.
var _units: Array[Patrol] = []
var _world
var _car := PhysicsShapeQueryParameters3D.new()
var _body := PhysicsShapeQueryParameters3D.new()


func configure(world, patrol_seed: int, start := 0.) -> void:
	for u in _units:
		for model in u.models:
			if model:
				model.queue_free()
	_units.clear()
	_seed = patrol_seed
	day = 0
	pursuing = -1
	elapsed = start
	_world = world
	var capsule := CapsuleShape3D.new()
	capsule.radius = .255
	capsule.height = 1.35
	_body.shape = capsule
	_body.collision_mask = 1
	var car := SphereShape3D.new()
	car.radius = .74
	_car.shape = car
	_car.collision_mask = 1
	# Follow the existing mapped roads. The first route skirts the marsh
	# on the dry side, joining the Copper trail and the western extension.
	var west: PackedVector2Array = world.route.slice(7, 15)
	west.reverse()
	west.append_array(world.extension.slice(1, 6))
	west[8].y += .9 # Clearance around a wide buttress at the fork.
	var paths: Array = world.expeditions
	west.append_array(PackedVector2Array([
		Vector2(-69, 20), Vector2(-71.5, 16.5), Vector2(-75, 16.5),
		Vector2(-76.5, 15), Vector2(-79, 14.5), Vector2(-82, 14), Vector2(-84, 15),
		Vector2(-89, 15.5), Vector2(-92, 13), Vector2(-93, 9)
	]))
	west.append_array(world.extension.slice(11, 13))
	west.append_array(world.frontier.slice(0, 6))
	west.append_array(PackedVector2Array([Vector2(-163, -32), Vector2(-177, -44)]))
	west.append_array(paths[1].slice(1, 23))
	_roads = [
		west, world.frontier.slice(35, 74),
		paths[17].slice(0, 160), paths[19],
		paths[36], paths[37],
		paths[1].slice(121, 308), paths[26].slice(0, 190)
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = patrol_seed
	for i in COUNT:
		var u := Patrol.new()
		u.id = i
		u.cruise = rng.randf_range(5.4, 7.2)
		u.road = i
		_route(u, _roads[i])
		u.cursor = fposmod(rng.randf() * 2. * u.length + elapsed * u.cruise, 2. * u.length)
		u.at = u.sample(u.cursor)
		u.forward = _tangent(u)
		u.speed = u.cruise
		_units.append(u)


func _route(u: Patrol, line: PackedVector2Array) -> void:
	u.path = Curve2D.new()
	u.path.bake_interval = 3.
	for p in line:
		u.path.add_point(p)
	u.length = u.path.get_baked_length()


func _tangent(u: Patrol) -> Vector3:
	var p := u.sample(u.cursor - 1.)
	var q := u.sample(u.cursor + 1.)
	return p.direction_to(q) if p.distance_squared_to(q) > .0001 else u.at.direction_to(q)


func _ground(p: Vector3) -> Vector3:
	var deck := Vector3(p.x, .55, p.z)
	if (absf(p.x) <= 2.25 and absf(p.z - 31.25) < 3.25) or Lodge.on_boards(deck):
		return deck
	return _world.surface_point(p)


func _dry(p: Vector3) -> bool:
	return p.y >= .025 or _world.surface_at(p) != "water"


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0., v.z)


func _seat(u: Patrol, i: int, side: float) -> Vector3:
	var right := u.forward.cross(Vector3.UP)
	return u.at + right * (side if i % 2 else -side) - u.forward * (.96 if i >= 2 else 0.)


func _car_info(u: Patrol) -> Dictionary:
	return {
		"group": u.id, "position": _ground(u.at), "forward": u.forward, "speed": u.speed,
		"mounted": u.crew.is_empty() and u.on_duty(), "vacant": not u.on_duty() and not u.taken, "pursuing": u.mode == PURSUING,
		"investigating": u.mode == INVESTIGATING or u.mode == APPROACH, "returning": u.mode == RETURNING,
		"recovering": u.mode in [TRACKING, RECOVERING],
		"extended": u.extended, "focus": u.focus
	}


func nearby_cars(player_pos: Vector3, radius: float) -> Array:
	var cars := []
	for u in _units:
		if u.enabled and not u.taken and _flat(u.at - player_pos).length_squared() <= radius * radius:
			cars.append(_car_info(u))
	return cars


func members(group: int) -> Array:
	var team := []
	if group < 0 or group >= _units.size():
		return team
	var u := _units[group]
	var data := _car_info(u)
	for i in CREW:
		var person := data.duplicate()
		person.member = i
		var state := u.conditions[i]
		person.hp = state.hp
		person.bleeding = state.left
		person.art = u.models[i]
		if state.hp == 0.:
			person.pursuing = false
			person.investigating = false
			person.returning = false
			person.recovering = false
			person.mounted = false
			person.speed = 0.
			person.position = u.fallen[i]
		elif u.crew.is_empty():
			person.position = _seat(u, i, .32)
			person.position.y = data.position.y
		else:
			var w := u.crew[i]
			person.position = w.at
			person.forward = w.forward
			person.speed = w.speed
		team.append(person)
	return team


func nearby(player_pos: Vector3, radius: float) -> Array:
	var persons := []
	for u in _units:
		if not u.enabled:
			continue
		if u.crew.is_empty() and _flat(u.at - player_pos).length_squared() > (radius + 2.) ** 2:
			continue
		for person in members(u.id):
			if person.hp == 0.:
				continue
			if player_pos.distance_squared_to(person.position) <= radius * radius:
				persons.append(person)
	return persons


func condition(group: int, member: int) -> Health:
	return _units[group].conditions[member]


func vacant(group: int) -> bool:
	return off_duty(group) and not _units[group].taken


func off_duty(group: int) -> bool:
	return group >= 0 and group < _units.size() and not _units[group].on_duty()


func take_car(group: int) -> void:
	if vacant(group):
		_units[group].taken = true


func _defeated(u: Patrol, i: int) -> void:
	var at := _ground(_seat(u, i, 1.27)) if u.crew.is_empty() else u.crew[i].at
	u.fallen[i] = at
	if u.models[i]:
		u.models[i].hide()
	if u.on_duty():
		return
	if pursuing == u.id:
		pursuing = -1
	_board(u)
	u.speed = 0.
	u.departing = false
	u.remaining = 0.


func apply_points(group: int, member: int, points: float, color: int) -> void:
	var state := condition(group, member)
	if state.hp <= 0.:
		return
	state.apply(points, color)
	if state.hp == 0.:
		_defeated(_units[group], member)


# A partial crew keeps its exact route, car, movement and surviving health.
# Replace only missing slots at the current location of their teammates.
func next_day(today: int) -> void:
	if today <= day:
		return
	day = today
	for u in _units:
		if not u.on_duty():
			_redeploy(u)
		var anchor := -1
		for i in CREW:
			if u.conditions[i].hp > 0.:
				anchor = i
				break
		for i in CREW:
			if u.conditions[i].hp > 0.:
				continue
			u.conditions[i] = Health.new()
			u.fallen[i] = Vector3.ZERO
			if u.models[i]:
				u.models[i].hide()
			if not u.crew.is_empty():
				var w := u.crew[i]
				w.at = _free_spot(u, u.crew[anchor].at)
				w.goal = w.at
				w.wait = 0.
				w.speed = 0.
				w.forward = u.crew[anchor].forward


func _redeploy(u: Patrol) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, day, u.id])
	var previous := u.at
	var original := [u.path, u.length, u.road, u.cursor, u.arranged]
	u.taken = false
	u.enabled = true
	u.check_road = 0.
	for attempt in 64:
		u.road = rng.randi_range(0, _roads.size() - 1)
		_route(u, _roads[u.road])
		u.cursor = rng.randf() * 2. * u.length
		u.at = u.sample(u.cursor)
		if u.at.distance_squared_to(previous) < 30. * 30. or not _dry(_ground(u.at)):
			continue
		if not _clear(_ground(u.at)) or not _road_clear(u):
			continue
		if _units.any(func(other): return other != u and other.at.distance_squared_to(u.at) < 100.):
			continue
		u.arranged = false
		u.detour.clear()
		u.forward = _tangent(u)
		u.speed = u.cruise
		return
	# Keep the previous road if the streamed terrain rejects every candidate.
	u.path = original[0]
	u.length = original[1]
	u.road = original[2]
	u.cursor = original[3]
	u.arranged = original[4]
	u.at = previous
	u.speed = u.cruise


# Materialize a character once, then pose the same node for every transition.
func _model(u: Patrol, i: int) -> Ranger:
	if not u.models[i]:
		var model := Ranger.new()
		add_child(model)
		model.setup(u.id * CREW + i)
		u.models[i] = model
	return u.models[i]


func sync_riders(fleet) -> void:
	for u in _units:
		if not u.crew.is_empty() or not u.on_duty():
			continue
		var car: Node3D = fleet.visual(u.id)
		for i in CREW:
			if u.conditions[i].hp <= 0.:
				continue
			if not u.enabled or not car or not car.is_visible_in_tree():
				if u.models[i]:
					u.models[i].hide()
				continue
			var model := _model(u, i)
			model.pose_seated(i)
			model.global_position = car.to_global(Vector3(-.32 if i % 2 == 0 else .32, .911, .96 if i > 1 else 0.))
			model.global_rotation = car.global_rotation
			model.show()


func _show_fallen(u: Patrol, i: int, player: Vector3) -> void:
	if u.fallen[i].distance_squared_to(player) > NEAR * NEAR:
		if u.models[i]:
			u.models[i].hide()
		return
	var model := _model(u, i)
	model.position = u.fallen[i]
	model.rotation = Vector3(0., i * 1.57, 0.)
	model.pose_defeated()
	model.show()


func tick(delta: float, player_pos: Vector3, count := COUNT, last_known := Vector3.INF) -> void:
	elapsed += delta
	# Keep a group currently away from its car on duty through a shift
	# change. A distant road takes the spare slot again once they board.
	var off := COUNT - clampi(count, 0, COUNT)
	for i in range(COUNT - 1, -1, -1):
		var u := _units[i]
		for slot in CREW:
			var state := u.conditions[slot]
			if state.hp > 0. and state.hp < Health.MAX_HP:
				state.advance(delta, u.mode == PURSUING)
				if state.hp == 0.:
					_defeated(u, slot)
			if state.hp == 0.:
				_show_fallen(u, slot, player_pos)
		u.enabled = off == 0 or u.mode != DRIVING or u.departing or not u.on_duty()
		if not u.on_duty():
			continue
		if not u.enabled:
			off -= 1
			continue
		if u.crew.is_empty():
			_drive(u, delta, player_pos)
			if u.departing and _flat(player_pos - u.at).length_squared() > DEPARTURE * DEPARTURE:
				u.departing = false
		else:
			_walk(u, delta, player_pos, last_known)


func _road_clear(u: Patrol) -> bool:
	# Probe upcoming tyre positions, following bends in the same manner
	# as a player's cart. A low root between the axles is passable.
	for axle in [.36, 1.21, 2.06]:
		var p := _ground(u.sample(u.cursor + axle))
		if not _dry(p):
			return false
		_car.transform.origin = p + Vector3.UP * 1.06
		if not get_world_3d().direct_space_state.intersect_shape(_car, 1).is_empty():
			return false
	return true


func _drive(u: Patrol, dt: float, player: Vector3) -> void:
	var relative := _flat(player - u.at)
	var tracking := u.mode == TRACKING
	if tracking and dt <= 0.:
		return
	if tracking and (_flat(u.at - u.focus).length_squared() <= 10. * 10. or u.remaining < .3):
		_approach_on_foot(u)
		return
	if (u.mode == DRIVING or tracking) and relative.length_squared() > NEAR * NEAR:
		# No terrain, physics or rigs for distant cars.
		var travel := u.cruise * dt
		if tracking:
			travel = minf(travel, u.remaining)
			u.remaining -= travel
		u.cursor = fposmod(u.cursor + travel, 2. * u.length)
		u.at = u.sample(u.cursor)
		u.forward = _tangent(u)
		u.speed = u.cruise
		return
	var goal := _tangent(u)
	var turn := u.forward.signed_angle_to(goal, Vector3.UP)
	u.forward = u.forward.rotated(Vector3.UP, clampf(turn, -2.5 * dt, 2.5 * dt)).normalized()
	var speed := u.cruise * clampf(u.forward.dot(goal), 0., 1.)
	if u.mode == APPROACH or tracking:
		speed = minf(8., speed * 1.24) * smoothstep(0., 3., u.remaining)
		u.timer = u.timer + dt if speed < .25 else 0.
		if u.remaining < .3 or u.timer > 1.7 or (not tracking and relative.length_squared() < 3. * 3.):
			_approach_on_foot(u)
			return
	if relative.length_squared() < 25. and absf(relative.dot(u.forward.cross(Vector3.UP))) < 1.35:
		var ahead := relative.dot(u.forward)
		if u.departing and ahead > 0. and ahead < 2.7 and u.speed < .1 and u.forward.dot(goal) > .99:
			# The visitor is standing in the lane. Depart the other way.
			u.cursor = 2. * u.length - u.cursor
			return
		if ahead > (0. if u.departing else -.75):
			speed *= smoothstep(2.65, 5., ahead)
	u.check_road -= dt
	if speed > .01 and u.check_road <= 0.:
		u.check_road = .12
		if not _road_clear(u):
			if u.mode == APPROACH or tracking:
				_approach_on_foot(u)
				return
			# A rock or a flooded road forces a turn back, never a jump.
			u.cursor = 2. * u.length - u.cursor
			u.speed = 0.
			return
	u.speed = move_toward(u.speed, speed, 16. * dt)
	u.cursor = fposmod(u.cursor + u.speed * dt, 2. * u.length)
	u.at = u.sample(u.cursor)
	if u.mode == APPROACH or tracking:
		u.remaining = maxf(0., u.remaining - u.speed * dt)


func _clear(at: Vector3, from := Vector3.INF) -> bool:
	if not _dry(at):
		return false
	var moving := from.is_finite()
	_body.transform.origin = (from if moving else at) + Vector3.UP
	_body.motion = (at - from) if moving else Vector3.ZERO
	var space := get_world_3d().direct_space_state
	if moving:
		return absf(at.y - from.y) <= .52 and space.cast_motion(_body)[0] >= 1.
	return space.intersect_shape(_body, 1).is_empty()


func _free_spot(u: Patrol, target: Vector3) -> Vector3:
	for i in 32:
		var angle := 2.4 * i
		var p := _ground(target + .6 * sqrt(i) * Vector3(cos(angle), 0., sin(angle)))
		if not _clear(p) or _in_car(u, p):
			continue
		var free := true
		for w in u.crew:
			if _flat(p - w.at).length_squared() < .54:
				free = false
				break
		if free:
			return p
	return _ground(target)


func _in_car(u: Patrol, at: Vector3) -> bool:
	var d := at - u.at
	return absf(d.dot(u.forward.cross(Vector3.UP))) < .91 and absf(d.dot(u.forward) + .19) < 1.69


func _dismount(u: Patrol, positions: Array = []) -> void:
	if not u.crew.is_empty():
		return
	u.speed = 0.
	for i in CREW:
		var w := Walker.new()
		w.forward = u.forward
		w.door = _free_spot(u, _seat(u, i, 1.18))
		w.at = _free_spot(u, positions[i]) if positions.size() == CREW else w.door
		w.goal = w.at
		w.steer = -1. if i % 2 else 1.
		u.crew.append(w)


func _board(u: Patrol) -> void:
	for model in u.models:
		if model:
			model.hide()
	u.crew.clear()
	u.mode = DRIVING
	u.timer = 0.
	u.linger = 0.
	u.extended = false
	u.sectors.clear()
	u.sweep.clear()


func investigate(pos: Vector3, group: int) -> bool:
	if not pos.is_finite() or group < 0 or group >= _units.size():
		return false
	var u := _units[group]
	if not u.enabled or u.extended or u.mode in [PURSUING, TRACKING, RECOVERING] or u.departing or not u.on_duty():
		return false
	# A repeat of the same sound should not send the team back to the
	# first waypoint or keep a car turning around on its approach.
	var sweeping := u.mode == INVESTIGATING and (not u.sweep.is_empty() or not u.sectors.is_empty())
	if (u.mode == APPROACH or sweeping) and _flat(u.origin - pos).length_squared() < 25.:
		return false
	_search(u, pos, false)
	return true


func inspect_wildlife(group: int, point: Vector3) -> bool:
	var u := _units[group]
	if not u.enabled or u.departing or not u.on_duty() or u.mode in [PURSUING, TRACKING, RECOVERING]:
		return false
	if u.extended:
		return searching_area(group, point)
	_search(u, point, true)
	return true


func searching_area(group: int, point: Vector3) -> bool:
	var u := _units[group]
	return u.mode == INVESTIGATING and u.extended and _flat(u.origin - point).length_squared() <= SEARCH_AREA * SEARCH_AREA


# Track the vehicle independently of the player's location and the patrol's
# last sighting. Use the road network for long trips and walk the last stretch.
func follow_car(group: int, at: Vector3) -> void:
	var u := _units[group]
	if not u.on_duty() or u.departing or u.mode in [PURSUING, RETURNING, INVESTIGATING, APPROACH]:
		return
	u.focus = at
	var distance := _flat(u.at - at).length()
	var moved := _flat(u.origin - at).length() > 40.
	if u.mode == RECOVERING:
		if moved and distance > 60.:
			_return(u)
		return
	if u.mode == TRACKING and not moved:
		return
	u.origin = at
	u.timer = 0.
	u.mode = TRACKING
	if distance > 24.:
		var path := _routes.route(_world, u.at, at)
		if path.size() > 1 and path[0].distance_to(path[-1]) > 10.:
			# Retain the actual trail as this crew's beat after collection.
			u.detour = path
			u.arranged = false
			_route(u, path)
			u.cursor = 0.
			u.check_road = 0.
			u.remaining = maxf(0., u.length - 6.)
			return
	_approach_on_foot(u)


func _approach_on_foot(u: Patrol) -> void:
	if u.mode != TRACKING:
		_leave_road(u)
		return
	_dismount(u)
	u.mode = RECOVERING
	u.timer = 0.
	u.remaining = 0.


func resume_tracking(at: Vector3) -> void:
	if pursuing < 0:
		return
	var u := _units[pursuing]
	pursuing = -1
	if _flat(u.at - at).length() > 60.:
		_return(u)
		return
	u.focus = at
	u.origin = at
	u.mode = RECOVERING
	u.timer = 0.
	for w in u.crew:
		w.wait = 0.


func reached_car(group: int, at: Vector3) -> bool:
	var u := _units[group]
	if u.departing or u.crew.is_empty():
		return false
	for i in CREW:
		if u.conditions[i].hp <= 0. or u.crew[i].at.distance_squared_to(at) > 2.4 * 2.4:
			continue
		var query := PhysicsRayQueryParameters3D.create(u.crew[i].at + Vector3.UP, at + Vector3.UP, 1)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


func finish_recovery(group: int) -> void:
	var u := _units[group]
	if u.mode == RECOVERING:
		_return(u)
	elif u.mode == TRACKING:
		_board(u)


func search_last_seen(at: Vector3, group: int) -> void:
	if not at.is_finite() or group < 0 or group >= _units.size() or dismissed(group):
		return
	if pursuing == group:
		pursuing = -1
	_search(_units[group], at, true)


# Approach the reported location first, then inspect a widening arc of
# dry clearings around it. A longer search adds a second pass. These
# waypoints stay anchored to the report even when the player moves.
func _search(u: Patrol, origin: Vector3, extended: bool) -> void:
	u.focus = origin
	u.mode = INVESTIGATING
	u.timer = 0.
	u.linger = 0.
	u.closest = 20000.
	u.extended = extended
	u.sectors.clear()
	u.origin = origin
	u.sweep.clear()
	if u.crew.is_empty() and not extended:
		u.remaining = _approach(u, origin)
		if u.remaining > 2.:
			u.mode = APPROACH
			return
	_leave_road(u)


# Prefer a short drive along the assigned road over a long detour. The
# switch to foot travel can happen sooner if a tree or a pool cuts it off.
func _approach(u: Patrol, origin: Vector3) -> float:
	var best := _flat(u.at - origin).length()
	var step := 0.
	for side in [1., -1.]:
		for i in range(6, 270, 6):
			var cost := _flat(u.sample(u.cursor + side * i) - origin).length() + i * .35
			if cost < best:
				step = side * i
				best = cost
	if step < -9.:
		u.cursor = 2. * u.length - u.cursor
		u.speed = 0.
	return maxf(0., absf(step) - 7.)


func _leave_road(u: Patrol) -> void:
	_dismount(u)
	u.mode = INVESTIGATING
	u.timer = 0.
	u.remaining = 0.
	var origin := u.focus
	var axis := _flat(origin - u.at).normalized()
	if axis == Vector3.ZERO:
		axis = u.forward
	var turn := 1. if u.id % 2 else -1.
	var radii := [22., 49., 88., 58.]
	var angles := [.15, -.17, .17, .93]
	if u.extended:
		radii.append_array([35., 96., 56., 11.])
		angles.append_array([1.42, 1.85, 2.6, 2.85])
	for i in radii.size():
		u.sweep.append(origin + axis.rotated(Vector3.UP, angles[i] * turn) * radii[i])
	for w in u.crew:
		w.wait = 0.


# Reassign the next stops at a waypoint, never mid-stride. A partial
# crew still divides the full circle. Give each nearby stop to a different
# walker so two people needn't repeatedly cross the whole clearing.
func _divide_search(u: Patrol, arm: Vector3) -> void:
	var available: Array[int] = []
	for i in CREW:
		if u.conditions[i].hp > 0.:
			available.append(i)
	u.sectors.resize(CREW)
	u.sectors.fill(u.origin)
	var count := available.size()
	for rank in count:
		var spoke := arm.rotated(Vector3.UP, TAU * rank / count)
		var dest := _ground(u.origin + spoke)
		var usable := false
		for attempt in 7:
			if _clear(dest) and not _in_car(u, dest):
				usable = true
				break
			spoke = spoke.rotated(Vector3.UP, .12) * .88
			dest = _ground(u.origin + spoke)
		var chosen := available[0]
		var nearest := INF
		for slot in available:
			var gap := _flat(u.crew[slot].at - dest).length_squared()
			if gap < nearest:
				nearest = gap
				chosen = slot
		# A completely flooded sector is checked from the current bank.
		if not usable:
			dest = u.crew[chosen].at
		u.sectors[chosen] = dest
		available.erase(chosen)
		u.crew[chosen].wait = 0.
		if rank == 0:
			u.focus = dest


func _inspect(u: Patrol, distance: float, dt: float) -> void:
	if u.linger > 0.:
		u.linger -= dt
		if u.linger <= 0.:
			u.linger = 0.
			u.timer = 0.
			u.closest = 20000.
			if u.sweep.is_empty():
				_return(u)
			else:
				var arm := _flat(u.sweep[0] - u.origin)
				u.sweep.remove_at(0)
				_divide_search(u, arm)
		return
	if distance < u.closest - .6:
		u.closest = distance
		u.timer = 0.
	# If a lead ends across a deep channel, examine this bank instead.
	if distance < 1.75 or u.timer > 5.:
		u.linger = (3.3 if u.extended else 2.55) + .45 * sin(elapsed)


func pursue(group: int, attacked := false) -> void:
	if group < 0 or group >= _units.size() or group == pursuing or (dismissed(group) and not attacked):
		return
	if not _units[group].on_duty():
		return
	release()
	pursuing = group
	var u := _units[group]
	u.enabled = true
	u.departing = false
	_dismount(u)
	u.mode = PURSUING
	u.timer = 0.
	u.linger = 0.
	u.extended = false
	u.sectors.clear()
	u.sweep.clear()
	for w in u.crew:
		w.wait = 0.


# The stamina counter shares each slot's HP and adds no timed effect.
func counter(group: int, member: int, points: int) -> bool:
	if group < 0 or group != pursuing or member < 0 or member >= CREW or points <= 0:
		return false
	var u := _units[group]
	var state := u.conditions[member]
	if u.mode != PURSUING or state.hp <= 0.:
		return false
	state.counter(points)
	if state.hp == 0.:
		_defeated(u, member)
	return true


func release() -> void:
	if pursuing != -1:
		_return(_units[pursuing])
		pursuing = -1


func dismissed(group: int) -> bool:
	return group >= 0 and group < _units.size() and _units[group].departing


# A settlement applies to one crew and lasts through the whole departure.
# Ordinary releases (e.g. returning to camp) do not grant this state.
func dismiss(group: int) -> void:
	if group < 0 or group >= _units.size() or dismissed(group):
		return
	var u := _units[group]
	if group == pursuing:
		pursuing = -1
	u.departing = true
	u.remaining = 0.
	u.sweep.clear()
	u.sectors.clear()
	if u.crew.is_empty():
		_board(u)
	else:
		_return(u)


func _return(u: Patrol) -> void:
	u.mode = RETURNING
	u.timer = 0.
	u.extended = false
	for w in u.crew:
		w.wait = 0.


func _step(u: Patrol, w: Walker, dest: Vector3, speed: float, dt: float) -> void:
	var delta := _flat(dest - w.at)
	var distance := delta.length()
	if distance < .2:
		w.speed = 0.
		w.wait = 0.
		return
	var direction := delta.normalized()
	w.wait -= dt
	if w.wait <= 0.:
		for slot in CREW:
			var other := u.crew[slot]
			if other != w and u.conditions[slot].hp > 0.:
				var apart := _flat(w.at - other.at)
				direction += apart.normalized() * (1. - smoothstep(.44, 1.25, apart.length()))
		direction = direction.normalized()
		# Reuse a short collision-tested segment across physics ticks.
		w.wait = .08 if u.mode == PURSUING else .11
		w.goal = w.at
		var stride := minf(distance, maxf(.48, speed * .14))
		# Stick to one side of a trunk rather than oscillating at its face.
		for angle in [0., .58, 1.14, 1.64, 2.2, -.58, -1.14, -1.64, -2.2,
				.29, .86, 1.39, 1.9, 2.53, 2.84, -.29, -.86, -1.39, -1.9, -2.53, -2.84, PI]:
			var heading := direction.rotated(Vector3.UP, angle * w.steer)
			if w.blocked.dot(heading) > .9:
				continue
			var candidate := _ground(w.at + heading * stride)
			if _in_car(u, candidate) or not _clear(candidate, w.at):
				continue
			var step := _ground(w.at.lerp(candidate, .08))
			if _in_car(u, step) or not _dry(step) or not _dry(_ground(w.at.lerp(candidate, .5))):
				continue
			w.goal = candidate
			w.blocked = Vector3.ZERO
			if angle < 0.:
				w.steer *= -1.
			break
	var travel := _flat(w.goal - w.at)
	if travel.length_squared() < .00001:
		w.speed = 0.
		return
	var turn := w.forward.signed_angle_to(travel, Vector3.UP)
	w.forward = w.forward.rotated(Vector3.UP, clampf(turn, -8. * dt, 8. * dt)).normalized()
	w.speed = move_toward(w.speed, speed, (19. if u.mode == PURSUING else 14.) * dt)
	var next := _ground(w.at + travel.limit_length(w.speed * dt))
	if _dry(next) and not _in_car(u, next):
		w.at = next
	else:
		w.blocked = travel.normalized()
		w.speed = 0.
		w.wait = 0.


func _walk(u: Patrol, dt: float, player: Vector3, last_known := Vector3.INF) -> void:
	u.timer += dt
	var target := u.focus
	if u.mode == PURSUING:
		target = last_known if last_known.is_finite() else player
	var advance := _flat(target - u.at).normalized()
	if advance == Vector3.ZERO:
		advance = u.forward
	var right := advance.cross(Vector3.UP)
	var returning := u.mode == RETURNING
	var arrived := true
	var in_view := false
	var checking := u.mode == INVESTIGATING
	var spread := checking and not u.sectors.is_empty()
	var outstanding := 0.
	var role := -1
	for i in CREW:
		var w := u.crew[i]
		if u.conditions[i].hp <= 0.:
			continue
		# Keep a lead and distinct side positions even if a seat is vacant.
		role += 1
		var dest: Vector3 = target - advance * FOLLOW_GAP[role] + right * FOLLOW_SIDE[role]
		var speed := 3.3
		if u.mode == PURSUING:
			speed = FOOT_SPEED
			# Separate the paths on long approaches, narrowing near the
			# last reported position. No visitor coordinates enter this offset.
			var width := smoothstep(3., 14., _flat(w.at - target).length())
			dest += right * OPEN_SIDE[role] * width
		elif checking:
			speed = SEARCH_SPEED if u.extended else INVESTIGATION_SPEED
		if u.mode == RECOVERING:
			dest = target - advance * (1.45 if i < 2 else 2.1) + right * (-.82 if i % 2 else .82)
		if spread:
			dest = u.sectors[i]
		if returning:
			# Use the nearest door. Nobody needs to go through the car.
			var side := _seat(u, i, 1.18)
			var opposite := _seat(u, i ^ 1, 1.18)
			dest = side if side.distance_squared_to(w.at) < opposite.distance_squared_to(w.at) else opposite
			speed = 2.64
		if checking and (u.linger > 0. or _flat(w.at - dest).length_squared() < .55):
			# Early arrivals can look around while other walkers finish.
			w.speed = 0.
			w.wait = 0.
			var facing := _flat(dest - u.origin).normalized() if spread else advance.rotated(Vector3.UP, role * PI * .5)
			var scan := facing.rotated(Vector3.UP, .95 * sin(elapsed * 1.7 + i * 1.5))
			var turn := w.forward.signed_angle_to(scan, Vector3.UP)
			w.forward = w.forward.rotated(Vector3.UP, clampf(turn, -4. * dt, 4. * dt)).normalized()
		else:
			_step(u, w, dest, speed, dt)
			if u.mode == PURSUING and w.speed < .01:
				var turn := w.forward.signed_angle_to(_flat(target - w.at), Vector3.UP)
				w.forward = w.forward.rotated(Vector3.UP, clampf(turn, -8. * dt, 8. * dt)).normalized()
		if checking:
			outstanding = maxf(outstanding, _flat(w.at - dest).length())
		if returning and _flat(w.at - u.at).length_squared() > 2.35 * 2.35:
			arrived = false
		if w.at.distance_squared_to(player) < NEAR * NEAR:
			in_view = true
			var model := _model(u, i)
			model.show()
			model.position = w.at
			model.rotation = Vector3(0., atan2(-w.forward.x, -w.forward.z), 0.)
			model.pose(elapsed, w.speed, u.mode == PURSUING, 1.57 * i)
		elif u.models[i]:
			u.models[i].hide()
	if u.mode == INVESTIGATING:
		_inspect(u, outstanding, dt)
	elif returning and (arrived or (not in_view and _flat(u.at - player).length() > 110.)):
		_board(u)
		if u.departing:
			# Prefer the branch leading away from the encounter.
			var visitor := _flat(player)
			var ahead := u.sample(u.cursor + 35.)
			var behind := u.sample(u.cursor - 35.)
			if behind.distance_squared_to(visitor) > ahead.distance_squared_to(visitor):
				u.cursor = 2. * u.length - u.cursor


# Developer staging and deterministic encounters in the regression suite.
func arrange_car(point: Vector3, forward: Vector3, group := 0) -> void:
	var u := _units[group]
	if group == pursuing:
		release()
	_board(u)
	u.departing = false
	u.enabled = true
	u.at = _flat(point)
	u.forward = _flat(forward).normalized()
	if u.forward == Vector3.ZERO:
		u.forward = Vector3.FORWARD
	var a := point - u.forward * 20.
	var b := point + u.forward * 20.
	_route(u, PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]))
	u.arranged = true
	u.detour.clear()
	u.cursor = 20.
	u.speed = 0.


func arrange(point: Vector3, forward: Vector3, group := 0, positions: Array = []) -> void:
	var facing := _flat(forward).normalized()
	var right := facing.cross(Vector3.UP)
	arrange_car(point - facing * 8., facing, group)
	if positions.size() != CREW:
		positions = [point, point - facing * 1.4 + right * 1.6,
			point - facing * 1.7 - right * 1.6, point - facing * 3.15]
	var u := _units[group]
	_dismount(u, positions)
	u.mode = INVESTIGATING
	u.focus = point + facing * .78
	_walk(u, 0., point)


# Plain save records. Preserve stopped vehicles independently of elapsed
# time, so a patrol returning to a parked car still finds it on Continue.
func snapshot() -> Dictionary:
	var groups := []
	for u in _units:
		var crew := []
		for w in u.crew:
			crew.append({"at": w.at, "forward": w.forward, "door": w.door})
		var conditions := []
		for state in u.conditions:
			conditions.append(state.snapshot())
		groups.append({
			"conditions": conditions, "fallen": u.fallen.duplicate(), "taken": u.taken, "road": u.road,
			"cursor": u.cursor, "forward": u.forward, "enabled": u.enabled,
			"mode": u.mode, "timer": u.timer, "linger": u.linger, "speed": u.speed,
			"focus": u.focus, "crew": crew, "sweep": u.sweep.duplicate(),
			"extended": u.extended, "closest": u.closest, "sectors": u.sectors.duplicate(), "origin": u.origin,
			"remaining": u.remaining, "departing": u.departing
		})
		if u.arranged:
			groups[-1]["fixture"] = [u.sample(0.), u.sample(u.length)]
		elif not u.detour.is_empty():
			groups[-1]["detour"] = u.detour.duplicate()
	return {"elapsed": elapsed, "groups": groups, "day": day}


static func _point(p) -> bool:
	return p is Vector3 and p.is_finite() and p.length_squared() < 9000. * 9000.


static func _facing(p) -> bool:
	return _point(p) and p.y == 0. and p.is_normalized()


static func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not data.get("day", 0) is int or data.get("day", 0) < 0:
		return false
	if not data.get("elapsed") is float or not is_finite(data.elapsed) or data.elapsed < 0.:
		return false
	if not data.get("groups") is Array or data.groups.size() != COUNT:
		return false
	var chasing := false
	for row in data.groups:
		if not row is Dictionary or not row.get("mode") is int or row.mode < DRIVING or row.mode > RECOVERING:
			return false
		if not row.get("enabled") is bool or not _facing(row.get("forward")) or not _point(row.get("focus")):
			return false
		if not row.get("departing", false) is bool:
			return false
		if row.get("departing", false) and row.mode not in [RETURNING, DRIVING]:
			return false
		if not row.get("extended") is bool or not _point(row.get("origin")):
			return false
		if not row.get("sectors") is PackedVector3Array or row.sectors.size() not in [0, CREW]:
			return false
		for point in row.sectors:
			if not _point(point):
				return false
		if not row.get("sweep") is PackedVector3Array or row.sweep.size() > 8:
			return false
		for point in row.sweep:
			if not _point(point):
				return false
		for key in ["cursor", "timer", "linger", "speed", "closest", "remaining"]:
			if not row.get(key) is float or not is_finite(row[key]) or row[key] < 0.:
				return false
		if row.cursor > 50000. or row.speed > 8.:
			return false
		if not row.get("crew") is Array or row.crew.size() != (0 if row.mode in [DRIVING, APPROACH, TRACKING] else CREW):
			return false
		if not row.get("road", 0) is int or row.get("road", 0) < 0 or row.get("road", 0) >= COUNT:
			return false
		if not row.get("taken", false) is bool:
			return false
		if row.has("hp"):
			if row.has("conditions") or not row.hp is PackedInt32Array or row.hp.size() != CREW:
				return false
			for points in row.hp:
				if points < 0 or points > Health.LEGACY_MAX_HP:
					return false
		if row.has("conditions") or row.has("fallen") or row.has("taken"):
			if not row.get("fallen") is PackedVector3Array or row.fallen.size() != CREW:
				return false
			for at in row.fallen:
				if not _point(at):
					return false
			if not row.get("conditions") is Array or row.conditions.size() != CREW:
				return false
			var on_duty := false
			for state in row.conditions:
				if not Health.valid(state):
					return false
				on_duty = on_duty or state.hp > 0.
			if (not on_duty and row.mode != DRIVING) or (on_duty and row.get("taken", false)):
				return false
		if row.mode == TRACKING and not row.has("detour"):
			return false
		if row.has("detour"):
			var path = row.detour
			if row.has("fixture") or not path is PackedVector2Array or path.size() < 2 or path.size() > 10000:
				return false
			var length := 0.
			for k in path.size():
				if not path[k].is_finite() or path[k].length_squared() > 9000. * 9000.:
					return false
				if k > 0:
					length += path[k].distance_to(path[k - 1])
			if length < 1. or length > 25000. or row.cursor > length * 2. + .1:
				return false
		if row.has("fixture"):
			var ends = row.fixture
			if not ends is Array or ends.size() != 2 or not _point(ends[0]) or not _point(ends[1]):
				return false
			if not is_equal_approx(ends[0].distance_to(ends[1]), 40.):
				return false
		if row.mode == PURSUING:
			if chasing:
				return false
			chasing = true
		for w in row.crew:
			if not w is Dictionary or not _point(w.get("at")) or not _point(w.get("door")) or not _facing(w.get("forward")):
				return false
	return true


func restore(data: Dictionary) -> void:
	if data.is_empty() or not valid(data):
		return
	day = data.get("day", 0)
	elapsed = data.elapsed
	pursuing = -1
	for u in _units:
		_board(u)
		var row: Dictionary = data.groups[u.id]
		u.road = row.get("road", u.id)
		u.arranged = false
		u.detour = row.get("detour", PackedVector2Array()).duplicate()
		_route(u, _roads[u.road] if u.detour.is_empty() else u.detour)
		u.taken = row.get("taken", false)
		u.fallen.fill(Vector3.ZERO)
		if row.has("fallen"):
			u.fallen = row.fallen.duplicate()
		for i in CREW:
			u.conditions[i] = Health.new()
			if row.has("conditions"):
				u.conditions[i].restore(row.conditions[i])
		if row.has("fixture"):
			var ends = row.fixture
			arrange_car(ends[0].lerp(ends[1], .5), ends[0].direction_to(ends[1]), u.id)
		u.cursor = row.cursor
		u.at = u.sample(u.cursor)
		u.forward = row.forward
		u.speed = row.speed
		u.enabled = row.enabled
		u.departing = row.get("departing", false)
		u.mode = row.mode
		u.focus = row.focus
		u.timer = row.timer
		u.linger = row.linger
		u.sweep = row.sweep.duplicate()
		u.closest = row.closest
		u.sectors = row.sectors.duplicate()
		u.origin = row.origin
		u.remaining = row.remaining
		u.extended = row.extended
		if u.mode == PURSUING:
			pursuing = u.id
		for member in row.crew:
			var w := Walker.new()
			w.at = member.at
			w.forward = member.forward
			w.door = member.door
			w.goal = w.at
			u.crew.append(w)
		# Migrate saves from the original integer counter meter.
		if row.has("hp"):
			for i in CREW:
				var fraction: float = row.hp[i] / Health.LEGACY_MAX_HP
				u.conditions[i].counter(MAX_HP - roundi(fraction * MAX_HP))
				if row.hp[i] == 0:
					_defeated(u, i)
