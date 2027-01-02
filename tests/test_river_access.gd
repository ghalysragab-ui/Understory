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
		print("PASS 5 river species, observation, individual HP, haul, trade, repeat XP and Continue")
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


func recovery_window(key: int, maximum: float) -> void:
	var prior := book.xp
	var river = session.river
	river.scan(session, 0., true)
	if river._key != key:
		check(false, "Reacquire the same resident for the recovery test")
		return
	river._apply_score(session, .8 * maximum, -1)
	var state: Dictionary = book.river_hp[key]
	check(state.left == 12. and not state.get("orb_active", false), "Ordinary river timer")
	river.advance(session, 7.)
	var saved: Dictionary = session.saves.latest(world, book)
	check(saved.trade.river_hp[key].left == 12., "Initial timer saved")
	check(session.save(), "Save after seven seconds")
	saved = session.saves.latest(world, book)
	check(saved.trade.river_hp[key].left == 5., "Continue keeps the remaining time")
	saved.trade.river_hp[key].orb_active = 1
	check(not book.valid(saved.trade), "Reject malformed timer type")
	river.advance(session, 5.)
	check(not book.river_hp.has(key) and river.fraction() == 1., "Recovered swimmer returns to full HP")
	river._apply_score(session, .1 * maximum, 4)
	river.advance(session, 1.)
	var active: Dictionary = book.river_hp[key]
	river._apply_score(session, .05 * maximum, -1)
	state = book.river_hp[key]
	check(state.orb_active and state.left == active.left and is_equal_approx(state.loss_rate, active.loss_rate),
		"An active orb keeps its rate and remaining time")
	river.advance(session, 61.)
	check(not book.river_hp.has(key) and not book.river_taken.has(key) and book.xp == prior,
		"Recovery gives no reward or vacancy")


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
	var sample := book.river_item(subject.family)
	var expected := Trade.max_health(sample.grams, sample.kind)
	var prompt: String = session.river.prompt(session)
	check(Trade.health_label(expected, expected) in prompt and Trade.weight(sample.grams) in prompt, "Weight and HP prompt " + name)
	var age: float = subject.family.progress
	subject.family.progress = .12
	session.river.scan(session, 0., true)
	check(session.river._max_hp < expected, "Same individual at smaller size " + name)
	subject.family.progress = age
	session.river.scan(session, 0., true)
	check(is_equal_approx(session.river._max_hp, expected), "Size-based HP " + name)
	session.encounter.cooldown = 0.
	var id := book.equipped
	book.equipped = 0
	session._hunt(true)
	session._hunt(false)
	check(not book.river_hp.has(key) and not book.river_taken.has(key), "Observation remains safe")
	book.equipped = id
	primary(true)
	# This fixture needs a small, recoverable result on the two larger
	# residents, even with the highest multiplier and a doubled timer.
	for i in (36 if fish else 2):
		session.encounter.update_focus(.1, false)
		session.river.scan(session,.1,true)
	check(not book.river_hp.has(key) and not book.river_taken.has(key), "Held input alone does not collect " + name)
	var points: float = session.encounter.event_points(session.encounter.charge, book.stats(id)[2], session.river.notes.framing)
	primary(false)
	var color: int = session.encounter.last_zone
	if color >= 0:
		points *= [1.25, 1.25, 2.50, 1.10, 3.00][color]
	if expected > points:
		check(book.river_hp.has(key) and not book.river_taken.has(key), "Individual HP " + name)
		check(book.xp == prior and book.tracks.all(func(t): return t.item.kind != River.BASE+k), "No premature reward")
		var remaining: float = session.river.fraction()
		check(remaining > 0. and remaining < 1., "Health reduced")
		session._hunt(true)
		session._hunt(false)
		check(is_equal_approx(remaining,session.river.fraction()), "No duplicate event")
		var saved := book.snapshot(world.inventory.slots)
		check(book.valid(saved), "Valid injured save")
		check(session.save(), "Save timed river encounter")
		var checkpoint: Dictionary = session.saves.latest(world, book)
		var restored := Trade.new()
		var slots: Array[StringName] = []
		restored.restore(checkpoint.trade, slots)
		check(restored.river_hp == book.river_hp, "Timed state survives the save codec")
		var now: float = world.clock.elapsed_days
		check(is_equal_approx(restored.river_loss(key, now), points) and restored.river_loss(key+1, now) == 0., "Identity on reload")
		restored.age_bodies(now+1.1)
		check(restored.river_hp.is_empty(), "Healed with calendar")
		var invalid_book: Dictionary = saved.duplicate(true)
		invalid_book.river_seen.erase(River.IDS[k])
		check(not book.valid(invalid_book), "Delayed rewards require a journal page")
		saved.river_hp[key].loss_rate = NAN
		check(not book.valid(saved), "Invalid status rejected")
		saved.river_hp[key] = [36.,now]
		check(book.valid(saved), "Previous HP format")
		for invalid in [[-1.,0.], [INF,0.], [20.,-1.], ["bad"], "bad", [5.,now,-1.,.5], [5.,now,2.,NAN]]:
			saved.river_hp[key] = invalid
			check(not book.valid(saved), "Invalid health rejected")
		player.camera.rotation.y += PI
		session.encounter.cooldown = 0.
		primary(true)
		primary(false)
		check(is_equal_approx(book.river_loss(key,now), points), "Re-check current view on event")
		player.camera.look_at(center)
		session.river.scan(session,.1,true)
		check(is_equal_approx(remaining,session.river.fraction()), "Reacquiring retains individual HP")
		panel._duration = 0.
		panel.queue_redraw()
		await shot("hp-%d" % k,"river-access")
		# Progress can continue while watching a different subject. A
		# recovered individual is still present, without yielding a reward.
		session.river.reset()
		session.river.advance(session,.4)
		check(book.river_loss(key,now) > points, "Common ongoing health update " + name)
		if not fish:
			session.river.advance(session,61.)
			check(not book.river_hp.has(key) and not book.river_taken.has(key), "Surviving a minor event " + name)
			if k == River.HIPPO:
				recovery_window(key, expected)
			# A swimmer that has streamed out must never complete twice,
			# reward an absent visitor, or interrupt another resident.
			var missing := key ^ 0x2468135
			var original := book.xp
			book.river_hp[missing] = {"maximum": expected, "day": now, "health": .001, "progress": .9, "left": .1, "loss_rate": .01}
			session.river.advance(session,.2)
			check(not book.river_hp.has(missing) and book.xp == original, "Unplaced timer retired without reward")
		for i in 18:
			if book.river_taken.has(key):
				break
			session.encounter.cooldown = 0.
			primary(true)
			var partial: float = session.encounter.event_points(0., book.stats(id)[2], session.river.notes.framing)
			primary(false)
			if i == 0 and not fish:
				check(session.encounter.last_zone == color, "Repeat contact retains its zone " + name)
				if color >= 0:
					partial *= [1.25, 1.25, 2.50, 1.10, 3.00][color]
				check(is_equal_approx(book.river_loss(key, now), partial) and partial < points, "Variable event score " + name)
			if book.river_loss(key, now) > expected * .66:
				session.river.reset()
				session.river.advance(session,61.)
				check(book.river_taken.has(key), "Delayed completion without looking " + name)
				break
	check(not book.river_hp.has(key), "Closed health record")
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
		var surface := Vector3(p.x, 0., p.z)
		check(t.at.is_equal_approx(surface), "Unchanged position in the channel " + name)
		check(not session.haul.bodies[item.id]._shade.visible, "No dry shadow " + name)
		session.haul._float_fish(3.)
		check(t.at.z > surface.z and world.surface_at(t.at) == "water", "Drifts downstream " + name)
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
