extends SceneTree
## godot --headless --path game --script ../tests/test_litter.gd
const Walker := preload("res://walker.gd")
const Body := preload("res://player_body.gd")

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
	exercise(litter, basin.frontier, "Frontier")
	for id in range(litter._deck_start, total):
		var hit: Vector2 = litter._centers[id]
		if litter.DECK.grow(-0.36).has_point(hit):
			check(litter.footfall(Vector3(hit.x, 0.55, hit.y), Vector3.FORWARD), "Foot touches deck leaf")
			check(not litter._airborne.is_empty(), "Leaf can slide on planks")
			litter.advance(0.7)
			break
	check(count_leaves(litter) == total, "Lost or duplicated leaves after settling")
	if not errors:
		print("PASS %d leaves, sole contact, lift and persistent settlement" % total)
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
			distance += Body.WALK_STEP
			if foot.y <= 0 or (label == "Outer" and maxf(absf(foot.x), absf(foot.z)) <= 60):
				continue
			steps += 1
			litter.footfall(foot, forward * Walker.WALK)
			if litter._airborne.is_empty():
				continue
			contacts += 1
			check(litter._airborne.size() <= 4, "Too many active leaves at one contact")
			var flights: Array = litter._airborne.duplicate()
			moved += flights.size()
			litter.advance(0.18)
			for f in flights:
				var mid: Vector3 = f.pose()[4]
				check(f.takeoff.size() == 12, "Only loose blades may move")
				check(litter._under_sole(f.id, foot, dir), "Leaf outside planted shoe")
				check(f.target.distance_to(f.origin) <= 0.25, "Excessive travel")
				check(f.rise < 0.07, "Excessive lift")
				var pose: PackedVector3Array = f.pose()
				var span: float = pose[1].distance_to(pose[10])
				var length: float = f.takeoff[1].distance_to(f.takeoff[10])
				check(absf(span - length) < 0.035, "Blade changed size")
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
