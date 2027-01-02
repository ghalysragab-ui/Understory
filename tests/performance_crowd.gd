extends SceneTree
## Use the ordinary population plus a full developer guest list at the landing.
## Compare with the same engine and --fixed-fps 60 on both exported packs.
## Timings include player footsteps, senses, choices, movement, rig poses and
## social interactions. Hashing is outside the timed section.
const H := preload("res://fauna/habitats.gd")
const KINDS := [
	H.HOG, H.GUINEAFOWL, H.BONGO, H.CHIMP, H.BLUE_DUIKER, H.BABOON,
	H.CUSIMANSE, H.PEAFOWL, H.DUIKER, H.RAT, H.MOUSE, H.SHREW
]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	seed(61283)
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
	player.position = forest.floor_point(0., 16.)
	await physics_frame
	await physics_frame
	var dev = forest.developer
	dev.set_enabled(true)
	dev._random.seed = 63145
	for i in 48:
		if dev.count == dev.LIMIT:
			break
		player.rotation.y = TAU * i / 7.
		dev.spawn(KINDS[mini(i, KINDS.size() - 1)])
	print("Crowd guests ", dev.count)
	if dev.count != dev.LIMIT:
		push_error("Expected a full guest list")
		quit(1)
		return
	player.rotation.y = 0.
	await physics_frame
	# Optional visual comparison. Keep rendering out of measured runs.
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0].ends_with(".png"):
		player.camera.rotation.x = -.24
		for i in 6:
			wild._physics_process(1. / 30.)
		await RenderingServer.frame_post_draw
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("Actors ", wild.active.size(), " draws ", draws)
		var capture := root.get_texture().get_image()
		quit(0 if capture.save_png(args[0]) == OK else 1)
		return
	var times := PackedFloat64Array()
	var active := 0
	var fleeing := 0
	var signature := 0
	var poses := 0
	var verbose := "--verbose-ticks" in args
	for i in 480:
		var speed := 0. if i < 45 else 4.5
		var p := route.sample_baked(16. + maxf(0., i - 45.) * speed / 30.)
		player.position = forest.floor_point(p.x, p.y)
		player.velocity = Vector3.FORWARD * speed
		forest.stream_ground(player.position)
		var start := Time.get_ticks_usec()
		if speed > 0. and i % 8 == 0:
			wild.footfall(player.position, "litter")
		wild._physics_process(1. / 30.)
		var elapsed := (Time.get_ticks_usec() - start) / 1000.
		times.append(elapsed)
		if verbose:
			print("Tick ", i, " ", elapsed, " ms active ", wild.active.size())
		active += wild.active.size()
		for a in wild.active:
			signature = hash([signature, a.life.individual, a.position, a._target, a.state, a._rng.state])
			if a.state == a.FLEE:
				fleeing += 1
			if i % 15 == 0:
				poses = hash([poses, a.transform, a.rig.transform, a.rig.get_child(0).transform])
		if i % 5 == 4:
			await physics_frame
	var total := 0.
	var slow := 0
	for t in times:
		total += t
		slow += int(t > 33.333)
	times.sort()
	print("Crowd activity %d fleeing %d decisions %d poses %d" % [active, fleeing, signature, poses])
	print("Crowd mean active %.1f / mean %.3f ms / median %.3f / p95 %.3f / p99 %.3f / max %.2f / over 33 ms %d" % [
		float(active) / times.size(), total / times.size(), times[times.size() >> 1],
		times[floori(times.size() * .95)], times[floori(times.size() * .99)], times[-1], slow])
	quit()
