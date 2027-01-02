extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_wheelbarrow.gd
## For a visual check use a display, --resolution 1280x720 and -- --capture.
const Barrow := preload("res://forest/wheelbarrow.gd")
const H := Barrow.Resting.H
const OUT := "res://../build/haul/"
const PARKED := preload("res://trade.gd").CART_HOME
var failures := 0
var cart := Barrow.new()
var samples := []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	for kind in [H.BONGO, H.HOG, H.HORNBILL, H.GENET, H.OKAPI]:
		samples.append({"kind": kind, "id": H.IDS[kind] + "/1840", "young": false,
			"grams": H.MASS_MG[kind] * .001})
	root.add_child(cart)
	cart.setup()
	var wheel: MeshInstance3D = cart.get_node("Wheel")
	var frame: Node3D = cart.get_node("Frame")
	var body: MeshInstance3D = frame.get_node("Timber")
	var cargo: Node3D = frame.get_node("Cargo")
	var footprint := body.global_transform * body.mesh.get_aabb()
	check(footprint.size.x <= .92 and footprint.end.z <= 1.15, "Cart footprint")
	check(absf(footprint.position.y) < .001, "Resting on both feet")
	check(absf((wheel.transform * wheel.mesh.get_aabb()).position.y) < .001, "Grounded wheel")
	check(cargo.get_child_count() == 0, "Empty tray")
	check(cart.grip(-1.).distance_to(Vector3(-.29, .727, .984)) < .002, "Left grip at rest")
	cart.roll(.73 * Barrow.RADIUS, true)
	check(is_equal_approx(wheel.rotation.x, -.73), "Forward roll in metres")
	check(frame.rotation.x < 0 and frame.rotation.x > -Barrow.LIFT, "Gradual handle lift")
	cart.roll(-.73 * Barrow.RADIUS, true)
	check(is_zero_approx(wheel.rotation.x), "Reverse wheel")
	for i in 30:
		cart.roll(0., true)
	check(is_equal_approx(frame.rotation.x, -Barrow.LIFT), "Lifted position")
	check(cart.grip(1.).distance_to(Vector3(.29, .928, .915)) < .002, "Right grip lifted")
	# The frame's axis-aligned box includes empty space below the fork.
	var clearance := INF
	for vertex in body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		clearance = minf(clearance, body.to_global(vertex).y)
	check(clearance > .095, "Lifted feet")
	check(wheel.position == Barrow.AXLE, "Fixed wheel axle")
	for count in range(1, 6):
		var records := samples.slice(0, count)
		cart.load_records(records)
		check(cargo.get_child_count() == mini(count, 4), "Bounded load")
		var first := cargo.get_child(0)
		var used: Array[AABB] = []
		for item in cargo.get_children():
			var dim: Vector3 = item.dimensions
			var bounds := AABB(item.position - dim * Vector3(.5, 0, .5), dim)
			check(dim.x > 0 and dim.y > 0 and dim.z > 0, "Nonempty model")
			if item._on_rails:
				check(dim.z > .91, "Large rider spans the side rails")
				check(item.position.y > 0. and item.position.y + item._above < .99, "Below the push view")
				# Check packed bearing surfaces. Paws and tails extend past them.
				bounds = AABB(Vector3(-.41, item.position.y, item.position.z-item._deck_width*.5),
					Vector3(.82, item._above, item._deck_width))
			else:
				var contact: AABB = (item.transform * item._body.transform) * item._body.mesh.get_aabb()
				check(absf(contact.position.y - cart._insert.position.y + cargo.position.y) < .001 and contact.end.y <= .69, "Small loads on reed mat")
				check(contact.position.x >= -.37 and contact.end.x <= .37, "Within side rails")
				check(contact.position.z >= -.52 and contact.end.z <= .52, "Within front and back")
				bounds = contact
			for existing in used:
				check(not bounds.intersects(existing), "Separate loads")
			used.append(bounds)
		cart.load_records(records.duplicate(true))
		check(cargo.get_child(0) == first, "Reuse identical load")
	for i in 30:
		cart.roll(0., false)
	check(is_zero_approx(frame.rotation.x), "Handles lowered")
	cart.load_records([])
	check(cargo.get_child_count() == 0, "Unload")
	var starter := body.mesh
	cart.set_tier(2)
	var heavy := body.mesh
	check(heavy.get_aabb().end.y > starter.get_aabb().end.y, "Reinforced rails above the original rim")
	check(heavy.get_surface_count() == 1, "Reinforcement shares the frame draw")
	cart.set_tier(2)
	check(body.mesh == heavy, "Reuse reinforced frame")
	cart.load_records(samples.slice(0, 1))
	var rider := cargo.get_child(0)
	var original_width := wheel.mesh.get_aabb().size.x
	for level in range(3, 6):
		var old := body.mesh
		cart.set_tier(level)
		var current := body.mesh
		check(current.get_surface_count() == 1 and wheel.mesh.get_surface_count() == 1, "Shared draws")
		check(current.surface_get_array_len(0) > old.surface_get_array_len(0), "Distinct tiers")
		footprint = body.global_transform * current.get_aabb()
		check(footprint.size.x <= .94 and footprint.end.z <= 1.15, "Keep route clearance")
		check((wheel.mesh.get_aabb().size.x > original_width) == (level >= 4), "Twin wheels")
		check(absf((wheel.transform * wheel.mesh.get_aabb()).position.y) < .001, "Level wheels")
		check(cart.grip(-1.).distance_to(Vector3(-.29, .727, .984)) < .002, "Same grip")
		check(cargo.get_child(0) == rider, "No cargo replacement on upgrade")
		cart.set_tier(level)
		check(body.mesh == current, "Reuse tier %d" % level)
	for level in [6, 7]:
		cart.set_tier(level)
		check(cart._rear.mesh == wheel.mesh, "Shared axle geometry")
		check(cart._load.get_child(0) == rider, "Same cargo after motor upgrade")
		check(cart._load.global_position.z > 1., "Cargo behind seat")
		check(cart._saddle.visible and cart._saddle.global_position.is_equal_approx(cargo.global_position), "Cargo supports follow the deck")
		check(absf((wheel.transform * wheel.mesh.get_aabb()).position.y) < .001, "Front tires touch ground")
		check(absf((cart._rear.transform * wheel.mesh.get_aabb()).position.y) < .001, "Rear tires touch ground")
		check(body.mesh.get_aabb().size.z > 2.8, "Vehicle chassis")
		cart.roll(.1, true)
		check(wheel.rotation.x == cart._rear.rotation.x and is_zero_approx(frame.rotation.x), "Both axles spin with no handle tilt")
		cart.steer(.5, 1.)
		check(cart.grip(1.).y > cart.grip(-1.).y, "Wheel and grips turn together")
	cart.load_records([])
	check(not cart._saddle.visible, "Clear the rack for freight")
	cart.set_tier(1)
	check(body.mesh.get_aabb() == starter.get_aabb(), "Starter frame restored")
	if "--capture" in OS.get_cmdline_user_args():
		await render()
	if not failures:
		print("PASS wheel direction, axle lift, parking, empty through four loads, clearance and reuse")
	quit(1 if failures else 0)


func render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	for part in [preload("res://forest/trading_desk.gd"), preload("res://forest/lodge.gd")]:
		var prop = part.new()
		world.add_child(prop)
		prop.setup(world)
	world.minimap.hide()
	world.player.set_physics_process(false)
	world.player.body.hide()
	world.clock.cycling = false
	world.clock.hour = 18.25
	cart.position = PARKED
	var lens := Camera3D.new()
	world.add_child(lens)
	lens.current = true
	lens.near = .04
	lens.fov = 46.
	await view(lens, "empty", Vector3(.61, 1.81, 31.29))
	cart.set_tier(2)
	await view(lens, "reinforced", Vector3(.61, 1.81, 31.29))
	for level in range(3, 6):
		cart.set_tier(level)
		await view(lens, "tier-%d" % level, Vector3(.61, 1.81, 31.29))
	await view(lens, "wheel", Vector3(-.25, 1., 31.33), -.37)
	cart.load_records(samples.slice(0,1))
	await view(lens, "one", Vector3(.51, 1.97, 33.90))
	cart.load_records(samples.slice(0,2))
	await view(lens, "two", Vector3(.62, 2.50, 32.80))
	cart.load_records(samples.slice(0,4))
	await view(lens, "four", Vector3(-.41, 2.46, 33.59))
	for i in 30:
		cart.roll(.023, true)
	lens.fov = 67.
	await view(lens, "pushed", PARKED + Vector3(0, 1.65, 1.33))
	lens.position = Vector3(0., 2.2, 31.)
	lens.rotation = Vector3(deg_to_rad(-7.5), 0, 0)
	await capture("arrival")


func view(lens: Camera3D, label: String, at: Vector3, offset := .03) -> void:
	lens.position = at
	lens.look_at(PARKED + Vector3(0., .50, offset))
	await capture(label)


func capture(label: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	check(result.save_png(OUT + "barrow-" + label + ".png") == OK, "Save " + label)
	print("Rendered ", label)
