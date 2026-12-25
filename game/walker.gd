extends CharacterBody3D

const RADIUS := 0.29
const EYE := 1.65
const LOW := 1.05
const STEP_DURATION := 0.22
const START := Vector3(0, 0.55, 31)
var camera := Camera3D.new()
var hull := CollisionShape3D.new()
var keys := {}
var pending_jump := false
var body := preload("res://player_body.gd").new()
var step_motion := true
var _impact := 0.0
var _settle := 0.0
signal step(at: Vector3)
signal command(key: int)
signal listen


func _ready():
	collision_layer = 2
	floor_snap_length = 0.38
	floor_max_angle = deg_to_rad(50)
	floor_constant_speed = true
	hull.shape = CapsuleShape3D.new()
	hull.shape.radius = RADIUS
	add_child(hull)
	camera.near = 0.055
	camera.far = 110
	camera.fov = 67
	add_child(camera)
	add_child(body)
	recover()


func recover():
	position = START
	camera.position.z = 0.0
	rotation = Vector3.ZERO
	camera.rotation.x = deg_to_rad(-7.5)
	set_height(EYE)
	body.reset()
	velocity = Vector3.ZERO
	clear_keys()


func set_height(eye: float):
	camera.position.y = eye
	hull.shape.height = eye + 0.15
	hull.position.y = hull.shape.height * 0.5


func clear_keys():
	keys.clear()
	pending_jump = false
	_settle = 0.0
	camera.v_offset = 0.0


# Camera-only displacement keeps the capsule, head clearance and mouse aim stable.
func _settle_step(delta: float):
	if _settle <= 0.0:
		return
	_settle = maxf(0.0, _settle - delta)
	var phase := 1.0 - _settle / STEP_DURATION
	# A short heel compression and a smaller, slower release.
	var dip := smoothstep(0.0, 0.28, phase) * (1.0 - smoothstep(0.28, 0.78, phase))
	var lift := smoothstep(0.57, 0.80, phase) * (1.0 - smoothstep(0.80, 1.0, phase))
	camera.v_offset = _impact * (0.16 * lift - dip)


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_keys()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		listen.emit()
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-e.screen_relative.x * 0.0022)
		camera.rotation.x = clampf(camera.rotation.x - e.screen_relative.y * 0.0022, -1.53, 1.53)
	if e is InputEventKey and not e.echo:
		var k = e.physical_keycode if e.physical_keycode else e.keycode
		if not e.pressed:
			keys.erase(k)
			return
		keys[k] = true
		match k:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				clear_keys()
			KEY_R:
				recover()
			KEY_B:
				step_motion = not step_motion
				_settle = 0.0
				camera.v_offset = 0.0
			KEY_SPACE:
				pending_jump = is_on_floor()
			_:
				command.emit(k)


func _physics_process(delta):
	var eye := camera.position.y
	var crouch := keys.has(KEY_C)
	if not crouch and eye < EYE:
		crouch = test_move(global_transform, Vector3.UP * (EYE - eye))
	set_height(move_toward(eye, LOW if crouch else EYE, 3.4 * delta))
	var dir := Vector3(
		int(keys.has(KEY_D)) - int(keys.has(KEY_A)), 0, int(keys.has(KEY_S)) - int(keys.has(KEY_W))
	)
	var speed := 0.85 if crouch else (4.2 if keys.has(KEY_SHIFT) else 1.65)
	var v := basis * dir.normalized() * speed
	velocity.x = v.x
	velocity.z = v.z
	if pending_jump and is_on_floor():
		velocity.y = 3.25
	else:
		velocity.y -= 12.0 * delta
	pending_jump = false
	var before := position
	move_and_slide()
	# Lean the viewpoint forward within the capsule to see past the chest.
	var low := inverse_lerp(EYE, LOW, camera.position.y)
	camera.position.z = -(0.267 + low * 0.008) * smoothstep(0.35, 1.35, -camera.rotation.x)
	var contact := body.advance(delta, position - before, is_on_floor(), low, speed > 2)
	if contact >= 0:
		if step_motion:
			_impact = 0.005 if crouch else (0.016 if speed > 2 else 0.011)
			_settle = STEP_DURATION
		step.emit(body.joints[contact])
	_settle_step(delta)
	if position.y < -4.0:
		recover()
