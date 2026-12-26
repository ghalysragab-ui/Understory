extends "test_expedition.gd"
## The same scene as Continue, with reproducible wildlife placements.
## The field ledger, foliage, canopy branches and landing surfaces are live.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
var camera: Camera3D


func place(k: int) -> Animal:
	var result: String = world.developer._place(k, false)
	var guests = world.wildlife.guests
	if guests.is_empty() or guests.back().kind != k:
		check(false, "Could not place " + H.NAMES[k] + " " + result)
		return null
	return guests.back()


func stage(a: Animal) -> Dictionary:
	var row := Trade.Value.describe(a)
	row.merge({"quality": 1, "taken": [], "young": a.young})
	var t := {"item": row, "wear": 0., "progress": .70, "left": 10., "points": PackedVector3Array(),
		"trace": .75, "at": world.surface_point(a.position), "ready": false, "guest": a.staged}
	session.ledger.tracks.append(t)
	session.encounter._players[row.id] = a
	a.tracked = true
	return t


func perch() -> void:
	var a := place(H.REDTAIL)
	if not a:
		return
	var start := a.position
	var floor_at: Vector3 = world.surface_point(start)
	var height := start.y - floor_at.y
	print("Red-tailed monkey at ", start, "  Drop ", height)
	check(a.branches and height > .75, "Perched in real canopy")
	var mid := floor_at.lerp(start, .51) + Vector3.UP * .2
	var eye: Vector3 = world.player.camera.global_position
	var axis := Vector3(eye.x - mid.x, 0., eye.z - mid.z).normalized()
	camera.fov = 36.
	var t := stage(a)
	# Stage a leap from the branch towards the open path. This also checks
	# that forward momentum survives the transition to the falling pose.
	a.look_at(Vector3(-1.72, start.y, 27.05))
	a.speed = 6.1
	var prior := a.rig.global_transform
	session.encounter._finish(t, a)
	var haul = session.haul
	var id: String = t.item.id
	check(a.dead and not a.visible and t.ready and haul._falls.has(id), "Handover")
	var pose = haul._falls[id]
	check(prior.is_equal_approx(pose._rig.global_transform), "First pose is unchanged")
	check(not haul.bodies.has(id), "No second body")
	check(session.ledger.valid(session.ledger.snapshot(world.inventory.slots)), "Valid save during fall")
	var feet: Vector3 = world.player.position
	world.player.position = t.at
	check(not haul.nearest() and not haul.interact(), "No mid-air pickup")
	world.player.position = feet
	print("Landing ", t.at, "  Duration ", pose.duration)
	check(t.at.distance_to(floor_at) > 1., "Moving animal carries momentum")
	var dt: float = pose.duration / 24.
	for i in range(25):
		if i:
			haul._advance_falls(dt + .000001)
		if i == 5:
			check(pose._rig.global_position.y < start.y and pose._rig.global_position.y > floor_at.y, "Passing through air")
		var t_fall := clampf(i * dt / pose.impact, 0., 1.)
		var centre := start.lerp(t.at, t_fall * (2. - t_fall)) + Vector3.UP * .23
		centre.y = lerpf(start.y, t.at.y, t_fall * t_fall) + .23
		camera.position = mid + axis * 3.86 + Vector3.UP * 1.3
		camera.look_at(centre)
		await shot("perch-%02d" % i, "fall")
	check(haul.bodies.get(id) == pose and not session.ledger.falling.has(id), "Rest pose survives")
	check(pose.position.distance_to(t.at) < .03, "Rest pose near stored point")
	var saved_at: Vector3 = t.at
	world.clock.elapsed_days = 3.
	session._age_bodies()
	haul.refresh()
	check(Trade.Decay.progress(t.item) == .5 and t.at == saved_at, "Weathering stays in place")
	check(is_equal_approx(pose._body.material_override.get_shader_parameter("weathering"), .5), "Field weathering")
	world.clock.elapsed_days = 5.
	session._age_bodies()
	check(haul.bodies.is_empty() and session.ledger.tracks.is_empty(), "Aged field model retired")


func trail_and_continue() -> void:
	world.player.recover()
	var a := place(H.HOG)
	if not a:
		return
	var t := stage(a)
	var eye: Vector3 = world.player.position
	var path := Vector3(-1.35, .26, 27.6)
	var game = session.encounter
	for i in 7:
		a.position = world.surface_point(path + Vector3(.15 * sin(i), 0., -.81 * i))
		game._process(.22)
	check(game._drops.multimesh.visible_instance_count > 0, "Active droplets")
	var marks: Array = session.ledger.blood.marks
	check(marks.size() >= 6 and game._stains.multimesh.visible_instance_count >= 6, "Ground trail")
	check(marks[-1].left > marks[-6].left, "Later contacts last longer")
	var mark_life: float = marks[-6].left
	camera.fov = 53.
	camera.position = path + Vector3(.04, 1.37, .8)
	camera.look_at(path + Vector3.FORWARD * 1.7)
	await shot("trace", "fall")
	world.wildlife._stream(eye + Vector3.RIGHT * 180., world.clock.day)
	check(a.tracked and a.visible and a in world.wildlife.active, "Still present beyond streaming distance")
	var id: String = t.item.id
	tap(KEY_P)
	await load_game()
	tap(KEY_ENTER)
	check(session.active, "Continue an active trail")
	if not session.active:
		return
	world.wildlife._stream(world.player.position, world.clock.day)
	game = session.encounter
	check(is_equal_approx(session.ledger.blood.marks[-6].left, mark_life), "Continue restores each mark")
	game._process(.2)
	var resident = game._players.get(id)
	check(is_instance_valid(resident) and resident.tracked, "Reconnect placed animal")
	game._process(12.)
	check(session.ledger.tracks.size() == 1 and session.ledger.tracks.front().ready, "Resolved after Continue")
	session.haul._advance_falls(3.)
	check(session.haul.bodies.has(id) and session.ledger.sightings[H.HOG].count == 1, "One body, one success")
	check(session.ledger.valid(session.ledger.snapshot(world.inventory.slots)), "Valid final state")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var dev = world.developer
	dev.set_enabled(true)
	dev._random.seed = 23
	world.clock.set_hour(12.5)
	world.weather.select_preset(5)
	world.wildlife.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.body.hide()
	dev.set_process(false)
	dev.hide()
	world.minimap.hide()
	session.equip(0)
	session.panel.hide()
	session.encounter.set_process(false)
	session.haul.set_physics_process(false)
	camera = Camera3D.new()
	world.add_child(camera)
	camera.current = true
	for i in 3:
		await physics_frame
	await perch()
	await process_frame
	await trail_and_continue()
	if not failures:
		print("PASS canopy handover, ground contact, decay, active trails and Continue")
	quit(1 if failures else 0)
