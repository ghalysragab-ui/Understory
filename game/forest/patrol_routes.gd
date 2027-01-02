extends RefCounted
## A crew can leave its regular beat by following the forest's linked trails.
## Build the shared graph only when a crew first has somewhere to go.
var _network: AStar2D
var _world


func _build(world) -> void:
	_world = world
	_network = AStar2D.new()
	var trails: Array = []
	for key in ["route", "extension", "frontier"]:
		if key in world:
			trails.append(world[key])
	if "expeditions" in world:
		trails.append_array(world.expeditions)
	# Junctions share an exact point in the forest plan. Proximity alone
	# would join nearby switchbacks or even opposite banks of the river.
	var ids := {}
	for line: PackedVector2Array in trails:
		var previous := -1
		for point: Vector2 in line:
			if not ids.has(point):
				ids[point] = ids.size()
				_network.add_point(ids[point], point)
			var id: int = ids[point]
			if previous >= 0 and previous != id:
				_network.connect_points(previous, id)
			previous = id


# Snap between trail vertices to avoid driving back to a node already passed.
func _anchor(at: Vector2) -> Dictionary:
	var id := _network.get_closest_point(at)
	var node := _network.get_point_position(id)
	var result := {"id": id, "point": node, "edge": -1}
	for edge in _network.get_point_connections(id):
		var p := Geometry2D.get_closest_point_to_segment(at, node, _network.get_point_position(edge))
		if p.distance_squared_to(at) < at.distance_squared_to(result.point):
			result.point = p
			result.edge = edge
	return result


func route(world, start: Vector3, target: Vector3) -> PackedVector2Array:
	var from := Vector2(start.x, start.z)
	var to := Vector2(target.x, target.z)
	var points := PackedVector2Array([from])
	if not world or not from.is_finite() or not to.is_finite() or from.distance_squared_to(to) <= 9.:
		return points
	if not _network or not is_same(_world, world):
		_build(world)
	if not _network.get_point_count():
		return points
	var a := _anchor(from)
	var b := _anchor(to)
	# If the trail itself is farther away than the goal, keep going on foot.
	if from.distance_squared_to(a.point) >= from.distance_squared_to(to):
		return points
	var path := _network.get_id_path(a.id, b.id)
	if path.is_empty():
		return points
	if from.distance_squared_to(a.point) > .0001:
		points.append(a.point)
	# Neither end of the route needs a detour past the projected stop.
	if a.id != b.id or a.edge != b.edge:
		var first := 1 if path.size() > 1 and path[1] == a.edge else 0
		var end := path.size() - 1 if path.size() > 1 and path[-2] == b.edge else path.size()
		for i in range(first, end):
			var node := _network.get_point_position(path[i])
			if points[-1].distance_squared_to(node) > .0001:
				points.append(node)
	if points[-1].distance_squared_to(b.point) > .0001:
		points.append(b.point)
	return points
