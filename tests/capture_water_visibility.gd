extends SceneTree
## Compare from the same eye and weather. Set --fixed-fps 30, then pass an
## output directory after --. Add --empty for matching water-only reference
## frames. All staged animals use the production meshes and materials.
const Giant := preload("res://fauna/river_giants.gd")
var world
var player
var croc := Giant.new()
var out := "res://../build/shots/visibility"
var empty := false
var failed := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Render the water with a display")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args and not args[0].begins_with("--"):
		out = args[0]
	empty = "--empty" in args
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	player = world.player
	player.set_physics_process(false)
	player.body.hide()
	world.minimap.hide()
	world.wildlife.set_physics_process(false)
	world.wildlife.hide()
	world.river_life.set_physics_process(false)
	world.river_life.hide()
	world.shoals.set_process(false)
	for batch in world.shoals._batches:
		batch.visible_instance_count = 0
	world.clock.cycling = false
	world.weather.select_preset(5)
	world.weather._elapsed = 8.
	world.add_child(croc)
	croc.setup(false, false, 379)
	croc.pose(1.28, .4, 0., 1.)
	croc.rotation.y = -.27
	croc.visible = not empty
	croc.position = Vector3(6.3, -.79, 18.)
	_school(Vector3(5.42, -.32, 18.3))
	await _view("bend", Vector2(2.75, 18.), croc.position + Vector3.UP * .45, 2)
	await _view("deep", Vector2(4.83, 18.), croc.position + Vector3.UP * .45, 2)
	croc.hide()
	_school(Vector3(-36., -.34, 54.))
	await _view("pool", Vector2(-38., 54.), Vector3(-36., -.34, 54.), 2)
	_school(Vector3(-24.9, -.31, 355.9))
	croc.position = Vector3(-23.44, -.73, 355.)
	croc.visible = not empty
	await _view("channel", Vector2(-28.66, 355.), croc.position + Vector3.UP * .4, 2)
	await _view("grazing", Vector2(-28.66, 355.), Vector3(7., -.5, 347.), 3)
	await _view("night", Vector2(-26.8, 355.), croc.position + Vector3.UP * .4, 4)
	quit(1 if failed else 0)


func _school(at: Vector3) -> void:
	# Reuse the shoal's actual GPU instances without random steering.
	var batch: MultiMesh = world.shoals._batches[1]
	var offsets := [Vector3.ZERO, Vector3(-.42,.09,.71), Vector3(.24,-.1,-.94)]
	for i in offsets.size():
		var basis := Basis(Vector3.UP, .29 * i).scaled(Vector3.ONE * world.shoals.LENGTH[1])
		batch.set_instance_transform(i, Transform3D(basis, at + offsets[i]))
		batch.set_instance_custom_data(i, Color(.3 * i, .82, 0.))
	batch.visible_instance_count = 0 if empty else offsets.size()


func _view(label: String, feet: Vector2, target: Vector3, time: int) -> void:
	player.position = world.floor_point(feet.x, feet.y)
	player.rotation = Vector3.ZERO
	player.camera.look_at(target)
	world.clock.select_preset(time)
	world.clock.advance(3.)
	world.stream_ground(player.position)
	for i in 3:
		await RenderingServer.frame_post_draw
	var file := out.path_join(label + ".png")
	print(label, " from ", player.camera.global_position, " to ", target)
	if root.get_texture().get_image().save_png(file) != OK:
		failed = true
