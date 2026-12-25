extends SceneTree
## Render actual terrain, with the same camera, vegetation, sky and water as play.
const OUT := "res://../build/shots/"


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	var player = world.player
	player.set_physics_process(false)
	player.body.hide()
	world.wildlife.set_physics_process(false)
	world.minimap.hide()
	world.clock.set_hour(11.2)
	world.weather.select_preset(5)
	var camera = player.camera
	for shot in [
		["Petals", -31.6, 63., -31.1, 61., 1.23],
		["Berries", -9., 6., -11.5, 5., 1.25],
		["Pool", -35., 41.6, -36., 55., 1.68],
		["Grass", 29., -12., 45., -20., 1.68],
		["Fruit", -54., 45., -45., 54., 1.36],
		["Palm", -287., -74., -274., -85., 1.68],
		["Marsh", -40., 44.9, -36., 55., 0.82],
		["Fig", -338., -125., -364., -116., 1.68],
		["Glade", -311., 185., -325., 199., 1.68],
		["Ridge", 405., 681., 432., 654., 1.68],
	]:
		player.position = world.floor_point(shot[1], shot[2])
		world.stream_ground(player.position)
		camera.position = Vector3(0, shot[5], 0)
		camera.look_at(Vector3(shot[3], player.position.y + 0.67, shot[4]))
		for i in 3:
			await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png(OUT + shot[0] + ".png")
		assert(err == OK)
		print(
			"Captured ",
			shot[0],
			" ",
			player.position,
			" biome ",
			world.country.biome(Vector2(shot[1], shot[2]), 9.)
		)
	quit()
