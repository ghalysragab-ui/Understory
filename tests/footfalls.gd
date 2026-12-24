extends SceneTree
## Capture a short, reproducible walk through Mbau Hall with Godot's movie writer.
## godot --path game --resolution 960x540 --write-movie ../build/steps.avi \
##   --fixed-fps 30 --script ../tests/footfalls.gd


func _initialize():
	run.call_deferred()


func run():
	var forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	var player = forest.player
	player.position = forest.floor_point(-30.0, 6.0) + Vector3.UP * 0.02
	player.rotation.y = atan2(2.0, 6.0)
	player.camera.rotation.x = -0.88
	forest.weather.enable_sound()
	var moved := 0
	for frame in 144:
		if frame == 12:
			player.keys[KEY_W] = true
		if frame == 122:
			player.keys.clear()
		await RenderingServer.frame_post_draw
		moved = maxi(moved, forest.litter._airborne.size())
	print("Peak airborne leaves ", moved)
	# Give the movie writer time to retire the four looping streams.
	for node in forest.weather._ambience.get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
			node.stop()
	for frame in 4:
		await RenderingServer.frame_post_draw
	quit(0 if moved > 0 and forest.litter._airborne.is_empty() else 1)
