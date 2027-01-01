extends "test_hauling.gd"
## Push all three jobs along the marked routes. Optional --capture takes
## staged views without making the software renderer draw every footstep.
## To drive the same routes holding Shift, run headlessly with -- --sprint.
const Runs := Trade.Deliveries


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 6:
		await physics_frame
	check(session.active, "Title to expedition")
	if not session.active:
		quit(1)
		return
	var cash: int = session.ledger.credits
	var renders := "--capture" in OS.get_cmdline_user_args()
	for id in Runs.SITES.size():
		var book: Trade = session.ledger
		var runs := book.runs
		check(session.dispatch(id) == "Visit the trading desk", "No dispatch from the trail")
		tap(KEY_F)
		check(panel.trading, "Open desk")
		await select_button("tab", panel.RUNS)
		if id:
			check("Recall" in session.dispatch(id), "No remote loading")
			session.dispatch(-1)
		await shot("jobs-%d" % id, "runs")
		await select_button("dispatch", id)
		check(runs.current == id, "Collect crate %d" % id)
		check("Cancel" in session.dispatch(-1), "Cannot recall filled cart")
		check("Finish" in session.dispatch((id + 1) % 3), "Only one run")
		if not id:
			session.dispatch(id)
			check(runs.current == -1 and not book.cart_mass() and book.credits == cash, "Cancel safely")
			session.dispatch(id)
		check(book.cart_mass() == Runs.MASS[id] * 1000., "Correct freight weight")
		check(not book.cart_needs({"grams":1.}).is_empty(), "Cargo reserves whole bed")
		check(session.haul.barrow._crate.visible, "Actual 3D cargo")
		check(world.minimap._places(true).any(func(pin): return pin.kind == world.minimap.POST), "Map destination")
		var invalid := book.snapshot(world.inventory.slots)
		invalid.runs.built |= 1 << id
		check(not book.valid(invalid), "Reject duplicate job")
		invalid = book.snapshot(world.inventory.slots)
		invalid.tracks.append({"item": specimen(9, 5000.), "ready": true, "loaded": true,
			"at": book.cart_at, "points": PackedVector3Array(), "progress": 1., "wear": 0., "left": 0.})
		check(not book.valid(invalid), "No overlapping cargo in saved data")
		tap(KEY_F)
		tap(KEY_Z)
		check(book.pushing, "Push from camp")
		tap(KEY_U)
		tap(KEY_F)
		check(runs.current == id and book.credits == cash, "No premature drop")
		await shot("cart-%d" % id, "runs")
		if not id and not renders:
			if not await resume_walk():
				quit(1)
				return
			book = session.ledger
			runs = book.runs
			check(book.pushing and runs.current == id and session.haul.barrow._crate.visible, "Resume loaded")
		if renders:
			var target: Vector2 = Runs.TRAIL[id]
			var dir: Vector2 = target.direction_to(Runs.SITES[id])
			var eye := target - dir * 1.55
			world.player.position = world.floor_point(eye.x, eye.y)
			world.player.rotation.y = atan2(-dir.x, -dir.y)
			world.player.camera.rotation.x = -.18
			book.cart_yaw = world.player.rotation.y
			book.cart_at = world.floor_point(target.x, target.y)
			session.haul._last_player = world.player.position
			for j in 3:
				await physics_frame
			session.camera.invalidate()
			panel._refresh = 0.
			world.minimap._refresh = 0.
			await shot("arrival-%d" % id, "runs")
		elif not await drive(runs.route(world)):
			check(false, "Failed on route %d" % id)
			break
		check(session._at_destination(), "Reach destination %d with barrow at %s" % [id, book.cart_at])
		tap(KEY_F)
		cash += Runs.FEES[id]
		check(book.credits == cash and runs.stocked(id) and runs.current < 0, "Stock and pay")
		check(not session.haul.barrow._crate.visible and not book.cart_mass(), "Unloaded")
		check(world.minimap._places(true).any(func(pin): return pin.get("refill", false)), "Bandage available on the local map")
		tap(KEY_F)
		check(book.credits == cash, "No second payment")
		tap(KEY_Z)
		check(not book.pushing, "Park")
		panel._refresh = 0.
		await shot("station-%d" % id, "runs")
		world.player.position = world.floor_point(Runs.TRAIL[id].x, Runs.TRAIL[id].y)
		var before: int = book.supplies.count[0]
		tap(KEY_F)
		tap(KEY_F)
		check(book.supplies.count[0] == before + 1, "One daily refill per stop")
		check(not world.minimap._places(true).any(func(pin): return pin.get("refill", false)), "Rest stop used")
		check(session.save(), "Save checked in job")
		tap(KEY_R)
		for tick in 5:
			await physics_frame
		if failures:
			break
	if not failures and not renders:
		if await resume_walk():
			var book: Trade = session.ledger
			check(book.runs.built == 7 and book.runs.current == -1 and book.credits == cash, "Three stocked stops persist")
			check(book.supplies.count[0] == 3 and book.runs.last_visit.min() == 0, "Refills persist")
			world.clock._add_days(1)
			world.player.position = world.floor_point(-13., 9.)
			tap(KEY_F)
			check(book.supplies.count[0] == 4, "Restock the next day")
			tap(KEY_R)
			for tick in 5:
				await physics_frame
			tap(KEY_F)
			await select_button("tab", panel.RUNS)
			session.dispatch(-1)
			session.dispatch(1)
			check(book.runs.returning and book.runs.current == 1, "Second delivery to Ginger trail")
			var before_xp := book.xp
			check(book.valid(book.snapshot(world.inventory.slots)), "Save a repeat delivery")
			tap(KEY_F)
			tap(KEY_Z)
			var target: Vector2 = Runs.TRAIL[1]
			var dir: Vector2 = target.direction_to(Runs.SITES[1])
			var eye := target - dir * 1.55
			world.player.position = world.floor_point(eye.x, eye.y)
			world.player.rotation.y = atan2(-dir.x, -dir.y)
			book.cart_yaw = world.player.rotation.y
			book.cart_at = world.floor_point(target.x, target.y)
			session.haul._last_player = world.player.position
			for tick in 3:
				await physics_frame
			tap(KEY_F)
			check(book.credits == cash + 70 and book.xp == before_xp + 110, "Priority payout")
			check(not book.runs.returning and book.runs.last_delivery[1] == 1, "Repeat complete")
			check(book.runs.last_visit[1] == 0 and not book.runs.available(1,1), "Separate orders and refills")
	if not failures:
		print("PASS supply run ", "renders" if renders else "routes", ", freight checks, posts and daily supplies")
	quit(int(failures > 0))


func drive(points: PackedVector2Array) -> bool:
	var p = world.player
	var ticks := 0
	var hz := Engine.physics_ticks_per_second
	var sprint := "--sprint" in OS.get_cmdline_user_args()
	var peak := 0.
	var tired := false
	var resumed := false
	if sprint:
		key(KEY_SHIFT, true)
	for goal in points:
		var best := INF
		var stalled := 0
		while true:
			var aim := goal - Vector2(p.position.x, p.position.z)
			# The nose of the barrow reaches each bend ahead of the player.
			if aim.length() <= 2.05:
				break
			if aim.length() < best - .02:
				best = aim.length()
				stalled = 0
			else:
				stalled += 1
			if stalled > hz * 3 or not session.ledger.pushing:
				print("Route blocked at ", p.position, " on the way to ", goal)
				return false
			var desired := atan2(-aim.x, -aim.y)
			var turn := angle_difference(p.rotation.y, desired)
			p.rotation.y = rotate_toward(p.rotation.y, desired, 3. / hz)
			if absf(turn) < .67:
				p.keys[KEY_W] = true
			else:
				p.keys.erase(KEY_W)
			ticks += 1
			await physics_frame
			if sprint:
				var speed := Vector2(p.velocity.x, p.velocity.z).length()
				peak = maxf(peak, speed)
				if p.exhausted:
					tired = true
				elif tired and speed > 3.:
					resumed = true
	p.keys.erase(KEY_W)
	if sprint:
		key(KEY_SHIFT, false)
		check(peak > 3. and peak < p.SPRINT, "Loaded run stays between push and foot sprint")
		if session.ledger.runs.current == 2:
			check(resumed, "Recovery during the long supply run")
	print("Delivered to ", points[-1], " in %.1f s" % (float(ticks) / hz))
	return true
