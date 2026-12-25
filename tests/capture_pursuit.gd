extends SceneTree
## A staged starting distance with the regular wildlife controller.
## No forced capture, speed or hit result. The prey can see and react.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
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
	forest.add_child(lens)
	lens.current = true
	lens.near = 0.02
	lens.fov = 36.
	forest.clock.select_preset(2)
	forest.clock.advance(3.)
	forest.player.position = forest.floor_point(-32., 4.6)
	await physics_frame
	await physics_frame
	var captured := false
	for i in range(12):
		var animals = forest.wildlife
		var cat := actor(H.LEOPARD, Vector2(-33.54, .47), 1234 + i)
		var prey := actor(H.BAY, Vector2(-30.8, .47), 291 + i)
		cat._scan = 0.
		cat._hunger = .94
		prey._scan = .08
		var caught := -1
		for frame in 135:
			animals._feeding_sites(1. / 30.)
			cat.tick(1. / 30., Vector3(400, 40, 400), 0., 1., traces)
			if not prey.dead:
				prey.tick(1. / 30., Vector3(400, 40, 400), 0., 1., traces)
			elif caught < 0:
				caught = frame
				print(
					"Caught on trial ",
					i,
					" after ",
					frame,
					" ticks. Prey moved ",
					prey.position.distance_to(prey.home)
				)
			if i < 2 and frame in [0, 7, 11]:
				await photo(cat, prey, 4.32, "pursuit-%d-%d" % [i, frame])
			if caught >= 0 and frame - caught in [21, 34, 47, 60, 76]:
				captured = true
				await photo(cat, prey, 2.81, "meal-%d" % [frame - caught])
			if caught < 0 and frame > 50 and not cat.mind.hunt.rushing:
				break
		if captured:
			break
		print("Escaped on trial ", i)
		animals.active.clear()
		cat.queue_free()
		prey.queue_free()
		await physics_frame
	quit(0 if captured else 1)


func actor(kind: int, p: Vector2, id: int) -> Animal:
	var a := Animal.new()
	forest.wildlife.add_child(a)
	var start: Vector3 = forest.floor_point(p.x, p.y)
	if not a.setup(forest, kind, start, id, 0):
		push_error("Placement failed")
		quit(1)
	a._rng.seed = id
	a.position = a._floor(start)
	a.home = a.position
	a._target = a.position
	a._wait = 3.
	a.rotation.y = -PI * .5
	forest.wildlife.active.append(a)
	return a


func photo(a: Animal, b: Animal, d: float, file: String):
	var center := a.position.lerp(b.position, .4) + Vector3.UP * .39
	lens.position = center + Vector3(.13 * d, .156 * d, d)
	lens.look_at(center)
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(OUT + file + ".jpg", .95) != OK:
		quit(1)
