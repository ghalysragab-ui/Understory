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
	river.contact.emit(actor.label(),river.GRAB_DAMAGE,actor)
	check(player.health.points == 100 and not session.pull.active, "No damage while browsing")
	tap(KEY_I)
	await shot("bank","escape")
	river.contact.emit(actor.label(),river.GRAB_DAMAGE,actor)
	var pull = session.pull
	check(player.health.points == 70 and pull.active and not session._on_foot(), "Thirty HP contact")
	check(not player.is_processing_input() and not world.wildlife.defence_enabled, "No competing actions")
	session._hunt(true)
	tap(KEY_R)
	tap(KEY_I)
	check(not world.inventory.visible and player.position == from and not session.encounter.aiming, "Input stays closed")
	key(KEY_X, true)
	var echo := InputEventKey.new()
	echo.keycode = KEY_X
	echo.pressed = true
	echo.echo = true
	for i in 10:
		root.push_input(echo, true)
		key(KEY_X, true)
	check(pull.presses == 1, "A held key cannot win")
	key(KEY_X, false)
	session._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	session._physics_process(5.)
	tap(KEY_X)
	check(pull.presses == 1 and pull.remaining == pull.WINDOW, "No lost time in background")
	session._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	for i in 60:
		if i in [9, 17, 25, 32, 42, 52]:
			tap(KEY_X)
		session._physics_process(.05)
		if i in [18, 35, 58]:
			await shot("struggle-%02d" % i,"escape")
	check(player.position.distance_to(from)>1.45 and player.position.x < edge and world.surface_point(player.position).y < 0., "Pulled from bank to river")
	check(actor.position.x < player.position.x and pull.presses == 7 and pull.outcome == 0, "Last press matters")
	check(session.save(), "Save during pull")
	var saved: Dictionary = session.saves.latest(world,book)
	check(saved.position == player.START and saved.health == player.health.CAMP_HP, "Recoverable checkpoint")
	var during := memory.duplicate(true)
	tap(KEY_X)
	check(pull.outcome == 1 and player.health.points == 70 and book.equipped == old_item, "Final tap wins without changing gear")
	session._physics_process(.1)
	await shot("free","escape")
	check(session.save(), "Save during release")
	saved = session.saves.latest(world,book)
	check(saved.position == from and saved.health == 70, "Escaped checkpoint at the bank")
	for i in 15:
		session._physics_process(.05)
	check(not pull.active and player.position == from and player.health.points == 70, "Escape leaves the player on site")
	check(not river.pulling and actor.state == river.RETREAT, "Animal disengages")
	check(player.body.visible and player.is_processing_input() and player.camera.rotation.z == 0., "View and controls restored")
	check(is_equal_approx(player.camera.position.y, player.EYE) and not player.health.rescued, "No escape teleport")
	await shot("bank-safe","escape")
	river.contact.emit(actor.label(),river.GRAB_DAMAGE,actor)
	check(not pull.active, "Escape grace prevents a second immediate grab")

	# Existing protective clothing should still reduce the initial loss.
	var supplies = book.supplies
	supplies.count[supplies.VEST] = 1
	supplies.vest = true
	player.health.restore(100)
	river.contact.emit(actor.label(),river.GRAB_DAMAGE,actor)
	var protected_hp: int = 100 - supplies.reduced(river.GRAB_DAMAGE)
	check(protected_hp > 70 and player.health.points == protected_hp, "Protective clothing")
	for i in pull.REQUIRED - 1:
		tap(KEY_X)
	for i in 79:
		session._physics_process(.05)
	tap(KEY_X)
	for i in 14:
		session._physics_process(.05)
	check(not pull.active and player.health.points == protected_hp and player.position == from, "Last-tick escape")
	supplies.vest = false

	# A low-health walker still gets the full window. A late press has no effect.
	player.health.restore(10)
	river.contact.emit(actor.label(),river.GRAB_DAMAGE,actor)
	check(player.health.points == 1 and pull.active and pull.presses == 0, "Full chance even below contact damage")
	for i in 7:
		tap(KEY_X)
	for i in 79:
		session._physics_process(.05)
	check(pull.outcome == 0 and player.health.points == 1, "Cannot lose early")
	await shot("last-chance","escape")
	session._physics_process(.05)
	tap(KEY_X)
	check(pull.outcome == -1 and player.health.points == 0, "Cannot win after timeout")
	for i in 25:
		session._physics_process(.05)
		if i == 12:
			await shot("submerge","escape")
	check(not pull.active and not river.pulling and player.position == player.START, "Returns home")
	check(player.health.rescued and player.camera.rotation.z == 0. and player.is_processing_input(), "Restore view and input")
	check(session.encounter.art.visible == (old_item != 0) and book.credits == cash, "Gear and wallet restored")
	await shot("camp","escape")
	memory = during
	await load_game()
	tap(KEY_ENTER)
	check(session.active and not session.saves.damaged and world.player.position == world.player.START, "Continue mid-rescue at camp")
	check(world.player.health.points >= world.player.health.CAMP_HP and not session.pull.active, "No second rescue")
	if not failures:
		print("PASS struggle, distinct presses, pause, escape, timeout, recovery and interrupted saves")
	quit(int(failures > 0))
