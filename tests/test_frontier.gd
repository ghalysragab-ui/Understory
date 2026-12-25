extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_frontier.gd
## Use the real controller, colliders and streaming terrain without rendering.
var forest := preload("res://forest/expansion.gd").new()
var player := preload("res://walker.gd").new()


func _initialize():
	run.call_deferred()


func run():
	root.add_child(forest)
	forest.make_basin()
	forest.populate()
	var path: PackedVector2Array = forest.frontier.duplicate()
	if not forest.extension.has(path[0]) or not forest.extension.has(path[-1]):
		push_error("Missing connection to the western branch")
		quit(1)
		return
	forest.add_child(player)
	player.position = forest.floor_point(path[0].x, path[0].y) + Vector3.UP * 0.06
	player.body.reset()
	forest.stream_ground(player.position)
	for i in 10:
		await physics_frame
	var plan := 0.0
	for i in range(1, path.size()):
		plan += path[i].distance_to(path[i - 1])
	print("Frontier plan %.2f m" % plan)
	for pass_id in 2:
		if not await traverse(path):
			quit(1)
			return
		path.reverse()
	print("PASS walking the new branch and both fords in both directions")
	quit(0)


func traverse(path: PackedVector2Array) -> bool:
	var previous := player.position
	var distance := 0.0
	var high := 0.0
	var crossed_north := false
	var crossed_south := false
	player.keys = {KEY_W: true, KEY_SHIFT: true}
	for i in range(1, path.size()):
		var best := INF
		var stalled := 0
		while true:
			var pos := player.position
			var offset := path[i] - Vector2(pos.x, pos.z)
			if offset.length() < 0.20:
				break
			if pos.distance_to(previous) > 0.17 or not pos.is_finite() or pos.y < -1.0 or stalled > 120:
				push_error("Blocked near %s aiming for point %d %s" % [pos, i, path[i]])
				return false
			distance += previous.distance_to(pos)
			previous = pos
			high = maxf(high, pos.y)
			if forest.surface_at(pos) == "water":
				crossed_north = crossed_north or absf(pos.z + 167) < 1.0
				crossed_south = crossed_south or absf(pos.z - 165) < 1.0
			stalled += 1
			if offset.length() + 0.01 < best:
				best = offset.length()
				stalled = 0
			player.rotation.y = atan2(-offset.x, -offset.y)
			forest.stream_ground(pos)
			await physics_frame
	player.clear_keys()
	print("Frontier traversed %.2f m, highest footing %.2f m" % [distance, high])
	if high < 15.0 or not crossed_north or not crossed_south:
		push_error("Missing summit or ford")
		return false
	return true
