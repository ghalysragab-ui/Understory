extends SceneTree
## Reproducible comparisons of live eyes, muzzles and brows in the forest.
## godot --path game --resolution 800x600 --fixed-fps 30 --script ../tests/capture_faces.gd
## Run the same script against each revision. Camera offsets are fixed
## relative to the ground or branch, independent of the shape of the head.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const OUT := "res://../build/shots/faces/"
var forest
var lens := Camera3D.new()
var failures := 0


func _initialize():
	run.call_deferred()


func run():
	if DisplayServer.get_name() == "headless":
		push_error("Forest portraits require a rendering display")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.msaa_3d = Viewport.MSAA_4X
	forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.player.body.hide()
	forest.wildlife.set_physics_process(false)
	forest.wildlife.hide()
	forest.minimap.hide()
	forest.add_child(lens)
	lens.current = true
	lens.near = .003
	lens.fov = 23.
	await physics_frame
	await physics_frame
	for layer in forest.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	await portrait(H.GORILLA, Vector2(-31.95, .3), Vector3(.67298, 1.148758, 2.373076), .34, .42, .08)
	await portrait(H.LEOPARD, Vector2(-31.8, .1), Vector3(.5979, .705666, 2.137535), .39, .5, .105, 3)
	await portrait(H.BABOON, Vector2(-31.5, .21), Vector3(.33349, .688603, 1.573839), .27, .54, .09)
	await portrait(H.DUIKER, Vector2(-2.6, 25.25), Vector3(.324132, .699968, 1.32217), .41, .61, .11)
	await portrait(H.MOUSE, Vector2(-31.97, -.35), Vector3(.04541, .04651, .168895), .34, .52, .107)
	await portrait(H.OWL, Vector2(5, 14), Vector3(-.966341, .414728, .16647), -1.44, .283, .03, 3)
	await portrait(H.TURACO, Vector2(5, 14), Vector3(-.501539, .309698, -.10683), -1.53, .92, .03)
	quit(1 if failures else 0)


func portrait(kind: int, at: Vector2, offset: Vector3, bearing: float, yaw: float, up: float, hour := 2):
	forest.clock.select_preset(hour)
	forest.clock.advance(3.)
	var subject := Animal.new()
	forest.add_child(subject)
	subject.kind = kind
	subject.forest = forest
	subject.rig = Animal.model(kind, Vector3(.32, -.14, .31))
	subject.add_child(subject.rig)
	var pos := subject._floor(Vector3(at.x, 0., at.y))
	if kind in H.BIRDS:
		var trees = forest.boughs.nearby(pos, .25)
		if trees.is_empty():
			push_error("Missing portrait tree for " + H.IDS[kind])
			failures += 1
			subject.free()
			return
		pos = trees[0].sample(-2, .68) - Vector3.UP * .012
	else:
		subject._shadow()
	subject.position = pos
	subject.rotation.y = bearing + PI - yaw
	subject.rig.appetite = 0.
	subject.rig._material.set_shader_parameter("moon_mark", Animal.Appearance.moonlight(kind))
	subject.rig.animate(.86, 1.37, 0., .38, 0.)
	lens.position = pos + offset
	lens.look_at(lens.position - Vector3(sin(bearing), up, cos(bearing)))
	forest.player.position = lens.position - Vector3.UP * forest.player.EYE
	forest.stream_ground(pos)
	for frame in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(OUT + H.IDS[kind] + ".png") != OK:
		push_error("Could not save portrait of " + H.IDS[kind])
		failures += 1
	else:
		print("Portrait ", H.IDS[kind], " at ", image.get_size())
	subject.free()
