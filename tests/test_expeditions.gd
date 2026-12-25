extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_expeditions.gd
## Use the real controller, colliders and streaming terrain without rendering.
var forest := preload("res://forest/expansion.gd").new()
var player := preload("res://walker.gd").new()


func _initialize():
	run.call_deferred()


func run():
	root.add_child(forest)
	forest.make_basin()
	forest.populate()
	forest.add_child(player)
	var length := 0.
	for route in forest.expeditions:
		for i in range(1, route.size()):
			var a: Vector2 = route[i - 1]
			var b: Vector2 = route[i]
			length += a.distance_to(b)
			var p := a.lerp(b, 0.5)
			if forest.path_distance(p.x, p.y) > 0.5:
				push_error("Broken path at %s" % p)
				quit(1)
				return
	print("Total new trail %.2f m" % length)
	var circuit: PackedVector2Array = forest.expeditions[1]
	var sections := [
		forest.expeditions[0],
		circuit.slice(0, 14),
		forest.expeditions[2].slice(0, 8),
		forest.expeditions[3].slice(0, 8),
		forest.expeditions[4].slice(0, 8),
		forest.expeditions[5].slice(0, 8),
		forest.expeditions[6].slice(0, 8),
		forest.expeditions[7].slice(0, 8),
		forest.expeditions[8].slice(0, 8)
	]
	for p in [Vector2(-48, -881), Vector2(41, 876)]:
		var i := circuit.find(p)
		sections.append(circuit.slice(i, i + 7))
	var failed := false
	for path in sections:
		player.position = forest.floor_point(path[0].x, path[0].y) + Vector3.UP * 0.06
		player.velocity = Vector3.ZERO
		player.body.reset()
		forest.stream_ground(player.position)
		for i in 10:
			await physics_frame
		if not await traverse(path):
			failed = true
			player.clear_keys()
	if not failed:
		print("PASS pond, all outer connectors and both distant fords")
	quit(1 if failed else 0)


func traverse(path: PackedVector2Array) -> bool:
	var previous := player.position
	var distance := 0.0
	var high := 0.0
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
			stalled += 1
			if offset.length() + 0.01 < best:
				best = offset.length()
				stalled = 0
			player.rotation.y = atan2(-offset.x, -offset.y)
			forest.stream_ground(pos)
			await physics_frame
	player.clear_keys()
	print("Section traversed %.2f m, highest footing %.2f m" % [distance, high])
	return true
