extends SceneTree
## Use an ordinary developer placement, then advance every member's
## movement, senses and forage choices. Only the camera is independent.
const H := preload("res://fauna/habitats.gd")
const OUT := "res://../build/shots/"
var forest
var lens := Camera3D.new()
var traces: Array[Vector4] = []


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.player.body.hide()
	forest.wildlife.set_physics_process(false)
	forest.minimap.hide()
	forest.clock.select_preset(2)
	forest.clock.advance(3.)
	forest.add_child(lens)
	lens.current = true
	lens.near = 0.02
	lens.fov = 43.
	forest.developer.set_enabled(true)
	forest.developer.set_process(false)
	forest.developer.hide()
	await physics_frame
	await physics_frame
	for row in [[H.BONGO, 3], [H.BONGO, 16], [H.CHIMP, 7], [H.LHOEST, 42], [H.BUFFALO, 21], [H.BONGO, 41]]:
		await group(row[0], row[1])
	quit()


func group(kind: int, number: int):
	var dev = forest.developer
	dev.clear_spawned()
	dev._random.seed = number
	var player = forest.player
	player.rotation.y = 0.
	player.position = forest.floor_point(-32., 4.6)
	print(dev.spawn_party(kind))
	var animals = forest.wildlife.guests
	if animals.size() < 2:
		push_error("No group")
		quit(1)
		return
	for i in 182:
		var centre := Vector3.ZERO
		for a in animals:
			a.tick(1. / 30., Vector3(400, 400, 400), 0., 1., traces)
			centre += a.position
		if i not in [4, 116, 181]:
			continue
		centre /= animals.size()
		var angle := .62 if i < 116 else (-.41 if i == 116 else .02)
		var distance := 5.62 if kind in [H.BONGO, H.BUFFALO] else 3.8
		centre.y += H.HEIGHT[kind] * .53
		lens.position = centre + Vector3(0., .67, distance).rotated(Vector3.UP, angle)
		lens.look_at(centre)
		await process_frame
		await RenderingServer.frame_post_draw
		var file := OUT + "group-%d-%d-%d.jpg" % [kind, number, i]
		if root.get_texture().get_image().save_jpg(file, .95) != OK:
			quit(1)
			return
