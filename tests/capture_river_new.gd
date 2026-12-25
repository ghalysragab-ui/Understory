extends SceneTree
## Native studio portraits using the forest coat shader and individual
## framing. Pass -- --young or -- --motion for the other contact sheets.
const River := preload("res://fauna/river_new.gd")
const OUTPUT := "res://../build/shots/"
var lens := Camera3D.new()
var mode := "adult"


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.near = .001
	lens.far = 30.
	lens.current = true
	RenderingServer.global_shader_parameter_set("daylight", 1.)
	RenderingServer.global_shader_parameter_set("sky_tint", Vector3.ONE)
	RenderingServer.global_shader_parameter_set("solar", Vector3(.41, .79, -.37))
	RenderingServer.set_default_clear_color(Color("bdcaba"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if "--young" in OS.get_cmdline_user_args():
		mode = "young"
	if "--motion" in OS.get_cmdline_user_args():
		mode = "motion"
	var sheet: Image
	var index := 0
	for r in River.RIGS:
		for id in r.SPEC:
			var actor = River.create(id)
			root.add_child(actor)
			actor.juvenile = mode == "young"
			actor.appetite = 0.
			actor.prepare(id)
			if mode == "motion":
				actor.jump_phase = .34 if r == River.FROGS else -1.
			actor.animate(
				2.2,
				1.4,
				1. if mode == "motion" else 0.,
				.6 if mode == "motion" else .3,
				1. if mode == "motion" and r == River.BIRDS else 0.
			)
			var high: bool = r in [River.SNAKES, River.FROGS, River.CRAWLERS]
			var view := (
				Vector3(
					.22 if mode == "motion" and r == River.BIRDS else .87,
					.82 if high else .17,
					-.46 if mode != "motion" else -.97
				)
				. normalized()
			)
			lens.position = view * 4.
			lens.look_at(Vector3.ZERO)
			var axes := lens.basis
			var bounds := AABB()
			for p in actor.find_children("*", "MeshInstance3D", true, false):
				if p.is_visible_in_tree() and p.mesh:
					var tf: Transform3D = (
						Transform3D(axes.inverse(), Vector3.ZERO) * p.global_transform
					)
					for vertex in p.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						bounds = bounds.expand(tf * vertex)
			lens.size = maxf(bounds.size.y, bounds.size.x * float(root.size.y) / root.size.x) * 1.14
			lens.position = axes * bounds.get_center() + view * 4.
			RenderingServer.global_shader_parameter_set("walker", lens.position)
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var size := frame.get_size()
			if not sheet:
				sheet = Image.create_empty(
					size.x * 5 + 16, size.y * 8 + 28, false, frame.get_format()
				)
				sheet.fill(Color("102936"))
			sheet.blit_rect(
				frame,
				Rect2i(Vector2i.ZERO, size),
				Vector2i(index % 5, index / 5) * (size + Vector2i(4, 4))
			)
			index += 1
			actor.free()
	var result := sheet.save_png(OUTPUT + "river_new_" + mode + ".png")
	quit(0 if result == OK else 1)
