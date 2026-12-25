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
	var poses := "outer-poses.txt" if "--expansion" in OS.get_cmdline_user_args() else "poses.txt"
	if "--frontier" in OS.get_cmdline_user_args():
		poses = "frontier-poses.txt"
	log_file = FileAccess.open(OUT + poses, FileAccess.WRITE)
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	player = forest.player
	player.set_physics_process(false)
	preset(3)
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
	if "--frontier" in OS.get_cmdline_user_args():
		forest.minimap.hide()
		await frontier_views()
		log_file.close()
		quit()
		return
	if "--expansion" in OS.get_cmdline_user_args():
		await expanded_views()
		log_file.close()
		quit()
		return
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
	player.body.reset()
	forest.stream_ground(player.position)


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


func expanded_views():
	await capture("Landing-1815")
	preset(2)
	view(-20.3, 11.6, -24, 14, -0.27)
	await capture("Fork")
	view(-22.7, 13.5, -24.4, 15.2, -0.39)
	await capture("Ginger")
	preset(1)
	view(-78.8, 32.0, -84, 23, -0.15)
	await capture("Wetland")
	view(-94, 24.9, -85, 22, -0.10)
	await capture("Raphia")
	preset(2)
	view(2.9, -86, 14.49, -86, -0.04)
	await capture("Cascade")
	preset(3)
	view(2.6, -83.4, 14.49, -86, -0.06)
	await capture("Cascade-sunset")
	view(85, 7, 57, -1, -0.17)
	await capture("Ridge")
	forest._command(KEY_Q)
	await capture("Ridge-Low")
	forest._command(KEY_Q)
	preset(2)
	view(63, 68, 56, 78, -0.12)
	await capture("Pioneers")
	view(-29, 9, -32, 0, -0.83)
	await capture("Mbau-floor")


func frontier_views():
	preset(1)
	view(-147, -32, -158, -41, -0.12)
	await capture("Clearing")
	preset(3)
	view(-137, -149, -124, -164, -0.10)
	await capture("Granite")
	preset(2)
	view(-68, -169.5, -58, -171, -0.08)
	await capture("Thicket")
	view(165, -44, 168, -33, 0.0)
	await capture("Ravine")
	preset(1)
	view(87, 153, 83, 159, -0.16)
	await capture("Fen")
