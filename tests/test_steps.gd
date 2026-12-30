extends SceneTree
## Run real capsule sweeps across steps and the same geometry used by the forest.
const Walker := preload("res://walker.gd")
const Stand := preload("res://forest/stand.gd")
const Timber := preload("res://forest/trees.gd")
var player := Walker.new()


class LevelTrail:
	extends Stand

	func height_at(_x: float, _z: float) -> float:
		return 0.

	func path_distance(_x: float, _z: float, _original := false) -> float:
		return 8.


var patch := LevelTrail.new()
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
	patch.box_at(Vector3(-14, .185, 0), Vector3(2, .37, .3))
	var stone := Timber.new(Stand.SEED)
	stone.dome(Vector3.ZERO, Vector3.ONE, Color.WHITE, 8, 0.2)
	for index in stone.idx:
		patch.rock_faces.append(stone.v[index])
	patch.rng.seed = 5621
	patch.rock(28, 0, 0.2)
	patch.rock(32, 0, 0.31)
	patch.rock(36, 0, 1.04)
	var tree := Timber.new(608)
	tree.plank(Vector3.ZERO, 0., 1.22, 3.2, 0.32, Timber.ROOT)
	patch.root_collisions(tree, Vector3(-7, 0, 0), 0., 1., 1.)
	await physics_frame
	await trial("Short step", 0, false, false, false, true)
	await trial("High step", 4, false, false, false, true)
	await trial("High step at speed", 4, false, false, true, true)
	await trial("Narrow high lip", -14, false, false, false, true)
	await trial("Narrow high lip at speed", -14, false, false, true, true)
	await trial("Too tall", 8, false, false, false, false)
	await trial("With jump", 8, true, false, true, true)
	await trial("Wall", 12, true, false, true, false)
	await trial("Low ceiling", 16, false, false, false, false)
	await trial("Crouch", 20, false, true, false, true)
	await trial("Crouch sprint", 20, false, true, true, true)
	await trial("Tall when crouched", 4, false, true, false, false)
	await trial("Tall during crouch sprint", 4, false, true, true, false)
	await trial("Trunk", 24, false, false, true, false)
	await trial("Small stone", 28, false, false, false, true)
	await trial("River rock", 32, false, false, true, true)
	await trial("Boulder", 36, false, false, false, false)
	await trial("Buttress tip", -4.48, false, false, false, true)
	await trial("Middle buttress", -5.78, false, false, false, false)
	check_stone_angles()
	if failures == 0:
		print("PASS automatic step, jump threshold, crouch and ceiling, stones, trunk and curved buttress")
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


# Approach the narrow ridge between adjoining stone faces from every side.
# One straight crossing cannot detect a snag that only occurs on a seam.
func check_stone_angles():
	player.set_physics_process(false)
	var passed := 0
	for x in [28., 32.]:
		for i in 16:
			var angle := TAU * i / 16.
			var direction := Vector3.FORWARD.rotated(Vector3.UP, angle)
			var center := Vector3(x, 0., 0.)
			for brisk in [true, false]:
				player.recover()
				player.position = center - direction * 1.1 + Vector3.UP * 0.016
				player.rotation.y = angle
				player.body.reset()
				for j in 12:
					player._physics_process(1. / 60.)
				player.keys[KEY_W] = true
				if brisk:
					player.keys[KEY_SHIFT] = true
				for tick in 112:
					player._physics_process(1. / 60.)
					if (player.position - center).dot(direction) > 0.93:
						passed += 1
						break
				check(
					(player.position - center).dot(direction) > 0.93,
					"Blocked at %s, angle %d, brisk %s" % [x, i, brisk]
				)
	print("Crossed ", passed, " of 64 stone approaches")
