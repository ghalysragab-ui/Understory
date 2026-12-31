extends "test_expedition.gd"
## Stage arrivals in the actual streamed world, including contact, weather
## and camera height. The long transits between sites are skipped.
const Atlas := Trade.Atlas


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var walk: Atlas = session.ledger.atlas
	var player = world.player
	for id in Atlas.STOPS.size():
		check(walk.select(id, world.clock.day), "Unlock " + Atlas.ROUTES[id])
		for i in Atlas.STOPS[id].size():
			var stop: Array = Atlas.STOPS[id][i]
			var p: Vector2 = stop[1]
			var action: int = stop[2]
			player.clear_keys()
			player.position = world.floor_point(p.x,p.y) + Vector3.UP*.08
			player.velocity = Vector3.ZERO
			world.stream_ground(player.position)
			world.clock.select_preset(4 if action == Atlas.MOON else 1)
			world.clock.advance(3.)
			world.weather.select_preset(8 if action == Atlas.SHOWER else 5)
			world.weather._elapsed = 8.
			await physics_frame
			player._land()
			if action == Atlas.LOW:
				key(KEY_C, true)
			for j in 65:
				await physics_frame
				if walk.active < 0 or walk.step[id] != i:
					break
				session._follow_trail(.18,session._on_foot())
			if action == Atlas.LOW:
				key(KEY_C, false)
			var offset := Vector2(player.position.x,player.position.z).distance_to(p)
			print("%s / %s    %.1f m from mark" % [Atlas.ROUTES[id],stop[0],offset])
			if walk.active == id and walk.step[id] == i:
				check(false,"Could not record %s %.2f m away, v=%s, grounded=%s, sky=%.2f, hour=%.2f" % [
					stop[0],offset,player.velocity,player.is_on_floor(),world.weather.rain,world.clock.hour])
				quit(1)
				return
	check(walk.count() == 8 and session.trail_display.hung == 255, "Complete rail")
	check(session.ledger.xp == Atlas.XP.reduce(func(a,b): return a+b), "Pay for every trail")
	check(session.save() and not session.saves.latest(world,session.ledger).is_empty(), "Valid expedition save")
	if not failures:
		print("PASS 26 grounded observations, local sky, all eight first rewards and cabin medals")
	quit(1 if failures else 0)
