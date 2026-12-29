extends RefCounted
## A spatial index of actual wood, shared by all species. Store each tree's
## transform once. All copies of a tree share the branch geometry in trees.gd.
const CELL := 12.0
var _cells := {}


class Stem:
	var kind: int
	var pose: Transform3D
	var segments: Array
	var trunk: PackedVector3Array
	var width: float
	var _ends := PackedVector3Array()

	# The rigid branch endpoints are shared by every passage through
	# this tree. A random landing point still uses the original lerp.
	func endpoints() -> PackedVector3Array:
		if _ends.is_empty():
			for limb in segments.size():
				_ends.append(sample(limb, 0.))
				_ends.append(sample(limb, 1.))
		return _ends

	func sample(branch: int, fraction: float) -> Vector3:
		var span: PackedVector3Array = segments[branch]
		return pose * span[0].lerp(span[1], fraction)


func _key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func register(id: int, pose: Transform3D, prototype):
	var tree := Stem.new()
	tree.kind = id
	tree.pose = pose
	tree.segments = prototype.segments
	tree.trunk = pose * prototype.stem
	tree.width = pose.basis.x.length() * prototype.radius
	var key := _key(pose.origin)
	if not _cells.has(key):
		_cells[key] = []
	_cells[key].append(tree)


func merge_patch(other):
	for key in other._cells:
		if not _cells.has(key):
			_cells[key] = []
		_cells[key].append_array(other._cells[key])


func remove_patch(other):
	for key in other._cells:
		for tree in other._cells[key]:
			_cells[key].erase(tree)
		if _cells[key].is_empty():
			_cells.erase(key)


func nearby(p: Vector3, radius: float) -> Array[Stem]:
	var trees: Array[Stem] = []
	var extent := Vector3(radius, 0, radius)
	var low := _key(p - extent)
	var high := _key(p + extent)
	for i in range(low.x, high.x + 1):
		for j in range(low.y, high.y + 1):
			for tree: Stem in _cells.get(Vector2i(i, j), []):
				var d := tree.pose.origin - p
				if d.x * d.x + d.z * d.z <= radius * radius:
					trees.append(tree)
	return trees


# Player colliders only cover the lower trunk. Check the leaning upper
# stems separately for flight, in world space, including the wing margin.
func clears_stems(path: PackedVector3Array, margin: float) -> bool:
	var center := path[0].lerp(path[-1], 0.5)
	for tree in nearby(center, path[0].distance_to(path[-1]) * 0.5 + 5.):
		var d := tree.pose.origin - center
		var line := Vector2(path[-1].x - center.x, path[-1].z - center.z)
		if (
			Geometry2D.get_closest_point_to_segment(Vector2(d.x, d.z), -line, line).distance_squared_to(
				Vector2(d.x, d.z)
			)
			> 25.
		):
			continue
		for i in range(1, path.size()):
			if maxf(path[i - 1].y, path[i].y) < tree.trunk[1].y - 0.4:
				continue
			for j in range(1, tree.trunk.size()):
				if tree.trunk[j].y < minf(path[i - 1].y, path[i].y) - 0.35:
					continue
				var pair := Geometry3D.get_closest_points_between_segments(
					path[i - 1], path[i], tree.trunk[j - 1], tree.trunk[j]
				)
				if pair[0].distance_to(pair[1]) < margin + tree.width * (1. - 0.13 * j):
					return false
	return true
