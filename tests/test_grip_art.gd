extends SceneTree
## Optional -- --capture saves native frames of the handoff between poses.
const Walker := preload("res://walker.gd")
const Art := preload("res://gear_art.gd")
const Haul := preload("res://haul_arms.gd")
const SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const DT := 1. / 60.
var player: Walker
var art := Art.new()
var failed := false
var capture := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	var forest = load("res://walk.tscn").instantiate() if capture else Node3D.new()
	root.add_child(forest)
	if capture:
		player = forest.player
		art.setup(forest)
	else:
		player = Walker.new()
		forest.add_child(player)
		art.setup({"player": player})
	player.set_physics_process(false)
	forest.add_child(art)
	art.set_process(false)
	await physics_frame
	player.body.reset()
	check(art._grip == null, "No new mesh for free hands")
	show_item(1)
	check_pose(true)
	var grip := art._grip.mesh
	check(grip.get_surface_count() == 1, "Single shared hand surface")
	check(grip.get_aabb().end.z < 70., "Near plane clearance")
	await shot("standing")
	var watch := player.body._parts[0].forearm.global_position as Vector3
	stride(19, false)
	check(art._sway.length() > .5, "Arm follows gait")
	check(watch.distance_to(player.body._parts[0].forearm.global_position) > .07, "Watch arm still moving")
	await shot("walk")
	look_down()
	await shot("walk-down")
	player.camera.rotation.x = -.13
	player.camera.position.z = 0.
	show_item(2)
	stride(23, true)
	check(art._sway.y > 8. and art._lean > 0., "Sprint carry")
	check(art._grip.mesh == grip, "Styles share grip")
	await shot("run")
	look_down()
	check_pose(true)
	await shot("run-down")
	player.body.reset()
	art._process(.4)
	await shot("down")
	art.set_focus(1., 1.)
	player.camera.rotation.x = -.13
	player.camera.position.z = 0.
	player.camera.fov = 47.
	art._process(.2)
	check(art._focus == 1. and art._energy == 1., "Focus pose")
	await shot("focus")
	player.camera.fov = 67.
	look_down()
	show_item(0)
	check_pose(false)
	await shot("free")
	var cradle: ArrayMesh
	for item in [1, 3, 2, 4, 10, 11, 2, 0]:
		show_item(item)
		check_pose(item != 0)
		if item in [3, 4, 11]:
			if not cradle:
				cradle = art._grip.mesh
				check(cradle != grip, "Separate upright and cupped hand poses")
				check(cradle.get_surface_count() == 1 and cradle.get_aabb().end.z < 70.,
					"Cupped hand stays behind the near plane")
			check(art._grip.mesh == cradle, "Long styles share the cupped hand")
		elif item:
			check(art._grip.mesh == grip, "Switching back restores the upright hand")
	var arms := Haul.new()
	player.add_child(arms)
	arms.setup(player)
	player.recover()
	var forward := -player.global_basis.z
	var grip_at := player.position + forward * 1.2 + Vector3.UP * .46
	arms.pose("drag", grip_at, forward, .5, DT)
	check(not art.visible and arms.visible, "Hauling takes over")
	for i in 2:
		check(not player.body._parts[i].hand.visible, "No loose hand during haul")
		check(arms._arms[i].forearm.cast_shadow != SHADOW, "Solid sleeves while hauling")
		check(arms._arms[i].drag.is_visible_in_tree(), "Sling hold")
	var cart := preload("res://forest/wheelbarrow.gd").new()
	forest.add_child(cart)
	cart.setup()
	cart.global_transform = player.global_transform.translated(forward * 1.38)
	for i in 26:
		cart.roll(.01, true)
		arms.pose("push", cart.grip(0.), forward, .7, DT)
	for i in 2:
		check(arms._arms[i].push.is_visible_in_tree() and not arms._arms[i].drag.visible, "Cart hold")
		check(not player.body._parts[i].forearm.visible and not art.visible, "No extra cart sleeve")
	player.camera.rotation.x = -.79
	player.camera.position.z = -.09
	await shot("push")
	cart.hide()
	arms.pose("", Vector3.ZERO, forward, 0., DT)
	show_item(1)
	check_pose(true)
	check(not arms.visible, "Haul released")
	check(art._grip.mesh == grip, "No rebuild on re-equip")
	await shot("return")
	forest.remove_child(art)
	check(player.body._parts[1].hand.cast_shadow != SHADOW, "Removing gear restores hand")
	art.free()
	if not failed:
		print("PASS Grip across walk, run, focus, downward look, free hands, hauling and return")
	quit(1 if failed else 0)


func show_item(item: int) -> void:
	art.show_gear(item, 1 if item == 2 else 0)
	art.set_process(false)


func check_pose(held: bool) -> void:
	check(art._grip.is_visible_in_tree() == held, "Single illustrated hand on all styles")
	if art.visible:
		check((art._material.get_shader_parameter("carry_height") > 0.) == held, "Resting pose")
	for side in 2:
		for part in ["arm", "forearm", "hand"]:
			var mesh: MeshInstance3D = player.body._parts[side][part]
			check(mesh.visible and (mesh.cast_shadow == SHADOW) == (held and side == 1), "Free arm ownership")
	check(player.body._hour_hand.is_visible_in_tree(), "Watch stays visible")


func stride(frames: int, run_fast: bool) -> void:
	for i in frames:
		var travel := -player.global_basis.z * (Walker.SPRINT if run_fast else Walker.WALK) * DT
		player.position += travel
		player.body.advance(DT, travel, true, 0., run_fast)
		art._process(DT)


func look_down() -> void:
	player.camera.rotation.x = -1.52
	player.camera.position.z = -.267
	art._process(DT)


func shot(label: String) -> void:
	if not capture:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/fall")
	DirAccess.make_dir_recursive_absolute(dir)
	var file := dir.path_join("grip-" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, "Save " + label)
