extends "test_hauling.gd"
## Use --fixed-fps 30. Append -- --capture on a display to inspect both cabs,
## the running gear, loading and bodywork of the two motor upgrades.

func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	var book: Trade = session.ledger
	var p = world.player
	var haul = session.haul
	var render := "--capture" in OS.get_cmdline_user_args()
	world.clock.cycling = false
	world.clock.select_preset(2)
	world.weather.select_preset(5)
	book.credits = 45000
	tap(KEY_F)
	panel._select(panel.TOOLS)
	for tier in 4:
		panel._activate("buy", Trade.REINFORCEMENT)
	check(book.cart_tier() == 5 and not haul.motorized(), "Four manual upgrades")
	await shot("desk", "safari")
	var speeds := []
	for tier in [Trade.SAFARI, Trade.TRUCK]:
		var label := "truck" if tier == Trade.TRUCK else "cart"
		var cost := 32000 if tier == Trade.TRUCK else 9000
		var balance := book.credits
		panel._activate("buy", Trade.REINFORCEMENT)
		check(book.credits == balance - cost and book.cart_tier() == tier, "Paid upgrade " + label)
		tap(KEY_ESCAPE)
		check(haul.motorized() and haul.near_cart() and haul.barrow.tier == tier, "Parked " + label)
		if render:
			session.equip(0)
			await exterior(label)
		tap(KEY_Z)
		check(p.driving and book.pushing and not p.body.visible, "Driving " + label)
		for i in 4:
			await physics_frame
		check(haul._arms._mode == "drive" and haul._arms.visible, "Hands on wheel")
		p.camera.rotation.x = -.344
		panel._refresh = 0.
		await shot(label + "-cab", "safari")
		p.camera.rotation.x = -.174
		if render:
			key(KEY_W, true)
			for i in 8:
				await physics_frame
			key(KEY_W, false)
			await shot(label + "-drive", "safari")
			tap(KEY_Z)
			p.recover()
			book.cart_at = Trade.CART_HOME
			book.cart_yaw = 0.
			haul.refresh()
			tap(KEY_F)
			panel._select(panel.TOOLS)
			continue
		# A temporary narrow gate on the pier admits only the smaller chassis.
		var gate := StaticBody3D.new()
		world.add_child(gate)
		for side in [-1., 1.]:
			var post := CollisionShape3D.new()
			post.shape = BoxShape3D.new()
			post.shape.size = Vector3(.12, 2., .12)
			post.position = p.position + Vector3(side * .817, 1., -.747)
			gate.add_child(post)
		await physics_frame
		check(haul._lane_clear(p.position, 0., -1.) == (tier == Trade.SAFARI), "Vehicle width in a 1.51 m gap")
		gate.queue_free()
		await physics_frame
		await physics_frame
		var start: Vector3 = p.position
		key(KEY_W, true)
		key(KEY_SHIFT, true)
		tap(KEY_SPACE)
		for i in ceili(.61 * Engine.physics_ticks_per_second):
			await physics_frame
		var speed: float = -p.velocity.z
		print(label, " reached ", speed, " m/s on deck, delta ", start - p.position)
		check(speed > p.SPRINT and start.z - p.position.z > 2., "Accelerate off landing " + label)
		check(p.stamina == 1. and p.velocity.y <= .1, "No leg fatigue or jumping")
		check(haul._motor_audio and haul._motor_audio.playing, "Rolling sound")
		speeds.append(haul.speed_limit(true))
		key(KEY_W, false)
		key(KEY_SHIFT, false)
		for i in ceili(.42 * Engine.physics_ticks_per_second):
			await physics_frame
		check(is_zero_approx(haul._road_speed) and p.position.distance_to(book.cart_at) < .45, "Brake in place")
		key(KEY_S, true)
		var stopped: Vector3 = p.position
		for i in 10:
			await physics_frame
		key(KEY_S, false)
		check(p.position.z > stopped.z + .13, "Reverse")
		for i in 12:
			await physics_frame
		key(KEY_A, true)
		for i in 4:
			await physics_frame
		key(KEY_A, false)
		check(absf(book.cart_yaw) > .02 and is_equal_approx(book.cart_yaw, p.rotation.y), "Turn, no sidestep")
		tap(KEY_Z)
		check(not p.driving and not book.pushing and p.body.visible and haul.near_cart(), "Step out beside vehicle")
		check(p.position.distance_to(book.cart_at) > .85, "Seat clear on exit")
		p.recover()
		book.cart_at = Trade.CART_HOME
		book.cart_yaw = 0.
		haul.refresh()
		tap(KEY_F)
		panel._select(panel.TOOLS)
	if not render:
		check(speeds[1] > speeds[0] and speeds[0] > p.SPRINT, "Truck faster than cart")
		tap(KEY_ESCAPE)
		tap(KEY_Z)
		var cargo := specimen(H.HOG, 73000.)
		book.tracks.append({"at":p.position, "item":cargo, "ready":true, "loaded":true,
			"points":PackedVector3Array(), "progress":1., "wear":0., "left":0.})
		haul.refresh()
		check(haul.barrow._load.get_child_count() == 1, "Load in rear bed")
		if not await resume_walk():
			quit(1)
			return
		check(world.player.driving and session.haul.busy() and session.ledger.cart_count() == 1, "Resume loaded truck")
		tap(KEY_F)
		check(not world.player.driving and session.ledger.records.size() == 1, "Automatic exit for delivery")
	if not failures:
		print("PASS safari cart and truck upgrades, cabs" if render else "PASS both vehicles, speeds, steering, reverse, loaded Continue, delivery and parking")
	quit(int(failures > 0))


func exterior(label: String) -> void:
	var lens := Camera3D.new()
	world.add_child(lens)
	lens.current = true
	lens.near = .034
	lens.fov = 48.
	var center: Vector3 = session.ledger.cart_at
	world.minimap.hide()
	panel.hide()
	world.player.body.hide()
	lens.position = center + Vector3(3.53, 2.43, -3.45)
	lens.look_at(center + Vector3(0., 1.124, .21))
	await shot(label + "-front", "safari")
	session.haul.barrow.load_records([specimen(H.HOG, 73000.)])
	lens.position = center + Vector3(3.26, 2.606, 3.79)
	lens.look_at(center + Vector3(0., 1.109, .32))
	await shot(label + "-rear", "safari")
	session.haul.barrow.load_records([])
	world.minimap.show()
	panel.show()
	world.player.body.show()
	world.player.camera.current = true
	lens.queue_free()
