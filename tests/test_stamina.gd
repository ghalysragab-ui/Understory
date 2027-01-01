extends SceneTree
## Exercise the real Walker on a long level path and against a solid wall.
## godot --headless --path game --fixed-fps 60 --script ../tests/test_stamina.gd
var player := preload("res://walker.gd").new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func slab(center: Vector3, dimensions: Vector3) -> void:
	var pad := StaticBody3D.new()
	var body := CollisionShape3D.new()
	body.shape = BoxShape3D.new()
	body.shape.size = dimensions
	body.position = center
	pad.add_child(body)
	root.add_child(pad)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	slab(Vector3.DOWN*.5,Vector3(300,1,300))
	slab(Vector3(0.,1.,33.), Vector3(20.,2.,1.))
	root.add_child(player)
	var hz := Engine.physics_ticks_per_second
	await ticks(hz)
	player.keys[KEY_SHIFT] = true
	await ticks(hz)
	check(player.stamina == 1., "Holding Shift at rest costs nothing")
	player.keys[KEY_W] = true
	await ticks(7*hz)
	check(absf(player.stamina - .5) < .003 and is_equal_approx(player.velocity.length(),player.SPRINT), "Half reserve")
	await ticks(7*hz+3)
	check(player.exhausted and player.stamina == 0., "Empty at fourteen seconds")
	check(is_equal_approx(-player.velocity.z, player.WALK) and player.noise_gain() == 1., "Falls back to walking")
	await ticks(hz*3)
	check(player.exhausted and player.stamina > .2 and player.stamina < player.RESUME_STAMINA, "Walk restores the reserve")
	await ticks(hz)
	check(not player.exhausted and is_equal_approx(-player.velocity.z,player.SPRINT), "Sustained input resumes after recovery")
	player.clear_keys()
	await ticks(hz*6)
	check(player.stamina == 1. and not player.exhausted, "Full recovery while resting")
	player.keys = {KEY_C:true, KEY_W:true, KEY_SHIFT:true}
	await ticks(hz*3)
	check(is_equal_approx(-player.velocity.z,player.CROUCH_SPRINT) and player.noise_gain() == .65, "Low sprint gait")
	check(absf(player.stamina - (1. - 3./18.)) < .003, "Low sprint costs")
	player.recover()
	await ticks(hz)
	player.focus_mode = true
	player.keys = {KEY_SHIFT:true, KEY_S:true}
	await ticks(hz)
	check(player.stamina == 1., "Shift has no sprint cost in focus")
	player.focus_mode = false
	await ticks(hz)
	check(player.velocity.is_zero_approx() and player.stamina == 1., "Cannot exhaust against a wall")
	player.keys = {KEY_SHIFT:true, KEY_A:true, KEY_W:true}
	await ticks(hz)
	check(absf(player.stamina - (1. - 1./14.)) < .003, "Diagonal and forward cost match")
	player.stamina = .3
	player.exhausted = true
	player.recover()
	check(player.stamina == 1. and not player.exhausted and not player.keys, "Recovery resets gait and reserve")
	if not failed:
		print("PASS sprint cycles, stationary refill, crouch, focus, obstacles, diagonal travel and recovery")
	quit(int(failed))
