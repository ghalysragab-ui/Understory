extends "capture_animals.gd"
## Portraits of the ten additional forest mammals. Use the native renderer.
## godot --path game --resolution 1024x576 --fixed-fps 30 --script ../tests/capture_third.gd
const PORTRAITS := [
	[H.BLUE_DUIKER, Vector2(-2.6, 25.25), .241, 1.156, -.48, 2, -2.01, .063, 2.78, .81],
	[H.CHEVROTAIN, Vector2(-32, .4), .211, 1.064, -.29, 2, 1.958, -.063, 2.65, .76],
	[H.SITATUNGA, Vector2(-32, .4), .829, 3.72, .38, 2, -2.01, .046, 2.61, .73],
	[H.GIANT_HOG, Vector2(-29, 8.9), .56, 3.138, .22, 2, 2.16, -.081, 2.37, .85],
	[H.CIVET, Vector2(-31.97, -.35), .237, 1.42, .34, 2, -2.00, -.021, 3.37, .79],
	[H.GENET, Vector2(-2.38, 25.51), .134, 1.009, -.35, 2, 2.05, .14, 2.43, .76],
	[H.MONGOOSE, Vector2(1.478, -24.), .122, 1.07, .082, 2, -2.01, -.093],
	[H.GOLDEN_CAT, Vector2(-32., .4), .283, 1.33, .48, 2, 2.17, .013, 3.83, .81],
	[H.PANGOLIN, Vector2(-31.6, .2), .251, 1.822, .39, 2, -2.02, -.117],
	[H.ELEPHANT, Vector2(-32, .4), 1.26, 6.59, .36, 2, 2.12, -.065, 2.19, .81]
]


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.player.body.hide()
	forest.wildlife.set_physics_process(false)
	forest.wildlife.hide()
	forest.minimap.hide()
	forest.add_child(lens)
	lens.current = true
	lens.near = .012
	lens.fov = 31.
	await physics_frame
	await physics_frame
	for row in PORTRAITS:
		await portrait.callv(row)
	if "--showcase" in OS.get_cmdline_user_args():
		quit()
		return
	var sheet: Image
	for i in PORTRAITS.size():
		var file: String = OUT + H.IDS[PORTRAITS[i][0]] + ".png"
		var photo := Image.load_from_file(ProjectSettings.globalize_path(file))
		var dim := photo.get_size()
		if i == 0:
			sheet = Image.create(dim.x * 2, dim.y * 5, false, photo.get_format())
		sheet.blit_rect(photo, Rect2i(Vector2i.ZERO, dim), Vector2i(i % 2, floori(i / 2.)) * dim)
	quit(0 if sheet.save_jpg(OUT + "third-wildlife.jpg", .95) == OK else 1)
