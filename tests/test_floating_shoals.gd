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
			check(t.at == expected and haul._afloat[id].rising(), "No displacement before surfacing")
		if i == 29:
			await shot("rising", "floating")
	var bounds: AABB = body._body.global_transform * body._body.get_aabb()
	check(bounds.position.y < 0. and bounds.end.y > 0., "Partially submerged")
	var pose: Transform3D = body.transform
	haul._physics_process(.55)
	check(not pose.is_equal_approx(body.transform) and not haul._afloat[id].rising(), "Bobbing after rise")
	var distance: float = t.at.distance_to(expected)
	check(t.at.z > expected.z and t.at.y == 0. and distance > .2 and distance < .29, "Slow current after rise")
	centre = body._body.global_transform * body._body.get_aabb().get_center()
	check(centre.distance_to(t.at) < .025, "Pickup marker follows fish")
	expected = t.at
	camera.look_at(expected)
	await shot("surface", "floating")
	camera.queue_free()
	player.camera.current = true
	player.position = world.surface_point(expected + Vector3.BACK * 1.07)
	player.camera.look_at(expected)
	world.minimap.show()
	panel.show()
	check(session.save(), "Save a floating fish")
	if "--browser-fixture" in OS.get_cmdline_user_args():
		var dir := ProjectSettings.globalize_path("res://../build/current")
		DirAccess.make_dir_recursive_absolute(dir)
		var file := FileAccess.open(dir + "/fish.json", FileAccess.WRITE)
		file.store_string(JSON.stringify([memory.get(0, ""), memory.get(1, "")]))
		file.close()
	await load_game()
	tap(KEY_ENTER)
	freeze()
	haul = session.haul
	check(book.tracks.size() == 1 and book.tracks[0].at == expected and haul.bodies.has(id), "Same spot on Continue")
	haul._physics_process(.5)
	check(book.tracks[0].at.z > expected.z, "Continue resumes downstream drift")
	check(haul.nearest().get("item", {}).get("id") == id, "Within wading reach")
	tap(KEY_F)
	check(book.pack.size() == 1 and book.pack[0].id == id and haul.bodies.is_empty(), "F packs the floating catch")
	if book.pack.is_empty():
		quit(1)
		return
	player.recover()
	check(haul.drop_item(0), "Drop on boards")
	check(haul.bodies[id]._shade.visible and haul.bodies[id].position.y > .5, "Normal dry placement")
	var dry: Vector3 = book.tracks[0].at
	haul._physics_process(2.)
	check(book.tracks[0].at == dry, "No movement on boards")
	tap(KEY_F)
	check(book.pack.size() == 1, "Pick back up")
	player.position = world.surface_point(expected + Vector3.BACK * 1.35)
	check(haul.drop_item(0), "Drop in water")
	check(not haul.bodies[id]._shade.visible and book.tracks[0].at.y == 0., "Float again")
	var dropped: Vector3 = book.tracks[0].at
	haul._physics_process(1.)
	check(book.tracks[0].at.z > dropped.z, "Drop resumes drift")
	haul.toggle()
	check(book.dragging == id, "Fish attached")
	var held: Vector3 = book.tracks[0].at
	haul._float_fish(2.)
	check(book.tracks[0].at == held, "A held fish does not drift away")
	haul.toggle()
	check_passage(book.tracks[0])
	world.clock.elapsed_days += Trade.Decay.LIFETIME + .1
	session._age_bodies()
	check(book.tracks.is_empty() and haul.bodies.is_empty() and haul._afloat.is_empty(), "Decomposition releases body and motion")
	if not failures:
		print("PASS floating shoal, rise, immersion, downstream drift, Continue, F pickup, dry and wet drops, expiry")
	quit(int(failures > 0))


func check_passage(t: Dictionary) -> void:
	var haul = session.haul
	var first: Vector3 = t.at
	for i in 400:
		var p: Vector3 = t.at
		haul._float_fish(1.)
		check(t.at.z >= p.z and t.at.distance_to(p) <= .181, "Gentle downstream motion")
		check(world.surface_at(t.at) == "water", "Inside the channel")
		check(not haul.Cabin.on_boards(t.at + Vector3.UP * .55), "Clear of the lodge")
		for stone: Vector3 in world.stones:
			var gap := Vector2(t.at.x - stone.x, t.at.z - stone.y).length()
			check(gap >= stone.z + .2, "Clear of stones")
		if t.at.z > 40.:
			break
	check(t.at.z > 40. and absf(t.at.x - first.x) > 2., "Around the bend and past the landing")
	check(haul.nearest().is_empty(), "Pickup has moved out of reach")
	player.position = world.surface_point(t.at + Vector3.BACK * .45)
	check(haul.nearest() == t, "Pickup follows the current")
	var pool := Vector3(world.MARSH.x, 0., world.MARSH.y)
	var drift: Vector3 = haul.FloatingFish.downstream(world, pool) - pool
	check(drift.z > .01 and drift.length() < .02, "Slow backwater ripples")
