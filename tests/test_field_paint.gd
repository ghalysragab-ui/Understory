extends "test_field_falls.gd"
## Staged art in the actual forest, using the in-memory game save slots.
## With -- --capture also record the moving coat and suspended droplets.
const Paint := preload("res://fauna/coat_mark.gd")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.developer.set_enabled(true)
	world.developer._random.seed = 23
	world.clock.set_hour(12.5)
	world.weather.select_preset(5)
	world.wildlife.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.body.hide()
	world.developer.set_process(false)
	world.developer.hide()
	world.minimap.hide()
	session.equip(0)
	session.panel.hide()
	session.encounter.set_process(false)
	session.haul.set_physics_process(false)
	camera = Camera3D.new()
	world.add_child(camera)
	camera.current = true
	camera.fov = 34.
	for i in 3:
		await physics_frame
	await wind()
	await follow()
	if not failures:
		print("PASS animated coat, droplet, ground contact, save, Continue and recovery")
	quit(1 if failures else 0)


func wind() -> void:
	var a := place(H.REDTAIL)
	if not a:
		return
	var fx = session.encounter
	var t := stage(a)
	var breeze = world.weather.breeze
	var strength: float = breeze.strength
	var direction: Vector2 = breeze.direction
	var phase: float = breeze.wave_phase
	world.weather.set_process(false)
	breeze.strength = 2.
	breeze.direction = Vector2.RIGHT
	breeze.wave_phase = 1.
	a.rig.follow_branch(a.position, .8)
	world.palette.apply(world.clock, world.player.camera.global_position, world.weather)
	var wave: float = .33 * a.position.x - 1.84 + .11 * a.position.y
	var distance := 2. * (.67 + .24 * sin(wave) + .09 * sin(1.7 * wave + .42)) * .32 * .8
	var sway: Vector3 = fx._sway(a)
	check(sway.distance_to(Vector3.RIGHT * distance) < .0001, "Different shader and drop motion")
	var frame: AABB = a.rig._body.global_transform * a.rig._body.get_aabb()
	var centre := frame.get_center() + sway
	camera.position = centre + Vector3(.97, .14, -.29)
	camera.look_at(centre)
	t.item.coat_mark = Paint.stamp(a.rig, camera, sway)
	fx._mark(t, a, .21)
	var anchor := Paint.origin(a.rig)
	check(anchor.is_finite() and (anchor + sway).distance_to(centre) < frame.size.length(), "Perched coat")
	if not fx._drops._drops.is_empty():
		var p: Vector4 = fx._drops._drops[-1]
		check(Vector3(p.x, p.y, p.z).distance_to(anchor + sway) < .0001, "Sway missing from airborne bead")
	else:
		check(false, "Missing perched drop")
	await shot("perch", "paint")
	fx._release(t)
	fx._drops._process(4.)
	breeze.strength = strength
	breeze.direction = direction
	breeze.wave_phase = phase
	world.weather.set_process(true)
	a.rig.follow_branch(a.position, 0.)


func follow() -> void:
	var a := place(H.HOG)
	if not a:
		return
	var t := stage(a)
	var fx = session.encounter
	var ledger = session.ledger
	var id: String = t.item.id
	var path := Vector3(-1.35, 0., 25.45)
	a.rotation.y = PI + .12
	for i in 4:
		a.position = world.surface_point(path + Vector3(0., 0., .84 * i))
		a.rig.animate(.53 + .21 * i, 1.71 + 1.53 * i, .83, .5, 0.)
		var centre: Vector3 = a.position + Vector3.UP * H.HEIGHT[a.kind] * a.size * .64
		camera.position = centre + Vector3(2.21, .42, -.67)
		camera.look_at(centre)
		if i == 0:
			await shot("clean", "paint")
			t.item.coat_mark = Paint.stamp(a.rig, camera)
			check(Paint.valid(t.item.coat_mark), "Missing surface sample")
			for bad in [{"path": PackedByteArray()}, {"uvw": Vector3.INF}, {"radius": NAN}]:
				var broken: Dictionary = t.item.duplicate(true)
				broken.coat_mark.merge(bad, true)
				check(not Trade.Value.valid(broken), "Malformed stamp accepted")
		fx._mark(t, a, .21)
		var origin := Paint.origin(a.rig)
		check(origin.is_finite(), "Missing animated origin")
		if fx._drops._drops.is_empty() or ledger.blood.marks.is_empty():
			check(false, "Missing droplet or impression")
			return
		var p: Vector4 = fx._drops._drops[-1]
		check(Vector3(p.x, p.y, p.z).distance_to(origin) < .0001, "Droplet not on rendered coat")
		var at: Vector3 = ledger.blood.marks[-1].at
		check(Vector2(at.x - p.x, at.z - p.z).length() < .0001, "Deposit outside drop path")
		check(t.at.distance_to(fx._surface(a.position)) < .0001, "Physical actor location moved")
		var stain: Dictionary = ledger.blood.marks[-1]
		check(stain.has("airborne"), "Contact appeared before the bead landed")
		fx._drops._process(.13)
		fx._stains.sync(ledger.blood.marks, world.player.position)
		await shot("stride-%d" % i, "paint")
		fx._drops._process(1.)
		fx._stains.sync(ledger.blood.marks, world.player.position)
		check(not stain.has("airborne") and stain.has("frame"), "Missing landed impression")
	check(ledger.valid(ledger.snapshot(world.inventory.slots)), "Stained save invalid")
	var previous: Dictionary = t.item.coat_mark.duplicate(true)
	tap(KEY_P)
	await load_game()
	tap(KEY_ENTER)
	check(session.active, "Continue failed")
	world.wildlife._stream(world.player.position, world.clock.day)
	fx = session.encounter
	fx._process(.2)
	var resumed: Animal = fx._players.get(id)
	if not is_instance_valid(resumed):
		check(false, "Missing restored resident")
		return
	var restored: Dictionary = fx.track_for(id)
	check(restored.item.get("coat_mark") == previous, "Changed saved location")
	check(Paint.origin(resumed.rig).is_finite(), "Missing coat after Continue")
	# A replacement model must recover the visual state on the next tick.
	resumed._rebuild_rig()
	fx._process(.2)
	check(Paint.origin(resumed.rig).is_finite(), "Lost mark on replacement model")
	fx._release(restored)
	check(Paint.origin(resumed.rig) == Vector3.INF, "Recovery needs a clean coat")
	check(not session.ledger.blood.marks.is_empty(), "Past marks disappear on recovery")
