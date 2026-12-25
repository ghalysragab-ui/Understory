extends SceneTree
## Sample the tips of rendered buttresses near the landing, off the paths.
## Each cross-section of five quads has 30 indices. Follow the local curve
## between the fourth and fifth sections and try a perpendicular crossing.
const Forest := preload("res://forest/expansion.gd")
const Player := preload("res://walker.gd")
const DT := 1. / 60.
var world := Forest.new()
var player := Player.new()
var query := PhysicsRayQueryParameters3D.new()
var checked := 0
var crossed := 0
var stuck := 0


func _initialize():
	run.call_deferred()


func run():
	root.add_child(world)
	world.make_basin()
	world.populate()
	world.stream_ground(player.START)
	world.add_child(player)
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	query.collision_mask = 1
	for tree in world.boughs.nearby(player.START, 46.):
		var shape = world.trunks[tree.kind]
		for k in range(0, shape.root_faces.size(), 150):
			var tip: Vector3 = tree.pose * shape.root_faces[k + 4 * 30 + 2 * 6]
			var inner: Vector3 = tree.pose * shape.root_faces[k + 3 * 30 + 2 * 6]
			var across := (tip - inner).cross(Vector3.UP).normalized()
			var at := tip.lerp(inner, 0.24)
			if shelf(at) < 0.095 or shelf(at) > 0.29:
				continue
			if (at - tree.pose.origin).length() < 1.3:
				continue
			var clear := true
			for i in range(-10, 11):
				var pos := at + across * (i * 0.1)
				var h := shelf(pos)
				if h > 0.316 or (absi(i) > 4 and h > 0.05) or world.height_at(pos.x, pos.z) < 0.03:
					clear = false
					break
			if not clear:
				continue
			traverse(at, across)
			if checked >= 52:
				break
		if checked >= 52:
			break
	print("Crossed ", crossed, " of ", checked, " low root approaches, trapped ", stuck)
	if checked < 40 or crossed < checked * 0.95 or stuck:
		push_error("Root traversal regressed")
		quit(1)
	else:
		print("PASS off-trail movement on planted tree roots")
		quit(0)


func shelf(pos: Vector3) -> float:
	var y := world.height_at(pos.x, pos.z)
	query.from = Vector3(pos.x, y + 2.1, pos.z)
	query.to = Vector3(pos.x, y - 0.14, pos.z)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y - y if hit else INF


func traverse(center: Vector3, dir: Vector3):
	player.recover()
	var from := center - dir * 1.02
	player.position = world.floor_point(from.x, from.z) + Vector3.UP * 0.033
	player.rotation.y = atan2(-dir.x, -dir.z)
	player.body.reset()
	for i in 15:
		player._physics_process(DT)
	if player.position.distance_to(world.floor_point(from.x, from.z)) > 0.09 or not player.is_on_floor():
		return
	checked += 1
	var peak := 0.
	var eye := 0.
	var last := player.position.y
	player.keys[KEY_W] = true
	for i in 98:
		player._physics_process(DT)
		var pos := player.position
		peak = maxf(peak, pos.y - world.height_at(pos.x, pos.z))
		eye = maxf(eye, absf(pos.y + player.camera.v_offset - last))
		last = pos.y + player.camera.v_offset
		if (pos - center).dot(dir) > 0.77:
			crossed += 1
			if eye > 0.105:
				push_error("Large camera jolt at " + str(center))
				stuck += 1
			return
	# The line along a root can still graze a neighbouring trunk at
	# shoulder height. Back out rather than clipping the trunk.
	var stop := player.position
	player.keys = {KEY_S: true}
	for i in 55:
		player._physics_process(DT)
		if (stop - player.position).dot(dir) > 0.48:
			print("Backed out of narrow approach ", center)
			return
	stuck += 1
	print("Trapped at ", center)
