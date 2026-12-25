extends SceneTree
## Pose the 42 mammal rigs in isolation so even the smallest shrew fills its cell.
## godot --path game --resolution 576x360 --fixed-fps 30 --script ../tests/capture_mammals.gd
const Mammals := preload("res://fauna/mammals_new.gd")
const OUT := "res://../build/shots/"
var lens := Camera3D.new()
var deck := MeshInstance3D.new()
var sky := Environment.new()
var poses := Mammals.Sizes.DIM.keys()


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.add_child(lens)
	lens.current = true
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.near = .001
	lens.far = 15.
	lens.environment = sky
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("246778")
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("235768")
	plane.material = clay
	deck.mesh = plane
	root.add_child(deck)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-.92, 1.02, 0.)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 7.
	key.light_energy = .836
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-.4, -2., 0.)
	fill.light_energy = .35
	fill.light_color = Color("d6f5ff")
	root.add_child(fill)
	RenderingServer.global_shader_parameter_set("solar", Vector3(.58, .73, .31))
	RenderingServer.global_shader_parameter_set("visibility", .04)
	await sheet("woodland", 2, poses.slice(0, 4))
	await sheet("monkeys", 3, poses.slice(4, 13))
	await sheet("bats", 4, poses.slice(13, 17) + poses.slice(13, 17))
	await sheet("small", 5, poses.slice(17))
	quit()


func sheet(study: String, columns: int, kinds: Array):
	var page: Image
	var at := 0
	for id: String in kinds:
		var animal := Mammals.create(id)

		root.add_child(animal)
		animal.prepare(id)
		animal.appetite = 0.
		if id == "anomalurus_derbianus":
			animal.jump_phase = .524
		var hanging := study == "bats"
		var flight := hanging and at >= 4
		animal.rotation.y = (
			-2.44 if study == "monkeys" else -2.99 if flight else -1.239 if hanging else -2.136
		)
		animal.animate(
			3.041,
			3.084,
			1. if flight else 0.,
			.52 if study == "monkeys" else .308,
			1. if flight else 0.
		)
		deck.visible = not hanging
		lens.rotation.x = -1.013 if flight or id == "anomalurus_derbianus" else -.152
		var bounds := AABB()
		for n in animal.find_children("*", "MeshInstance3D", true, false):
			if not n.is_visible_in_tree():
				continue
			var local: Transform3D = (
				Transform3D(lens.basis.transposed(), Vector3.ZERO) * n.global_transform
			)
			for v in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				bounds = bounds.expand(local * v)
		var ratio := root.size.x / float(root.size.y)
		lens.size = 1.125 * maxf(bounds.size.y, bounds.size.x / ratio)
		lens.position = lens.basis * (bounds.get_center() + Vector3.BACK * 2.47)
		RenderingServer.global_shader_parameter_set("walker", lens.position)
		sky.background_color = Color("246778") if not flight else Color("478591")
		await RenderingServer.frame_post_draw
		var photo := root.get_texture().get_image()
		var size := photo.get_size()
		if not page:
			page = Image.create(
				size.x * columns,
				size.y * ceili(kinds.size() / float(columns)),
				false,
				photo.get_format()
			)
		page.blit_rect(
			photo, Rect2i(Vector2i.ZERO, size), Vector2i(at % columns, at / columns) * size
		)
		animal.free()
		at += 1
	var path := OUT + "mammals-" + study + ".jpg"
	if page.save_jpg(path, .97) != OK:
		quit(1)
		return
	print("Saved ", path)
