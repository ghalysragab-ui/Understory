extends "test_mushrooms.gd"
## Stage the real forest, lighting, camera, HUD and walking timers. The
## visitor is a visual rig. It must never enter the wildlife population.
const Animal := preload("res://fauna/animal.gd")


func view_at(hour: float) -> void:
	world.clock.set_hour(hour)
	world.palette.apply(world.clock, world.player.camera.global_position, null)
	session.instruments.refresh()


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	world.weather.select_preset(5)
	var player = world.player
	var caps: Caps = player.caps
	var ui = session.instruments
	var lens: ShaderMaterial = ui._shader
	var eye := Vector3(-2.4, 1.94, 24.)
	stand(Vector2(eye.x, eye.z))
	player.camera.global_position = eye
	player.camera.look_at(Vector3(-6.8, 1.7, 13.))
	world.set_process(false)
	world.minimap.hide()
	player.body.hide()
	session.hotbar.hide()
	panel.hide()
	ui.set_process(false)
	view_at(12.5)
	await shot("day", "mirage")
	caps._rolls.seed = 1
	caps.pouch[Caps.NIGHT] = 1
	caps.eat(Caps.NIGHT, player)
	ui.refresh()
	check(lens.get_shader_parameter("moonbell") and not lens.get_shader_parameter("goggles"), "Moonbell uses natural colour")
	await shot("day-lit", "mirage")
	view_at(22.)
	await shot("night-lit", "mirage")
	caps.end_vision()
	ui.refresh()
	await shot("night", "mirage")
	session.ledger.kit.append(Trade.NIGHT)
	session.ledger.vision = 1
	ui.refresh()
	check(lens.get_shader_parameter("goggles") and not lens.get_shader_parameter("moonbell"), "Green goggles unchanged")
	caps.pouch[Caps.NIGHT] = 1
	caps.eat(Caps.NIGHT, player)
	ui.refresh()
	check(not lens.get_shader_parameter("goggles") and lens.get_shader_parameter("moonbell"), "Moonbell overrides same mode")
	tap(KEY_K)
	check(lens.get_shader_parameter("goggles") and not lens.get_shader_parameter("moonbell"), "K restores the goggles")
	session.ledger.vision = 0
	eye = Vector3(.4, 2., 29.4)
	stand(Vector2(eye.x, eye.z))
	player.camera.global_position = eye
	player.camera.look_at(Vector3(8., 1., 19.))
	view_at(16.)
	var actor := Animal.new()
	actor.kind = Animal.H.HOG
	actor.forest = world
	world.add_child(actor)
	actor._rebuild_rig()
	actor.rotation.y = 1.7
	actor.position = world.surface_point(eye - player.camera.global_basis.z * 5. + player.camera.global_basis.x * 1.6)
	world.wildlife.active.append(actor)
	var before := actor.rig.transform
	var count: int = world.wildlife.active.size()
	await shot("walk", "mirage")
	caps._rolls.seed = 39
	caps.pouch[Caps.ENERGY] = 1
	caps.eat(Caps.ENERGY, player)
	check(caps.trip_left == 60. and not caps.has(Caps.ENERGY), "Dud instead of a power")
	for i in 5:
		caps.advance(3. if i == 0 else 6., player.health)
		ui._process(.12)
		check(ui._lens.visible and ui._mode == 0 and ui._mirage != null, "Visible without goggles")
		check(ui._mirage._guest.visible and not ui._mirage._guest is Animal, "Apparition has no animal controller")
		check(world.wildlife.active.size() == count, "No phantom in the roster")
		check(actor.rig.transform == before and actor.rig._material.get_shader_parameter("mirage").w > .4, "Only displayed size changes")
		if i < 3:
			await shot("vision-%d" % i, "mirage")
	var wave: Vector3 = lens.get_shader_parameter("reverie")
	check(wave.is_equal_approx(Vector3(1., 27., .9)), "90% distortion with full colour and unchanged timing")
	var pulse: float = actor.rig._material.get_shader_parameter("mirage").w
	check(is_equal_approx(pulse, .84 + .29 * .9 * sin(27. * 2.36)), "90% size oscillation")
	# Midway through the final visit, sample a second position off centre.
	var guest_at: Vector3 = ui._mirage._guest.global_position
	ui._mirage.show_at(world, 28.5, 1.)
	var offset: Vector3 = ui._mirage._guest.global_position - guest_at
	check(is_equal_approx(offset.dot(ui._mirage._cross), .25 * 15. * .9), "90% lateral travel")
	var bob := .53 * .9 * (sin(28.5 * 1.86) - sin(27. * 1.86))
	check(is_equal_approx(offset.y, bob), "90% vertical bob")
	tap(KEY_B)
	ui._process(.01)
	check(not player.step_motion and lens.get_shader_parameter("reverie") == wave, "B keeps the full mushroom effect")
	check(ui._mirage._guest.global_position == guest_at and caps.trip_left == 33., "No guest jump or timer reset")
	tap(KEY_I)
	ui._process(.01)
	check(not ui._lens.visible and not ui._mirage, "Inventory hides the effect")
	check(actor.rig._material.get_shader_parameter("mirage") == Vector4.ZERO, "No scale in menu")
	tap(KEY_I)
	ui._process(.01)
	check(ui._lens.visible and lens.get_shader_parameter("reverie") == wave, "Restored after menu")
	tap(KEY_K)
	tap(KEY_K)
	check(caps.trip_left == 33. and lens.get_shader_parameter("reverie") == wave, "Goggles cannot cancel a dud")
	caps.advance(33., player.health)
	ui._process(.01)
	check(caps.trip_left == 0. and not ui._lens.visible and not ui._mirage, "60 seconds restores the view")
	check(actor.rig._material.get_shader_parameter("mirage") == Vector4.ZERO, "No lingering enlargement")
	world.wildlife.active.erase(actor)
	actor.free()
	await process_frame
	if not failures:
		print("PASS Moonbell day and night, goggles, 5 apparitions, visual size, 90% motion independent of bob, menus and expiry")
	quit(int(failures > 0))
