extends "test_health.gd"
## The live contact signal gates both the HP change and the stagger. Step the
## same walker with and without the effect on the level landing for comparison.
const S := Trade.Supplies
const DT := 1. / 60.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var p = world.player
	var hp = p.health
	var wild = world.wildlife
	for node in [p, wild, session, session.haul, world.river_life]:
		node.set_physics_process(false)
	wild.contact.emit(H.BUFFALO, 54)
	check(hp.stun == 0. and hp.points == 100, "Camp remains safe")
	p.position = world.floor_point(-30.8,.47)
	p.rotation.y = PI * .5
	world.stream_ground(p.position)
	await physics_frame
	await physics_frame
	session._physics_process(.1)
	wild.warning.emit(H.BUFFALO)
	wild.contact.emit(H.BUFFALO, 0)
	check(hp.points == 100 and hp.stun == 0., "Warnings and zero damage do not stagger")
	# Use the same real, successfully blocked ape rush as the supply test.
	session.ledger.supplies.count[S.BRIAR] = 1
	await encounter(true)
	check(hp.points == 100 and hp.stun == 0., "Deflected contact cannot stagger")
	session.supply_art._process(3.)
	session._physics_process(.1)
	for kind in Defence.PROFILE:
		if kind == H.ELEPHANT:
			continue
		hp.restore(100)
		wild.contact.emit(kind, int(Defence.PROFILE[kind].w))
		check(hp.points < 100 and hp.stun == 5., "Live contact with " + H.NAMES[kind])
	hp.restore(100)
	wild.contact.emit(H.BUFFALO, 54)
	session._physics_process(.25)
	wild.contact.emit(H.CHIMP, 29)
	check(hp.points == 46 and hp.stun == 4.75, "Contact ignored during grace does not refresh stun")
	tap(KEY_I)
	session._physics_process(1.)
	check(hp.stun == 4.75, "Menus pause the timer")
	tap(KEY_I)
	var pitch: float = p.camera.rotation.x
	var yaw: float = p.rotation.y
	p._physics_process(DT)
	check(absf(p.camera.rotation.z) > .015 and absf(p.camera.rotation.z) < .032, "Gentle camera roll")
	panel._process(.1)
	world.minimap._process(.25)
	await shot("stun", "caps")
	tap(KEY_B)
	p._physics_process(DT)
	check(p.camera.rotation.z == 0. and hp.stun > 0., "Reduced motion leaves the slow gait active")
	tap(KEY_B)
	var previous := Engine.time_scale
	Engine.time_scale = .2
	session._physics_process(.2)
	Engine.time_scale = previous
	check(is_equal_approx(hp.stun, 3.75) and is_equal_approx(hp.delay, 11.55), "Stun uses real seconds and keeps healing on the simulation clock")
	check(session.save(), "Mid-stagger save")
	var record: Dictionary = session.saves.latest(world, session.ledger)
	check(is_equal_approx(record.stun, hp.stun), "Only the remaining stagger time is saved")
	record.stun = 5.1
	check(not session.saves._valid(record, world, session.ledger), "Reject a corrupt stun timer")
	p.position = p.START
	p.body.reset()
	p.velocity = Vector3.ZERO
	p.stamina = .21
	p.caps._rolls.seed = 1
	p.caps.harvest({"id": 101, "kind": p.caps.ENERGY}, p, world.clock.elapsed_days)
	p.keys = {KEY_W:true, KEY_SHIFT:true}
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), p.WALK * .32), "Slow walk while holding sprint with Sunburst")
	p.keys[KEY_C] = true
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), p.STEALTH * .32), "No low sprint")
	p.keys.erase(KEY_C)
	p.keys.erase(KEY_W)
	for i in 224:
		hp.advance(DT, false)
		p._physics_process(DT)
		check(hp.stun > 0. and not p._sprint(), "Five full seconds")
	hp.advance(DT, false)
	p._physics_process(DT)
	check(hp.stun == 0. and p._sprint(), "Held sprint resumes after five seconds")
	check(p.camera.rotation.z == 0. and is_equal_approx(p.camera.rotation.x, pitch) and is_equal_approx(p.rotation.y, yaw), "No residual tilt or input drift")
	p._endurance(1., Vector3.FORWARD, true, false)
	check(p.stamina == 1., "Sunburst prevents drain once the stagger ends")
	p.caps.advance(p.caps.DURATIONS[p.caps.ENERGY], hp)
	p._endurance(1., Vector3.FORWARD, true, false)
	check(p.stamina < 1., "Sprint drains normally again")
	p.caps.harvest({"id": 102, "kind": p.caps.QUIET}, p, world.clock.elapsed_days)
	check(is_equal_approx(p.noise_gain(), 1.125), "Mosslace halves sprint gain")
	p.keys = {KEY_C:true}
	check(is_equal_approx(p.noise_gain(), .11), "Mosslace halves crouch gain")
	p.keys.clear()
	p.position = p.START
	tap(KEY_Z)
	check(session.ledger.pushing, "Starter barrow engaged")
	hp.restore(100, 2.)
	p.keys = {KEY_W:true, KEY_SHIFT:true}
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), session.haul.speed_limit() * .32), "Barrow cannot bypass a stagger")
	tap(KEY_Z)
	p.keys.clear()
	p.position = world.floor_point(-30.8,.47)
	hp.restore(100)
	wild.contact.emit(H.ELEPHANT, 100)
	check(hp.rescued and hp.stun == 0. and p.position == p.START, "Stomp skips the stagger")
	river_contact()
	if not failures:
		print("PASS contact-only stun, unscaled five seconds, movement, roll, escape, guard, rescue and mushroom interactions")
	quit(int(failures > 0))


func river_contact():
	var p = world.player
	var river = world.river_life
	world.wildlife.population_seed = 61283
	var z: float = world.BENDS[0]
	p.position = Vector3(world.river_x(z), 0., z)
	river._stream(p.position)
	var hippo = river.active.front()
	p.health.restore(100)
	river.contact.emit(hippo.label(), 79, hippo)
	check(hippo.hippo and p.health.stun == 5. and p.health.points == 21, "River contact also stuns")
	z = river.crocodiles(61283, 0).values()[0]
	p.position = Vector3(world.river_x(z), 0., z)
	river._stream(p.position)
	var crocodile = river.active.front()
	p.health.restore(10)
	river.contact.emit(crocodile.label(), river.GRAB_DAMAGE, crocodile)
	check(session.pull.active, "Escape is still playable at one HP")
	for i in session.pull.REQUIRED:
		tap(KEY_X)
	session._physics_process(session.pull.RELEASE)
	check(not session.pull.active and p.health.stun == 5. and p.health.points == 1, "Successful escape starts stun when control returns")
