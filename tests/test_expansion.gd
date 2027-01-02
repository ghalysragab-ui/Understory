extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_expansion.gd
## Add -- --capture using a real renderer for the twelve trail views.
const Country := preload("res://forest/country.gd")
const OUT := "res://../build/shots/outer/"
var forest
var player
var failures := 0
var capture := false


func _initialize():
	capture = "--capture" in OS.get_cmdline_user_args()
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 17:
			push_error(label)


func run():
	if capture:
		if DisplayServer.get_name() == "headless":
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.wildlife.set_physics_process(false)
	forest.wildlife.hide()
	forest.clock.select_preset(3)
	forest.weather.select_preset(5)
	player = forest.player
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	survey()
	for title in Country.LANDMARKS:
		await visit(title)
	if not capture:
		for corner in [Vector2(-1, 1), Vector2.ONE, Vector2(-1, -1), Vector2(1, -1)]:
			await edge(corner)
	player.recover()
	forest.stream_ground(player.position)
	await physics_frame
	check(forest.outlying.is_empty(), "Leaked remote stands")
	if failures == 0:
		print("PASS expanded map, trail network, streamed water, named landmarks and bounded terrain")
	quit(1 if failures else 0)


func survey():
	var length := 0.
	var worst := 0.
	var steep := Vector2.ZERO
	for path: PackedVector2Array in forest.expeditions:
		for i in range(1, path.size()):
			var a := path[i - 1]
			var b := path[i]
			var dist := a.distance_to(b)
			length += dist
			var last: float = forest.height_at(a.x, a.y)
			var n := ceili(dist / .65)
			for j in range(1, n + 1):
				var q := a.lerp(b, float(j) / n)
				if maxf(absf(q.x), absf(q.y)) <= 1000.:
					last = forest.height_at(q.x, q.y)
					continue
				check(forest.path_distance(q.x, q.y) < .03, "Trail breaks at %s" % q)
				var h: float = forest.height_at(q.x, q.y)
				var slope := absf(h - last) * n / dist
				if slope > worst:
					worst = slope
					steep = q
				last = h
	print("Trail length %.2f m, steepest rise %.2f at " % [length, worst], steep)
	check(worst < 1.15, "Excessive grade")
	check(length > 43000., "Trail extent")
	for p: Vector2 in Country.POOLS:
		var h: float = forest.height_at(p.x, p.y)
		check(h < 0. and forest.surface_at(Vector3(p.x, h, p.y)) == "water", "Dry pond %s" % p)


func visit(title: String):
	var p: Vector2 = Country.LANDMARKS[title]
	check(forest.path_distance(p.x, p.y) < .01, "Missing path at " + title)
	player.set_flight(true)
	player.position = Vector3(p.x, 42., p.y)
	player.rotation.y = -PI / 2. if title.ends_with("Ford") else 0.
	player.camera.rotation.x = -.13
	forest.stream_ground(player.position)
	await physics_frame
	await physics_frame
	player.set_flight(false)
	player.body.reset()
	for i in 12:
		player._physics_process(1. / 60.)
	check(player.is_on_floor(), "Unsupported landing at " + title)
	var at: Vector3 = player.position
	check(Vector2(at.x, at.z).distance_to(p) < .8, "Missed " + title)
	check(forest.ground.size() < 60, "Ground count")
	var wet := title in ["Lily Reach", "Palm Islands", "Elephant Glade", "North Ford", "South Ford"]
	if wet:
		var count := 0
		for tile: MeshInstance3D in forest.ground.values():
			if tile.has_node("Backwater") or tile.has_node("Channel"):
				count += 1
		check(count > 0, "Missing visible water at " + title)
	print(title, " ", at, " ", forest.ground.size(), " tiles")
	if capture:
		forest.clock.select_preset(2 if title in ["Mbau Cathedral", "Orchid Shelf", "Amber Gorge"] else 3)
		forest.clock.advance(3.1)
		forest.minimap.hide()
		player.body.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png(OUT + title.to_snake_case() + ".png") == OK, "Save " + title)
		if title == "Palm Islands":
			forest.minimap.show()
			forest.minimap._process(.3)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(OUT + "map.png") == OK, "Save local map")
			forest.inventory.open()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(OUT + "atlas.png") == OK, "Save atlas")
			forest.inventory.close(false)
		return
	var travel := 0.
	# Probe each route with the same sprint budget. The combined visits
	# outlast a full stamina bar even when every route is unobstructed.
	player.stamina = 1.
	player.exhausted = false
	player.keys = {KEY_W: true, KEY_SHIFT: true}
	for i in 80:
		forest.stream_ground(player.position)
		var start: Vector3 = player.position
		player._physics_process(1. / 60.)
		travel += player.position.distance_to(start)
		await physics_frame
	player.clear_keys()
	check(travel > 7.1, "Blocked at " + title + " / " + str(travel))


func edge(direction: Vector2):
	player.set_flight(true)
	var p := direction * Country.LIMIT
	player.position = Vector3(p.x, 33., p.y)
	forest.stream_ground(player.position)
	await physics_frame
	player.set_flight(false)
	for i in 16:
		player._physics_process(1. / 60.)
	check(
		player.is_on_floor() and Vector2(player.position.x, player.position.z).distance_to(p) < 7.,
		"Corner %s" % p
	)
	var map = forest.minimap
	map._process(0.)
	check(Rect2(12, 12, 164, 164).has_point(map._overview(p)), "Atlas extent")
	check(Rect2(12, 12, 164, 164).has_point(map._marker.position), "Marker outside rim")
