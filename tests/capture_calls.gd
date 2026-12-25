extends SceneTree
## Display-only field sound check. Placed groups, real behavioural transitions
## and spatial audio. Run at --fixed-fps 20 with --write-movie.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const DT := 0.05
var forest
var camera: Camera3D
var subjects: Array[Animal] = []
var empty: Array[Vector4] = []


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.player.body.hide()
	forest.wildlife.set_physics_process(false)
	forest.minimap.hide()
	camera = forest.player.camera
	camera.fov = 44.
	camera.near = 0.024
	forest.clock.select_preset(2)
	forest.clock.advance(3)
	forest.weather.select_preset(5)
	forest.player.listen.emit()
	await physics_frame
	await physics_frame
	await observe(H.GUINEAFOWL, Vector2(-32, 0.4), -0.18, 2.03)
	await observe(H.HOG, Vector2(-29.2, 8.9), 0.42, 3.55)
	forest.clock.select_preset(3)
	forest.clock.advance(3)
	camera.fov = 67.
	forest.player.position = forest.floor_point(forest.river_x(18) - 2.7, 18.)
	forest.player.rotation.y = -0.91
	for i in 60:
		camera.rotation = Vector3(-0.92 + 0.75 * smoothstep(5., 55., i), 0., 0.)
		if i == 10:
			forest.step_ring(forest.player.position + Vector3(0.33, 0., -0.28))
		if i >= 50:
			AudioServer.set_bus_volume_db(0, -5.0 * (i - 49))
		if i == 56:
			# Stop the river before the movie writer drains its final buffers.
			forest.weather._ambience._playing = false
			for node in forest.weather._ambience.get_children():
				if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
					node.stop()
		await RenderingServer.frame_post_draw
	quit()


func observe(k: int, at: Vector2, angle: float, distance: float):
	var center: Vector3 = forest.floor_point(at.x, at.y)
	forest.stream_ground(center)
	var back := Vector3(sin(angle), 0, cos(angle))
	var side := Vector3(back.z, 0, -back.x)
	var height: float = H.HEIGHT[k]
	var aim := center + Vector3.UP * height * 0.77
	var eye := aim + (back + Vector3.UP * 0.24) * distance
	forest.player.position = eye - Vector3.UP * forest.player.EYE
	camera.look_at(aim)
	for i in 2:
		var actor := Animal.new()
		forest.add_child(actor)
		var origin := center + side * (i - 0.5) * (height * 2.2)
		actor.group = subjects
		if not actor.setup(forest, k, origin, [], 302 + k + i, 0):
			quit(1)
			return
		actor.position = actor._floor(origin)
		actor.home = actor.position
		actor.rotation.y = angle + (1.62 if i == 0 else -1.15)
		actor._wait = 8.
		if i:
			actor.leader = subjects[0]
		subjects.append(actor)
		forest.wildlife.voices.track(actor)
	print("Group ", H.IDS[k], " frame ", Engine.get_frames_drawn())
	var heard := {}
	for i in 98:
		if i == 9:
			subjects[0]._depart(false)
		if i == 41:
			subjects[0].hear(subjects[0].position + back * 0.82, 1.)
		for actor in subjects:
			actor.tick(DT, Vector3(400, 2, 405), 0., 1., empty)
		var group_center := (
			subjects[0].position.lerp(subjects[1].position, 0.5) + Vector3.UP * height * 0.77
		)
		if k == H.GUINEAFOWL:
			# Follow one bird as the flock splits around the trail.
			group_center = group_center.lerp(subjects[0]._ear(), smoothstep(42., 56., i))
		aim = aim.lerp(group_center, 0.32)
		camera.look_at(aim)
		forest.wildlife.voices.mix(eye, DT)
		for voice in forest.wildlife.voices._pool:
			if voice.started and not heard.has(voice.stream):
				heard[voice.stream] = true
				print("Cue ", voice.stream.resource_path, " ", i)
		await RenderingServer.frame_post_draw
	for actor in subjects:
		actor.free()
	subjects.clear()
