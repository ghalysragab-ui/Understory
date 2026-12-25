extends SceneTree
## Isolated portrait poses in the real forest. Move the lens, never rescale
## a subject. These positions are for art review only, outside the game.
## Add --new after -- for the second ten portraits. --showcase works with either set.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const OUT := "res://../build/shots/"
var forest
var lens := Camera3D.new()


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
	forest.add_child(lens)
	lens.current = true
	lens.near = 0.012
	lens.fov = 31
	await physics_frame
	await physics_frame
	if "--new" in OS.get_cmdline_user_args():
		await second_gallery()
		quit()
		return
	# Points are on the walk. A camera change allows small animals to fill the frame.
	await portrait(H.DUIKER, Vector2(-2.6, 25.25), 0.39, 1.67, 0.41, 3)
	await portrait(H.HOG, Vector2(-31.6, 0.2), 0.39, 2.18, 0.54, 2)
	await portrait(H.PORCUPINE, Vector2(-3.12, 12.9), 0.146, 0.93, 0.76, 1)
	await portrait(H.GUINEAFOWL, Vector2(-32, 0.4), 0.184, 0.92, -0.2, 2)
	await portrait(H.IBIS, Vector2(1.51, -23.2), 0.25, 1.22, 0.48, 2)
	await portrait(H.HORNBILL, Vector2(7.4, 6.5), 0.188, 1.07, 1.42, 2)
	await portrait(H.SQUIRREL, Vector2(-6.5, 19.3), 0.061, 0.33, 0.67, 2)
	await portrait(H.SHREW, Vector2(-2.38, 25.51), 0.02, 0.24, -0.35, 2)
	await portrait(H.MOUSE, Vector2(-31.97, -0.35), 0.025, 0.285, 0.34, 2)
	await portrait(H.RAT, Vector2(-27.0, 10.9), 0.066, 0.92, -0.35, 1)
	quit()


func second_gallery():
	await portrait(H.OKAPI, Vector2(-32, 0.4), 1.10, 4.95, 0.36, 2, -2.04, 0.066)
	await portrait(H.BONGO, Vector2(-32, 0.4), 0.965, 4.57, -0.29, 2, 2.06, -0.072)
	await portrait(H.BUFFALO, Vector2(-29, 8.9), 0.54, 3.48, 0.22, 2, -2.21, 0.09, 2.86, 1.0)
	await portrait(H.YELLOW_BACK, Vector2(-2.6, 25.25), 0.518, 2.35, 0.58, 3, 1.94, -0.037)
	await portrait(H.TURACO, Vector2(-7.58, 5.46), 0.17, 0.97, -2.73, 2, -1.95, -0.053)
	await portrait(H.OWL, Vector2(5, 14), 0.259, 1.22, -1.44, 2, 2.35, 0.0, 0.51, 0.15)
	await portrait(H.HERON, Vector2(11.23, 6.16), 0.225, 1.245, 0.17, 2, -1.91, 0.12)
	await portrait(H.PEAFOWL, Vector2(-31.9, 0.4), 0.263, 1.24, 0.48, 2, 2.46, 0.0, 0.0, 0.0)
	await portrait(
		H.WATER_RAT, Vector2(1.478, -24), 0.027, 0.317, 0.082, 2, -1.92, -0.106, 0.74, 0.29
	)
	await portrait(H.GRASS_MOUSE, Vector2(-2.38, 25.51), 0.025, 0.228, -0.35, 2, 2.16, 0.071)


# Bearing sets the camera angle. Yaw faces the animal relative to the lens.
# Shift centres tails and long muzzles in the frame without changing model scale.
func portrait(
	kind: int,
	at: Vector2,
	mid: float,
	span: float,
	bearing: float,
	hour: int,
	yaw := 1.89,
	shift := 0.0,
	pose_time := 3.75,
	watchfulness := 0.47
):
	forest.clock.select_preset(hour)
	forest.clock.advance(3.0)
	var subject := Animal.new()
	forest.add_child(subject)
	subject.forest = forest
	subject.kind = kind
	var pos := subject._floor(Vector3(at.x, 0, at.y))
	var perched := kind in H.CLIMBERS or kind in H.CANOPY
	if perched:
		# Use the lower fork of the selected tree, irrespective of the day's visitors.
		var trees = forest.boughs.nearby(pos, 0.1)
		if trees.is_empty():
			push_error("Missing portrait tree at " + str(at))
			quit(1)
			return
		# Seat the toes on the faceted bark just below the theoretical radius.
		pos = trees[0].sample(-2, 0.66) - Vector3.UP * (0.005 if kind == H.SQUIRREL else 0.012)
	else:
		subject._shadow()
	subject.position = pos
	subject.rig = Animal.model(kind)
	subject.add_child(subject.rig)
	subject.rotation.y = bearing + yaw
	if not perched:
		var traces: Array[Vector4] = []
		subject._wait = 5
		subject.tick(0.01, pos + Vector3.UP * 80, 0, 1.0, traces)
	subject.rig.appetite = 1.0
	subject.rig.animate(pose_time, 0, 0, watchfulness, 0)
	var aim := pos + Vector3.UP * mid + Vector3(cos(bearing), 0, -sin(bearing)) * shift * span
	lens.position = aim + Vector3(sin(bearing), 0.16, cos(bearing)) * span
	lens.look_at(aim)
	forest.player.position = lens.position - Vector3.UP * forest.player.EYE
	forest.stream_ground(pos)
	if "--showcase" in OS.get_cmdline_user_args():
		print("Portrait ", H.IDS[kind], " first frame ", Engine.get_frames_drawn())
		for frame in 32:
			var t := frame / 20.0
			var watch := smoothstep(0.32, 0.79, t) * (1.0 - 0.36 * smoothstep(1.0, 1.55, t))
			subject.rig.animate(0.85 + t, 0, 0, watch, 0)
			await RenderingServer.frame_post_draw
		subject.free()
		return
	for frame in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(OUT + H.IDS[kind] + ".png") != OK:
		quit(1)
	print(H.IDS[kind], " ", pos)
	subject.free()
