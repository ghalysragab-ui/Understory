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


func run():
	var scene := load("res://walk.tscn").instantiate() as Node3D
	scene.wildlife.population_seed = 61283
	root.add_child(scene)
	scene.player.set_physics_process(false)
	scene.wildlife.set_physics_process(false)
	var shoals: SHOALS = scene.shoals
	shoals.set_process(false)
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
