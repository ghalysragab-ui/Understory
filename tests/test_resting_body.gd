extends SceneTree
## godot --headless --path game --script ../tests/test_resting_body.gd
## For staged portraits omit --headless and add --resolution 1280x720 -- --capture
const Rest := preload("res://fauna/resting_body.gd")
const H := Rest.H
const Animal := Rest.Animal
const Value := preload("res://fauna/valuation.gd")
const OUT := "res://../build/haul/"
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		if failures < 10:
			push_error(label)
		failures += 1


func specimen(k: int, tier: int, young: bool) -> Rest:
	var id := 0xffffff00
	while Animal.Appearance.morph(id) != tier:
		id -= 1
	var a := Animal.new()
	a.kind = k
	a.life = Animal.Life.new(id, .12 if young else 1., 0.)
	a.size = a.life.scale_at(k)
	var record := Value.describe(a)
	a.free()
	record.young = young
	record.quality = k % 3
	var body := Rest.new()
	body.setup(record)
	check(is_equal_approx(body._body.scale.x, record.natural_scale * H.presentation_scale(k)), "Same size after fall")
	check(body.get_child_count() == 2, "Live rig " + record.name)
	var material: ShaderMaterial = body._body.material_override
	check(material.get_shader_parameter("colouring") == Animal.traits_for(id), "Individual")
	check(material.get_shader_parameter("morph") == Animal.Appearance.TINT[tier], "Morph")
	check(material.get_shader_parameter("markings").z == float(young), "Age")
	return body


func run():
	if "--capture" in OS.get_cmdline_user_args():
		await views()
	else:
		for k in H.IDS.size():
			var adult := Vector3.ZERO
			for young in [false, true]:
				var body := specimen(k, k % 4, young)
				var box: AABB = body._body.transform * body._body.mesh.get_aabb()
				check(box.size.is_equal_approx(body.dimensions), "Extents " + H.IDS[k])
				check(box.has_volume() and box.is_finite(), "Geometry " + H.IDS[k])
				check(absf(box.position.y) < .0001, "Ground " + H.IDS[k])
				var center := box.get_center()
				check(Vector2(center.x, center.z).length() < .0001, "Offset " + H.IDS[k])
				check(box.size.z >= box.size.x, "Orientation " + H.IDS[k])
				if not young:
					adult = box.size
				else:
					check(box.size.length() < adult.length(), "Youth scale " + H.IDS[k])
				var old := body.dimensions
				body.fit(Vector3.ONE * 100.)
				check(body.dimensions.is_equal_approx(old), "Unexpected enlargement")
				for limits in [Vector3(.72,.56,1.02), Vector3(.34,.49,1.), Vector3(.34,.42,.49)]:
					body.fit(limits)
					var fitted: AABB = body._body.transform * body._body.mesh.get_aabb()
					check(fitted.size.is_equal_approx(body.dimensions), "Fit " + H.IDS[k])
					check(fitted.size.min(limits).is_equal_approx(fitted.size), "Cart overflow")
					check(old.normalized().is_equal_approx(fitted.size.normalized()), "Distortion")
				body.free()
		print("Checked ", H.IDS.size() * 2, " static bodies and three cart limits")
	if not failures:
		print("PASS individual identity, pose bounds, grounding, age, fit")
	quit(1 if failures else 0)


func views():
	if DisplayServer.get_name() == "headless":
		check(false, "Use a display for captures")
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
	for k in [H.LEOPARD, H.HOG, H.HORNBILL, H.DUIKER, H.CHIMP, H.EPULU]:
		var body := specimen(k, 1 if k == H.HOG else 0, false)
		world.add_child(body)
		var span := body.dimensions.z
		var axis := Vector3.BACK
		var pose := preload("res://fauna/footprints.gd").ground_frame(
			world, at, axis, Vector2(body.dimensions.x, span)
		)
		body.transform = pose.orthonormalized()
		var aim := body.position + Vector3.UP * body.dimensions.y * .42
		var vantage := Vector3(.84, .95, -.24) if k == H.HOG else Vector3(-.94, .75, .224)
		camera.position = aim + vantage * span
		camera.look_at(aim)
		for i in 2:
			await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		check(shot.save_png(OUT + "rest-" + H.IDS[k] + ".png") == OK, "Portrait save")
		body.free()
