extends "test_trophies.gd"
## Use -- --capture on a display to render the five shelf miniatures.
const River := Y.River
const Family := preload("res://fauna/river_families.gd")
const Rest := preload("res://fauna/resting_body.gd")
const Cart := preload("res://forest/wheelbarrow.gd")


func run():
	check(River.BASE == H.IDS.size(), "Overlapping river and forest records")
	var items: Array = []
	var labels := {}
	for local in River.IDS.size():
		var adult := Vector3.ZERO
		for young in [false, true]:
			var family = Family.founder(local, 421 + local, false)
			family.progress = .24 if young else 1.
			var item := V.river_record(family, 0)
			check(V.valid(item), "River record " + item.name)
			var size := field_pose(item)
			mount(item)
			if young:
				check(size.length() < adult.length(), "Juvenile size " + item.name)
			else:
				adult = size
				items.append(item)
				collectibles(item, labels)
	load_cart(items)
	if "--capture" in OS.get_cmdline_user_args():
		await portraits(items)
	if not failures:
		print("PASS ten river body and shelf poses, cart weathering and %d collectible designs" % labels.size())
	quit(int(failures > 0))


func field_pose(item: Dictionary) -> Vector3:
	var body := Rest.new()
	body.setup(item)
	var box: AABB = body._body.transform * body._body.mesh.get_aabb()
	check(body.get_child_count() == 2 and body._body.mesh.get_surface_count() == 1, "Static field body")
	check(box.size.is_equal_approx(body.dimensions) and box.has_volume(), "Body extent " + item.name)
	check(absf(box.position.y) < .0001 and box.size.z >= box.size.x, "Seated pose " + item.name)
	check(body._body.material_override.get_shader_parameter("specimen") == true, "Static shader")
	if item.kind < River.BASE + River.HIPPO:
		var span: float = River.Schools.LENGTH[item.kind - River.BASE] * item.natural_scale
		check(absf(box.size.z / span - 1.) < .1, "Lost fish length " + item.name)
	var restored := Rest.new()
	restored.setup(bytes_to_var(var_to_bytes(item)))
	check(restored._body.mesh.get_faces() == body._body.mesh.get_faces(), "Rebuilt pose " + item.name)
	body.free()
	restored.free()
	return box.size


func mount(item: Dictionary):
	var display := Trophy.new()
	display.setup(item, null)
	var figure: MeshInstance3D = display.get_node("Specimen")
	var bounds := figure.transform * figure.mesh.get_aabb()
	check(AABB(Vector3(-.45, 0, -.35), Vector3(.9, 1., .7)).encloses(bounds), "Shelf fit " + item.name)
	check(figure.material_override.get_shader_parameter("display_lamp") == true, "Cabinet lamp")
	check(display.get_node("Inscription").text == item.name, "Plaque")
	display.free()


func collectibles(item: Dictionary, labels: Dictionary):
	var kind: int = item.kind
	check(Y.signature(kind) in Y.types(kind), "Signature " + item.name)
	var total := 0.
	for part in Y.types(kind):
		total += Y.share(kind, part)
		var name := Y.label(kind, part)
		check(not labels.has(name), "Duplicate item " + name)
		labels[name] = true
		var display := Trophy.new()
		display.setup(item.merged({"part": part}), null)
		check(display.get_node("Mark").text == name, "Display " + name)
		display.free()
	check(total >= 1.1 and total <= 1.6, "Combined value " + item.name)


func load_cart(items: Array):
	var cart := Cart.new()
	root.add_child(cart)
	cart.setup()
	for item in items:
		cart.load_records([item])
		var body = cart._load.get_child(0)
		var size: Vector3 = body.dimensions
		if item.kind >= River.BASE + River.HIPPO:
			check(size.z > 1.85 and body._on_rails, "Overhanging load " + item.name)
		else:
			check(size.min(Vector3(.72, .56, 1.02)).is_equal_approx(size), "Cart fit " + item.name)
		item.age_days = 3.
		cart.load_records([item])
		check(cart._load.get_child(0) == body, "Cart reloaded " + item.name)
		check(body._body.material_override.get_shader_parameter("weathering") == .5, "Aging " + item.name)
	cart.load_records(items.slice(1))
	check(cart._load.get_child_count() == 4, "Mixed cargo")
	cart.free()


func portraits(items: Array):
	if DisplayServer.get_name() == "headless":
		check(false, "A display is needed for cabinet captures")
		return
	var lens := Camera3D.new()
	root.add_child(lens)
	lens.position = Vector3(-.07, .56, -2.25)
	lens.look_at(Vector3(0., .4, 0.))
	lens.fov = 24.
	RenderingServer.global_shader_parameter_set("walker", lens.position)
	RenderingServer.global_shader_parameter_set("sky_tint", Vector3.ONE)
	var output := ProjectSettings.globalize_path("res://../build/river-art/")
	DirAccess.make_dir_recursive_absolute(output)
	for item in items:
		var display := Trophy.new()
		root.add_child(display)
		display.setup(item, null)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(output + item.name + ".png") == OK, "Portrait")
		display.free()
