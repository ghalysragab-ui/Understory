extends "test_health.gd"
## Real terrain, player and expedition. Use footfalls and ordinary approach
## to trigger a stand, then check actual HP instead of emitting contact.
const DT := 1. / 60.
var warnings: Array[int] = []
var hits: Array[int] = []


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var p = world.player
	var wild = world.wildlife
	for node in [p, wild, session, session.haul, world.river_life]:
		node.set_physics_process(false)
	p.position = world.floor_point(-30.8, .47)
	world.stream_ground(p.position)
	await physics_frame
	await physics_frame
	wild.warning.connect(func(kind): warnings.append(kind))
	wild.contact.connect(func(_kind, damage): hits.append(damage))
	for route in ["open", "sprint", "backed", "blocked", "protected"]:
		await charge(route)
	if failures == 0:
		print("PASS buffalo charge, sprint contact, obstacles, protection, HP and stagger")
	quit(int(failures > 0))


func charge(route: String) -> void:
	var p = world.player
	var hp = p.health
	var wild = world.wildlife
	hits.clear()
	warnings.clear()
	wild.defence_enabled = false
	wild.defence = Defence.new()
	p.position = world.floor_point(-30.8, .47)
	hp.restore(100)
	session._physics_process(DT)
	var a := Animal.new()
	wild.add_child(a)
	var spot: Vector3 = world.floor_point(-34.8, .47)
	check(a.setup(world, H.BUFFALO, spot, 911, 0), "Buffalo placement")
	a.position = a._floor(spot)
	a.home = a.position
	a._target = a.position
	a.rotation.y = -PI * .5
	wild.active.append(a)
	check(a.nav.corridor(a, a.position, p.position), "Open approach on trail " + route)
	# Leave the player room to stand with an obstacle at their back,
	# then put a low barrier between them and the buffalo instead.
	var wall := StaticBody3D.new()
	if route in ["backed", "blocked"]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(.08, 2. if route == "backed" else .32, 3.)
		wall.add_child(shape)
		wall.position = p.position + Vector3(.36 if route == "backed" else -.76, shape.shape.size.y * .5, 0.)
		world.add_child(wall)
		await physics_frame
		await physics_frame
	var traces: Array[Vector4] = []
	p.velocity = Vector3.LEFT * p.SPRINT
	a.hear(p.position, 2.25)
	var rushed := false
	for step in 120:
		session._physics_process(DT)
		wild.defence.update(wild, DT)
		if not rushed and wild.defence.phase == Defence.RUSH:
			rushed = true
			if route == "protected":
				hp.protection = hp.GRACE
		a.tick(DT, p.camera.global_position, p.velocity.length(), 1., traces, p.position)
		if step == 12:
			check(hp.points == 100 and not hits, "A warning cannot cause damage")
		if route != "sprint" or hits:
			p.velocity = Vector3.ZERO
		p.position = a._floor(p.position + p.velocity * DT)
		if not a.defence and warnings:
			break
	var label := "Buffalo " + route
	check(warnings == [H.BUFFALO] and rushed, label + " warning and rush")
	if route == "blocked":
		check(not hits and hp.points == 100 and hp.stun == 0., label + " no damage through obstacle")
	elif route == "protected":
		check(hits == [54] and hp.points == 100 and hp.stun == 0., label + " keep grace")
	else:
		check(hits == [54] and hp.points == 46 and hp.stun > 0., label + " one hit and stagger")
	wild.active.erase(a)
	a.free()
	wall.free()
