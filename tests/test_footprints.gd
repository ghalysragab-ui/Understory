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
	if "--capture" in OS.get_cmdline_user_args():
		await views()
	if not failures:
		print("PASS sprint, contact phase, ground fit, surface, weather and bounded track lifetime")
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
	tracks._fade(Vector3.ZERO, 30.)
	var opacity := front.pigment().a
	check(opacity < front.color.a and tracks._prints.size() == used, "Fade")
	patch.weather.rain = 1.
	tracks._fade(Vector3.ZERO, 16.)
	check(tracks._prints.is_empty(), "Rain wash")
	patch.weather.damp = .94
	patch.weather.rain = 0.
	patch.wildlife.active.append(a)
	for i in 1040:
		if a.position.x > 3.:
			a.position.x = -3.
		step(tracks, a)
	check(tracks._prints.size() == Tracks.CAPACITY, "Bounded batch")
	check(tracks._prints[0].color.a > front.color.a, "Dampness")
	tracks._fade(Vector3.ONE * 1000., 1.)
	check(tracks.multimesh.visible_instance_count == 0, "Remote cleanup")
	a.free()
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
