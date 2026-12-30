extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_lodge.gd
## For rendered views use a windowed run at 1280x720 with -- --capture.
const Lodge := preload("res://forest/lodge.gd")
const Desk := preload("res://forest/trading_desk.gd")
const Trophy := preload("res://trophy_display.gd")
const H := Trophy.H
const OUT := "res://../build/lodge/"

var world
var player
var lodge := Lodge.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func run() -> void:
	world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	var desk := Desk.new()
	world.add_child(desk)
	desk.setup(world)
	world.add_child(lodge)
	lodge.setup(world)
	player = world.player
	world.clock.cycling = false
	world.clock.hour = 18.25
	if "--capture" in OS.get_cmdline_user_args():
		await views()
	else:
		await walk()
	quit(1 if failures else 0)


func views() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	player.set_physics_process(false)
	world.minimap.hide()
	await view("arrival", 0., 31., 0., -7.5)
	await view("porch", -.50, 31.8, -117., 3.)
	await view("empty", 5.1, 34.5, -90., -4.)
	lodge.furnish([1, 3, 2, 4])
	# Optional staged exhibit. The walk test leaves all slots empty.
	var types := [H.ELEPHANT, H.HORNBILL, H.LEOPARD, H.OKAPI, H.CHIMP, H.FRUIT_BAT]
	for i in 6:
		var k: int = types[i]
		var exhibit := Trophy.new()
		lodge.trophy_slots()[i].add_child(exhibit)
		exhibit.setup({"kind": k, "id": H.IDS[k] + "/" + str(i + 1),
			"name": H.NAMES[k], "young": false, "quality": i % 3}, world)
	await view("gallery", 5.1, 34.5, -90., -4.)
	await view("collection", 7.68, 34.5, -90., -5.)
	await view("chair", 7.7, 34.2, 25., -18.)
	await view("table", 5.75, 34.6, -122., -13.)
	world.clock.hour = 23.
	await view("night", 5.1, 34.5, -90., -4.)
	await view("evening", -.50, 31.8, -117., 3.)


func view(label: String, x: float, z: float, yaw: float, pitch: float) -> void:
	player.position = Vector3(x, Lodge.CENTRE.y, z)
	player.rotation.y = deg_to_rad(yaw)
	player.camera.rotation.x = deg_to_rad(pitch)
	for i in 2:
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	check(result.save_png(OUT + label + ".png") == OK, "Save " + label)
	print("Rendered ", label)


func walk() -> void:
	for i in 4:
		await physics_frame
	check(not lodge.inside(player.position), "Spawn outside the cabin")
	check(lodge.trophy_slots().size() == 6, "Six mounting points")
	for spot in 4:
		check(not lodge.can_place(spot, lodge.to_global(Lodge.SPOTS[spot])), "Occupied spot")
		check(lodge.can_place(spot, Lodge.CENTRE), "Free spot")
	for slot in lodge.trophy_slots():
		check((-slot.global_basis.z).dot(Vector3.LEFT) > .99, "Mount faces the entrance")
	lodge.furnish([1, 2, 3, 4])
	await step_to(Vector2(0, 33.95))
	await step_to(Vector2(3.35, 34.42))
	check(not lodge.inside(player.position), "Porch is outside")
	await step_to(Vector2(5.1, 34.5))
	check(lodge.inside(player.position), "Doorway is accessible on foot")
	await step_to(Vector2(8.23, 34.5))
	check(player.test_move(player.global_transform, Vector3.RIGHT * 1.2), "Display collision")
	await step_to(Vector2(5.74, 34.5))
	check(player.test_move(player.global_transform, Vector3.FORWARD * 2.65), "Chair collision")
	lodge.furnish([0, 4, 3, 2])
	await physics_frame
	check(not player.test_move(player.global_transform, Vector3.FORWARD * 2.65), "Cleared chair")
	await step_to(Vector2(5.74, 32.0))
	check(player.test_move(player.global_transform, Vector3.FORWARD), "Window collision")
	await step_to(Vector2(5.74, 34.5))
	await step_to(Vector2(3.1, 34.5))
	await step_to(Vector2(0., 33.8))
	await step_to(Vector2(0., 31.))
	check(not lodge.inside(player.position), "Return to start")
	await step_to(Vector2(4.90, 34.5))
	await walk_behind_cabin()
	if failures == 0:
		print("PASS cabin entrance and return, floor, mounts, furniture, rear path and collisions")


# The standalone terrain scene omits the building. A trail can pass there
# but run into the actual south wall when starting from the title screen.
func walk_behind_cabin() -> void:
	var path: PackedVector2Array = world.route.slice(world.route.find(Vector2(13., 35.)))
	path.reverse()
	player.recover()
	for direction in 2:
		player.keys[KEY_W] = true
		for point in path:
			for tick in Engine.physics_ticks_per_second * 6:
				var to_point: Vector2 = point - Vector2(player.position.x, player.position.z)
				if to_point.length() <= .2:
					break
				player.rotation.y = atan2(-to_point.x, -to_point.y)
				await physics_frame
			if point.distance_to(Vector2(player.position.x, player.position.z)) > .2:
				check(false, "Rear path stopped at %s on the way to %s" % [player.position, point])
				player.clear_keys()
				return
		player.clear_keys()
		path.reverse()


func step_to(goal: Vector2) -> void:
	player.keys[KEY_W] = true
	for i in 160:
		var delta := goal - Vector2(player.position.x, player.position.z)
		if delta.length() < .061:
			break
		player.rotation.y = atan2(-delta.x, -delta.y)
		await physics_frame
		if absf(player.position.y - .55) > .048 or world.surface_at(player.position) != "boards":
			check(false, "Unexpected footing at %s" % player.position)
			break
	player.clear_keys()
	check(goal.distance_to(Vector2(player.position.x, player.position.z)) < .063,
		"Stopped at %s going to %s" % [player.position, goal])
