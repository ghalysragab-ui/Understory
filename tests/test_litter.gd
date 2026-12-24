extends SceneTree
## godot --headless --path game --script ../tests/test_litter.gd

var errors := 0


func _initialize() -> void:
	var basin := preload("res://forest/basin.gd").new()
	var litter := preload("res://forest/litter.gd").new()
	root.add_child(basin)
	basin.add_child(litter)
	litter.setup(basin)
	var total := count_leaves(litter)
	check(total > 0, "No loose leaves on trail")
	check(litter._tiles.is_empty() and litter._meshes.is_empty(), "Staging buffers not released")
	exercise(litter, basin.route, "Core")
	exercise(litter, basin.extension, "Outer")
	check(count_leaves(litter) == total, "Lost or duplicated leaves after settling")
	if not errors:
		print("PASS %d leaves, local kick, lift and persistent settlement" % total)
	quit(1 if errors else 0)


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func count_leaves(litter) -> int:
	var count := 0
	for pile in litter._loose.values():
		count += pile.size()
	return count


func exercise(litter, path: PackedVector2Array, label: String) -> void:
	var contacts := 0
	var steps := 0
	var moved := 0
	for i in range(1, path.size()):
		var start := path[i - 1]
		var dir := start.direction_to(path[i])
		var forward := Vector3(dir.x, 0, dir.y)
		var distance := 0.0
		while distance < start.distance_to(path[i]):
			var foot: Vector3 = litter._on_ground(start + dir * distance, 0.0)
			distance += 0.73
			if foot.y <= 0 or (label == "Outer" and maxf(absf(foot.x), absf(foot.z)) <= 60):
				continue
			steps += 1
			litter.footfall(foot, forward * 1.65)
			if litter._airborne.is_empty():
				continue
			contacts += 1
			check(litter._airborne.size() <= 7, "Too many active leaves at one contact")
			var flights: Array = litter._airborne.duplicate()
			moved += flights.size()
			litter.advance(0.18)
			for f in flights:
				var mid: Vector3 = f.pose()[4]
				check(f.takeoff.size() == 12, "Only loose blades may move")
				check(foot.distance_to(f.takeoff[4]) < 1.0, "Remote movement")
				check((f.target - f.origin).dot(dir) > 0, "Travel against step")
				check(mid.y > minf(f.takeoff[4].y, f.landing[4].y) + 0.03, "Missing lift")
			litter.advance(0.7)
			check(litter._airborne.is_empty(), "Blade still in flight after settling")
			for f in flights:
				var cell := Vector2i(f.target.floor())
				check(litter._loose[cell].has(f.id), "Lost new position")
				for point in f.landing:
					var ground: Vector3 = litter._on_ground(Vector2(point.x, point.z), 0)
					check(absf(ground.y - point.y) < 0.09, "Leaf off surface")
	check(contacts > 0, label + " has no loose leaves within reach")
	print("%s %d of %d strides disturbed %d leaves" % [label, contacts, steps, moved])
