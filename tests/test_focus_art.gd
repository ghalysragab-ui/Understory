extends SceneTree
## Run with -- --capture on desktop to render the HUD at the landing.
const Focus := preload("res://ui/focus_art.gd")
const Gear := preload("res://gear_art.gd")
var failed := false
var canvas := Control.new()
var art := Gear.new()
var selected := 1
var state := Vector4(0., -1., 0., -1.)
var draws := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func draw() -> void:
	Focus.paint(canvas, canvas.size * .5, selected, state.x, state.y, state.z, state.w)
	draws += 1


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	if capture:
		var forest = load("res://walk.tscn").instantiate()
		forest.wildlife.population_seed = 61283
		root.add_child(forest)
		forest.add_child(art)
		art.setup(forest)
		await process_frame
		await process_frame
	else:
		var camera := Camera3D.new()
		root.add_child(camera)
		root.add_child(art)
		art.setup({"player": {"camera": camera}})
	root.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(draw)
	art.set_process(false)
	var cases := [
		Vector4(0., -1., 0., -1.), Vector4(.5, 0., 0., 0.), Vector4(1., .65, 0., .76),
		Vector4(1., 1., 0., 1.), Vector4(1., -1., .4, -1.)
	]
	for i in Gear.Trade.GEAR:
		selected = i
		art.show_gear(i, 0)
		art.set_process(false)
		check(art._lift > 0., "Ease in on equip")
		art._process(.36)
		check(art._lift == 0., "Lift settles")
		check(art._focus == 0. and art._energy == 0., "Reset on change")
		for j in cases.size():
			state = cases[j]
			art.set_focus(state.x, state.y)
			art._process(0.)
			var drift: Vector2 = art._material.get_shader_parameter("drift")
			check(drift.is_finite(), "Finite cosmetic displacement")
			if j == 0:
				check(art._energy == 0. and drift.length() < 4., "Resting position")
			if j == 2:
				check(art._focus == 1. and drift.x > 0., "Clear space in focus mode")
				if i in Gear.Trade.ZOOM_OPTIONS:
					check(drift.y > 240., "No foreground artwork in lens %d" % i)
			if j == 3:
				check(art._energy == 1., "Charge animation complete")
			if capture and j != 2 and not (i == 1 and j in [0, 3, 4]):
				continue
			canvas.queue_redraw()
			await process_frame
			if capture:
				await RenderingServer.frame_post_draw
				var dir := ProjectSettings.globalize_path("res://../build/haul")
				DirAccess.make_dir_recursive_absolute(dir)
				var file := dir.path_join("focus-%d-%d.png" % [i, j])
				check(root.get_texture().get_image().save_png(file) == OK, "Capture")
	check(draws >= (7 if capture else 19), "Emblems drawn")
	check(Focus._shade and Focus._shade.gradient.get_color(0).a == 0., "Clear centre")
	if not failed:
		print("PASS all gear emblems, zoom blend, energy, cooldown and contact states")
	quit(1 if failed else 0)
