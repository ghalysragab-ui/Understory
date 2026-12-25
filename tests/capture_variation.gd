extends SceneTree
## Three pairs of live rigs. Each row is a single forest view with the same
## lighting and lens for both subjects. From the repository root, run
## godot --path game --resolution 1920x1080 --audio-driver Dummy --fixed-fps 30 --script ../tests/capture_variation.gd
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const OUT := "res://../build/shots/"
var forest
var lens := Camera3D.new()
var sheet: Image


func _initialize():
	run.call_deferred()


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
	forest.clock.select_preset(2)
	forest.clock.advance(3.)
	forest.add_child(lens)
	lens.current = true
	lens.near = 0.009
	lens.fov = 26.
	await physics_frame
	await physics_frame
	await pair(H.HOG, Vector2(-31.9, 0.4), 0.53, 0.855, 0.39, 4.22, 0)
	await pair(H.TURACO, Vector2(5, 14), -1.45, 0.355, 0.176, 2.17, 1)
	await pair(H.GRASS_MOUSE, Vector2(-2.38, 25.51), -0.35, 0.077, 0.027, 0.532, 2)
	if sheet.save_jpg(OUT + "individuals.jpg", 0.94) != OK:
		quit(1)
		return
	quit()


func pair(
	kind: int, at: Vector2, bearing: float, spacing: float, height: float, span: float, row: int
):
	var center := Vector3(at.x, 0., at.y)
	var right := Vector3(cos(bearing), 0, -sin(bearing))
	var subjects: Array[Animal] = []
	var aim := Vector3.UP * height
	var branch := Vector3.ZERO
	var step := right * spacing
	if kind == H.TURACO:
		var trees = forest.boughs.nearby(center, 0.1)
		if trees.is_empty():
			push_error("Missing portrait tree at " + str(at))
			quit(1)
			return
		# Use the two ends of a single real fork. Settle the toes slightly
		# below its nominal radius to account for the facets of the bark.
		var tree = trees[0]
		branch = tree.sample(-2, 0.52) - Vector3.UP * 0.012
		var along: Vector3 = tree.sample(-2, 1.) - tree.sample(-2, 0.)
		step = along * (spacing / along.dot(right))
	for side: float in [-1., 1.]:
		var subject := Animal.new()
		forest.add_child(subject)
		subjects.append(subject)
		subject.forest = forest
		subject.kind = kind
		subject.size = 0.99 + side * 0.043
		subject.rig = Animal.model(kind, Vector3(0.87, 0.85, 0.81) * side)
		subject.add_child(subject.rig)
		subject.rig.scale *= subject.size
		subject.rotation.y = bearing + side * (2.02 if side < 0. else 2.18)
		if kind == H.TURACO:
			subject.position = branch + step * side
		else:
			subject.position = subject._floor(center + step * side)
			subject._shadow()
			subject._wait = 5
			var traces: Array[Vector4] = []
			subject.tick(0.01, subject.position + Vector3.UP * 80, 0, 1., traces)
		subject.rig.appetite = 0.71 if side < 0. else 0.
		if side < 0.:
			subject.rig.animate(1.28, 0.42, 0., 0.12, 0.)
		else:
			var walk := 0. if kind == H.TURACO else 0.39
			subject.rig.animate(2.84, 2.12, walk, 0.85, 0.)
		aim += subject.position * 0.5
	lens.position = aim + Vector3(sin(bearing), 0.127, cos(bearing)) * span
	lens.look_at(aim)
	forest.player.position = lens.position - Vector3.UP * forest.player.EYE
	forest.stream_ground(aim)
	for frame in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var size := image.get_size()
	var strip := roundi(size.x / 3.1)
	var gutter := roundi(size.x * 0.009)
	if not sheet:
		sheet = Image.create_empty(size.x, strip * 3 + gutter * 2, false, image.get_format())
		sheet.fill(Color("091c23"))
	var crop := Rect2i(0, roundi((size.y - strip) * 0.5), size.x, strip)
	sheet.blit_rect(image, crop, Vector2i(0, row * (strip + gutter)))
	print("Captured ", H.IDS[kind], " at ", aim)
	for subject in subjects:
		subject.free()
