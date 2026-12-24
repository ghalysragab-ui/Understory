extends SceneTree
## Use a rendering display. Writes unmodified viewport captures and a pose log.
const OUT := "res://../build/shots/"
var forest
var player
var log_file: FileAccess


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	log_file = FileAccess.open(OUT + "poses.txt", FileAccess.WRITE)
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	player = forest.player
	player.set_physics_process(false)
	log_file.store_line(
		(
			"%s • %s • %s • seed %s • vertical FOV %s"
			% [
				Engine.get_version_info().string,
				RenderingServer.get_video_adapter_name(),
				root.size,
				forest.SEED,
				player.camera.fov
			]
		)
	)
	await capture("Landing-1815")
	if "--short" not in OS.get_cmdline_user_args():
		forest._command(KEY_Q)
		await capture("Landing-1815-Low")
		forest._command(KEY_Q)
		for key in [1, 2, 4]:
			preset(key)
			await capture("Landing-" + {1: "0615", 2: "1230", 4: "2200"}[key])
	preset(1)
	view(-2.32, 21.5, 0, 31)
	await capture("Looking-back")
	view(-30, 6, -32, 0)
	await capture("Mbau")
	view(-31, -11, -24, -22)
	await capture("Mixed")
	preset(3)
	view(-14.0, -32.1, -15.0, -26.5, 0.16)
	await capture("Gap")
	preset(2)
	view(0, -23.4, 8, -21, -0.20)
	await capture("Ford")
	if "--short" not in OS.get_cmdline_user_args():
		forest.weather.select_preset(8)
		forest.weather._process(7)
		# Fill the same raycast rain field as a sustained shower.
		for i in 82:
			await physics_frame
		await capture("Ford-shower")
		forest.weather.select_preset(0)
		forest.weather._process(6)
		await capture("Ford-mist")
		forest.weather.select_preset(5)
		forest.weather._process(8)
		preset(3)
		view(12.3, 35.45, -1, 31)
		await capture("Return")
	log_file.close()
	quit()


func preset(k: int):
	forest.clock.select_preset(k)
	forest.clock.advance(3.0)


func view(x: float, z: float, tx: float, tz: float, pitch := -0.115):
	player.position = forest.floor_point(x, z)
	player.rotation.y = atan2(x - tx, z - tz)
	player.camera.rotation.x = pitch


func capture(label: String):
	for j in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(OUT + label + ".png")
	if error != OK:
		push_error("Could not save capture " + label)
		quit(1)
	var info := (
		"%s  camera %s  hour %.2f  weather %d  wet %.2f  high %s"
		% [
			label,
			player.camera.global_transform,
			forest.clock.hour,
			forest.weather.preset,
			forest.weather.wetness,
			forest.palette.high
		]
	)
	print(info)
	log_file.store_line(info)
	log_file.flush()
