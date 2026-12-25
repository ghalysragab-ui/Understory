extends SceneTree
## Isolated portrait poses in the real forest. Move the lens, never rescale
## a subject. These positions are for art review only, outside the game.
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
	# Points are on the walk. A camera change allows small animals to fill the frame.
	await portrait(H.DUIKER, Vector2(-2.6, 25.25), 0.39, 1.67, 0.41, 3)
	await portrait(H.HOG, Vector2(-31.6, 0.2), 0.39, 2.18, 0.54, 2)
	await portrait(H.PORCUPINE, Vector2(-3.12, 12.9), 0.146, 0.93, 0.76, 1)
	await portrait(H.GUINEAFOWL, Vector2(-32, 0.4), 0.184, 0.92, -0.2, 2)
	await portrait(H.IBIS, Vector2(1.51, -23.2), 0.25, 1.22, 0.48, 2)
	await portrait(H.HORNBILL, Vector2.ZERO, 0.188, 1.07, 1.61, 2)
	await portrait(H.SQUIRREL, Vector2.ZERO, 0.061, 0.33, 0.41, 2)
	await portrait(H.SHREW, Vector2(-2.38, 25.51), 0.02, 0.24, -0.35, 2)
	await portrait(H.MOUSE, Vector2(-31.97, -0.35), 0.025, 0.285, 0.34, 2)
	await portrait(H.RAT, Vector2(-27.0, 10.9), 0.066, 0.92, -0.35, 1)
	quit()


func portrait(kind: int, at: Vector2, mid: float, span: float, bearing: float, hour: int):
	forest.clock.select_preset(hour)
	forest.clock.advance(3.0)
	var subject := Animal.new()
	forest.add_child(subject)
	subject.forest = forest
	subject.kind = kind
	var pos := subject._floor(Vector3(at.x, 0, at.y))
	if kind in [H.SQUIRREL, H.HORNBILL]:
		for site in forest.wildlife.sites:
			if site.kind == kind and site.perches.size() == 2:
				pos = site.perches[-1]
				break
	else:
		subject._shadow()
	subject.position = pos
	subject.rig = Animal.model(kind)
	subject.add_child(subject.rig)
	subject.rotation.y = bearing + 1.89
	if kind not in [H.SQUIRREL, H.HORNBILL]:
		var traces: Array[Vector4] = []
		subject._wait = 5
		subject.tick(0.01, pos + Vector3.UP * 80, 0, 1.0, traces)
	subject.rig.animate(3.75, 0, 0, 0.47, 0)
	var aim := pos + Vector3.UP * mid
	lens.position = aim + Vector3(sin(bearing), 0.16, cos(bearing)) * span
	lens.look_at(aim)
	forest.player.position = lens.position - Vector3.UP * forest.player.EYE
	forest.stream_ground(pos)
	if "--showcase" in OS.get_cmdline_user_args():
		print("Portrait ", H.IDS[kind], " first frame ", Engine.get_frames_drawn())
		for frame in 32:
			var t := frame / 20.0
			var watch := smoothstep(0.32, 0.79, t) * (1.0 - 0.36 * smoothstep(1.0, 1.55, t))
			subject.rig.animate(0.85+t, 0, 0, watch, 0)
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
