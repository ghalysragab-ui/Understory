extends "capture_animals.gd"
## In each row the camera stays fixed. Two different adults at nominal scale
## and a juvenile at 62% are staged on the same piece of actual trail.
## godot --path game --resolution 768x432 --fixed-fps 30 --script ../tests/capture_growth.gd
const POSES := [
	[H.CHIMP, Vector2(-32., .4), .542, 2.59, .386, 2.29, -.043],
	[H.LHOEST, Vector2(-31.97, -.35), .201, 1.196, .34, -2.076, -.151],
	[H.PLUMED, Vector2(-31.9, .4), .208, .945, .48, 2.094, -.018],
	[H.BONGO, Vector2(-32., .4), .961, 4.246, .379, -2.067, .086],
	[H.LEOPARD, Vector2(-29., 8.9), .379, 2.64, .22, -2.126, -.049],
]
const VARIANTS := [Vector3(-.86, -.93, -.65), Vector3(.929, .864, .861), Vector3(.47, .11, .27)]
var sheet: Image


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
	lens.near = .012
	lens.fov = 31.
	forest.clock.select_preset(2)
	forest.clock.advance(3.)
	await physics_frame
	await physics_frame
	for row in POSES.size():
		for column in 3:
			await compare(row, column)
	quit(0 if sheet.save_jpg(OUT + "growth.jpg", .96) == OK else 1)


func compare(row: int, column: int):
	var pose: Array = POSES[row]
	var at: Vector2 = pose[1]
	var d: float = pose[3]
	var bearing: float = pose[4]
	var subject := Animal.new()
	forest.add_child(subject)
	subject.forest = forest
	subject.kind = pose[0]
	var pos := subject._floor(Vector3(at.x, 0., at.y))
	subject.position = pos
	subject.size = .62 if column == 2 else 1.
	subject._shadow()
	subject.rotation.y = bearing + pose[5]
	# Tilt the whole animal onto the trail without needing to simulate a group.
	var span: float = H.WIDTH[subject.kind] * 1.7
	var front := subject._floor(pos - subject.basis.z * span)
	var back := subject._floor(pos + subject.basis.z * span)
	var left := subject._floor(pos - subject.basis.x * span)
	var right := subject._floor(pos + subject.basis.x * span)
	subject.rotation.x = atan2(front.y - back.y, span * 2.)
	subject.rotation.z = atan2(right.y - left.y, span * 2.)
	subject.rig = Animal.model(subject.kind, VARIANTS[column], column == 2)
	subject.add_child(subject.rig)
	subject.rig.scale *= subject.size
	subject.rig.appetite = 0.
	subject.rig.animate(2.781, 2.32, 0., .856, 0.)
	var aim: Vector3 = (
		pos + Vector3.UP * pose[2] + Vector3(cos(bearing), 0., -sin(bearing)) * pose[6] * d
	)
	lens.position = aim + Vector3(sin(bearing), .134, cos(bearing)) * d
	lens.look_at(aim)
	forest.player.position = lens.position - Vector3.UP * forest.player.EYE
	forest.stream_ground(pos)
	for i in 4 if column == 0 else 2:
		await RenderingServer.frame_post_draw
	var photo := root.get_texture().get_image()
	var dim := photo.get_size()
	if not sheet:
		sheet = Image.create(dim.x * 3, dim.y * POSES.size(), false, photo.get_format())
	sheet.blit_rect(photo, Rect2i(Vector2i.ZERO, dim), Vector2i(column, row) * dim)
	print(H.IDS[pose[0]], " growth portrait ", column)
	subject.free()
