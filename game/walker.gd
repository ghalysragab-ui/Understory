extends CharacterBody3D

const RADIUS := 0.29
const STEP_PROBE := RADIUS + .05
const EYE := 1.65
const LOW := 1.05
# Metres above the last stable foothold. Higher ledges need a jump.
const STEP_UP := 0.38
const CROUCH_STEP := 0.22
const WALKABLE := 0.643
const STEP_DURATION := 0.22
const WALK := 2.55
const SPRINT := 6.3
const STEALTH := 0.88
const CROUCH_SPRINT := 2.05
const SPRINT_SECONDS := 14.
const LOW_SPRINT_SECONDS := 18.
const RESUME_STAMINA := .35
const REST_DELAY := .75
const STUN_SPEED := .32
const FLIGHT_EDGE := preload("res://forest/country.gd").LIMIT
const START := Vector3(0, 0.55, 31)
var health := preload("res://player_health.gd").new()
var caps := preload("res://forest/caps.gd").new()
var camera := Camera3D.new()
var hull := CollisionShape3D.new()
var keys := {}
var pending_jump := false
var flying := false
var driving := false
var stamina := 1.
var exhausted := false
var _rest_wait := 0.
var body := preload("res://player_body.gd").new()
var step_motion := true
var _impact := 0.0
var _settle := 0.0
var _low_ceiling := false
var _step_base := INF
var _eye_lag := 0.
var _jump_wait := 0.
var _ground_grace := 0.
var _sweep := KinematicCollision3D.new()
signal step(at: Vector3)
signal command(key: int)
signal listen
signal hunt_requested(pressed: bool)
signal action_cancelled
var porter
var focus_mode := false
var steady := false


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
	if porter:
		porter.disconnect_load()
	health.stun = 0.
	flying = false
	stamina = 1.
	exhausted = false
	_rest_wait = 0.
	body.show()
	position = START
	camera.position.z = 0.0
	rotation = Vector3.ZERO
	camera.rotation.x = deg_to_rad(-7.5)
	set_height(EYE)
	body.reset()
	velocity = Vector3.ZERO
	_step_base = INF
	_low_ceiling = false
	_eye_lag = 0.
	clear_keys()


func set_height(eye: float):
	camera.position.y = eye
	hull.shape.height = eye + 0.15
	hull.position.y = hull.shape.height * 0.5


# Keep the eye inside the capsule but ahead of the chest when looking down.
func _lean_camera(low: float):
	if driving:
		camera.position.z = 0.
		return
	camera.position.z = -(0.267 + low * 0.008) * smoothstep(0.35, 1.35, -camera.rotation.x)


func clear_keys():
	action_cancelled.emit()
	keys.clear()
	pending_jump = false
	_jump_wait = 0.
	_ground_grace = 0.
	_settle = 0.0
	camera.v_offset = 0.0
	camera.h_offset = 0.0
	camera.rotation.z = 0.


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
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if focus_mode and e.pressed and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
			command.emit(KEY_UP if e.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			command.emit(KEY_TAB)
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			hunt_requested.emit(e.pressed)
			return
		if not e.pressed:
			return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		listen.emit()
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var gain := .0022 * camera.fov / 67. * (.72 if steady else 1.)
		rotate_y(-e.screen_relative.x * gain)
		camera.rotation.x = clampf(camera.rotation.x - e.screen_relative.y * gain, -1.53, 1.53)
		# Mouse look can draw a new frame before the next physics update.
		if not flying:
			_lean_camera(inverse_lerp(EYE, LOW, camera.position.y))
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
				camera.h_offset = 0.0
				camera.rotation.z = 0.
			KEY_SPACE:
				# Narrow roots and stones can interrupt support for a tick.
				_jump_wait = .105
			_:
				command.emit(k)


# Only try stepping when a steep face is actually stopping a grounded
# stride. Test the entire capsule up, over and down. Looking a foot radius
# beyond contact rejects tall walls before the rounded toe can climb them.
func _step_over(motion: Vector3, crouched: bool) -> bool:
	if motion.is_zero_approx() or not is_on_floor() or velocity.y > 0.:
		return false
	var start := global_transform
	if _step_base == INF:
		if not test_move(start, motion, _sweep, 0.001, false, 4):
			return false
		# A walkable triangle under one toe can mask a second, blocking
		# contact with a buttress at a slope break.
		var blocked := false
		for i in _sweep.get_collision_count():
			var normal := _sweep.get_normal(i)
			if normal.y < WALKABLE and normal.dot(motion.normalized()) < -0.08:
				blocked = true
				break
		if not blocked:
			return false
	var base := global_position.y if _step_base == INF else _step_base
	var room := base + (CROUCH_STEP if crouched else STEP_UP) - global_position.y + 0.006
	if room <= 0.:
		return false
	if test_move(start, Vector3.UP * room, _sweep):
		room = _sweep.get_travel().y - 0.002
	if room <= 0.004:
		return false
	var lifted := start.translated(Vector3.UP * room)
	if test_move(lifted, motion.normalized() * (STEP_PROBE + motion.length()), _sweep):
		motion = _past_edge(lifted, motion, _sweep.get_normal())
		if motion.is_zero_approx():
			return false
	# Land at this tick's horizontal displacement, never snap forward to
	# the end of the probe. Shorten the stride on the first steep lip.
	var stride := motion
	for i in 7:
		var over := lifted.translated(stride)
		if not test_move(over, Vector3.DOWN * (room + 0.06), _sweep):
			return false
		var rise := room + _sweep.get_travel().y
		var facing := _sweep.get_normal().y
		if rise < -0.008 or facing < 0.035:
			return false
		if rise > 0.135:
			stride *= 0.5
			continue
		global_position = over.origin + _sweep.get_travel()
		_step_base = base if facing < WALKABLE else INF
		velocity.y = 0.
		return true
	return false


# On a curved buttress the low edge can be clear just to one side of
# the high ridge. Only take the component of the stride along a clear
# path. Sweep the whole capsule and keep the original height budget.
func _past_edge(lifted: Transform3D, motion: Vector3, normal: Vector3) -> Vector3:
	var side := normal.slide(Vector3.UP).normalized()
	if side.is_zero_approx():
		return Vector3.ZERO
	var direction := motion.normalized()
	var across := direction.cross(side).y
	var shoulder := _sweep.get_position().y > lifted.origin.y + RADIUS
	if absf(across) < (.18 if shoulder else .5):
		return Vector3.ZERO
	var reach := STEP_PROBE + motion.length()
	if normal.y > .025 or shoulder:
		for angle: float in [.35, .68]:
			var turn := direction.rotated(Vector3.UP, signf(across) * angle)
			if not test_move(lifted, turn * reach, _sweep):
				return turn * turn.dot(motion)
	var tangent := motion.slide(side)
	if not test_move(lifted, tangent.normalized() * reach, _sweep):
		return tangent
	return Vector3.ZERO


func set_flight(on: bool):
	if on and porter:
		porter.disconnect_load()
	if flying == on:
		return
	flying = on
	clear_keys()
	_step_base = INF
	_low_ceiling = false
	_eye_lag = 0.
	velocity = Vector3.ZERO
	set_height(EYE)
	camera.position.z = 0.
	body.visible = not on
	if not on:
		_land()


func _land():
	# Find real support under the camera and space for the full upright
	# capsule. Search nearby ground if the camera was inside a tree.
	var forest = get_parent()
	forest.stream_ground(position)
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.hit_from_inside = true
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = hull.shape
	probe.collision_mask = 1
	var space := get_world_3d().direct_space_state
	for i in 100:
		var offset := Vector2.from_angle(i * 2.39996) * (sqrt(i) * 0.62)
		var p := position + Vector3(offset.x, 0, offset.y)
		if maxf(absf(p.x), absf(p.z)) > FLIGHT_EDGE:
			continue
		p.y = forest.height_at(p.x, p.z)
		ray.from = p + Vector3.UP * 0.78
		ray.to = p - Vector3.UP * 0.32
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.82 or hit.position.y < -0.45:
			continue
		p = hit.position + Vector3.UP * 0.06
		probe.transform = Transform3D(Basis.IDENTITY, p + hull.position)
		if not space.intersect_shape(probe, 1).is_empty():
			continue
		position = p
		body.reset()
		return
	recover()


func _fly(delta: float):
	var input := Vector3(
		int(keys.has(KEY_D)) - int(keys.has(KEY_A)), 0, int(keys.has(KEY_S)) - int(keys.has(KEY_W))
	)
	var motion := camera.global_basis * input
	motion.y += int(keys.has(KEY_SPACE)) - int(keys.has(KEY_C))
	velocity = motion.normalized() * (24. if keys.has(KEY_SHIFT) else 7.)
	position += velocity * delta
	position.x = clampf(position.x, -FLIGHT_EDGE, FLIGHT_EDGE)
	position.z = clampf(position.z, -FLIGHT_EDGE, FLIGHT_EDGE)
	position.y = clampf(position.y, maxf(0., get_parent().height_at(position.x, position.z)), 58.)
	pending_jump = false


# A low ceiling can keep the body crouched even after releasing C.
func noise_gain() -> float:
	if driving:
		return 3.6
	var gain := .5 if caps.has(caps.QUIET) else 1.
	if keys.has(KEY_C) or _low_ceiling:
		return gain * (.65 if _sprint() else .22)
	return gain * (2.25 if _sprint() else 1.)


func _sprint() -> bool:
	return health.stun <= 0. and keys.has(KEY_SHIFT) and not focus_mode and (driving or not exhausted) and (
		not porter or not porter.busy() or porter.can_sprint())


# The horizon sways briefly after a blow. Use an absolute angle so repeated
# hits never accumulate tilt or overwrite the player's pitch and heading.
func _stagger() -> void:
	if health.stun > 0. and step_motion and is_processing_input():
		var t := health.STUN - health.stun
		var weight := smoothstep(0., .22, t) * smoothstep(0., health.STUN, health.stun)
		camera.rotation.z = deg_to_rad(1.8) * weight * sin(t * (5.75 - .4 * t))
	elif camera.rotation.z != 0.:
		camera.rotation.z = 0.


# Charge for actual travel after collision resolution. Walking restores
# stamina, and a short reserve prevents flickering between the two gaits.
func _endurance(delta: float, displacement: Vector3, sprint: bool, crouch: bool) -> void:
	var moving := Vector2(displacement.x, displacement.z).length_squared() > .01 * delta * delta
	if moving and sprint:
		if caps.has(caps.ENERGY):
			return
		var seconds := LOW_SPRINT_SECONDS if crouch else SPRINT_SECONDS
		if porter and porter.busy():
			seconds = porter.sprint_seconds()
		stamina = maxf(0., stamina - delta / seconds)
		exhausted = stamina <= 0.
		_rest_wait = REST_DELAY
	elif _rest_wait > 0.:
		_rest_wait = maxf(0., _rest_wait - delta)
	elif stamina < 1. and is_on_floor():
		stamina = minf(1., stamina + delta / (8. if moving else 5.))
		if stamina >= RESUME_STAMINA:
			exhausted = false


func _physics_process(delta):
	if flying:
		_fly(delta)
		return
	var eye := camera.position.y
	_low_ceiling = (
		not keys.has(KEY_C) and eye < EYE and test_move(global_transform, Vector3.UP * (EYE - eye))
	)
	var crouch := not driving and (keys.has(KEY_C) or _low_ceiling)
	var transition := clampf((eye - LOW) / (EYE - LOW), 0., 1.)
	var pace := 1.55 + 2.55 * sin(PI * transition)
	# Straighten gradually when wading, even while moving quietly.
	var wading := clampf(.16 - position.y, LOW, EYE)
	set_height(move_toward(eye, wading if crouch else EYE, pace * delta))
	var dir := Vector3(
		int(keys.has(KEY_D)) - int(keys.has(KEY_A)), 0, int(keys.has(KEY_S)) - int(keys.has(KEY_W))
	)
	var sprint := _sprint()
	var speed := SPRINT if sprint else WALK
	if crouch:
		speed = CROUCH_SPRINT if sprint else STEALTH
	_ground_grace = .08 if is_on_floor() else maxf(0., _ground_grace - delta)
	pending_jump = pending_jump or (_jump_wait > 0. and _ground_grace > 0.)
	_jump_wait = maxf(0., _jump_wait - delta)
	if porter and porter.busy():
		var limit: float = porter.speed_limit(sprint)
		speed = minf(speed, limit) if crouch or focus_mode else limit
		pending_jump = false
		_jump_wait = 0.
	if health.stun > 0.:
		speed *= STUN_SPEED
	elif caps.has(caps.SPEED) and not (porter and porter.busy()):
		speed *= caps.HASTE
	var v := basis * dir.normalized() * speed
	if driving:
		v = porter.drive_input(dir, speed, delta)
	elif porter and porter.busy() and not v.is_zero_approx() and not porter.can_step(v * delta):
		v = Vector3.ZERO
	velocity.x = v.x
	velocity.z = v.z
	if pending_jump and _ground_grace > 0.:
		velocity.y = 3.65
		_jump_wait = 0.
		_ground_grace = 0.
	else:
		velocity.y -= 12.0 * delta
	pending_jump = false
	var before := position
	var supported := is_on_floor() and velocity.y <= 0.
	if not _step_over(v * delta, crouch):
		_step_base = INF
		move_and_slide()
	# Keep walkers and their save positions inside the same limits as flight.
	position.x = clampf(position.x, -FLIGHT_EDGE, FLIGHT_EDGE)
	position.z = clampf(position.z, -FLIGHT_EDGE, FLIGHT_EDGE)
	# Ease the eye across a ledge independently of the collision capsule
	# and the small optional footfall dip. Never smooth the jump itself.
	if supported and is_on_floor() and absf(position.y - before.y) > .004:
		_eye_lag = clampf(_eye_lag + before.y - position.y, -.37, .36)
	_eye_lag = move_toward(_eye_lag, 0., delta * clampf(absf(_eye_lag) * 10., .15, 2.05))
	var low := inverse_lerp(EYE, LOW, camera.position.y)
	_lean_camera(low)
	var contact := body.advance(delta, Vector3.ZERO if driving else position - before, is_on_floor(), low, sprint, crouch)
	# A small weight transfer follows the planted foot. Keep the horizon
	# steady and the focus view still. The existing motion switch covers both.
	var sway := 0.
	if step_motion and body._walking and not focus_mode:
		var width := lerpf(.008 + .004 * body._run, .004, low)
		sway = -sin(PI * (body._phase + body._moving)) * width
	camera.h_offset = move_toward(camera.h_offset, sway, delta * .16)
	if contact >= 0 and not driving:
		if step_motion:
			_impact = 0.017 if sprint else 0.011
			if crouch:
				_impact = 0.0065 if sprint else 0.0035
			_settle = STEP_DURATION
		step.emit(body.joints[contact])
	_endurance(delta, position - before, sprint and not driving and not dir.is_zero_approx(), crouch)
	camera.v_offset = 0.
	_settle_step(delta)
	camera.v_offset += _eye_lag
	_stagger()
	if position.y < -4.0:
		recover()
