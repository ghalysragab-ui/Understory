extends "test_river_life.gd"
## Stream a real floodplain bank. Test escape, return, and close contact
## without relying on a random visit from an adult.


func stage(croc: River.Resident, edge: Vector3) -> void:
	player.position = world.surface_point(edge + Vector3.RIGHT * 3.35)
	croc.position = edge + Vector3.LEFT * 1.45
	croc.rotation.y = -PI / 2.
	croc.state = River.REST
	croc.speed = 0.
	croc.calm = 0.
	croc.appetite = 0.
	croc.bank_path.clear()
	river._place(croc, 0.)
	river._cooldown = 0.
	river.footfall(player.position, 3.)
	river._territory(player.position, true)
	check(croc.state == River.DISPLAY, "A shore visit starts with a warning")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	player = world.player
	river = world.river_life
	world.wildlife.population_seed = 61283
	world.wildlife.defence_enabled = true
	for node in [session, player, river, world.wildlife, session.haul]:
		node.set_physics_process(false)
	world.shoals.set_process(false)
	world.clock.set_hour(12.5)
	world.weather.select_preset(5)
	var z: float = river.crocodiles(61283, world.clock.day).values()[0]
	var edge := Vector3(world.river_x(z) + world.half_width(z), 0., z)
	world.stream_ground(edge)
	river._stream(edge)
	var croc := river.active[0]
	await physics_frame
	await physics_frame
	check(not croc.hippo and not croc.young, "Adult Nile crocodile on this reach")
	stage(croc, edge)
	var camera: Camera3D
	if "--capture" in OS.get_cmdline_user_args():
		player.body.hide()
		world.minimap.hide()
		panel.hide()
		camera = Camera3D.new()
		world.add_child(camera)
		camera.current = true
		camera.fov = 41.
	var longest := 0.
	var run_time := 0.
	var turned := false
	var returning := false
	var saw_stride := false
	for i in 240:
		if croc.state == River.CHARGE and croc.position.x > edge.x - .5:
			var across := maxf(0., croc.position.x - edge.x)
			player.position = world.surface_point(edge + Vector3(3.35 + across, 0., .32 * across))
		var prev := croc.position
		river._move(croc, STEP, player.position, true)
		check(prev.distance_to(croc.position) < .45, "Continuous movement over the bank")
		var bank: float = croc.position.x - world.river_x(croc.position.z) - world.half_width(croc.position.z)
		if croc.state == River.CHARGE and bank > 0.:
			run_time += STEP
			turned = turned or croc.heading.z > .1
			check(is_equal_approx(croc.position.y, world.surface_point(croc.position).y), "Ribs follow terrain")
			saw_stride = saw_stride or absf(croc.rig._legs[0].rotation.y) > .15
			if camera and longest < 3.6 and bank >= 3.6:
				camera.position = croc.position + Vector3(2.38, 1.31, 4.15)
				camera.look_at(croc.position + Vector3(-.13, .381, 0.))
				await shot("chase", "croc-banks")
			if camera and longest < 4.9 and bank >= 4.9:
				camera.position = croc.position + Vector3(2.85, 1.53, 3.25)
				camera.look_at(croc.position + Vector3(-.19, .381, 0.))
				await shot("bank", "croc-banks")
		longest = maxf(longest, bank)
		if not returning and croc.state == River.RETREAT:
			returning = true
			river.disturbed(croc, false)
			check(croc.state == River.RETREAT, "Repeated signals do not prolong a land chase")
		if returning and croc.position.y < -.12:
			break
	print("Farthest bank distance ", longest, " m in ", run_time, " s. Final ", croc.position - edge)
	check(longest > 3. and longest <= River.BANK_RANGE + .01, "Short land range")
	check(turned and saw_stride, "Turns toward a moving visitor and walks on all fours")
	check(run_time < River.BANK_SECONDS + STEP and returning, "Land pursuit ends")
	check(croc.position.y < -.12 and not session.pull.active and player.health.points == 100, "Back in the river after a miss")

	# A braking turn and another warning share one dry-ground budget.
	stage(croc, edge)
	for i in 60:
		river._move(croc, STEP, player.position, true)
		if not croc.bank_path.is_empty():
			break
	var remaining := croc.bank_left
	croc.state = River.BRAKE
	croc.speed = 0.
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.DISPLAY and croc.bank_left < remaining, "Display shares the budget")
	croc.bank_left = STEP
	river._move(croc, STEP, player.position, true)
	check(croc.state == River.RETREAT, "A second warning cannot extend a land chase")

	# A stationary visitor farther inland can still be caught.
	stage(croc, edge)
	for i in 100:
		river._move(croc, STEP, player.position, true)
		if session.pull.active:
			break
	check(session.pull.active and player.health.points == 70, "Existing river struggle begins ashore")
	check(croc.position.x > edge.x + 1.4, "Reached the shore before contact")
	if session.pull.active:
		for i in 60:
			session._physics_process(.05)
		check(player.position.x < edge.x and player.position.y < 0., "Drag reaches water")
		for i in session.pull.REQUIRED:
			tap(KEY_X)
		for i in 15:
			session._physics_process(.05)
		check(not session.pull.active and player.position.x > edge.x + 3., "Escape restores the dry starting spot")
	if not failures:
		print("PASS short land pursuit, turn, return, bank contact, struggle and escape")
	quit(int(failures > 0))
