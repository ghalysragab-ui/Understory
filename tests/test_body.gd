extends SceneTree
## Run with godot --headless --path game --fixed-fps 60 --script ../tests/test_body.gd
var player := preload("res://walker.gd").new()
var failed := false
var planted := -1
var anchor := Vector3.ZERO
var steps := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func _initialize() -> void:
	run.call_deferred()


func land(at: Vector3) -> void:
	var i := 0 if player.body.joints[0] == at else 1
	check(i != planted, "Alternate feet")
	check(absf(at.y) < 0.002, "Sole lands on ground")
	var foot: Node3D = player.body._parts[i].foot
	check(foot.global_position.distance_to(at) < 0.0001, "Impact matches visible sole")
	check(player.body.foot_forward.is_equal_approx(-foot.global_basis.z), "Sole heading")
	steps += 1
	anchor = at
	planted = i


func run() -> void:
	var pad := StaticBody3D.new()
	var body := CollisionShape3D.new()
	body.shape = BoxShape3D.new()
	body.shape.size = Vector3(100, 1, 100)
	body.position.y = -0.5
	pad.add_child(body)
	root.add_child(pad)
	root.add_child(player)
	player.step.connect(land)
	for frame in 50:
		await physics_frame
	check(steps == 0, "No idle footsteps")
	player.camera.rotation.x = -1.52
	await physics_frame
	await physics_frame
	for i in 2:
		check(
			player.camera.is_position_in_frustum(player.body.joints[i]), "Foot visible looking down"
		)
		check(
			player.camera.is_position_in_frustum(player.body.joints[i + 4]),
			"Hand visible looking down"
		)
	for keys in [
		{KEY_W: true},
		{KEY_W: true, KEY_SHIFT: true},
		{KEY_S: true},
		{KEY_C: true, KEY_W: true},
		{KEY_C: true, KEY_W: true, KEY_SHIFT: true},
		{KEY_D: true},
		{KEY_A: true, KEY_W: true}
	]:
		var high := 0.0
		player.keys = keys
		var sprint: bool = keys.has(KEY_SHIFT) and not keys.has(KEY_C)
		var expected_gain := 0.22 if keys.has(KEY_C) else (2.25 if sprint else 1.0)
		var speed := 0.75 if keys.has(KEY_C) else (6.3 if sprint else 2.30)
		var airborne := false
		var start := steps
		planted = -1
		for frame in 120:
			await physics_frame
			if planted == -1:
				continue
			check(is_equal_approx(player.noise_gain(), expected_gain), "Noise matches gait")
			check(
				is_equal_approx(Vector2(player.velocity.x, player.velocity.z).length(), speed),
				"Speed matches gait"
			)
			if sprint and player.body._phase > 0.56:
				if (
					player.body.joints[planted].y > 0.03
					and player.body.joints[1 - planted].y > 0.03
				):
					airborne = true
			else:
				check(player.body.joints[planted] == anchor, "Planted foot slid")
			high = maxf(high, player.body.joints[1 - planted].y)
		check(steps - start >= 3 and steps - start <= 10, "Step cadence")
		if not sprint and not keys.has(KEY_C):
			check(steps - start in [5, 6], "Walk cadence over two seconds")
		check(airborne == sprint, "Only running has a flight phase")
		check(high > 0.05 and high < (0.36 if sprint else 0.18), "Swinging foot lifted")
		player.clear_keys()
		var end := steps
		for frame in 28:
			await physics_frame
		check(steps == end, "No extra contacts after stopping")
		for i in 2:
			check(absf(player.body.joints[i].y) < 0.002, "Both feet settle")
	var flat := steps
	player.pending_jump = true
	player.keys[KEY_W] = true
	for frame in 25:
		await physics_frame
	check(steps == flat and not player.is_on_floor(), "No steps while airborne")
	player.recover()
	for i in 2:
		check(player.body.joints[i].distance_to(player.START) < 0.18, "Reset body with player")
	if not failed:
		print("PASS foot locking, visible hands and feet, seven gaits, jump, stop and reset")
	quit(1 if failed else 0)
