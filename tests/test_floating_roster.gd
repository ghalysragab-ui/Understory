extends "test_field_falls.gd"
## Real swimming rigs on the central river. The separate shoal roster is
## exercised by test_river_access. Use isolated Continue data as in field_falls.
var waterlines := {}


func freeze() -> void:
	for node in [world.player, session, session.haul, world.wildlife, world.river_life]:
		node.set_physics_process(false)
	session.encounter.set_process(false)
	session.set_process(false)


func stage_body(kind: int, at: Vector3) -> void:
	var animal := Animal.new()
	world.wildlife.add_child(animal)
	animal.staged = true
	animal.young = kind in [H.TAIL_STRIPE, H.LONG_DORSAL]
	if not animal.setup(world, kind, at, 47128 + kind, 0):
		check(false, "Placement " + H.NAMES[kind])
		animal.free()
		return
	world.wildlife.active.append(animal)
	var trail := stage(animal)
	if kind in H.FISH:
		var p := animal.position
		check(p.y < 0. and p.y > world.surface_point(p).y, "Submerged " + H.NAMES[kind])
		waterlines[trail.item.id] = Vector3(p.x, 0., p.z)
		# Ordinary land momentum would shift the final collection point.
		animal.speed = 1.6
	var first := animal.rig.global_transform
	session.encounter._finish(trail, animal)
	var pose = session.haul._falls.get(trail.item.id)
	check(trail.ready and pose != null, "Handover " + H.NAMES[kind])
	if pose and kind in H.FISH:
		check(pose._rig.global_transform.is_equal_approx(first), "Original swimming pose " + H.NAMES[kind])
		var start: Vector3 = pose._centre.global_transform * pose._pivot
		pose.advance(pose.impact * .5)
		var halfway: Vector3 = pose._centre.global_transform * pose._pivot
		check(start.y < halfway.y and halfway.y < 0., "Rising from below " + H.NAMES[kind])
		check(not pose._shade.visible, "No ground shadow during ascent " + H.NAMES[kind])


func check_progress(seconds: float) -> void:
	for t in session.ledger.tracks:
		if not waterlines.has(t.item.id):
			continue
		var start: Vector3 = waterlines[t.item.id]
		var distance: float = start.distance_to(t.at)
		check(t.at.y == 0. and t.at.z > start.z, "Downstream " + t.item.name)
		check(distance > .14 * seconds and distance < .19 * seconds, "Drift speed " + t.item.name)
		waterlines[t.item.id] = t.at


func check_bodies(phase: String) -> void:
	var haul = session.haul
	check(haul.bodies.size() == H.FISH.size() + 1, phase + " body count")
	for t in session.ledger.tracks:
		var body = haul.bodies.get(t.item.id)
		var label: String = phase + " " + t.item.name
		if not body:
			check(false, "Missing " + label)
			continue
		if t.item.kind == H.HOG:
			check(t.at.y > 0. and body._shade.visible, "Land contact " + label)
			continue
		var surface: Vector3 = waterlines[t.item.id]
		check(t.at.is_equal_approx(surface), "Current waterline " + label)
		check(not body._shade.visible, "No ground shadow " + label)
		var bounds: AABB = body._body.global_transform * body._body.get_aabb()
		check(bounds.position.y < 0. and bounds.end.y > 0., "Partial immersion " + label)
		check(Vector2(body.position.x - surface.x, body.position.z - surface.z).length() < .02,
			"Mesh follows marker " + label)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	session.equip(0)
	for i in H.FISH.size():
		var z := -6. + 4. * i
		stage_body(H.FISH[i], Vector3(world.river_x(z), 0., z))
	stage_body(H.HOG, Vector3(-1.35, .26, 27.6))
	var haul = session.haul
	haul._advance_falls(4.)
	haul.refresh()
	check_bodies("Settled")
	var before := {}
	for id in waterlines:
		if haul.bodies.has(id):
			before[id] = haul.bodies[id].transform
	for i in 16:
		haul._physics_process(1. / 30.)
	for id in before:
		check(not haul.bodies[id].transform.is_equal_approx(before[id]), "Floating motion " + id)
	check_progress(16. / 30.)
	check_bodies("Bobbing")
	var home: Vector3 = world.player.position
	world.player.position += Vector3.RIGHT * (haul.SPAWN_DISTANCE + 50.)
	haul.refresh()
	check(haul.bodies.is_empty() and haul._afloat.is_empty(), "Distant meshes and motion released")
	haul._physics_process(5.)
	check_progress(5.)
	check(haul.bodies.is_empty() and haul._afloat.is_empty(), "Distant drift needs no mesh")
	world.player.position = home
	haul.refresh()
	check_bodies("Streamed back")
	check(session.save(), "Save with floating fish")
	await load_game()
	tap(KEY_ENTER)
	freeze()
	check_bodies("Continue")
	haul = session.haul
	for id in waterlines:
		world.player.position = world.surface_point(waterlines[id] + Vector3.RIGHT * .45)
		var caught: bool = haul.interact()
		check(caught and not haul.bodies.has(id) and not haul._afloat.has(id), "Pick up " + id)
		check(not session.ledger.pack.is_empty() and session.ledger.pack.front().id == id,
			"Packed the same fish " + id)
	check(session.ledger.pack.size() == H.FISH.size() and haul.bodies.size() == 1, "Only the hog remains")
	if not failures:
		print("PASS four swimming species, visible and distant drift, land control, streaming, Continue and pickup")
	quit(int(failures > 0))
