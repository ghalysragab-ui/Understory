extends SceneTree
## Check the whole network geometrically. test_expeditions.gd additionally
## uses the live controller on the pond loop, entrances and river crossings.
const Walker := preload("res://walker.gd")


func _initialize():
	var world := preload("res://forest/basin.gd").new()
	var trails: Array[PackedVector2Array] = world.expeditions
	var samples := 0
	var max_grade := 0.
	var length := 0.
	# The outer ring and its cross-links join one another at internal
	# vertices. Trace the whole graph from the original three walks.
	var junctions := {}
	var reached := {}
	for path in [world.route, world.extension, world.frontier]:
		for point in path:
			reached[point] = true
			junctions[point] = 1
	for path in trails:
		for point in path:
			junctions[point] = junctions.get(point, 0) + 1
	for pass_index in trails.size():
		var before := reached.size()
		for path in trails:
			for p in path:
				if reached.has(p):
					for point in path:
						reached[point] = true
					break
		if reached.size() == before:
			break
	for i in trails.size():
		var line := trails[i]
		if not reached.has(line[0]) or junctions[line[0]] < 2 or junctions[line[-1]] < 2:
			push_error("Disconnected trail %d" % i)
			world.free()
			quit(1)
			return
		for j in range(1, line.size()):
			var a := line[j - 1]
			var b := line[j]
			var n := ceili(a.distance_to(b) / 0.25)
			var run := a.distance_to(b) / float(n)
			length += a.distance_to(b)
			var y: float = world.height_at(a.x, a.y)
			for step in range(1, n + 1):
				var p := a.lerp(b, float(step) / n)
				var h: float = world.height_at(p.x, p.y)
				var grade := absf(h - y) / run
				if not is_finite(grade) or Vector2(grade, 1.).normalized().y < Walker.WALKABLE:
					push_error("Steep trail near %s" % p)
					world.free()
					quit(1)
					return
				max_grade = maxf(max_grade, grade)
				y = h
				samples += 1
	world.free()
	print(
		(
			"PASS %.2f m, %d grade samples, maximum %.1f degrees"
			% [length, samples, rad_to_deg(atan(max_grade))]
		)
	)
	quit()
