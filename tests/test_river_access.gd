extends "test_expedition.gd"
## Real river residents, journal, pack, cart, market and Continue. The camera
## and swimmer poses are staged so the same identities are used every run.
const River := Trade.River
const Family := preload("res://fauna/river_families.gd")
var player
var book: Trade
var homes := {}


func freeze() -> void:
	player = world.player
	book = session.ledger
	for node in [player, session, world.river_life, world.wildlife, session.haul]:
		node.set_physics_process(false)
	world.shoals.set_process(false)
	world.shoals._process(0.)
	world.clock.set_hour(12.5)
	player.body.hide()
	panel.set_process(false)
	session.set_process(false)
	session._focused = true


func find_resident(kind: int):
	if kind < River.HIPPO:
		for z in [24., -5., 355., -25.]:
			for lane in [0., -1., 1.]:
				var x: float = world.river_x(z) + lane * (world.half_width(z) - 2.4)
				var point := Vector3(x, .1, z)
				world.shoals._stream(point)
				for f in world.shoals.fish:
					if f.kind == kind:
						return f
		return null
	var home: float = world.BENDS[0]
	if kind == River.NILE:
		var sites: Dictionary = world.river_life.crocodiles(world.wildlife.population_seed, world.clock.day)
		home = sites.values().front()
	world.river_life._stream(Vector3(world.river_x(home), 0., home))
	for resident in world.river_life.active:
		if resident.family.kind == kind and not resident.young:
			return resident
	return null


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	world.wildlife.population_seed = 61283
	freeze()
	player.health.rescue()
	check(not session.river._available(session), "Rescue overlay still active")
	player.health.advance(4., true)
	check(session.river._available(session), "River access after rescue expires")
	player.health.advance(1., true)
	for k in River.IDS.size():
		await trial(k)
	check(book.river_seen.size() == 5, "Five new entries")
	if failures:
		quit(1)
		return
	check(book.river_taken.size() == 5, "Unique population records")
	check(book.valid(book.snapshot(world.inventory.slots)), "Invalid walk after five hunts")
	var score := book.xp
	var removed := book.river_taken.duplicate()
	check(session.save(), "Save river walk")
	await load_game()
	tap(KEY_ENTER)
	freeze()
	check(session.active and book.xp == score and book.river_taken == removed, "Continue progress")
	for k in River.IDS.size():
		var page: Dictionary = book.river_seen.get(River.IDS[k], {})
		check(page.get("count", 0) == 1, "Hunt count " + River.NAMES[k])
		if not homes.has(k):
			continue
		var home: Vector3 = homes[k]
		world.shoals._stream(home)
		world.river_life._stream(home)
		for f in world.shoals.fish:
			check(not removed.has(f.family.key()), "Fish reappeared on Continue")
		for resident in world.river_life.active:
			check(not removed.has(resident.family.key()), "Resident reappeared on Continue")
	# A retained pod can refill after the original resident's absence.
	var pool: Vector3 = homes.get(River.HIPPO, Vector3.ZERO)
	world.river_life._stream(pool)
	var pod_size: int = world.river_life.active.size()
	world.clock.elapsed_days += Family.INTERVAL[River.HIPPO] + 1.
	book.age_bodies(world.clock.elapsed_days)
	world.river_life._grow(world.clock.elapsed_days)
	check(world.river_life.active.size() > pod_size, "Vacant pod place returns")
	world.clock.elapsed_days += Family.INTERVAL[River.NILE]
	book.age_bodies(world.clock.elapsed_days)
	check(book.river_taken.is_empty(), "Expired population records cleared")
	for value in [-1., INF, NAN, "x"]:
		var data := book.snapshot(world.inventory.slots)
		data.river_taken = {3: value}
		check(not book.valid(data), "Malformed vacancy")
	for k in River.IDS.size():
		var family := Family.founder(k, 717 + k, false) as Family
		var item := book.river_item(family)
		check(item == Trade.Value.river_record(family), "Unrelated catches changed markings")
		book.pack.append(item)
		check(book.river_item(family).id != item.id, "Returning population ID collision")
		book.pack.erase(item)
		var prior := book.xp
		book.award(item, "encounter")
		book.award(item, "encounter")
		var tier := Trade.Value.VARIANT.find(item.variant)
		check(book.xp - prior == Trade.repeat_xp(item.kind, tier, item.grams), "Repeat XP " + item.name)
		check(book.river_seen[River.IDS[k]].count == 2, "One award per individual")
	if not failures:
		print("PASS 5 river species, observation, cancellation, hunt, haul, trade, repeat XP and Continue")
	quit(1 if failures else 0)


func primary(pressed: bool) -> void:
	if DisplayServer.get_name() == "headless":
		player.hunt_requested.emit(pressed)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)


func trial(k: int) -> void:
	# Let the previous delivery notice expire between staged visits.
	panel._process(4.)
	var subject = find_resident(k)
	var name: String = River.NAMES[k]
	if not subject:
		check(false, "Missing resident " + name)
		return
	var fish := k < River.HIPPO
	var p: Vector3 = subject.position
	var key: int = subject.family.key()
	homes[k] = p
	if not fish:
		homes[k] = Vector3(world.river_x(subject.home), 0., subject.home)
	var height: float = .0 if fish else (1.34 if k == River.HIPPO else .5) * subject.rig.scale.y
	var center := p + Vector3.UP * height
	var offset := Vector3(.09, .31, .15) if fish else Vector3(2.3, 1.6, -.8)
	if k == River.HIPPO and "--capture" in OS.get_cmdline_user_args():
		offset = Vector3(-4.3, 1.5, -2.2)
		subject.rotation.y = .33
		world.stream_ground(center + offset)
	player.position = center + offset - Vector3.UP * player.EYE
	player.camera.global_position = center + offset
	player.camera.look_at(center)
	session.river.reset()
	var prior := book.xp
	for i in 4:
		panel._process(.09)
	if not book.river_seen.has(River.IDS[k]) or session.river.notes.subject != subject:
		check(false, "Wrong recorded identity " + name)
		return
	var first: Dictionary = book.river_seen[River.IDS[k]].duplicate()
	check(prior == book.xp and first.get("count", 0) == 0, "Sightings give no XP")
	check(panel._gain_time <= 0., "Observation produced an XP notice")
	check("Hold left click" in session.river.prompt(session), "No prompt " + name)
	session._hunt(true)
	session.river.scan(session, .1, true)
	check(session.river.progress > 0., "Start pursuit " + name)
	session._hunt(false)
	check(session.river.progress == 0. and not book.river_taken.has(key), "Cancelled pursuit")
	session.river.scan(session, .1, true)
	session._hunt(true)
	for i in 5:
		session.river.scan(session, .10, false)
	check(session.river.progress == 0. and not book.river_taken.has(key), "Interrupted sighting")
	session._hunt(false)
	session.river.scan(session, .1, true)
	primary(true)
	for i in 32:
		panel._process(.10)
		if i == 6 and k == River.HIPPO:
			panel.queue_redraw()
			await shot("pursuit", "river-access")
		if book.river_taken.has(key):
			break
	primary(false)
	if not book.river_taken.has(key):
		check(false, "No completed river record " + name)
		return
	var page: Dictionary = book.river_seen[River.IDS[k]]
	check(page.day == first.day and page.z == first.z and page.count == 1, "Changed original sighting")
	check(subject not in (world.shoals.fish if fish else world.river_life.active), "Removed exactly once")
	var t: Dictionary = book.tracks[-1]
	var item: Dictionary = t.item
	var tier := Trade.Value.VARIANT.find(item.variant)
	check(item.kind == River.BASE + k and Trade.Value.valid(item), "Species identity " + name)
	check(book.xp - prior == Trade.discovery_xp(item.kind, tier, item.grams), "Discovery award")
	check(book.last_kind == item.kind and t.ready and session.haul.bodies.has(item.id), "Physical specimen")
	check(t.at.y > -.12, "Inaccessible pickup")
	print(name, "   ", Trade.weight(item.grams), "   XP ", book.xp - prior)
	player.position = t.at + Vector3.RIGHT * .45
	if fish:
		check(session.haul.interact() and book.pack.has(item), "Field pickup " + name)
		session.haul.deliver_bag()
	else:
		check(book.needs(item) != "", "Large pickup bypassed limits")
		book.credits += 5000
		while not book.fits_empty_cart(item):
			check("Upgrade" in book.cart_needs(item), "Heavier specimen indicates the required tier")
			if not book.buy(Trade.REINFORCEMENT):
				check(false, "Reinforcement for " + name)
				return
		book.cart_at = t.at + Vector3.RIGHT * 1.4
		session.haul.refresh()
		check(session.haul.interact() and book.cargo().has(item), "Physical cart " + name)
		session.haul._deliver_cart()
	check(book.records.has(item), "Delivery " + name)
	if book.records.has(item):
		player.position = player.START
		panel.open()
		panel._select(panel.PRIVATE if Trade.restricted(item) else panel.MARKET)
		check(session.trade(book.records.find(item), -1, k == River.HIPPO), "Exchange " + name)
		panel.close(true)
	check(book.valid(book.snapshot(world.inventory.slots)), "Validation " + name)
