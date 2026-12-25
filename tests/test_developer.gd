extends SceneTree
## Exercise the opt-in controller and placements against a populated Ituri forest.
const H := preload("res://fauna/habitats.gd")
var failures := 0
var steps := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures <= 20:
			push_error(label)


func frames(n: int):
	for i in n:
		await physics_frame


func run():
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 61283
	root.add_child(world)
	var player = world.player
	var dev = world.developer
	dev._random.seed = 110729
	await frames(30)
	player.step.connect(func(_pos): steps += 1)
	world._command(KEY_F)
	dev.spawn(0)
	dev.set_month(7)
	check(
		not dev.enabled and not player.flying and dev.count == 0 and dev.month == 1,
		"Developer tools active by default"
	)
	world.inventory.open()
	dev.set_enabled(true)
	dev.set_hour(5.5)
	dev.set_month(4)
	dev.set_temperature(31.5)
	await frames(5)
	check(world.clock.month == 4 and world.weather.month == 4 and not dev.cycling, "Season or clock")
	check(
		is_equal_approx(dev.hour, 5.5) and dev.temperature == 31.5 and not dev.automatic_temp,
		"Manual override"
	)
	var before := {}
	for animal in world.wildlife.active:
		before[animal] = true
	for kind in H.IDS.size():
		player.rotation.y = 0.
		var result: String = dev.spawn(kind)
		print(H.IDS[kind], "   ", result)
		var social: bool = dev.Party.SOCIAL.has(kind)
		check(dev.count >= 2 if social else dev.count == 1, "Natural placement " + H.IDS[kind])
		if dev.count > 0:
			for member in world.wildlife.guests:
				check(not member.young and (member.party != null) == social, "Adult/group choice")
			var guest = world.wildlife.guests[0]
			if kind == H.HOG:
				check(dev._screening(player.camera.global_position, guest) == 0., "Hog hidden in plants")
			check(guest.kind == kind and guest in world.wildlife.active and guest.staged, "Wrong guest")
			check(player.camera.is_position_in_frustum(guest._ear()), "Spawn outside view " + H.IDS[kind])
			await frames(2)
			dev.clear_spawned()
			check(guest not in world.wildlife.active and dev.count == 0, "Guest retained")
	for animal in before:
		check(animal in world.wildlife.active, "Cleared a natural resident")
	# Mixed resident and developer populations must survive streaming.
	for i in dev.LIMIT:
		player.rotation.y = (i % 12) * TAU / 12.
		dev.spawn(H.MOUSE)
	check(dev.count == dev.LIMIT, "Cannot fill available spawn slots")
	check(
		dev.spawn(H.HOG) == "Clear spawned animals first" and dev.count == dev.LIMIT, "Ignored guest limit"
	)
	var first = world.wildlife.guests.front()
	dev.set_flight(true)
	player.position = Vector3(-88., 32., 32.)
	await frames(10)
	check(first not in world.wildlife.active and not first.visible, "Distant guest active")
	player.position = player.START
	await frames(10)
	check(first in world.wildlife.active and first.visible, "Guest absent after return")
	dev.clear_spawned()
	await frames(3)
	check(not is_instance_valid(first) and dev.count == 0, "Streamed guests leaked")
	player.rotation = Vector3.ZERO
	player.camera.rotation = Vector3.ZERO
	dev.set_flight(true)
	world.inventory.close(false)
	check(player.flying and not player.body.visible, "Flight did not start")
	var origin: Vector3 = player.position
	player.keys = {KEY_SPACE: true, KEY_W: true, KEY_SHIFT: true}
	await frames(50)
	check(player.position.y > origin.y + 9. and player.position.z < origin.z - 9., "No fly movement")
	player.keys = {KEY_C: true}
	var top: float = player.position.y
	await frames(25)
	player.clear_keys()
	check(player.position.y < top - 2. and steps == 0, "Fly down or phantom footsteps")
	# Land directly over the curved split trunk. A valid patch nearby must
	# be found even when the point under the camera is completely blocked.
	player.position = Vector3(0.61, 10., 21.1)
	world._command(KEY_F)
	await frames(40)
	check(not player.flying and player.is_on_floor() and player.body.visible, "Failed landing")
	check(
		Vector2(player.position.x, player.position.z - 21.1).length() < 6.,
		"Reset instead of landing nearby"
	)
	dev.set_flight(true)
	dev.spawn(H.HOG)
	dev.set_cycling(true)
	dev.set_enabled(false)
	await frames(30)
	check(
		not player.flying and not dev.enabled and dev.count == 0 and dev.automatic_temp and dev.cycling,
		"Incomplete exit"
	)
	if not failures:
		print(
			"PASS gated flight, ascent, descent, safe landing, no footsteps, calendar, temperature, 123 spawns and cleanup"
		)
	quit(1 if failures else 0)
