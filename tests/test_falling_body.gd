extends SceneTree
## Headless covers every rig and age. For native sequences add -- --capture
## with a rendering display, 896x504 or larger and --fixed-fps 30.
const Fall := preload("res://fauna/falling_body.gd")
const Animal := Fall.Animal
const H := Fall.H
const Value := preload("res://fauna/valuation.gd")
const Prints := preload("res://fauna/footprints.gd")
const OUT := "res://../build/fall/"
var failures := 0
var completed := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		return
	if failures < 12:
		push_error(label)
	failures += 1


func actor(k: int, young: bool, spread: bool) -> Animal:
	var a := Animal.new()
	a.kind = k
	a.young = young
	a.life = Animal.Life.new(47128 + k * 7 + int(young), .23 if young else 1., 0.)
	a._traits = Animal.traits_for(a.life.individual)
	a._presentation = H.presentation_scale(k)
	a.size = a._presentation * a.life.scale_at(k)
	a._rebuild_rig()
	a.speed = 5.4
	a.rig.animate(5.92, 3.87, .83, .46, 1. if spread else 0.)
	return a


func snapshot(a: Animal) -> Dictionary:
	var r := Value.describe(a)
	r.young = a.young
	r.quality = 1
	return r


func traces(node: Node3D) -> Array:
	var poses := [node.global_transform, node.visible]
	for child in node.get_children():
		poses.append_array(traces(child))
	return poses


func match_pose(source: Node3D, copy: Node3D, species: String) -> void:
	check(source.visible == copy.visible, "Initial visibility " + species)
	if not source.visible:
		return
	var x := source.global_transform
	var y := copy.global_transform
	var difference := x.origin.distance_to(y.origin) + x.basis.x.distance_to(y.basis.x)
	difference += x.basis.y.distance_to(y.basis.y) + x.basis.z.distance_to(y.basis.z)
	check(difference < .00015, "Initial joint " + species + " " + str(difference))
	for i in source.get_child_count():
		match_pose(source.get_child(i), copy.get_child(i), species)


func trial(k: int, young: bool) -> void:
	var name: String = H.IDS[k]
	var air := k in H.BIRDS or k in H.BATS or k == H.CHIMP
	var a := actor(k, young, air and not young)
	root.add_child(a)
	a.position = Vector3(12., 5. if air else 1., -4.)
	a.rotation.y = 1.23
	if air:
		a.rig.follow_branch(Vector3(13, 4, -4), .72)
	var source := traces(a.rig)
	var record := snapshot(a)
	var fall := Fall.new()
	root.add_child(fall)
	var slope := Basis(Vector3.UP, a.rotation.y) * Basis(Vector3.RIGHT, .203)
	var ground := Transform3D(slope, Vector3(12., 1.012, -4.))
	var sample := func(extent: Vector3) -> Transform3D:
		check(extent == fall.dimensions and extent.y > 0., "Bounds before placement")
		return ground
	fall.begin(a, sample if young else ground, record)
	check(source == traces(a.rig), "Source unchanged " + name)
	check(fall._rig.visible and not fall._body.visible, "Only the posed rig " + name)
	check(not fall.advance(0.), "Zero tick")
	match_pose(a.rig, fall._rig, name)
	var start := fall._from
	var end := fall._to
	var moving: Node3D = fall._rig
	a.free()
	check(not fall.advance(fall.impact * .5), "Midfall " + name)
	var midpoint: Vector3 = moving.transform * fall._torso()
	check(midpoint.is_finite(), "Finite " + name)
	if air:
		var travel := (start - midpoint).dot(fall._up)
		check(absf(travel - (start - end).dot(fall._up) * .25) < .0002, "Gravity " + name)
		if k in H.BIRDS:
			check(moving._arms[0].visible and moving._arms[1].visible, "Wing spread " + name)
	check(not fall.advance(fall.impact * .5), "Impact " + name)
	var contact: Vector3 = moving.transform * fall._torso()
	check(absf((contact - end).dot(fall._up)) < .001, "Vertical contact " + name)
	check(not fall.advance(fall.duration - fall.elapsed - .00001), "Late settle " + name)
	var last: Vector3 = moving.transform * fall._torso()
	check(last.distance_to(end) < .0002, "No jump to ground " + name)
	check(fall.advance(.01) and fall.advance(.5), "Completion " + name)
	check(fall.get_child_count() == 2 and not is_instance_valid(moving), "Released joints " + name)
	check(fall._body.visible and fall._shade.visible and fall.transform == ground, "Final placement " + name)
	if air:
		check(fall._body.material_override.get_shader_parameter("support").w == 0., "Left support")
	var restored := preload("res://fauna/resting_body.gd").new()
	restored.setup(record)
	check(restored.dimensions == fall.dimensions, "Continue dimensions " + name)
	var x: Array = restored._body.mesh.surface_get_arrays(0)
	var y: Array = fall._body.mesh.surface_get_arrays(0)
	check(x[Mesh.ARRAY_VERTEX] == y[Mesh.ARRAY_VERTEX], "Continue pose " + name)
	restored.free()
	fall.free()
	completed += 1


func run() -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
	else:
		for k in H.IDS.size():
			trial(k, false)
			trial(k, true)
		check(completed == 2 * H.IDS.size(), "Incomplete age or species coverage")
		print("Checked %d live-to-rest transitions on inclined ground" % completed)
	if not failures:
		print("PASS animal fall, gravity, wings, contact, settling, release and restored shape")
	quit(0 if failures == 0 else 1)


func capture() -> void:
	if DisplayServer.get_name() == "headless":
		check(false, "Use a rendering display")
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
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	camera.near = .009
	camera.fov = 42.
	var at: Vector3 = world.surface_point(Vector3(-32.6, 0., .48))
	world.player.position = at
	await physics_frame
	await physics_frame
	for k in [H.HOG, H.HORNBILL, H.CHIMP, H.CROWNED]:
		var wing: bool = k in H.BIRDS
		var altitude := 1.68 if wing else 0.
		var a := actor(k, false, k == H.CROWNED)
		world.add_child(a)
		a.rotation.y = .12
		var glide := .83 if k == H.CROWNED else (0. if wing else .35)
		a.position = at + Vector3.UP * altitude + a.basis.z * glide
		if k == H.HORNBILL:
			a.rig.animate(6., 4., 0., .32, 0.)
			a.speed = 0.
		var record := snapshot(a)
		var fall := Fall.new()
		world.add_child(fall)
		var landing := func(extent: Vector3) -> Transform3D:
			var direction := Vector3.FORWARD.rotated(Vector3.UP, .12)
			var frame := Prints.ground_frame(world, at, direction, Vector2(extent.x, extent.z))
			return frame.orthonormalized()
		fall.begin(a, landing, record)
		check(fall.basis.z.dot(a.basis.z) > .85, "Match yaw")
		a.free()
		var width := fall.dimensions.z
		var aim := fall.position + Vector3.UP * (.5 * altitude + .68 * fall.dimensions.y)
		aim += fall.basis.z * glide * .45
		var distance := maxf(width * 1.48, 1.94 * altitude)
		if k in [H.CHIMP, H.CROWNED]:
			# Allow room for the upright stance or raised primary feathers.
			distance *= 1.16
			aim.y += .25 if wing else .13
		camera.position = aim + Vector3(.93 * fall._side, .39 if wing else .52, -.29) * distance
		camera.look_at(aim)
		print("Capturing ", H.IDS[k], " impact ", fall.impact, " duration ", fall.duration)
		for i in 25:
			if i:
				fall.advance(fall.duration / 24. + .000001)
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			var file := OUT + "%s-%02d.png" % [H.IDS[k], i]
			check(shot.save_png(file) == OK, "Frame " + file)
		fall.free()
