extends SceneTree
## Staged side view for animation review. One native frame per 60 Hz
## simulation step. Play the PNG sequence at 20 fps for one-third speed.
## godot --path game --fixed-fps 60 --script ../tests/capture_crossing.gd -- /tmp/crossing
## ffmpeg -framerate 20 -i /tmp/crossing/%03d.png -c:v libx264 -crf 15 -pix_fmt yuv420p -movflags +faststart build/UNDERSTORY-Root.mp4
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Palette := preload("res://environment/palette.gd")
const Timber := preload("res://forest/trees.gd")
const FIRST := 41  # Begin after the animal turns to locate the threat.
const STEP := 1. / 60.
const START := Vector3(0., 0.3, 1.60)


class Trail:
	extends "res://forest/stand.gd"
	var clock := preload("res://environment/forest_clock.gd").new()
	var weather := {"rain": 0.}
	var litter := preload("res://forest/litter.gd").new()

	func height_at(x: float, z: float) -> float:
		return 0.3 + smoothstep(1.7, 7., absf(x)) * (0.4 + 0.22 * sin(x + 0.4 * z))

	func path_distance(x: float, _z: float, _original := false) -> float:
		return absf(x)

	func plant_trail():
		rng.seed = 8063
		ground_faces = grid_faces(TILE_WIDTH, TILE_WIDTH)
		for z in [-1, 0]:
			for x in [-1, 0]:
				terrain_tile(Vector2i(x, z))
		# A low, tapering plank root on a trunk at the edge of the trail.
		# Collide with exactly the same bent upper surface the camera sees.
		var tree := Timber.new(608)
		var base := floor_point(-2.52, 0.)
		tree.plank(Vector3.ZERO, 0., 1.25, 3.48, 0.32, Timber.ROOT)
		tree.limb(
			[Vector3.DOWN, Vector3.UP, Vector3(-0.2, 8, 0.4)], [0.62, 0.49, 0.43], Timber.BARK, 11
		)
		tree.plank(Vector3.ZERO, 1.03, 1.71, 2.26, 0.27, Timber.BARK)
		tree.plank(Vector3.ZERO, -1.17, 1.48, 2.85, 0.29, Timber.BARK)
		fixed(tree, base)
		column(base, 0.48, 8.)
		root_collisions(tree, base, 0., 1., 1.)
		for k in 6:
			var stand_tree := Timber.new(SEED + k * 77)
			stand_tree.tree(k)
			trunks.append(stand_tree)
			prototypes.append(stand_tree.mesh())
		for i in 4:
			for j in range(-3, 4):
				var x := -5. - i * 3.3 + rng.randf_range(-1., 1.)
				var z := j * 3.4 + rng.randf_range(-1.1, 1.1)
				put_tree((i + j + 4) % 4, x, z, rng.randf_range(0.54, 1.), 1., rng.randf() * TAU)
		assemble()
		add_child(flora)
		for i in 145:
			var x := rng.randf_range(-7., -1.32)
			var z := rng.randf_range(-6., 6.)
			var habit: int = [Flora.PURPLE, Flora.FERN, Flora.PADDLE, Flora.ROSETTE, Flora.GINGER][
				i % 5
			]
			if x > -2.3:
				habit = Flora.ROSETTE
			sprout(habit, x, z, rng.randf_range(0.57, 1.25))
		for i in 22:
			sprout(
				Flora.SEEDLING,
				rng.randf_range(0.9, 1.5),
				rng.randf_range(-4., 4.),
				rng.randf_range(0.47, 0.85)
			)
		# The escape planner can see refuge beyond the crossing.
		sprout(Flora.PADDLE, 0., -3.25, 1.1)
		sprout(Flora.PURPLE, 0.38, -3.13, 1.05)
		flora.finish()
		route = PackedVector2Array([Vector2(0, -5), Vector2(0, 5)])
		extension.clear()
		frontier.clear()
		add_child(litter)
		litter.setup(self)


func _initialize():
	run.call_deferred()


func run():
	var render := DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	var output := args[0] if args.size() else "/tmp/crossing"
	if render:
		DirAccess.make_dir_recursive_absolute(output)
		root.size = Vector2i(896, 504)
	var field := Trail.new()
	root.add_child(field)
	field.plant_trail()
	var palette := Palette.new()
	field.add_child(palette)
	field.clock.hour = 17.31
	var lens := Camera3D.new()
	lens.fov = 31.
	lens.near = 0.03
	field.add_child(lens)
	await physics_frame
	await physics_frame
	var hog := Animal.new()
	field.add_child(hog)
	if not hog.setup(field, H.HOG, START, 57, 0):
		quit(1)
		return
	hog.position = START
	hog.home = START
	hog.rotation.y = 0.
	hog._notice(START + Vector3.BACK * 0.32)
	var air := 0
	var landed := -1
	var touchdown := Vector3.ZERO
	var loaded := false
	var crest := 0.
	var traces: Array[Vector4] = []
	for i in 145:
		hog.tick(STEP, Vector3(300, 2, 302), 0., 1., traces)
		var p := hog.position
		if air == 0 and hog.rig.compression > 0.1:
			loaded = true
		if hog.rig.jump_phase >= 0.:
			if air == 0:
				print("Takeoff ", i, " ", p)
			if hog._blocked(p):
				push_error("Body hit timber")
				quit(1)
				return
			air += 1
			crest = maxf(crest, p.y - START.y)
		elif air > 0 and landed < 0:
			landed = i
			touchdown = p
			print("Landing ", i, " ", p)
		if i % 10 == 0:
			print("Frame ", i, " ", p, " speed ", hog.speed)
		if render and i >= FIRST:
			var focus := Vector3(0., 0.80 + (p.y - START.y) * 0.33, p.z - 0.20)
			lens.position = Vector3(3.23, 1.27, p.z - 1.28 + 0.87 * smoothstep(37., 133., i))
			lens.look_at(focus)
			palette.apply(field.clock, lens.position, null)
			palette.sun.light_energy *= 0.74
			RenderingServer.global_shader_parameter_set("gust_strength", 0.39)
			await RenderingServer.frame_post_draw
			if (
				root.get_texture().get_image().save_png(output.path_join("%03d.png" % (i - FIRST)))
				!= OK
			):
				quit(1)
				return
		if landed >= 0 and i >= landed + 23:
			break
	print("Air frames ", air, " peak ", crest, " final ", hog.position)
	var crossed := (
		loaded
		and air > 0
		and landed > 0
		and crest > 0.20
		and absf(touchdown.y - START.y) < 0.002
		and touchdown.z < 0.
		and hog.position.z < touchdown.z - 0.75
	)
	if not crossed:
		push_error("Expected a loaded jump, a clear landing and continued running")
	quit(0 if crossed else 1)
