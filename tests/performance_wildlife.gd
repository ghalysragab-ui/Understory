extends SceneTree
## Headless fixed-step wildlife and terrain costs measured separately.
## Same starting population and route on each run. Excludes rendering.
## godot --headless --path game --script ../tests/performance_wildlife.gd

func _initialize():
	run.call_deferred()


func run():
	var forest = load("res://walk.tscn").instantiate()
	var wild = forest.wildlife
	wild.population_seed = 61283
	root.add_child(forest)
	forest.set_process(false)
	forest.set_physics_process(false)
	forest.player.set_physics_process(false)
	forest.weather.set_process(false)
	wild.set_physics_process(false)
	wild.foraging.set_process(false)
	forest.clock.set_hour(12.)
	forest.sun_level = 1.
	forest.weather.rain = 0.
	forest.weather.breeze.strength = 0.
	var player = forest.player
	var route := Curve2D.new()
	for point in forest.route:
		route.add_point(point)
	var dt := 1. / 30.
	await physics_frame
	await physics_frame
	for part in ["landing", "running"]:
		var times := PackedFloat64Array()
		var terrain := PackedFloat64Array()
		var active := 0
		var fleeing := 0
		var streams := 0
		var warm := 0.
		var fingerprint := 0
		var steps := 300 if part == "landing" else 900
		for i in steps:
			if part == "running":
				player.velocity = Vector3.FORWARD * 6.3
				for half in 2:
					var p := route.sample_baked((i + .5 * half) * dt * 6.3)
					player.position = forest.floor_point(p.x, p.y)
					var build := Time.get_ticks_usec()
					forest.stream_ground(player.position)
					terrain.append((Time.get_ticks_usec() - build) / 1000.)
			var start := Time.get_ticks_usec()
			if part == "running" and i % 8 == 0:
				wild.footfall(player.position, "litter")
			var last_pos: Vector3 = wild._last_pos
			wild._physics_process(dt)
			var ms := (Time.get_ticks_usec() - start) / 1000.
			if i == 0:
				warm = ms
			else:
				times.append(ms)
			if last_pos != wild._last_pos:
				streams += 1
			active += wild.active.size()
			for a in wild.active:
				# Compare on the same platform and engine, outside the timed region.
				fingerprint = hash([
					fingerprint, a.life.individual, a.position, a._target, a.state, a._rng.state
				])
				if a.state == a.FLEE:
					fleeing += 1
			if i % 5 == 4:
				await physics_frame
		print("Wildlife fingerprint ", part, " ", fingerprint)
		var total := 0.
		for t in times:
			total += t
		if not terrain.is_empty():
			terrain.sort()
			print("Terrain p99 %.2f ms / max %.2f ms" % [terrain[floori(terrain.size() * .99)], terrain[-1]])
		times.sort()
		print("%s 30Hz ticks %d / streams %d / mean active %.1f / fleeing ticks %d / first %.2f ms / mean %.3f / median %.3f / p95 %.3f / p99 %.3f / max %.2f ms" % [
			part, steps, streams, float(active) / steps, fleeing, warm, total / times.size(),
			times[times.size() >> 1], times[floori(times.size() * .95)], times[floori(times.size() * .99)], times[-1]])
	quit()
