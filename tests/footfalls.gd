extends SceneTree
## Capture a reproducible walk through Mbau Hall and the ferns near the landing.
## godot --path game --write-movie ../build/steps.avi --fixed-fps 30 --script ../tests/footfalls.gd
const OUT := "res://../build/shots/"


func _initialize():
	run.call_deferred()


func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	var player = forest.player
	forest.weather.enable_sound()
	for opening in 96:
		await RenderingServer.frame_post_draw
		if opening == 5 or opening == 85:
			root.get_texture().get_image().save_png(OUT + "Opening-%02d.png" % opening)
	player.position = forest.floor_point(-30, 6) + Vector3.UP * 0.02
	player.rotation.y = atan2(2.0, 6.0)
	var leaves := {}
	var brush := {}
	var peak := 0
	for frame in 300:
		match frame:
			38, 150:
				player.keys[KEY_W] = true
			121, 276:
				player.keys.clear()
			142:
				player.recover()
				player.position = forest.floor_point(-1.8, 25) + Vector3.UP * 0.02
				player.rotation.y = -0.2
		if frame < 142:
			player.camera.rotation.x = lerpf(-1.52, -1.41, smoothstep(38, 61, frame))
		else:
			player.camera.rotation.x = lerpf(-1.15, -1.37, smoothstep(182, 229, frame))
		await RenderingServer.frame_post_draw
		if frame in [33, 48, 61, 184, 213, 242, 265]:
			root.get_texture().get_image().save_png(OUT + "Contact-%03d.png" % frame)
		for leaf in forest.litter._airborne:
			leaves[leaf.id] = true
		for id in forest.flora._bends:
			brush[id] = true
		peak = maxi(peak, forest.litter._airborne.size())
	player.position = forest.floor_point(3.7, -22.5) + Vector3.UP * 0.02
	player.rotation.y = -PI * 0.5
	player.camera.rotation.x = -0.67
	forest.weather.local_shower()
	for wade in 160:
		if wade == 7:
			player.keys[KEY_W] = true
		if wade == 105:
			player.keys.clear()
		player.camera.rotation.x = (
			-0.67 - 0.56 * smoothstep(9.0, 49.0, wade) + 1.03 * smoothstep(80.0, 138.0, wade)
		)
		await RenderingServer.frame_post_draw
		if wade in [32, 74, 146]:
			root.get_texture().get_image().save_png(OUT + "Water-%03d.png" % wade)
	print("Loose leaves ", leaves.size(), ", peak ", peak, ", rooted plants ", brush.size())
	forest.weather._ambience._playing = false
	for node in forest.weather._ambience.get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
			node.stop()
	for frame in 4:
		await RenderingServer.frame_post_draw
	quit(0 if peak > 0 and forest.litter._airborne.is_empty() and not brush.is_empty() else 1)
