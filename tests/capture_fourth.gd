extends "capture_animals.gd"
## Portraits of the fourth group of forest residents. Use the native renderer.
## godot --path game --resolution 1024x576 --fixed-fps 30 --script ../tests/capture_fourth.gd
const PORTRAITS := [
	[H.PLUMED, Vector2(-31.9, .4), .207, .961, .48, 2, 2.173, -.018, 2.74, .86],
	[H.OLIVE_IBIS, Vector2(1.51, -23.2), .192, .98, .38, 2, -2.066, .109, 2.38, .83],
	[H.CANE_RAT, Vector2(-2.38, 25.51), .112, .803, -.35, 2, 2.051, .05, .612, .041],
	[H.CUSIMANSE, Vector2(-31.97, -.35), .114, .789, .34, 2, -2.033, -.009, 2.61, .38],
	[H.BLACK_FRONT, Vector2(-32, .4), .348, 1.593, -.29, 2, 2.232, -.068, 2.107, .814],
	[H.BAY, Vector2(-2.6, 25.25), .31, 1.466, -.48, 2, -2.012, .06, 2.72, .64],
	[H.BLACK_CASQUE, Vector2(7.4, 6.5), .223, 1.281, 1.42, 2, 1.958, -.066, 1.014, .15],
	[H.LHOEST, Vector2(-31.97, -.35), .209, 1.214, .34, 2, -2.038, -.158, 2.737, .836],
	[H.CHIMP, Vector2(-32, .4), .464, 2.37, .388, 2, 2.217, -.042, 1.962, .861],
	[H.LEOPARD, Vector2(-29, 8.9), .352, 2.576, .22, 2, -2.279, -.049, 3.189, .841]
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
	quit(0 if sheet.save_jpg(OUT + "fourth-wildlife.jpg", .95) == OK else 1)
