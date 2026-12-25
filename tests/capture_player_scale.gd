extends SceneTree
## Native player-eye comparison. Only the size of each actor and its contact
## shadow change between the two exposures, including on the sloping path.
## godot --path game --resolution 1440x810 --fixed-fps 30 --script ../tests/capture_player_scale.gd
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const OUT := "res://../build/shots/scale/"
var forest
var actors: Array[Animal] = []


func _initialize():
	call_deferred("run")


func run():
	if DisplayServer.get_name() == "headless":
		push_error("This capture needs a renderer.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.player.body.hide()
	forest.wildlife.set_physics_process(false)
	forest.wildlife.hide()
	forest.minimap.hide()
	forest.clock.select_preset(2)
	forest.clock.advance(3.)
	forest.player.position = forest.surface_point(Vector3(-31.65, 0., 3.04))
	forest.player.rotation.y = .043
	var lens: Camera3D = forest.player.camera
	lens.rotation.x = deg_to_rad(-18.)
	forest.stream_ground(forest.player.position)
	await physics_frame
	await physics_frame
	place(Vector2(-32.78, .47), -2.23, 1., Vector3(-.86, -.93, -.65))
	place(Vector2(-31.51, .4), 2.85, .245, Vector3(.47, .11, .27))
	place(Vector2(-30.02, -.95), 2.02, 1., Vector3(.929, .864, .861))
	for i in 4:
		await RenderingServer.frame_post_draw
	forest.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.
	print("Camera ", lens.global_position, " FOV ", lens.fov, " eye ", lens.position.y)
	var before := await shoot("chimp-before", 1.)
	var after := await shoot("chimp-after", H.presentation_scale(H.CHIMP))
	quit(0 if before and after else 1)


func place(at: Vector2, yaw: float, maturity: float, traits: Vector3):
	var a := Animal.new()
	forest.add_child(a)
	a.forest = forest
	a.kind = H.CHIMP
	a.life = Animal.Life.new(441 + actors.size(), maturity, Animal.Life.now(forest))
	a.maturity = maturity
	a.young = maturity < 1.
	a.size = a.life.scale_at(a.kind)
	a._traits = traits
	var pos: Vector3 = forest.surface_point(Vector3(at.x, 0., at.y))
	a.position = pos
	a.rotation.y = yaw
	var span: float = H.WIDTH[a.kind] * 1.7
	var front := a._floor(pos - a.basis.z * span)
	var back := a._floor(pos + a.basis.z * span)
	var left := a._floor(pos - a.basis.x * span)
	var right := a._floor(pos + a.basis.x * span)
	a.rotation.x = atan2(front.y - back.y, span * 2.)
	a.rotation.z = atan2(right.y - left.y, span * 2.)
	a._shadow()
	a._rebuild_rig()
	a.rig.animate(2.781 + actors.size() * 1.3, 2.32, 0., .856, 0.)
	actors.append(a)


func shoot(label: String, factor: float) -> bool:
	for a in actors:
		a._presentation = factor
		a._adult_size = factor
		a.size = a._adult_size * a.life.scale_at(a.kind)
		assert(is_equal_approx(a.natural_size, a.life.scale_at(a.kind)))
		a.rig.scale = a._rest_scale * a.size
		a._shade.scale = Vector3.ONE * factor
		print(label, " ", a.position, " scale ", a.size)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(OUT + label + ".png") == OK
