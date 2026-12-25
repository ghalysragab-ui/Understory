extends SceneTree
## Run real capsule sweeps across steps and the same geometry used by the forest.
const Walker := preload("res://walker.gd")
const Stand := preload("res://forest/stand.gd")
const Timber := preload("res://forest/trees.gd")
var player := Walker.new()
var patch := Stand.new()
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)


func run():
	root.add_child(patch)
	patch.add_child(patch.flora)
	patch.box_at(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	patch.add_child(player)
	for i in 6:
		var h: float = [0.14, 0.29, 0.42, 0.84, 0.26, 0.16][i]
		patch.box_at(Vector3(i * 4, h * 0.5, 0), Vector3(2, h, 0.30))
	patch.box_at(Vector3(16, 1.97, 0), Vector3(3, 0.14, 5))
	patch.column(Vector3(24, 0, 0), 0.41, 6.)
	var tree := Timber.new(608)
	tree.plank(Vector3.ZERO, 0., 1.22, 3.2, 0.32, Timber.ROOT)
	patch.root_collisions(tree, Vector3(-7, 0, 0), 0., 1., 1.)
	await physics_frame
	await trial("Short step", 0, false, false, false, true)
	await trial("High step", 4, false, false, false, true)
	await trial("High step at speed", 4, false, false, true, true)
	await trial("Too tall", 8, false, false, false, false)
	await trial("With jump", 8, true, false, true, true)
	await trial("Wall", 12, true, false, true, false)
	await trial("Low ceiling", 16, false, false, false, false)
	await trial("Crouch", 20, false, true, false, true)
	await trial("Tall when crouched", 4, false, true, false, false)
	await trial("Trunk", 24, false, false, true, false)
	await trial("Buttress tip", -4.48, false, false, false, true)
	await trial("Middle buttress", -5.78, false, false, false, false)
	if failures == 0:
		print("PASS automatic step, jump threshold, crouch and ceiling, trunk and curved buttress")
	quit(1 if failures else 0)


func trial(label: String, x: float, jump: bool, crouch: bool, brisk: bool, passes: bool):
	player.recover()
	player.position = Vector3(x, 0.01, 1.65)
	player.body.reset()
	if crouch:
		player.keys[KEY_C] = true
	for i in 24:
		await physics_frame
	player.keys[KEY_W] = true
	if brisk:
		player.keys[KEY_SHIFT] = true
	var peak := 0.
	var eye_step := 0.
	var prev := player.position.y
	var tapped := false
	for i in 320:
		if jump and player.position.z < 1.24 and not tapped:
			player.pending_jump = true
			tapped = true
		await physics_frame
		var head := player.position.y + player.camera.v_offset
		eye_step = maxf(eye_step, absf(head - prev))
		prev = head
		peak = maxf(peak, player.position.y)
		if player.position.z < -1.55:
			break
	print("%s: z %.3f  rise %.3f  camera step %.3f" % [label, player.position.z, peak, eye_step])
	check((player.position.z < -1.5) == passes, "Wrong traversal " + label)
	if passes and not jump:
		check(peak > 0.06, "Walked through obstacle " + label)
		check(eye_step < 0.065, "Abrupt automatic step " + label)
	if not passes:
		check(player.position.z > 0.1, "Clipped wall " + label)
