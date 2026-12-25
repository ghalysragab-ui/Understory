extends "capture_animals.gd"
## Isolated new residents, photographed at their in-game scale.
## godot --path game --resolution 1152x648 --fixed-fps 30 --script ../tests/capture_basin.gd
const PORTRAITS := [
	[H.WHITE_BELLY, Vector2(-32, .4), .32, 1.69, -.23, 2, 2.06, -.06, 2.1, .88],
	[H.GUEREZA, Vector2(7.4, 6.5), .26, 1.89, 1.39, 2, 1.98, -.09, 1.04, .28],
	[H.BRAZZA, Vector2(7.4, 6.5), .22, 1.61, 1.64, 2, 2.1, -.081, 1.04, .82],
	[H.GIANT_GENET, Vector2(-31.9, -.42), .13, 1.29, .34, 2, -2.06, .077, 1.2, .7],
	[H.TORTOISE, Vector2(-31.9, .4), .096, .68, .38, 2, -2.05, .02, 1.42, .74],
	[H.CROWNED, Vector2(7.4, 6.5), .29, 1.63, 1.17, 2, 1.84, -.03, 1.014, .82],
	[H.OWEN, Vector2(7.4, 6.5), .063, .48, 1.74, 2, 2.1, -.054, 1.51, .7],
	[H.TRUMPETER, Vector2(7.4, 6.5), .19, 1.15, 1.42, 2, 1.96, -.044, 1.014, .64]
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
	quit()
