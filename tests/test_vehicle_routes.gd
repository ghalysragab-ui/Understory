extends "test_hauling.gd"
## Exercise all six loaded drives using the normal walker, cart and streamed
## collision shapes. Step the two actors directly to omit unrelated ticks.
const DT := 1. / 60.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 4:
		await physics_frame
	var p = world.player
	var haul = session.haul
	var book = session.ledger
	book.credits = 65000
	for i in 5:
		check(book.buy(Trade.REINFORCEMENT), "Reach safari tier")
	for tier in [Trade.SAFARI, Trade.TRUCK]:
		if tier == Trade.TRUCK:
			check(book.buy(Trade.REINFORCEMENT), "Upgrade to truck")
		for route in 3:
			p.recover()
			book.cart_at = Trade.CART_HOME
			book.cart_yaw = 0.
			book.runs.current = route
			haul.refresh()
			haul.toggle()
			check(p.driving and haul.barrow._crate.visible, "Board for delivery")
			drive(book.runs.route(world))
			check(session._at_destination(), "%s reached %s at %s" % [
				book.cart_name(), book.runs.NAMES[route], p.position])
	if not failures:
		print("PASS three loaded routes in each of the safari cart and trail truck")
	quit(int(failures > 0))


func drive(points: PackedVector2Array) -> void:
	var p = world.player
	for goal in points:
		var best := INF
		var stalled := 0
		while true:
			var aim: Vector2 = goal - Vector2(p.position.x, p.position.z)
			if aim.length() < (.88 if goal == points[-1] else 1.8):
				break
			if aim.length() + .02 < best:
				best = aim.length()
				stalled = 0
			else:
				stalled += 1
			if stalled > 64:
				check(false, "Vehicle stalled at %s toward %s" % [p.position, goal])
				return
			var desired := atan2(-aim.x, -aim.y)
			var turn := angle_difference(p.rotation.y, desired)
			p.rotation.y = rotate_toward(p.rotation.y, desired, 3. * DT)
			if absf(turn) < .41:
				p.keys[KEY_W] = true
			else:
				p.keys.erase(KEY_W)
			p._physics_process(DT)
			session.haul._physics_process(DT)
			world.stream_ground(p.position)
