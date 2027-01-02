extends RefCounted
## Local clearance and short detours. The resident owns its own small route
## cache. No baked map, global planner or extra physics nodes are required.
const H := preload("res://fauna/habitats.gd")
const Basin := preload("res://forest/basin.gd")
const SEARCH_LIMIT := 64
const STEPS := [
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(1, -1),
	Vector2i(-1, -1),
	Vector2i(0, -1)
]
var _excluded := RID()
var _foot_center := 0.
var _shape := CapsuleShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _goal := Vector3.INF
var _route := PackedVector3Array()
var _mode := -1
var _expires := -1.
var _retry := -1.
var _old_size := 0.
var _short := false
var _offset := Vector3.ZERO
var _low_wood := PackedVector3Array()
var _wood_origin := Vector3.INF
var _wood_refresh := -1.
var expanded := 0
var incremental := false
const PER_TICK := 4
var pending: Search


# Only blocked residents allocate a frontier. Keep the same neighbours and
# visibility checks even if finding a way around takes several physics ticks.
class Search:
	var origin: Vector3
	var forward: Vector3
	var pitch: float
	var finish: Vector3
	var length: float
	var fleeing: bool
	var points: Dictionary[Vector2i, Vector3] = {}
	var costs: Dictionary[Vector2i, float] = {Vector2i.ZERO: 0.}
	var parent: Dictionary[Vector2i, Vector2i] = {}
	# Keep insertion order in open for equal ranks. Only a better cost
	# changes a point's priority during this search.
	var ranks: Dictionary[Vector2i, float] = {Vector2i.ZERO: 0.}
	var closed := {}
	var open: Array[Vector2i] = [Vector2i.ZERO]
	var best := Vector2i.ZERO
	var nearest: float


func _init():
	_query.shape = _shape
	_query.collision_mask = 1


func _resize(a):
	_old_size = a.size
	var radius: float = H.WIDTH[a.kind] * a.size
	_shape.radius = radius
	_shape.height = maxf(2. * radius, H.HEIGHT[a.kind] * a.size)
	_short = _shape.height < 1.0
	_offset = Vector3.UP * (_shape.height * 0.5 + radius * 0.16)
	_foot_center = _offset.y - .5 * _shape.height + radius
	_wood_origin = Vector3.INF


# For tall residents, include low limbs that have no physics bodies.
# Cache a small neighbourhood, never references to streamed trees.
func _low_branches(a, from: Vector3, to: Vector3) -> bool:
	if _short or not "boughs" in a.forest or not a.forest.boughs:
		return false
	if _wood_origin.distance_squared_to(to) > 6.25 or a._age > _wood_refresh:
		_wood_origin = to
		_wood_refresh = a._age + 1.8
		_low_wood.clear()
		for tree in a.forest.boughs.nearby(to, 10.):
			var ends: PackedVector3Array = tree.endpoints()
			for limb in range(0, ends.size(), 2):
				var l := ends[limb]
				var r := ends[limb + 1]
				if minf(l.y, r.y) > to.y + _shape.height + 1.9:
					continue
				_low_wood.append(l)
				_low_wood.append(r)
	var neck := _offset * 2. - Vector3.UP * (_shape.radius + 0.1)
	for i in range(0, _low_wood.size(), 2):
		var l := _low_wood[i]
		var r := _low_wood[i + 1]
		if minf(l.y, r.y) > maxf(from.y, to.y) + _shape.height + 0.24:
			continue
		if from == to:
			var nearest := Geometry3D.get_closest_point_to_segment(to + neck, l, r)
			if nearest.distance_squared_to(to + neck) < pow(_shape.radius + 0.19, 2):
				return true
			continue
		var pair := Geometry3D.get_closest_points_between_segments(from + neck, to + neck, l, r)
		if pair[0].distance_squared_to(pair[1]) < pow(_shape.radius + 0.19, 2):
			return true
	return false


# An overlap query is appropriate for placement. During travel sweep the
# whole volume instead, including the gap between two distant update ticks.
func blocked(a, end: Vector3, start: Vector3 = Vector3.INF) -> bool:
	if a.size != _old_size:
		_resize(a)
	var moving := start.is_finite() and start != end
	var origin := start if moving else end
	# Omit just the starting tile when every triangle under the sweep
	# lies below the capsule. Keep the real physics sweep for all other
	# contacts, including adjacent terrain, roots, rocks and low branches.
	var skip := RID()
	if moving and a.forest is Basin:
		skip = a.forest.clear_terrain_body(start, end, _shape.radius, _foot_center)
	if skip != _excluded:
		_excluded = skip
		_query.exclude = [skip] if skip else []
	_query.transform = Transform3D(Basis.IDENTITY, origin + _offset)
	_query.motion = end - origin
	var space: PhysicsDirectSpaceState3D = a.get_world_3d().direct_space_state
	if moving:
		if space.cast_motion(_query)[0] < 1.:
			return true
		# Millimetre-scale capsules can be inside the solver's contact
		# tolerance at the end of a sweep. Check the final overlap too.
		if _shape.radius < .018:
			_query.motion = Vector3.ZERO
			_query.transform = Transform3D(Basis.IDENTITY, end + _offset)
			if not space.intersect_shape(_query, 1).is_empty():
				return true
	elif not space.intersect_shape(_query, 1).is_empty():
		return true
	return _low_branches(a, origin, end)


# Check intermediate footing as well as the line of sight. The same query
# protects a shortcut, an edge in the search and an old route after growth.
func corridor(a, origin: Vector3, end: Vector3) -> bool:
	var count := maxi(1, ceili(origin.distance_to(end) / 0.48))
	# Short residents never refresh the branch neighbourhood. Their tests
	# can short-circuit in either order. Keep the original order after growth
	# until the capsule is resized, and always for taller residents.
	var probe_toe: bool = _short and a.size == _old_size
	if count > 1 and probe_toe:
		# Pathfinding expands from a reachable point. The far end is more
		# likely to be obstructed. Visit it first, still sweeping each segment
		# in the direction of travel with exactly the same footing samples.
		var next: Vector3 = a._floor(origin.lerp(end, 1.))
		for i in range(count - 1, -1, -1):
			var prev: Vector3 = origin if i == 0 else a._floor(origin.lerp(end, float(i) / count))
			var length := Vector2(next.x - prev.x, next.z - prev.z).length()
			if not a._step_clear(next, prev, length, true):
				return false
			next = prev
		return true
	var last := origin
	for i in count:
		var next: Vector3 = a._floor(origin.lerp(end, (i + 1.) / count))
		var length := Vector2(next.x - last.x, next.z - last.z).length()
		if not a._step_clear(next, last, length, probe_toe):
			return false
		last = next
	return true


func invalidate():
	pending = null
	_route.clear()
	_retry = -1.


# Keep a route through a concave obstacle even on legs that temporarily
# increase distance to food. Discard it immediately when the objective moves.
func follow(a, destination: Vector3, distance: float) -> Vector3:
	if a.state != _mode or _goal.distance_squared_to(destination) > 0.36 or a._age > _expires:
		invalidate()
	while not _route.is_empty() and a.position.distance_squared_to(_route[-1]) < 0.008:
		_route.remove_at(_route.size() - 1)
	if _route.is_empty():
		return Vector3.INF
	var next: Vector3 = a._floor(a.position.move_toward(_route[-1], distance))
	if corridor(a, a.position, next):
		return next
	invalidate()
	return Vector3.INF


# Sparse local A* on a grid aligned with the desired direction. The first
# clear line usually wins before this is ever called. Bound work per search
# and never try to map the entire forest to resolve one blocked turn.
func bypass(a, goal: Vector3, distance: float, fleeing := false) -> Vector3:
	var key: Vector3 = a._threat if fleeing else goal
	if a._age < _retry and _goal.distance_squared_to(key) < 0.36:
		return Vector3.INF
	var origin: Vector3 = a.position
	var aim := goal - origin
	aim.y = 0.
	var gap := aim.length()
	if gap < 0.06:
		return Vector3.INF
	_goal = key
	_mode = a.state
	_expires = a._age + 18.
	_retry = a._age + 1.4
	_route.clear()
	expanded = 0
	pending = Search.new()
	pending.origin = origin
	pending.forward = aim / gap
	pending.pitch = clampf(2.35 * H.WIDTH[a.kind] * a.size, 0.46, 1.38)
	pending.finish = a._floor(origin + pending.forward * minf(gap, 6. * pending.pitch))
	pending.nearest = origin.distance_to(pending.finish)
	pending.points[Vector2i.ZERO] = origin
	pending.length = distance
	pending.fleeing = fleeing
	# Hunting follows a briefly visible moving target. A cornered animal
	# gets twice the usual search budget while trying to find an exit.
	if not incremental or a.mind.hunt.seen.is_finite():
		return _expand(a, SEARCH_LIMIT)
	return _expand(a, PER_TICK * (2 if fleeing else 1))


func advance(a):
	if not pending:
		return
	if (
		a.state != _mode or a.position != pending.origin or a._age > _expires
		or (a.state == a.FORAGE and a.mind.goal.distance_squared_to(_goal) > 0.36)
		or (pending.fleeing and a._threat.distance_squared_to(_goal) > 4.)
	):
		invalidate()
		return
	var next := _expand(a, PER_TICK * (2 if pending.fleeing else 1))
	if next.is_finite():
		a._hop = null
		a._target = next
		a._last_heading = a.position.direction_to(next)


func _expand(a, allowance: int) -> Vector3:
	var origin := pending.origin
	var forward := pending.forward
	var right := forward.cross(Vector3.UP)
	var pitch := pending.pitch
	var finish := pending.finish
	var points := pending.points
	var costs := pending.costs
	var parent := pending.parent
	var open := pending.open
	var ranks := pending.ranks
	var closed := pending.closed
	var danger := minf(2.2, origin.distance_to(a._threat) * 0.58)
	var limit := expanded + allowance
	while not open.is_empty() and expanded < SEARCH_LIMIT:
		if expanded == limit:
			return Vector3.INF
		var index := 0
		var rank := INF
		for i in open.size():
			var node := open[i]
			var score := ranks[node]
			if score < rank:
				rank = score
				index = i
		var current := open[index]
		open.remove_at(index)
		closed[current] = true
		expanded += 1
		var at := points[current]
		var remaining := at.distance_to(finish)
		if remaining < pending.nearest - 0.03:
			pending.nearest = remaining
			pending.best = current
		if remaining < 2.4 * pitch and corridor(a, at, finish):
			pending.best = current
			_route.append(finish)
			break
		for offset: Vector2i in STEPS:
			var cell := current + offset
			if closed.has(cell) or maxi(absi(cell.x), absi(cell.y)) > 7:
				continue
			var cost := costs[current] + pitch * (1. if offset.length_squared() == 1 else 1.4142)
			if costs.has(cell) and costs[cell] <= cost:
				continue
			var next: Vector3 = a._floor(origin + (forward * cell.y + right * cell.x) * pitch)
			if pending.fleeing and next.distance_to(a._threat) < danger:
				continue
			if not corridor(a, at, next):
				continue
			if not costs.has(cell):
				open.append(cell)
			parent[cell] = current
			points[cell] = next
			costs[cell] = cost
			ranks[cell] = cost + 1.24 * next.distance_to(finish)
	# Reconstruct only safe edges, then remove turns visible from here.
	var best := pending.best
	var distance := pending.length
	pending = null
	while best != Vector2i.ZERO:
		_route.append(points[best])
		best = parent[best]
	for i in _route.size():
		if corridor(a, origin, _route[i]):
			_route.resize(i + 1)
			break
	return follow(a, _goal, distance)


# Perching limbs are geometry shared by tree instances. Visual wood above
# the player's collision cylinders still obstructs airborne animals. Limit
# exact tests to the part of the arc alongside each limb.
func clears_wood(a, path: PackedVector3Array, span: float) -> bool:
	if not "boughs" in a.forest or not a.forest.boughs:
		return true
	var wood = a.forest.boughs
	var start := path[0]
	var end := path[-1]
	var forward := Vector3(end.x - start.x, 0., end.z - start.z)
	var length := forward.length()
	var count := path.size() - 1
	var body: float = H.WIDTH[a.kind] * a.size
	var lift := Vector3.UP * maxf(body, H.HEIGHT[a.kind] * a.size * 0.54)
	var center := start.lerp(end, 0.5)
	forward = forward.normalized()
	var side := forward.cross(Vector3.UP)
	var low := minf(start.y, end.y) - span
	var high := maxf(start.y, end.y) + 2.35 + lift.y * 2. + span
	for tree in wood.nearby(center, length * 0.5 + 8.):
		var base: Vector3 = tree.pose.origin - start
		if absf(side.dot(base)) > 8.:
			continue
		# Stem points store the shaft centre, while perch endpoints are
		# positions of the feet on the upper surface of the branch.
		var n: int = tree.trunk.size() - 1
		var ends: PackedVector3Array = tree.endpoints()
		for segment in range(-n, tree.segments.size()):
			var l: Vector3
			var r: Vector3
			var bark: float
			if segment < 0:
				var i := segment + n
				l = tree.trunk[i]
				r = tree.trunk[i + 1]
				bark = tree.width * (0.96 - i * 0.16)
			else:
				l = ends[segment * 2]
				r = ends[segment * 2 + 1]
				if (
					start.distance_squared_to(Geometry3D.get_closest_point_to_segment(start, l, r))
					< 0.00001
				):
					continue
				if end.distance_squared_to(Geometry3D.get_closest_point_to_segment(end, l, r)) < 0.00001:
					continue
				bark = clampf(tree.width * 0.19, 0.044, 0.13)
				l.y -= bark
				r.y -= bark
			if minf(l.y, r.y) > high + bark or maxf(l.y, r.y) < low - bark:
				continue
			var margin := span + bark + body
			if minf(side.dot(l - start), side.dot(r - start)) > margin:
				continue
			if maxf(side.dot(l - start), side.dot(r - start)) < -margin:
				continue
			var lo := 0
			var hi := count
			if length > 0.001:
				var u := forward.dot(l - start)
				var v := forward.dot(r - start)
				lo = maxi(0, floori((minf(u, v) - margin) / length * count))
				hi = mini(count, ceili((maxf(u, v) + margin) / length * count))
			for j in range(lo, hi):
				var p := path[j] + lift
				var q := path[j + 1] + lift
				if minf(p.y, q.y) > maxf(l.y, r.y) + margin or maxf(p.y, q.y) < minf(l.y, r.y) - margin:
					continue
				var pair := Geometry3D.get_closest_points_between_segments(p, q, l, r)
				var d := pair[0] - pair[1]
				var open := smoothstep(0., 0.12, minf(j + 0.5, count - j - 0.5) / count)
				# Wing spread is lateral. A branch well above the animal
				# should not block a pass just because the bird is broad.
				var reach := clampf(d.dot(side), -span * open, span * open)
				if (d - side * reach).length_squared() < pow(bark + body, 2):
					return false
	return true
