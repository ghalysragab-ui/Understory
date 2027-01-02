extends "test_health.gd"
## Exercise the complete warning, charge, foot plant, rescue and save sequence.
const S := Trade.Supplies


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var p = world.player
	var hp = p.health
	var wild = world.wildlife
	p.set_physics_process(false)
	wild.set_physics_process(false)
	session.set_physics_process(false)
	session.equip(0)
	var belt = session.ledger.supplies
	for item in [S.VEST, S.BRACERS]:
		belt.count[item] = 1
		belt.toggle(item)
	wild.contact.emit(H.ELEPHANT, 100)
	check(not hp.rescued and hp.points == 100, "Camp stays safe")
	p.position = world.floor_point(-30.8, .47)
	p.rotation.y = PI * .5
	p.camera.rotation.x = -.12
	world.stream_ground(p.position)
	world.clock.select_preset(1)
	world.clock.advance(3.)
	world.weather.select_preset(5)
	world._process(0.)
	await physics_frame
	await physics_frame
	session._physics_process(.1)
	var a := Animal.new()
	wild.add_child(a)
	var spot: Vector3 = world.floor_point(-36.35, .47)
	check(a.setup(world, H.ELEPHANT, spot, 911, 0), "Forest elephant placement")
	a.position = a._floor(spot)
	# A low branch can block a charge even with a clear sightline. Find
	# an open approach on the real trail using the resident's clearance.
	var clear := false
	for variant in 48:
		var offset := Vector3.LEFT.rotated(Vector3.UP, TAU * variant / 48.) * 5.55
		var line: Vector3 = a._floor(p.position + offset)
		if a.nav.corridor(a, line, p.position) and a.nav.corridor(a, p.position, line):
			a.position = line
			p.rotation.y = a._heading(offset)
			clear = true
			break
	check(clear, "Clear lane for a forest elephant")
	a.home = a.position
	a._target = a.position
	a.rotation.y = p.rotation.y - PI
	wild.active.append(a)
	var trails: Array[Vector4] = []
	var frames: Array[int] = []
	var warnings: Array[int] = []
	wild.warning.connect(func(kind): warnings.append(kind))
	wild.contact.connect(func(kind, _damage): frames.append(kind))
	a.react_to_encounter(p.position, 5.)
	var dodged := false
	var lifted := false
	for frame in 245:
		session._physics_process(1. / 30.)
		wild.defence.update(wild, 1. / 30.)
		a.tick(1. / 30., p.camera.global_position, 0., 1., trails, p.position)
		if frame == 30:
			check(hp.message.contains("stomp") and hp.points == 100, "Warn before moving")
			world.minimap._process(.25)
			panel._process(.1)
			await shot("elephant", "stands")
		if wild.defence.phase == Defence.STOMP and wild.defence.elapsed >= .38 and not lifted:
			check(hp.points == 100, "Forefoot has not landed")
			if not dodged:
				# Stage the visitor behind the elephant on the same checked
				# trail. The glade tests separately exercise sprint timing.
				dodged = true
				p.position = world.floor_point(a.home.x, a.home.z)
				p.rotation.y += PI
			else:
				lifted = true
				hp.protection = 1.
		if hp.rescued:
			break
	check(dodged and warnings == [H.ELEPHANT, H.ELEPHANT], "A fresh warning before the return charge")
	check(lifted and frames == [H.ELEPHANT], "One planted forefoot makes contact")
	check(hp.rescued and hp.points == hp.CAMP_HP and p.position == p.START and hp.message.contains("stomp"), "Immediate camp rescue even with protection")
	session._process(.01)
	check(session.saves.latest(world, session.ledger).health == hp.CAMP_HP, "Rescue saved")
	session._physics_process(.01)
	check(not wild.defence_enabled and not a.defence, "Reset display in camp")
	session._physics_process(1.3)
	world.minimap._process(.25)
	panel._process(.1)
	await shot("camp", "stands")
	if not failures:
		print("PASS elephant dodge, return charge, two warnings, one stomp, protection, rescue, save")
	quit(0 if failures == 0 else 1)
