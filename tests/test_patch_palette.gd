extends SceneTree
## Test the five hidden regions directly, without a camera, shader or display.
const Zones := preload("res://fauna/inner_zones.gd")
const SIDE := 32
const DIRECTIONS := [
	Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK
]


func _initialize() -> void:
	var failure := verify()
	if failure:
		push_error(failure)
		quit(1)
		return
	print("PASS five continuous, repeatable inner colors and neutral exterior")
	quit()


func verify() -> String:
	for invalid in [Vector3.INF, Vector3(0, NAN, 0), Vector3(0, 0, -INF), Vector3(1.001, 0, 0)]:
		if Zones.at(invalid) != -1:
			return "Unexpected color outside the volume at %s" % invalid
	if Zones.at(Vector3.ZERO) != Zones.CENTER or Zones.at(Vector3.RIGHT * .3449) != Zones.CENTER:
		return "Missing yellow center"
	if Zones.at(Vector3.RIGHT * .3451) == Zones.CENTER:
		return "Yellow outside the center"
	var groups := [{}, {}, {}, {}, {}]
	var total := 0
	# Offset by half a cell so no sample lies exactly on the outer sphere.
	for x in SIDE:
		for y in SIDE:
			for z in SIDE:
				var cell := Vector3i(x, y, z)
				var q := (Vector3(cell) + Vector3.ONE * .5) * (2. / SIDE) - Vector3.ONE
				var id := Zones.at(q)
				if q.length_squared() > 1.:
					if id != -1:
						return "Color outside volume at %s" % q
					continue
				if id < 0 or id >= groups.size():
					return "Missing color inside volume at %s" % q
				groups[id][cell] = q
				total += 1
	var counts := []
	for id in groups.size():
		var group: Dictionary = groups[id]
		counts.append(group.size())
		var minimum := .02 if id == Zones.CENTER else .16
		var maximum := .05 if id == Zones.CENTER else .34
		if group.size() < minimum * total or group.size() > maximum * total:
			return "Unexpected size for color %d at %d of %d samples" % [id, group.size(), total]
		# A chord can cross the central sphere, but cannot skip from
		# one outer sector to another and back.
		var points := group.values()
		for i in points.size():
			var a: Vector3 = points[i]
			var b: Vector3 = points[-1 - i]
			if Zones.at(a) != id:
				return "Color changed on repeat at %s" % a
			for t in [.25, .5]:
				var q := a.lerp(b, t)
				var expected: int = Zones.CENTER if q.length() <= Zones.CENTER_RADIUS else id
				if Zones.at(q) != expected:
					return "Color %d split between %s and %s" % [id, a, b]
		if not connected(group):
			return "Disconnected islands for color %d" % id
	print("Interior samples ", total, " by color ", counts)
	return ""


# Consume one face-connected component. Any remaining cells are islands.
func connected(cells: Dictionary) -> bool:
	var stack: Array[Vector3i] = [cells.keys()[0]]
	cells.erase(stack[0])
	while not stack.is_empty():
		var cell: Vector3i = stack.pop_back()
		for step: Vector3i in DIRECTIONS:
			if cells.erase(cell + step):
				stack.append(cell + step)
	return cells.is_empty()
