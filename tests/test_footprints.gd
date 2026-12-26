extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_footprints.gd
## For a staged sprint on real terrain, omit --headless and add --resolution 1280x720 -- --capture
const Tracks := preload("res://fauna/footprints.gd")
const Animal := Tracks.Animal
const H := Animal.H
const OUT := "res://../build/lodge/"
const DT := 1. / 30.
var failures := 0


class Shower:
	var rain := 0.
	var damp := 0.

	func rain_at(_p: Vector2) -> float:
		return rain

	func wetness_at(_p: Vector2) -> float:
		return damp


class Patch:
	var player := {"position": Vector3(0., 1., 0.)}
	var wildlife := {"active": []}
	var weather := Shower.new()
	var surface := "soil"

	func surface_point(p: Vector3) -> Vector3:
		p.y = 1.2 + p.x * .17 + p.z * .06
		return p

	func surface_at(_p: Vector3) -> String:
		return surface


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		if failures < 10:
			push_error(label)
		failures += 1


func run():
	controlled()
	herd()
	if "--capture" in OS.get_cmdline_user_args():
		await views()
	if not failures:
		print("PASS sprint, ground fit, per-print weathering, backtracking and herd traffic")
	quit(1 if failures else 0)


func step(tracks: Tracks, a: Animal):
	a.position.x += .169
	a.position = tracks._world.surface_point(a.position)
	a._phase += .169 * TAU / (H.STRIDE[a.kind] * a.size * H.EXTENSION[a.kind])
	tracks._physics_process(DT)


func controlled():
	var patch := Patch.new()
	var tracks := Tracks.new()
	root.add_child(tracks)
	tracks.setup(patch)
	tracks.set_physics_process(false)
	var a := Animal.new()
	root.add_child(a)
	a.kind = H.HOG
	patch.wildlife.active.append(a)
	for condition in ["walk", "slow", "flight", "boards", "water"]:
		a.position = patch.surface_point(Vector3(-2., 0., 0.))
		a.state = Animal.FORAGE if condition == "walk" else Animal.FLEE
		a.speed = H.BURST[a.kind] * (.74 if condition == "slow" else 1.)
		a._arc = .6 if condition == "flight" else 0.
		patch.surface = condition if condition in ["water", "boards"] else "soil"
		for i in 10:
			step(tracks, a)
		check(tracks._prints.is_empty(), "False track " + condition)
	patch.surface = "sand"
	a.position = patch.surface_point(Vector3(-1., 0., 0.))
	a._phase = .1
	for i in 12:
		step(tracks, a)
	check(tracks._prints.size() == 2, "One pair per bound")
	if failures:
		return
	var front := tracks._prints[0]
	var other := tracks._prints[1]
	check(front.frame.origin.z * other.frame.origin.z < 0., "Same side")
	check(front.frame.basis.z.x < 0., "Wrong direction")
	for corner in [Vector3(.5,0,.5), Vector3(-.5,0,.5), Vector3(.5,0,-.5)]:
		var p: Vector3 = front.frame * corner
		check(absf(p.y - patch.surface_point(p).y - .003) < .00001, "Slope")
	a.position.x += 5.
	a._phase += 2. * PI
	tracks._physics_process(DT)
	check(tracks._prints.size() == 2, "Teleport trail")
	for kind in [H.HOG, H.LEOPARD, H.ELEPHANT, H.PEAFOWL, H.CHIMP, H.MOUSE]:
		var index := [H.HOG, H.LEOPARD, H.ELEPHANT, H.PEAFOWL, H.CHIMP, H.MOUSE].find(kind)
		check(Tracks.shape_for(kind) == index, "Shape " + H.IDS[kind])
	var used := tracks.multimesh.visible_instance_count
	patch.wildlife.active.clear()
	tracks._physics_process(DT)
	check(tracks._running.is_empty(), "Despawn left a stale trajectory")
	check(front.lifetime >= 240. and front.lifetime <= 315., "Dry print lifetime")
	tracks._fade(Vector3(270., 1., 0.), 120.)
	check(front.pigment().a == front.color.a and tracks._prints.size() == used, "Backtrack after two minutes")
	# A younger pair on the same trail must keep its own timer.
	patch.wildlife.active.append(a)
	for i in 12:
		step(tracks, a)
	var recent := tracks._prints.back() as Tracks.Print
	check(recent != front and recent.age < 1., "Fresh impressions start at zero")
	tracks._fade(Vector3.ZERO, .80 * front.lifetime - front.age)
	check(front.pigment().a < front.color.a and front.pigment().a > 0., "Soft late fade")
	check(recent.pigment().a == recent.color.a, "Earlier steps fade independently")
	tracks._fade(Vector3.ZERO, front.lifetime - front.age + .1)
	check(not tracks._prints.has(front) and tracks._prints.has(recent), "Independent expiry")
	# Replace an old slot with the young print, including its pigment.
	check(tracks.multimesh.visible_instance_count == tracks._prints.size(), "Compacted batch")
	patch.weather.rain = 1.
	var remaining := (recent.lifetime - recent.age) * .5
	tracks._fade(Vector3.ZERO, remaining - 1.)
	check(tracks._prints.has(recent), "Full rain leaves half the remaining time")
	tracks._fade(Vector3.ZERO, 2.)
	check(tracks._prints.is_empty(), "Rain wash")
	patch.weather.damp = 1.
	for i in 12:
		step(tracks, a)
	check(tracks._prints[0].color.a > front.color.a, "Dampness")
	check(tracks._prints[0].lifetime > front.lifetime, "Damp impressions last longer")
	tracks._fade(Vector3.ZERO, 120.)
	check(not tracks._prints.is_empty(), "A storm leaves at least two minutes")
	tracks._fade(Vector3.ONE * 1000., 1.)
	check(tracks.multimesh.visible_instance_count == 0, "Remote cleanup")
	# Two prints landed less than a weather pass apart. The second should
	# outlive the first by exactly the separation between their steps.
	patch.wildlife.active.clear()
	patch.weather.rain = 0.
	for i in 2:
		tracks._physics_process(DT)
		tracks._press(Vector3(i, 1., 0.), Vector3.FORWARD, .2, Tracks.HOOF, 1.)
	var second := tracks._prints[1]
	tracks._fade(Vector3.ZERO, second.lifetime - DT * .5)
	check(tracks._prints.size() == 1 and tracks._prints[0] == second, "Sub-second landing offset")
	tracks._fade(Vector3.ZERO, DT)
	check(tracks._prints.is_empty(), "Second expiry")
	a.free()
	tracks.free()


func herd():
	var patch := Patch.new()
	var tracks := Tracks.new()
	root.add_child(tracks)
	tracks.setup(patch)
	tracks.set_physics_process(false)
	for i in 12:
		var a := Animal.new()
		root.add_child(a)
		a.position = patch.surface_point(Vector3(0., 0., i * .5))
		a.kind = H.HOG
		a.state = Animal.FLEE
		a.speed = H.BURST[a.kind]
		a._phase = i * .37
		patch.wildlife.active.append(a)
	for tick in 180:
		for a: Animal in patch.wildlife.active:
			var dx := a.speed * DT
			a.position.x += dx
			a.position = patch.surface_point(a.position)
			a._phase += dx * TAU / (H.STRIDE[a.kind] * a.size * H.EXTENSION[a.kind])
		tracks._physics_process(DT)
	for a in patch.wildlife.active:
		a.free()
	patch.wildlife.active.clear()
	var herd_count := tracks._prints.size()
	check(herd_count > 240, "A herd exceeds the previous batch")
	tracks._fade(Vector3(270., 2., 0.), 120.)
	check(tracks._prints.size() == herd_count, "Retain the whole herd trail during a detour")
	# Saturate the batch with more tracks. The first herd's evidence should
	# span the entire run even if some individual prints must be recycled.
	for i in Tracks.CAPACITY - herd_count + 480:
		tracks._budget = 1
		tracks._press(Vector3(i % 60, 0., 10. + floori(i / 60.)), Vector3.FORWARD, .15, Tracks.HOOF, 1.)
	var early := 0
	var late := 0
	var retained := 0
	for mark in tracks._prints:
		if mark.age >= 120.:
			retained += 1
			if mark.frame.origin.x < 4.:
				early += 1
			if mark.frame.origin.x > 40.:
				late += 1
	check(tracks._prints.size() == Tracks.CAPACITY, "Bounded batch")
	check(early > 0 and late > 0 and retained > herd_count * .75, "Retain a path under pressure")
	print("Herd marks ", herd_count, ", after overflow ", retained, ", first/late ", early, "/", late)
	tracks._fade(Vector3.ZERO, 361.)
	check(tracks._prints.is_empty() and tracks.multimesh.visible_instance_count == 0, "Weathered away")
	tracks.free()


func views():
	if DisplayServer.get_name() == "headless":
		check(false, "Use a display for print captures")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 61283
	root.add_child(world)
	world.player.set_physics_process(false)
	world.player.body.hide()
	world.wildlife.set_physics_process(false)
	world.minimap.hide()
	world.clock.select_preset(2)
	world.clock.advance(3.)
	world.weather.select_preset(5)
	world.player.position = world.floor_point(-32., .47)
	var lens := Camera3D.new()
	world.add_child(lens)
	lens.current = true
	lens.near = .014
	lens.fov = 46.
	await physics_frame
	await physics_frame
	for kind in [H.LEOPARD, H.HOG, H.ELEPHANT]:
		var tracks := Tracks.new()
		world.add_child(tracks)
		tracks.setup(world)
		tracks.set_physics_process(false)
		var a := Animal.new()
		world.wildlife.add_child(a)
		var lane := .116 if kind == H.ELEPHANT else .47
		var start: Vector3 = world.surface_point(Vector3(-33.4, 0., lane))
		check(a.setup(world, kind, start, 1234, 0), "Animal placement")
		a.position = start
		a._target = world.surface_point(start + Vector3.RIGHT * 6.5)
		a._phase = PI * .85
		a._wait = 6.
		a._budget = 50.
		a._last_notice = a._age
		a.state = Animal.FLEE
		a.rotation.y = -PI * .5
		a.speed = H.BURST[kind] * a.natural_size
		world.wildlife.active.append(a)
		for n in 28:
			tracks._physics_process(DT)
			a._travel(DT)
			if a.position.distance_to(start) > 4.4:
				break
		print(H.IDS[kind], " from ", start, " to ", a.position, " prints ", tracks._prints.size())
		check(not tracks._prints.is_empty(), "No real sprint trace " + H.IDS[kind])
		if not tracks._prints.is_empty():
			var center: Vector3 = tracks._prints[0].frame.origin
			var span := 1.14 if kind == H.ELEPHANT else .65
			lens.position = center + Vector3(-.34, span, span * .69)
			lens.look_at(center)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			check(shot.save_png(OUT + "tracks-" + H.IDS[kind] + ".png") == OK, "Print save")
		world.wildlife.active.clear()
		a.free()
		tracks.free()
