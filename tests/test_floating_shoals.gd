extends "test_river_access.gd"
## Real shoal members, staged at an open part of the channel. The test
## uses the normal save/Continue route and the player's pickup command.

func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	freeze()
	world.weather.select_preset(5)
	world.clock.set_hour(15.2)
	session.equip(0)
	var f = find_resident(River.Schools.TIGER)
	if not f:
		check(false, "Tigerfish missing")
		quit(1)
		return
	var spot := Vector3(world.river_x(8.), -.46, 8.)
	world.stream_ground(spot)
	f.position = spot
	f.yaw = 1.3
	f.velocity = Vector3(-.4, .03, -.07)
	var entry := {"day": world.clock.day + 1, "z": spot.z, "young": f.family.progress < 1.}
	book.river_seen[River.IDS[f.kind]] = entry
	player.position = world.surface_point(spot + Vector3.BACK * 1.07)
	player.rotation.y = 0.
	player.camera.look_at(Vector3(spot.x, 0., spot.z))
	var expected := Vector3(spot.x, 0., spot.z)
	var haul = session.haul
	session.river._complete(session, f)
	var t: Dictionary = book.tracks.back()
	var id: String = t.item.id
	var body = haul.bodies[id]
	check(t.at.is_equal_approx(expected), "Surface above the swimmer")
	check(not body._shade.visible, "No land shadow")
	var centre: Vector3 = body._body.global_transform * body._body.get_aabb().get_center()
	check(centre.distance_to(spot) < .001, "Starts at the swimmer's depth")
	var xp := book.xp
	session.river._complete(session, f)
	check(book.tracks.size() == 1 and book.xp == xp, "Single record")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = expected + Vector3(.22, .5, 1.)
	camera.look_at(expected)
	camera.fov = 37.
	camera.current = true
	world.minimap.hide()
	panel.hide()
	await shot("submerged", "floating")
	for i in 60:
		haul._physics_process(1. / 30.)
		if i == 15:
			var mid: Vector3 = body._body.global_transform * body._body.get_aabb().get_center()
			check(mid.y > spot.y + .02 and mid.y < -.04, "Continuous rise through the water")
		if i == 29:
			await shot("rising", "floating")
	var bounds: AABB = body._body.global_transform * body._body.get_aabb()
	check(bounds.position.y < 0. and bounds.end.y > 0., "Partially submerged")
	var pose: Transform3D = body.transform
	haul._physics_process(.55)
	check(not pose.is_equal_approx(body.transform) and t.at == expected, "Bobbing without drift")
	await shot("surface", "floating")
	camera.queue_free()
	player.camera.current = true
	world.minimap.show()
	panel.show()
	check(session.save(), "Save a floating fish")
	if "--browser-fixture" in OS.get_cmdline_user_args():
		var path := ProjectSettings.globalize_path("res://../build/riverbank/fish.json")
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify([memory.get(0, ""), memory.get(1, "")]))
		file.close()
	await load_game()
	tap(KEY_ENTER)
	freeze()
	haul = session.haul
	check(book.tracks.size() == 1 and book.tracks[0].at == expected and haul.bodies.has(id), "Same spot on Continue")
	check(haul.nearest().get("item", {}).get("id") == id, "Within wading reach")
	tap(KEY_F)
	check(book.pack.size() == 1 and book.pack[0].id == id and haul.bodies.is_empty(), "F packs the floating catch")
	if book.pack.is_empty():
		quit(1)
		return
	player.recover()
	check(haul.drop_item(0), "Drop on boards")
	check(haul.bodies[id]._shade.visible and haul.bodies[id].position.y > .5, "Normal dry placement")
	tap(KEY_F)
	check(book.pack.size() == 1, "Pick back up")
	player.position = world.surface_point(expected + Vector3.BACK * 1.35)
	check(haul.drop_item(0), "Drop in water")
	check(not haul.bodies[id]._shade.visible and book.tracks[0].at.y == 0., "Float again")
	world.clock.elapsed_days += Trade.Decay.LIFETIME + .1
	session._age_bodies()
	check(book.tracks.is_empty() and haul.bodies.is_empty() and haul._afloat.is_empty(), "Decomposition releases body and motion")
	if not failures:
		print("PASS floating shoal, rise, immersion, stable anchor, Continue, F pickup, dry and wet drops, expiry")
	quit(int(failures > 0))
