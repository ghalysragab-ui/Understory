extends SceneTree
## Add -- --capture on desktop for the landing contact sheet.
const Art := preload("res://gear_art.gd")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var world = load("res://walk.tscn").instantiate() if capture else Node3D.new()
	root.add_child(world)
	var art := Art.new()
	world.add_child(art)
	if capture:
		art.setup(world)
		await process_frame
		await process_frame
	else:
		var view := Camera3D.new()
		world.add_child(view)
		view.position = Vector3(-2800, 2, 1100)
		art.setup({"player": {"camera": view}})
	check(not art.visible and not art.is_processing(), "Empty hand is idle")
	var shapes := {}
	for index in [1, 2, 3, 4, 10, 11]:
		var pigments := {}
		for finish in 3:
			art.show_gear(index, finish)
			var mesh: ArrayMesh = art._piece.mesh
			check(art.visible and art.is_processing(), "Visible while equipped")
			check(mesh.get_surface_count() == 1, "One surface per illustration")
			var arrays := mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var outline := hash(points)
			if finish:
				check(shapes.get(outline) == index, "Finishes preserve the silhouette")
			else:
				check(not shapes.has(outline), "Distinct silhouettes")
				shapes[outline] = index
			pigments[hash(arrays[Mesh.ARRAY_COLOR])] = true
			var bounds := mesh.get_aabb()
			check(bounds.position.x > 80 and bounds.end.z < 70., "Clear centre and near plane")
			check(bounds.position.y > -90, "Clear of minimap")
			if capture and (finish == 0 or OS.get_cmdline_user_args().has("--all")):
				art._process(.5)
				await shot("gear-%d-%d" % [index, finish])
		check(pigments.size() == 3, "All three colour palettes applied")
		art.pulse()
		art._process(.1)
		check(art._pulse > 0., "Brief feedback")
		art._process(.2)
		check(art._pulse == 0., "Pulse settles")
		var previous := art._piece.mesh
		art.show_gear(0, 0)
		art.show_gear(index, 2)
		check(art._piece.mesh == previous, "Reusing art after unequipping")
	if capture:
		world.player.camera.rotation.x = -1.52
		art.show_gear(1, 1)
		await process_frame
		await shot("gear-down")
	art.show_gear(0, 0)
	check(not art.visible and not art.is_processing(), "Idle after unequipping")
	if not failed:
		print("PASS Six distinct silhouettes, eighteen looks, centre clearance and reuse")
	quit(1 if failed else 0)


func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/field")
	DirAccess.make_dir_recursive_absolute(dir)
	var error := root.get_texture().get_image().save_png(dir.path_join(label + ".png"))
	check(error == OK, "Write " + label)
