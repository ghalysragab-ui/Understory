extends SceneTree
## Compare packaged builds on the same machine. Run with --fixed-fps 30.
## Measures startup and frame CPU time without a GPU, browser or network.
## Fingerprints are collected outside the timed regions.

func _initialize() -> void:
	run.call_deferred()


func enter() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		root.push_input(event, true)


func run() -> void:
	if "--ground" in OS.get_cmdline_user_args():
		ground()
		return
	seed(61283)
	var start := Time.get_ticks_usec()
	var game = load("res://start.tscn").instantiate()
	game.get_node("Expedition").saves.memory_only = true
	var forest = game.get_node("Ituri")
	forest.wildlife.population_seed = 61283
	root.add_child(game)
	print("Title ready in %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.))
	var wood := 0
	for stems in forest.boughs._cells.values():
		for stem in stems:
			wood = hash([wood, stem.kind, stem.pose])
	print("Landing fingerprints, paths / stones / wood / plants / litter / motion ", [
		hash(forest.path_grid), hash(forest.stones), wood,
		hash([forest.flora._poses, forest.flora._instances]),
		hash([forest.litter._centers, forest.litter._points, forest.litter._offsets]), forest.litter._rng.state
	])
	if "--title" in OS.get_cmdline_user_args():
		quit()
		return
	await process_frame
	enter()
	enter()
	if not forest.can_process() or not forest.minimap.visible:
		push_error("Could not start walk")
		quit(1)
		return
	forest.clock.set_hour(12.)
	forest.weather.select_preset(5)
	forest.player.set_physics_process(false)
	var course := Curve2D.new()
	for point in forest.route:
		course.add_point(point)
	var times := PackedFloat64Array()
	for i in range(-30, 960):
		start = Time.get_ticks_usec()
		var distance := maxf(0., i * 6.3 / 30.)
		var p := course.sample_baked(distance)
		var forward := p.direction_to(course.sample_baked(distance + .3))
		forest.player.position = forest.floor_point(p.x, p.y)
		forest.player.velocity = Vector3(forward.x, 0., forward.y) * 6.3
		await process_frame
		if i >= 0:
			times.append((Time.get_ticks_usec() - start) / 1000.)
	times.sort()
	print("Walk %d frames, headless ms median %.2f / p95 %.2f / p99 %.2f / max %.2f" % [
		times.size(), times[times.size() >> 1], times[floori(times.size() * .95)],
		times[floori(times.size() * .99)], times[-1]])
	quit()


# Measure the cost of the terrain update on its own, independent of
# actor movement, lighting or physics scheduling. Can run on older packs.
func ground() -> void:
	var forest = load("res://forest/stand.gd").new()
	var spawn: Vector3 = load("res://walker.gd").START
	root.add_child(forest)
	forest.add_child(forest.flora)
	forest.make_basin()
	var start := Time.get_ticks_usec()
	forest.stream_ground(spawn)
	print("Initial %d tiles in %.2f ms" % [forest.ground.size(), (Time.get_ticks_usec() - start) / 1000.])
	if "_landing_tiles" in forest:
		forest.get("_landing_tiles").clear()
	var times := PackedFloat64Array()
	var elapsed := 0.
	for i in 1500:
		var position := spawn + Vector3(0., 0., -i / 10.)
		start = Time.get_ticks_usec()
		forest.stream_ground(position)
		var dt := (Time.get_ticks_usec() - start) / 1000.
		times.append(dt)
		elapsed += dt
	times.sort()
	print("Ground 150 m, ms total %.2f / p95 %.2f / p99 %.2f / max %.2f" % [
		elapsed, times[1425], times[1485], times[-1]])
	quit()
