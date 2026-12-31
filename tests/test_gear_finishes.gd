extends SceneTree
## Run with -- --capture for a native review of all 48 painted variations.
const Art := preload("res://gear_art.gd")
const Finishes := preload("res://gear_finishes.gd")
const STYLES := [1, 2, 3, 4, 10, 11]
const OUT := "res://../build/paths/finishes"
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var count := Finishes.NAMES.size()
	check(Finishes.NAMES.slice(0, 3) == ["Timber", "Jade", "Amber"], "Original names")
	check(Finishes.LEVELS == [1, 1, 1, 3, 8, 16, 28, 45], "Finish milestones")
	check(count == 8 and count == Finishes.MOTIFS.size(), "Complete finish catalogue")
	var view := Camera3D.new()
	root.add_child(view)
	var art := Art.new()
	root.add_child(art)
	art.setup({"player": {"camera": view}})
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		RenderingServer.set_default_clear_color(Color("172238"))
		RenderingServer.global_shader_parameter_set("sky_tint", Vector3(.96, .93, 1.0))
		RenderingServer.global_shader_parameter_set("daylight", .87)
		RenderingServer.global_shader_parameter_set("solar", Vector3(.43, .8, -.4))
		await process_frame
	for index in STYLES:
		var outline := 0
		var colors := {}
		var frames := {}
		var primary: ArrayMesh
		for finish in count:
			var label := "%02d-%d" % [index, finish]
			var palette := Finishes.colors(finish)
			check(palette.size() == 3 and palette[0] != palette[1]
				and palette[1] != palette[2] and palette[0] != palette[2], label + " swatches")
			art.show_gear(index, finish)
			check(art._material.get_shader_parameter("finish_id") == finish, label + " motif")
			var mesh: ArrayMesh = art._piece.mesh
			var arrays := mesh.surface_get_arrays(0)
			var shape := hash([arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_TEX_UV]])
			if finish == 0:
				outline = shape
				primary = mesh
			check(shape == outline and mesh.get_surface_count() == 1, label + " silhouette")
			colors[hash(arrays[Mesh.ARRAY_COLOR])] = true
			if capture:
				art.set_process(false)
				art._phase = 0.
				art._process(.5)
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				var image := frame.get_region(Rect2i(frame.get_width() / 2, frame.get_height() / 3,
					frame.get_width() / 2, 2 * frame.get_height() / 3))
				frames[hash(image.get_data())] = true
				check(image.save_png(OUT.path_join(label + ".png")) == OK, label + " capture")
		check(colors.size() == count, "Distinct paints on style %d" % index)
		if capture:
			check(frames.size() == count, "Distinct painted frames on style %d" % index)
		art.show_gear(index, 0)
		check(art._piece.mesh == primary and art._material.get_shader_parameter("finish_id") == 0,
			"Cached original illustration")
	if not failed:
		print("PASS %d finish palettes, %d unchanged styles, %d looks" % [count, STYLES.size(), count * STYLES.size()])
	quit(int(failed))
