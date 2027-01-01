extends "test_expedition.gd"
## Start on dry ground, use the live contact handler, and stage the passage
## of physics ticks for reproducible images of the transition.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var player = world.player
	var river = world.river_life
	var book: Trade = session.ledger
	world.wildlife.population_seed = 61283
	for node in [session, world.wildlife, river, player, session.haul]:
		node.set_physics_process(false)
	world.shoals.set_process(false)
	world.clock.set_hour(12.5)
	world.weather.select_preset(5)
	var z: float = river.crocodiles(61283,0).values()[0]
	var edge: float = world.river_x(z) + world.half_width(z)
	var point := Vector3(edge + .55,0,z)
	world.stream_ground(point)
	river._stream(point)
	var actor = river.active.front()
	player.position = world.surface_point(point)
	player.rotation.y = PI*.5
	player.camera.rotation.x = -.38
	actor.position = Vector3(edge-1.25,0,z)
	actor.rotation.y = -PI*.5
	actor.display = 1.
	river._place(actor,.1)
	await physics_frame
	await physics_frame
	var from: Vector3 = player.position
	var cash := book.credits
	var old_item := book.equipped
	session._focused = true
	tap(KEY_I)
	river.contact.emit(actor.label(),100,actor)
	check(player.health.points == 100 and not session.pull.active,"No damage while browsing")
	tap(KEY_I)
	await shot("bank","pull")
	river.contact.emit(actor.label(),100,actor)
	check(player.health.points == 0 and session.pull.active and not session._on_foot(), "Immediate defeat")
	check(not player.is_processing_input() and not world.wildlife.defence_enabled, "No competing actions")
	session._hunt(true)
	tap(KEY_R)
	tap(KEY_I)
	check(not world.inventory.visible and player.position == from and not session.encounter.aiming,"Input stays closed")
	for i in 20:
		session._physics_process(.05)
		if i in [7,14,19]:
			await shot("pull-%02d" % i,"pull")
	check(player.position.distance_to(from)>1.45 and player.position.x < edge and world.surface_point(player.position).y < 0., "Pulled from bank to river")
	check(actor.position.x < player.position.x, "Grab stays visible")
	check(session.save(), "Save mid-rescue")
	var saved: Dictionary = session.saves.latest(world,book)
	check(saved.position == player.START and saved.health == player.health.CAMP_HP, "Recoverable checkpoint")
	var during := memory.duplicate(true)
	for i in 18:
		session._physics_process(.05)
		if i == 5:
			await shot("submerge","pull")
	check(not session.pull.active and not river.pulling and player.position == player.START, "Returns home")
	check(player.health.rescued and player.camera.rotation.z == 0. and player.is_processing_input(), "Restore view and input")
	check(session.encounter.art.visible == (old_item != 0) and book.credits == cash, "Gear and wallet restored")
	for i in 8:
		session._physics_process(.21)
	await shot("camp","pull")
	memory = during
	await load_game()
	tap(KEY_ENTER)
	check(session.active and not session.saves.damaged and world.player.position == world.player.START, "Continue mid-rescue at camp")
	check(world.player.health.points >= world.player.health.CAMP_HP and not session.pull.active, "No second rescue")
	if not failures:
		print("PASS crocodile bank pull, submerged view, recovery, input and interrupted save")
	quit(int(failures > 0))
