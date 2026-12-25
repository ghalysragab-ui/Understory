extends SceneTree
## godot --headless --path game --fixed-fps 30 --script ../tests/test_surface_light.gd
## Append -- --capture on a display to stage the same landing, spray and
## moonlit animal under all three viewing modes. No save data is written.
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Trade := preload("res://trade.gd")
const Instruments := preload("res://ui/instruments.gd")
var world
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	if not condition:
		errors += 1
		push_error(label)


func run() -> void:
	check(ProjectSettings.get_setting("shader_globals/field_vision").value == 0., "Normal sight by default")
	turns()
	world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	world.player.set_physics_process(false)
	world.wildlife.set_physics_process(false)
	world.set_process(false)
	world.player.body.hide()
	world.wildlife.hide()
	world.minimap.hide()
	await physics_frame
	water()
	if "--capture" in OS.get_cmdline_user_args():
		await render()
	if errors == 0:
		print("PASS directional spray, droplet return, bounded rings, living coats, turning and flight")
	quit(1 if errors else 0)


func turns() -> void:
	var masks := {}
	for k in H.IDS.size():
		var actor := Animal.new()
		actor.kind = k
		actor._rebuild_rig()
		var coat: Vector4 = actor.rig._material.get_shader_parameter("moon_mark")
		check(coat.w > 0. and coat.is_finite(), H.IDS[k] + " living coat")
		masks[coat.w] = true
		var turn := actor._balance(.08, .4, 0.)
		check(actor.rig.steer > 0. and turn > 0., "Positive turn")
		actor.rig.animate(.8, actor._phase, turn, .4, 0.)
		check(actor.position == Vector3.ZERO and actor.rig.transform.is_finite(), "Pose independent of controller")
		if k == H.HOG:
			var outside: float = actor.rig._body.rotation.z
			actor._balance(.33, -1., 0.)
			actor.rig.animate(.8, actor._phase, turn, .4, 0.)
			check(actor.rig._body.rotation.z < outside, "Shoulders lean into bend")
		if k == H.HORNBILL:
			actor._flight = 1.
			actor.speed = 5.
			actor._balance(.1, 0., .3)
			actor.rig.animate(.8, .3, .8, 1., 1.)
			var rising: float = actor.rig._chest.rotation.x
			actor._balance(.1, 0., -.3)
			actor.rig.animate(.8, .3, .8, 1., 1.)
			check(actor.rig._chest.rotation.x < rising, "Flight follows descent")
		actor.free()
	check(masks.size() == 7, "Distinct coat patterns")
	var portrait := Animal.model(H.HOG)
	var mark = portrait._material.get_shader_parameter("moon_mark")
	check(mark == null or mark == Vector4.ZERO, "Static model is cold")
	portrait.free()


func water() -> void:
	var at := Vector3(world.river_x(16.95) - 2.35, 0., 16.95)
	at.y = world.height_at(at.x, at.z)
	world.player.velocity = Vector3(0., 0., -1.)
	world._step(at)
	check(world.last_surface == "water" and world.spray.visible, "Wet step creates spray")
	var slow: int = world.spray.multimesh.visible_instance_count
	world.flow(.62)
	check(not world.spray.visible and world._ripples, "Rings outlast falling drops")
	world.player.velocity = Vector3(0., 0., -5.)
	world._step(at)
	world.flow(.083)
	var count: int = world.spray.multimesh.visible_instance_count
	check(count > slow, "More displaced water at speed")
	var center := Vector3.ZERO
	for i in count:
		var drop = world.spray._drops[count - 1 - i]
		var pos: Vector3 = drop.origin + drop.speed * drop.age
		pos.y -= 4.905 * drop.age * drop.age
		# The dummy renderer discards MultiMesh transforms. On a real
		# display also verify the submitted vertices follow these arcs.
		if DisplayServer.get_name() != "headless":
			var projected: Vector3 = world.spray.multimesh.get_instance_transform(i).origin
			check(pos.is_equal_approx(projected), "Submitted droplet follows its trajectory")
		check(pos.y > 0. and pos.y < .4, "Airborne droplets above water")
		center += pos - at
	check(center.z < 0., "Foot velocity carries spray forward")
	for i in 12:
		world._step(at)
	world.flow(.04)
	check(world.spray.multimesh.visible_instance_count == world.spray.LIMIT, "Spray pool bounded")
	for mat in [world.water, world.pool_mat]:
		check(mat.get_shader_parameter("ring_count") == 8, "Both surfaces receive capped ripple stack")
		check(mat.get_shader_parameter("impulses")[0].y == -5., "Direction preserved through reuse")
	world.flow(2.)
	check(not world.spray.visible and not world._ripples, "Still surface after expiry")
	world._step(world.player.START)
	check(not world.spray.visible, "No spray on the landing")


func render() -> void:
	var lens: Camera3D = world.player.camera
	lens.fov = 63.
	await capture("river", Vector3(.4, 2, 29.4), Vector3(8., 1., 19.), 18.25)
	await capture("forest", Vector3(-2.4, 1.94, 24.), Vector3(-6.8, 1.7, 13.), 7.15)
	var z := 16.95
	var x: float = world.river_x(z) - 2.35
	world.player.velocity = Vector3(1., 0., -4.)
	world._step(Vector3(x, world.height_at(x, z), z))
	world.flow(.124)
	await capture("splash", Vector3(x, 1.35, z + .61), Vector3(x, .02, z - .1), 10.15)
	var actor := Animal.new()
	world.add_child(actor)
	actor.kind = H.HOG
	actor.forest = world
	actor.position = actor._floor(Vector3(-31.6, 0., .2))
	actor._shadow()
	actor._rebuild_rig()
	actor.rotation.y = 2.28
	actor.rig.animate(2.8, .72, .28, .45, 0.)
	var target := actor.position + Vector3.UP * .41
	var eye := target + Vector3(.77, .23, 1.78)
	lens.fov = 37
	var lens_ui := Instruments.new()
	var book := Trade.new()
	world.add_child(lens_ui)
	lens_ui.setup({"ledger": book, "active": true, "panel": {"trading": false}, "world": world, "_modal": false})
	for mode in 3:
		book.vision = mode
		lens_ui.refresh()
		await capture(["hog", "night", "thermal"][mode], eye, target, 22.)


func capture(label: String, eye: Vector3, to: Vector3, hour: float) -> void:
	world.clock.set_hour(hour)
	world.player.camera.global_position = eye
	world.player.camera.look_at(to)
	world.palette.apply(world.clock, eye, null)
	world.stream_ground(eye)
	for i in 2:
		await RenderingServer.frame_post_draw
	var output := ProjectSettings.globalize_path("res://../build/field/")
	DirAccess.make_dir_recursive_absolute(output)
	check(root.get_texture().get_image().save_png(output + "after-" + label + ".png") == OK, label)
