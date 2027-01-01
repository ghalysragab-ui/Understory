extends "test_patches.gd"
## Exercise the two new yellow regions through the live scene and input path.
## The inherited game harness stores its saves in memory only.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	freeze()
	session.encounter.set_process(false)
	player.position = world.floor_point(-30.8, .47)
	world.stream_ground(player.position)
	world.weather.select_preset(5)
	world._process(0.)
	await physics_frame
	await physics_frame
	var actor := Animal.new()
	world.wildlife.add_child(actor)
	var spot: Vector3 = world.floor_point(-33.54, .47)
	if not actor.setup(world, Animal.H.GORILLA, spot, 913, 0):
		check(false, "Could not stage the test rig")
		quit(1)
		return
	actor.position = actor._floor(spot)
	actor.rotation.y = -.70
	world.wildlife.active.append(actor)
	var shapes := Zones.yellow_shapes(actor.rig)
	if shapes.size() < 4:
		check(false, "Missing yellow orb or strand")
		quit(1)
		return
	exercise(actor, shapes, 0, "orb")
	exercise(actor, shapes, floori(shapes.size() * .5), "pearl")
	check(book.tracks.size() == 1 and book.xp == 0, "One shared live record")
	if not failures:
		print("PASS yellow orb and pearl through primary input, HUD state, single x3 and normal timer")
	quit(int(failures > 0))


func exercise(actor: Animal, shapes: Array[Transform3D], index: int, label: String) -> void:
	var rig: Node3D = actor.rig
	var encounter = session.encounter
	var pos := rig.to_global(shapes[index].origin)
	player.camera.look_at(pos)
	# Verify this fixture isolates the chosen yellow shape from the original
	# center and the other new shapes. No color is injected into the game.
	var carrier := rig.get_child(0) as MeshInstance3D
	var core := carrier.global_transform * Zones.frame(carrier.mesh)
	check(distance_squared(core) > Zones.CENTER_RADIUS ** 2, label + " overlaps the original core")
	for i in shapes.size():
		if i != index:
			check(distance_squared(rig.global_transform * shapes[i]) > 1., label + " overlaps %d" % i)
	var item := Trade.Value.describe(actor)
	var trail: Dictionary = encounter.track_for(item.id)
	var previous: float = trail.get("progress", 0.)
	var health: float = trail.get("health", 1.)
	encounter.cooldown = 0.
	encounter.zone_time = 0.
	encounter.last_zone = -1
	sample()
	primary(true)
	check(encounter.last_zone == -1 and encounter.track_for(item.id).get("progress", 0.) == previous,
		label + " changed the ledger before release")
	var energy: float = encounter.charge
	primary(false)
	trail = encounter.track_for(item.id)
	if trail.is_empty():
		check(false, "No active event for " + label)
		return
	var base: float = encounter.event_points(energy, book.stats(book.equipped)[2], encounter.focus)
	var expected := 3. * base / Trade.max_health(item.grams)
	check(encounter.last_zone == Zones.CENTER and encounter.zone_time > 0., label + " HUD feedback")
	check(is_equal_approx(trail.progress - previous, expected), label + " x3 score")
	check(is_equal_approx(health - trail.health, expected), label + " single x3 change")
	var baseline := {"item": trail.item, "progress": trail.progress}
	Trade.Bleeding.begin(baseline, 0., 0., 1.)
	check(is_equal_approx(trail.loss_rate, baseline.loss_rate), label + " normal timer")
	var saved := trail.duplicate(true)
	primary(true)
	primary(false)
	check(saved == trail, label + " duplicate during cooldown")


func distance_squared(shape: Transform3D) -> float:
	var basis := shape.basis.inverse()
	var offset: Vector3 = basis * (player.camera.global_position - shape.origin)
	var axis: Vector3 = (basis * player.camera.global_basis.z).normalized()
	return offset.slide(axis).length_squared()
