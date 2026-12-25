extends SceneTree
## Same standing eye at the deep bend and ford, then a view across the water.
## Run with --fixed-fps 30 on a display. Pass a suffix after -- for comparisons.
var forest
var player
var label := "depth"


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	if OS.get_cmdline_user_args().size():
		label = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	player = forest.player
	player.set_physics_process(false)
	forest.wildlife.set_physics_process(false)
	forest.minimap.hide()
	forest.clock.select_preset(2)
	forest.clock.advance(3)
	forest.weather.select_preset(5)
	await view("deep", forest.river_x(18), 18, 0.0, -1.32)
	await view("bend", forest.river_x(18) - 2.7, 18, -0.91, -0.62)
	await view("ford", 5.85, -22.4, -2.92, -1.02)
	forest.clock.select_preset(3)
	forest.clock.advance(3)
	await view("evening", forest.river_x(18), 18, 0.0, -1.32)
	await view("river", 4, 25, -0.219, -0.30)
	quit()


func view(pose: String, x: float, z: float, yaw: float, pitch: float):
	player.position = forest.floor_point(x, z)
	player.rotation.y = yaw
	player.camera.rotation.x = pitch
	player.body.reset()
	forest.stream_ground(player.position)
	for i in 4:
		await RenderingServer.frame_post_draw
	var path := "res://../build/shots/%s-%s.png" % [label, pose]
	print(path, " ", player.camera.global_transform, " depth ", -player.position.y)
	if root.get_texture().get_image().save_png(path) != OK:
		quit(1)
