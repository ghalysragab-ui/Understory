extends SceneTree
## One continuous encounter on a real trail. Stage the initial positions,
## then run the normal senses, navigation and animation for all three actors.
## Run with a display, --resolution 1152x648 --fixed-fps 30.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Party := preload("res://fauna/party.gd")
const OUT := "res://../build/shots/reunion/"
const FRAMES := [0, 79, 114]
var forest
var troop: Array[Animal] = []
var traces: Array[Vector4] = []


func _initialize():
	run.call_deferred()


func place(x: float, z: float, face: float, juvenile := false) -> bool:
	var a := Animal.new()
	forest.add_child(a)
	var p: Vector3 = forest.surface_point(Vector3(x, 0., z))
	a.young = juvenile
	if not a.setup(forest, H.CHIMP, p, 23281 + troop.size(), 0) or a._blocked(p):
		push_error("No room at " + str(p))
		return false
	a.position = p
	a.home = p
	a._target = p
	a.rotation.y = face
	a._supply = a._suitability(p, -a.basis.z)
	troop.append(a)
	return true


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	var sequence := "--sequence" in OS.get_cmdline_user_args()
	var folder := OUT + "sequence/" if sequence else OUT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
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
	forest.stream_ground(forest.player.position)
	await physics_frame
	await physics_frame
	if not (
		place(-32.79, .73, -2.37)
		and place(-30.34, -.87, 2.11)
		and place(-31.72, -5.12, -2.87, true)
	):
		quit(1)
		return
	var party := Party.new()
	party.start(troop)
	var camera := Camera3D.new()
	forest.add_child(camera)
	camera.current = true
	camera.fov = 40.
	camera.position = forest.player.position + Vector3(.52, 3.27, 2.23)
	camera.look_at(forest.surface_point(Vector3(-31.66, 0., -1.63)) + Vector3.UP * .72)
	for i in 3:
		await RenderingServer.frame_post_draw
	var assisted := false
	for tick in range(FRAMES[-1] + 1):
		for a in troop:
			a.tick(1. / 30., Vector3(400, 400, 400), 0., 1., traces)
		if party._escort and party._escort.speed > 0.:
			assisted = true
		var capture := tick % 2 == 0 if sequence else tick in FRAMES
		if not capture:
			continue
		print("Frame ", tick, "  guide to youngster ", troop[0].position.distance_to(troop[2].position))
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder + "%03d.png" % tick) != OK:
			quit(1)
			return
	if not assisted or party.separated(troop[2]):
		push_error("The youngster did not return with an escort")
		quit(1)
		return
	quit()
