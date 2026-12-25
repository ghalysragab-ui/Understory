extends SceneTree
## Native viewport captures at the landing with real movement and lighting.
## godot --path game --audio-driver Dummy --fixed-fps 60 --script ../tests/capture_hunter.gd
const OUT := "res://../build/shots/"


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	var player = forest.player
	forest.clock.set_hour(12.5)
	player.camera.rotation.x = -1.52
	# Advance each movement at the normal physics rate between captures.
	player.set_physics_process(false)
	await physics_frame
	for frame in 66:
		if frame == 10:
			player.keys = {KEY_W: true}
		if frame == 29:
			player.keys[KEY_SHIFT] = true
		if frame == 45:
			player.keys = {KEY_C: true, KEY_W: true}
		player._physics_process(1. / 60.)
		match frame:
			9:
				await save_view("Hunter")
			26:
				await save_view("Hunter-walk")
			38:
				await save_view("Hunter-run")
			65:
				await save_view("Hunter-crouch")
	quit()


func save_view(label_text: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(OUT + label_text + ".png")
	assert(err == OK)
	print("Captured ", label_text)
