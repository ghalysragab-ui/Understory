extends SceneTree
## Exercise the real river bed including the streamed floodplain.

const SHOALS := preload("res://fauna/shoals.gd")
var errors := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		errors += 1


func bank_stealth(scene, shoals: SHOALS):
	var flora = scene.flora
	var bank := preload("res://forest/flora.gd").new()
	scene.flora = bank
	var height: float = scene.player.camera.position.y
	var visitor := Vector3.UP * .2
	var fish := Vector3(0., -.2, 1.7)
	scene.player.set_height(scene.player.EYE)
	check(not shoals._disturbance(fish, visitor).is_zero_approx(), "Visible above water")
	scene.player.set_height(scene.player.LOW)
	check(shoals._disturbance(fish, visitor).is_zero_approx(), "Lower silhouette")
	bank.plant(bank.COFFEE, visitor, 1.2, 0.)
	bank.finish(flora)
	scene.player.set_height(scene.player.EYE)
	check(shoals._disturbance(fish, visitor).is_zero_approx(), "Visible foliage screens a walker")
	scene.wildlife.footfall(visitor, "sand")
	var soft := shoals._ripple_sq
	scene.wildlife.footfall(visitor, "litter")
	check(soft > 0. and shoals._ripple_sq > soft, "Surface sound reaches the school")
	shoals.footfall(visitor, .22)
	check(shoals._disturbance(fish, visitor).is_zero_approx(), "Quiet step in cover")
	shoals.footfall(visitor, 1.)
	check(shoals._disturbance(fish, visitor) == fish - visitor, "Flight away from step")
	var far := Vector3(0., -.2, 4.)
	check(shoals._disturbance(far, visitor).is_zero_approx(), "Distant step on bank")
	shoals.footfall(Vector3.ZERO, 1.)
	check(shoals._disturbance(far, visitor) == far, "Splash carries farther than dry step")
	shoals._ripple_sq = 0.
	check(not shoals._disturbance(fish, Vector3.ZERO).is_zero_approx(), "Wading startles fish")
	scene.player.set_height(height)
	scene.flora = flora
	bank.free()


func run():
	var scene := load("res://walk.tscn").instantiate() as Node3D
	scene.wildlife.population_seed = 61283
	root.add_child(scene)
	scene.player.set_physics_process(false)
	scene.wildlife.set_physics_process(false)
	var shoals: SHOALS = scene.shoals
	shoals.set_process(false)
	bank_stealth(scene, shoals)
	check(not shoals._clear(Vector3(3.9, -.2, 32.61), .29), "Jetty skirt blocks swimmers")
	check(shoals._batches.size() == 3, "Expected one batch per species")
	var camera := Camera3D.new()
	scene.add_child(camera)
	var subject := shoals.fish[0]
	camera.position = subject.position + Vector3(.09, .31, .15)
	camera.look_at(subject.position)
	check(shoals.observe(camera) == subject.kind, "Could not observe a fish")
	camera.rotate_y(PI)
	camera.look_at(camera.position + Vector3(.09, .31, .15))
	check(shoals.observe(camera) == -1, "Observed a fish behind the eye")
	camera.free()
	var counts := [0, 0, 0]
	var peak := 0
	var alarmed := false
	var samples := 0
	var turns := 0
	var run_usec := 0
	for z: float in [24., -5., 355., -1640., 3670., -5320.]:
		var x: float = scene.river_x(z)
		for lane: float in [-1., 0., 1.]:
			var at := Vector3(x + lane * (scene.half_width(z) - 2.4), .05, z)
			scene.player.position = at
			scene.stream_ground(at)
			shoals._process(.05)
			peak = maxi(peak, shoals.fish.size())
			if shoals.fish.is_empty():
				continue
			var first := shoals.fish[0]
			scene.player.position = first.position + Vector3(.15, .2, 0.)
			var start := first.position
			var tick := Time.get_ticks_usec()
			for j in 45:
				shoals._process(1. / 30.)
				alarmed = alarmed or first.flight > 0.
			run_usec += Time.get_ticks_usec() - tick
			turns += 45
			check(first.position.distance_to(start) > .01, "Immobile individual at %s" % start)
			for f in shoals.fish:
				counts[f.kind] += 1
				check(absf(f.size / SHOALS.LENGTH[f.kind] - 1.) <= .04001, "Slight fish size variation")
				samples += 1
				check(f.position.y < 0., "Broke the surface")
				check(f.position.y > scene.surface_point(f.position).y, "Clipped through bed")
			var target := shoals.nearest_fish(scene.player.position, 12.)
			if target.is_finite():
				var before := shoals.fish.size()
				check(shoals.take_fish(target, .05), "Missed fish within reach")
				check(shoals.fish.size() == before - 1, "Capture must remove a single individual")
	check(alarmed, "The walker never disturbed a shoal")
	check(counts.min() > 0, "Missing species")
	scene.player.position = Vector3(-1340, 0, 540)
	shoals._process(.05)
	check(shoals.fish.is_empty(), "Fish remained active inland")
	for batch in shoals._batches:
		check(batch.visible_instance_count == 0, "Stale inland geometry")
	check(not shoals.take_fish(scene.player.position, 1.), "Unexpected inland catch")
	print(
		"River shoals • ",
		counts,
		" • peak ",
		peak,
		" • ",
		samples,
		" depth checks • ",
		run_usec / maxi(turns, 1),
		" µs per step"
	)
	if not errors:
		print("PASS shoal depth, avoidance, capture and inland retirement")
	quit(1 if errors else 0)
