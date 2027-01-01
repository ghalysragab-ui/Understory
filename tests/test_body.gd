extends SceneTree
## Run with godot --headless --path game --fixed-fps 60 --script ../tests/test_body.gd
var player := preload("res://walker.gd").new()
var failed := false
var planted := -1
var anchor := Vector3.ZERO
var steps := 0


class Load:
	func busy() -> bool:
		return true

	func can_sprint() -> bool:
		return false

	func speed_limit(_sprinting := false) -> float:
		return .72

	func can_step(_motion: Vector3) -> bool:
		return true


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
		{KEY_C: true, KEY_D: true, KEY_S: true, KEY_SHIFT: true},
		{KEY_D: true},
		{KEY_A: true, KEY_W: true}
	]:
		var high := 0.0
		player.keys = keys
		var sprint: bool = keys.has(KEY_SHIFT) and not keys.has(KEY_C)
		var low_run: bool = keys.has(KEY_C) and keys.has(KEY_SHIFT)
		var expected_gain := 2.25 if sprint else 1.0
		var speed := 6.3 if sprint else 2.55
		if keys.has(KEY_C):
			expected_gain = .65 if low_run else .22
			speed = 2.05 if low_run else .88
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
		if low_run:
			check(steps - start == 7, "Short strides during a crouch sprint")
			check(is_equal_approx(player.body._run, .45), "Lowered arm pump")
			check(is_equal_approx(player.camera.position.y, player.LOW), "Low running stance")
			check(is_equal_approx(player._impact, .0065), "Reduced running dip")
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
	var sway := 0.
	player.keys[KEY_W] = true
	for i in 32:
		await physics_frame
		sway = maxf(sway, absf(player.camera.h_offset))
	check(sway > .004 and sway <= .009, "Small lateral weight transfer")
	player.clear_keys()
	check(is_zero_approx(player.camera.h_offset), "Pause clears the sway")
	flat = steps
	player.pending_jump = true
	player.keys[KEY_W] = true
	for frame in 25:
		await physics_frame
	check(steps == flat and not player.is_on_floor(), "No steps while airborne")
	player.recover()
	for i in 2:
		check(player.body.joints[i].distance_to(player.START) < 0.18, "Reset body with player")
	player.step.disconnect(land)
	await check_low_run()
	await check_footing()
	if not failed:
		print("PASS foot locking, visible hands and feet, eight gaits, transitions, jump, stop and reset")
	quit(1 if failed else 0)


func check_low_run() -> void:
	player.keys = {KEY_W: true, KEY_C: true, KEY_SHIFT: true}
	for frame in 30:
		await physics_frame
	if DisplayServer.get_name() != "headless":
		# Both mouse events land before physics updates. The camera must
		# already be clear of the chest when looking straight down.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var look := InputEventMouseMotion.new()
		look.screen_relative = Vector2.DOWN * 650.
		player._input(look)
		check(player.camera.position.z < -.26, "Lean over the jacket immediately")
		look.screen_relative = Vector2.UP * 650.
		player._input(look)
		check(is_zero_approx(player.camera.position.z), "Return to level view immediately")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.keys.erase(KEY_SHIFT)
	await physics_frame
	check(is_equal_approx(player.velocity.length(), .88), "Release Shift to sneak")
	player.focus_mode = true
	player.keys[KEY_SHIFT] = true
	await physics_frame
	check(is_equal_approx(player.velocity.length(), .88), "No sprint during focus")
	check(is_equal_approx(player.noise_gain(), .22), "No sprint gain during focus")
	player.focus_mode = false
	player.porter = Load.new()
	player.pending_jump = true
	await physics_frame
	check(is_equal_approx(player.velocity.length(), .72), "Load overrides crouch sprint")
	check(player.is_on_floor() and not player.pending_jump, "No jump with load")
	check(is_equal_approx(player.noise_gain(), .22), "Loaded step is not a sprint")
	player.porter = null
	await physics_frame
	check(is_equal_approx(player.velocity.length(), 2.05), "Low run resumes after unloading")
	player.keys.erase(KEY_C)
	for frame in 30:
		await physics_frame
	check(is_equal_approx(player.velocity.length(), 6.3), "Release C to sprint")
	check(is_equal_approx(player.camera.position.y, player.EYE), "Stand while sprinting")
	# Enter the low run from each part of a full sprint stride. The
	# trailing knee must not intersect the floor while the hips lower.
	for offset in 14:
		player.recover()
		player.position.y = 0.
		player.keys = {KEY_W: true, KEY_SHIFT: true}
		for frame in 30 + offset:
			await physics_frame
		player.keys[KEY_C] = true
		for frame in 24:
			await physics_frame
			var knees := player.body.joints
			check(minf(knees[2].y, knees[3].y) > .085, "Knee clipped during crouch sprint")
	player.clear_keys()


func check_footing() -> void:
	# Briefly queue a jump before touching down, then verify that holding
	# the key cannot trigger another takeoff on the next contact.
	player.position = Vector3(0., .048, 0.)
	player.velocity = Vector3.DOWN
	await physics_frame
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = KEY_SPACE
	player._input(event)
	for i in 14:
		await physics_frame
	check(player.position.y > .21 and not player.is_on_floor(), "Jump buffered at touchdown")
	for i in 48:
		await physics_frame
	check(player.is_on_floor(), "A single press gives one jump")
	player.clear_keys()
	var ramp := StaticBody3D.new()
	var surface := CollisionShape3D.new()
	surface.shape = BoxShape3D.new()
	surface.shape.size = Vector3(4, .12, 3)
	ramp.add_child(surface)
	ramp.rotation.x = .19
	ramp.position = Vector3(8, .65, 0)
	root.add_child(ramp)
	player.position = ramp.position + Vector3.UP * .18
	player.body.reset()
	for i in 40:
		await physics_frame
	for i in 2:
		var boot: Node3D = player.body._parts[i].foot
		check(boot.global_basis.y.dot(ramp.global_basis.y) > .999, "Boot follows incline")
