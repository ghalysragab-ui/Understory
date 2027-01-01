extends "test_river_access.gd"
## Real on-foot inputs, with the encounter clock held between pulses so
## that each change in HP can be compared directly to the displayed points.
const Animal := preload("res://fauna/animal.gd")
const ARROWS := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]
const SCORE := [42, 18, 25, 22]
const WAIT := [4., 1.5, 2.75, 3.25]


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	freeze()
	session.equip(0)
	session.encounter.set_process(false)
	await forest()
	if not failures:
		await river()
	if not failures:
		for kind in [0, 1, 2, River.NILE]:
			swimmer(kind)
	if not failures:
		check(book.valid(book.snapshot(world.inventory.slots)), "Completed Bloom save")
		print("PASS Bloom compass, four marks, cooldown, recovery, stale views, forest HP, five river species, saves and XP")
	quit(int(failures > 0))


func sample() -> String:
	for i in 8:
		panel._process(.1)
	return panel._bloom_subject()


func marks(subject: String) -> Array:
	var result := []
	for i in 4:
		result.append(session.bloom.mark(subject, i))
	return result


func pulse(subject: String, color: int) -> void:
	var bloom = session.bloom
	panel._process(.1)
	check(panel._bloom_subject() == subject, "Same subject for pulse")
	var before := marks(subject)
	for i in 4:
		check(before.count(i) == 1, "One compass position per mark")
	var slot := before.find(color)
	if slot < 0:
		return
	tap(ARROWS[slot])
	check(bloom.last == color and is_equal_approx(bloom.remaining, WAIT[color]), "Pulse and recharge %d" % color)
	before.push_front(before.pop_back())
	check(marks(subject) == before, "Compass turns clockwise")
	bloom.advance(.5)
	if color == 2:
		panel._process(.1)
		await shot("pulse", "bloom")
	bloom.advance(WAIT[color] - .51)
	tap(ARROWS[slot])
	check(bloom.last == color and marks(subject) == before, "No pulse before ready")
	bloom.advance(.02)


func checkpoint() -> Trade:
	check(session.save(), "Save active Bloom encounter")
	var data: Dictionary = session.saves.latest(world, book)
	var restored := Trade.new()
	var slots: Array[StringName] = []
	restored.restore(data.trade, slots)
	return restored


func forest() -> void:
	player.position = world.floor_point(-30.8, .47)
	world.stream_ground(player.position)
	world.weather.select_preset(5)
	world._process(0.)
	await physics_frame
	await physics_frame
	var a := Animal.new()
	world.wildlife.add_child(a)
	var spot: Vector3 = world.floor_point(-33.54, .47)
	if not a.setup(world, Animal.H.GORILLA, spot, 911, 0):
		check(false, "Place forest resident")
		return
	a.position = a._floor(spot)
	a.rotation.y = -PI * .5
	world.wildlife.active.append(a)
	var centre: Vector3 = session.encounter._centre(a)
	player.camera.look_at(centre)
	var subject := sample()
	if subject.is_empty() or panel._target.get("kind") != a.kind:
		check(false, "Missing forest compass")
		return
	check(book.xp == 0 and book.tracks.is_empty(), "Looking grants no points")
	panel._duration = 0.
	panel.queue_redraw()
	await shot("forest", "bloom")
	tap(KEY_ENTER)
	tap(KEY_UP)
	check(session.camera.raised and book.tracks.is_empty(), "Camera owns the arrows")
	tap(KEY_ENTER)
	player.body.hide()
	sample()
	tap(KEY_SLASH)
	tap(KEY_RIGHT)
	check(session.controls.visible and book.tracks.is_empty(), "Controls own their arrows")
	tap(KEY_ESCAPE)
	sample()
	a.hide()
	tap(KEY_LEFT)
	check(book.tracks.is_empty() and session.bloom.remaining == 0., "Ignore stale forest view")
	a.show()
	var item := Trade.Value.describe(a)
	await pulse(subject, 0)
	var trail: Dictionary = session.encounter.track_for(item.id)
	if not trail:
		check(false, "Missing forest HP record")
		return
	var loss: float = Trade.max_health(item.grams) * (1. - trail.health)
	check(is_equal_approx(loss, SCORE[0]) and book.xp == 0, "Forest HP without early XP")
	var saved := checkpoint()
	check(saved.tracks.size() == 1 and saved.tracks[0].health == trail.health, "Forest HP round trip")


func river() -> void:
	var resident = find_resident(River.HIPPO)
	if not resident:
		check(false, "Place river resident")
		return
	var id: int = resident.family.key()
	var centre: Vector3 = resident.position + Vector3.UP * 1.34 * resident.rig.scale.y
	var eye := centre + Vector3(-3.8, 1.6, -1.45)
	resident.rotation.y = .33
	world.stream_ground(eye)
	player.position = eye - Vector3.UP * player.EYE
	player.camera.global_position = eye
	player.camera.look_at(centre)
	var subject := sample()
	if subject.is_empty() or session.river.notes.subject != resident:
		check(false, "Missing river compass")
		return
	player.camera.rotation.y += PI
	tap(KEY_DOWN)
	check(book.river_hp.is_empty() and session.bloom.remaining == 0., "Ignore stale river view")
	player.camera.look_at(centre)
	player.health.restore(89)
	player.stamina = .1
	player.exhausted = true
	var total := 0.
	for color in [2, 3, 1, 0]:
		await pulse(subject, color)
		total += SCORE[color]
		check(is_equal_approx(book.river_loss(id, world.clock.elapsed_days), total), "River HP for mark %d" % color)
	check(is_equal_approx(player.stamina, .45) and not player.exhausted, "Tide restores stride")
	check(player.health.points == 95 and player.health.delay == player.health.REST, "Fern restores health and preserves delay")
	check(book.xp == 0 and checkpoint().river_hp == book.river_hp, "River HP round trip without early XP")
	panel._process(.1)
	panel._duration = 0.
	panel.queue_redraw()
	await shot("river", "bloom")
	var item := book.river_item(resident.family)
	for i in 4:
		if book.river_taken.has(id):
			break
		await pulse(subject, 0)
	check(book.river_taken.has(id) and not book.river_hp.has(id), "River encounter complete")
	tap(KEY_UP)
	var tier := Trade.Value.VARIANT.find(item.variant)
	check(book.xp == Trade.discovery_xp(item.kind, tier, item.grams), "One discovery award")
	check(book.river_seen[River.IDS[River.HIPPO]].get("count", 0) == 1, "One journal update")


func swimmer(kind: int) -> void:
	var resident = find_resident(kind)
	if not resident:
		check(false, "Place " + River.NAMES[kind])
		return
	var key: int = resident.family.key()
	var fish := kind < River.HIPPO
	var at: Vector3 = resident.position
	if not fish:
		at.y += .5 * resident.rig.scale.y
	var offset := Vector3(.09, .31, .15) if fish else Vector3(2.3, 1.6, -.8)
	player.position = at + offset - Vector3.UP * player.EYE
	player.camera.global_position = at + offset
	player.camera.look_at(at)
	var subject := sample()
	if subject.is_empty() or session.river.notes.subject != resident:
		check(false, "Observe " + River.NAMES[kind])
		return
	var old_xp := book.xp
	var maximum: float = session.river._max_hp
	session.bloom.advance(5.)
	tap(ARROWS[marks(subject).find(0)])
	if maximum <= SCORE[0]:
		check(book.river_taken.has(key) and book.xp > old_xp, "Short encounter " + River.NAMES[kind])
		check(session.bloom.result.contains("−%d HP" % ceili(maximum)), "Actual HP loss, no overcount")
	else:
		var loss := book.river_loss(key, world.clock.elapsed_days)
		check(is_equal_approx(loss, SCORE[0]) and book.xp == old_xp, "Pulse on " + River.NAMES[kind])
