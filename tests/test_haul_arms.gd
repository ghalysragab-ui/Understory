extends SceneTree
## Run headless or use desktop --resolution 1280x720 -- --capture.
const Arms := preload("res://haul_arms.gd")
const Barrow := preload("res://forest/wheelbarrow.gd")
const H := Barrow.Resting.H
const DT := 1. / 60.
var arms := Arms.new()
var cart := Barrow.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var forest = load("res://walk.tscn").instantiate() if capture else Node3D.new()
	root.add_child(forest)
	var player := preload("res://walker.gd").new() if not capture else forest.player as CharacterBody3D
	if not capture:
		forest.add_child(player)
	player.set_physics_process(false)
	player.add_child(arms)
	arms.setup(player)
	forest.add_child(cart)
	cart.setup()
	await physics_frame
	player.rotation.y = 0. if capture else .64
	player.body.reset()
	var forward: Vector3 = -player.global_basis.z
	cart.global_basis = player.global_basis
	cart.global_position = player.global_position + forward * 1.38
	for i in 26:
		cart.roll(.01, true)
		arms.pose("push", cart.grip(0.), forward, .7, DT)
		for j in 2:
			var grip := cart.grip(-1. if j == 0 else 1.)
			var hand: Node3D = arms._arms[j].push
			check(hand.global_position.distance_to(grip) < .001, "Grip follows lift")
			check(hand.is_visible_in_tree() and not player.body._parts[j].arm.visible, "One pair of arms")
			check(player.body.joints[4 + j].distance_to(grip) < .001, "Foliage follows hand")
	if capture:
		await shot(player.camera, -.79, "push")
		await shot(player.camera, -1.17, "push-down")
	cart.rotate_object_local(Vector3.BACK, .17)
	arms.pose("push", cart.grip(0.), -cart.global_basis.z, .4, DT, cart.global_basis.x)
	for j in 2:
		var grip := cart.grip(-1. if j == 0 else 1.)
		check(arms._arms[j].push.global_position.distance_to(grip) < .001, "Grip on slope")
	cart.hide()
	var load_body := Barrow.Resting.new()
	var kind := H.HOG
	forest.add_child(load_body)
	load_body.setup({"kind":kind, "young":false, "grams":H.MASS_MG[kind] * .001,
		"id":H.IDS[kind] + "/5436"})
	load_body.global_basis = player.global_basis
	load_body.global_position = player.global_position + forward * (1.05 + load_body.dimensions.z * .39)
	var end := load_body.to_global(load_body.dimensions * Vector3(0., .46, .31))
	var first := Vector3.ZERO
	for i in 14:
		player.body._phase = i / 26.
		arms.pose("drag", end, forward, 1., DT)
		var hand: Node3D = arms._arms[0].drag
		if i == 0:
			first = hand.position
		for j in 2:
			var strap: Node3D = arms._arms[j].strap
			var finger: Node3D = arms._arms[j].drag
			check(strap.global_position.distance_to(end) < .001, "Strap reaches attachment")
			check(strap.to_global(Vector3.UP).distance_to(finger.global_position) < .001, "Firm grip")
	check(first.distance_to(arms._arms[0].drag.position) > .03, "Hands respond to steps")
	if capture:
		await shot(player.camera, -.74, "drag")
		await shot(player.camera, -1., "drag-down")
	load_body.global_position -= 3. * forward
	end = player.global_position - forward * 1.1 + Vector3.UP * .17
	arms.pose("drag", end, -forward, 1., DT)
	for j in 2:
		var tail: Node3D = arms._arms[j].tail
		var hand: Node3D = arms._arms[j].drag
		check(hand.position.z < 0. and absf(hand.position.x) > .28, "Keep hands in front")
		check(tail.global_position.distance_to(end) < .001, "Sling reaches rear load")
	if capture:
		await shot(player.camera, -1.15, "behind")
	arms.pose("", Vector3.ZERO, forward, 0., DT)
	for j in 2:
		var parts: Dictionary = player.body._parts[j]
		check(parts.arm.visible and parts.forearm.visible and parts.hand.visible, "Restored arm")
	check(not arms.visible, "Hide hauling pose")
	if not failed:
		print("PASS Two-handed lift, foliage contact, pulling rhythm, strap endpoints and release")
	quit(1 if failed else 0)


func shot(camera: Camera3D, pitch: float, label: String) -> void:
	# Match the standing walker’s forward lean when looking down.
	camera.rotation.x = pitch
	camera.position.z = -.267 * smoothstep(.35, 1.35, -pitch)
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/haul")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("arms-" + label + ".png")
	check(root.get_texture().get_image().save_png(path) == OK, "Capture")
