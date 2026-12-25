extends SceneTree
## Run headless, or append -- --capture with a display for staged renders.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Charms := preload("res://charms.gd")
var failures := 0
var imprints := []
var messages := []


class Clearing:
	extends Node3D
	var wildlife := {"active": []}
	var player := {"camera": Camera3D.new()}

	func _ready():
		add_child(player.camera)
		player.camera.fov = 67.

	func add_resident(at: Vector3) -> Animal:
		var a := Animal.new()
		add_child(a)
		a.kind = H.HOG
		a.position = at - Vector3.UP * H.HEIGHT[a.kind] * .69
		a.forest = self
		wildlife.active.append(a)
		return a


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func run() -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await portraits()
	else:
		await trial()
	# Let the audio thread finish pending events before a fixed-FPS exit.
	for node in root.get_children():
		node.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(20)
	if not failures:
		print("PASS charm tests")
	quit(1 if failures else 0)


func trial() -> void:
	var field := Clearing.new()
	root.add_child(field)
	var charms := Charms.new()
	field.add_child(charms)
	charms.setup(field)
	charms.captured.connect(func(a): imprints.append(a))
	charms.feedback.connect(func(s): messages.append(s))
	await physics_frame
	var first := field.add_resident(Vector3(0., 0., -14.))
	var near := field.add_resident(Vector3(1., 0., -13.))
	var next := field.add_resident(Vector3(-2., 0., -14.))
	var fourth := field.add_resident(Vector3(-3., 0., -14.))
	var far := field.add_resident(Vector3(7., 0., -14.))
	check(charms.target() == null and not charms.cast(), "Empty hands")
	charms.equip(1)
	check(charms.target() == first and charms.cast(), "Echo Bloom")
	check(imprints == [first], "Exactly one imprint")
	var tone: AudioStreamWAV = charms._chime.stream
	check(tone.get_length() > .5 and tone.get_length() < .53, "Short Echo Bloom cue")
	check(first.state == Animal.WATCH and not first.dead, "Animal notices and survives")
	check(not charms.cast() and imprints.size() == 1, "Recharge blocks repeat")
	charms.equip(0)
	charms.equip(2)
	check(not charms.cast() and charms.charge < .01, "Cannot reset by swapping")
	charms._process(.23)
	check(charms._trail.visible, "Visible blossom")
	charms._process(.7)
	check(not charms._trail.visible and charms.charge == 1., "Finished blossom")
	imprints.clear()
	check(charms.cast(), "Sunvine")
	check(imprints == [first, near, next], "Chain reaches nearest two")
	check(charms._chime.stream != tone, "Different voice for each charm")
	check(fourth.state == Animal.REST and far.state == Animal.REST, "Other residents undisturbed")
	charms._process(1.7)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(5., 2., .5)
	wall.add_child(shape)
	field.add_child(wall)
	wall.position.z = -8.
	await physics_frame
	check(charms.target() == null and not charms.cast(), "Trunk breaks line of sight")
	shape.shape.size.x = .3
	wall.position.x = .61
	fourth.hide()
	await physics_frame
	imprints.clear()
	check(charms.cast(), "Clear initial animal")
	check(imprints == [first, next], "Chain skips blocked, hidden and distant animals")
	charms._process(1.7)
	wall.free()
	first.position.z = -35.
	charms.equip(1)
	check(charms.target() == null, "Beyond Echo Bloom")
	charms.equip(2)
	check(charms.target() == first, "Within Sunvine")
	imprints.clear()
	check(charms.cast() and imprints == [first], "No remote chain")
	charms._process(2.)
	first.position.z = -37.
	check(not charms.cast(), "Beyond Sunvine")
	first.position.z = 4.
	check(not charms.cast(), "Behind camera")
	first.position.z = -4.
	first.hide()
	check(not charms.cast(), "Inactive")
	first.show()
	first.dead = true
	check(not charms.cast(), "No remains")
	check(messages.has("Recharging") and messages.has("Centre a nearby animal in view"), "Feedback")
	charms.equip(0)
	check(not charms.is_processing(), "Idle hands consume no frames")


func portraits() -> void:
	if DisplayServer.get_name() == "headless":
		check(false, "Capture needs a display")
		return
	var forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.wildlife.set_physics_process(false)
	forest.minimap.hide()
	forest.clock.toggle_cycle()
	var charms := Charms.new()
	forest.add_child(charms)
	charms.setup(forest)
	var out := ProjectSettings.globalize_path("res://../build/shots/charms/")
	DirAccess.make_dir_recursive_absolute(out)
	await physics_frame
	forest.player.position = forest.surface_point(Vector3(-31.65, 0., 3.04))
	forest.stream_ground(forest.player.position)
	await physics_frame
	for data in [Vector3(-31.7, 2.06, -1.46), Vector3(-30.3, -2.26, -.87), Vector3(-32.8, -2.37, .73)]:
		var a := Animal.new()
		forest.wildlife.add_child(a)
		var point: Vector3 = forest.surface_point(Vector3(data.x, 0., data.z))
		if not a.setup(forest, H.HOG, point, 23281 + forest.wildlife.active.size(), 0):
			check(false, "No room on trail")
			return
		a.position = point
		a.rotation.y = data.y
		forest.wildlife.active.append(a)
	forest.player.camera.look_at(charms._centre(forest.wildlife.active.front()))
	charms.equip(1)
	charms.set_process(false)
	for i in 4:
		await RenderingServer.frame_post_draw
	for item in [1, 2]:
		charms.equip(item)
		charms.set_process(false)
		charms._process(2.)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out + "%d.png" % item) == OK, "Idle capture")
		check(charms.cast(), "Activation")
		charms._process(.13)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out + "%d-cast.png" % item) == OK, "Cast")
