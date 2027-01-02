extends RefCounted
## The walker gives up control for one struggle. The player can escape
## all the way to the last physics tick before the final dunk.
const WINDOW := 4.
const REQUIRED := 8
const RELEASE := .65
const SUBMERGE := 1.15
const LAST_CHANCE := .445
var presses := 0
var remaining := 0.
var outcome := 0
var finish_blend := 0.
var _held := false
var _free_from := Vector3.ZERO
var _free_view := Vector3.ZERO
var _free_yaw := 0.
var _free_eye := 0.
var _kick := 0.
var active := false
var progress := 0.
var _animal: Node3D
var _origin := Vector3.ZERO
var _from := Vector3.ZERO
var _destination := Vector3.ZERO
var _yaw := 0.
var _pitch := 0.
var _eye := 0.
var _lean := 0.
var _next_wake := 0.
var _physics := false
var _input := false


func begin(world, attacker: Node3D) -> void:
	var player = world.player
	_animal = attacker
	world.river_life.pulling = attacker
	_origin = player.position
	_from = attacker.position
	_yaw = player.rotation.y
	_pitch = player.camera.rotation.x
	_eye = player.camera.position.y
	_lean = player.camera.position.z
	presses = 0
	remaining = WINDOW
	outcome = 0
	finish_blend = 0.
	_held = false
	_kick = 0.
	_destination = _channel(world)
	_physics = player.is_physics_processing()
	_input = player.is_processing_input()
	active = true
	progress = 0.
	_next_wake = 0.
	player.clear_keys()
	player.set_process_input(false)
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.body.hide()
	world.wildlife.defence_enabled = false


func _channel(world) -> Vector3:
	# Sample toward open water. At midstream a retreat follows the animal
	# instead of snapping sideways according to the sign of a tiny offset.
	var offset: float = world.river_x(_origin.z) - _origin.x
	var inward := Vector3(signf(offset),0,0)
	var back := (_from - _origin).slide(Vector3.UP).normalized()
	if back.is_zero_approx():
		back = _animal.basis.z
	if absf(offset) < 3.:
		inward = back
	var distance := clampf(absf(offset) - world.half_width(_origin.z) + 4., 3.8, 8.)
	var best := _origin + inward * distance
	var score := INF
	for side in [0., -.32, .32, -.62, .62]:
		var candidate := _origin + inward.rotated(Vector3.UP, side) * distance
		var mid := _origin.lerp(candidate,.48)
		var bed: float = world.surface_point(candidate).y
		var rise := maxf(0., world.surface_point(mid).y - maxf(0., _origin.y))
		var cost := maxf(-.9,bed) + rise * 3. + .23 * absf(side) - .12 * candidate.direction_to(_origin).dot(-back)
		if cost < score:
			score = cost
			best = candidate
	return best


func release_key() -> void:
	_held = false


func press(player) -> void:
	if _held or outcome != 0 or not active:
		return
	_held = true
	presses += 1
	_kick = 1.
	if presses == REQUIRED:
		# Resolve on the input edge, before any subsequent timer tick.
		outcome = 1
		_free_from = player.position
		_free_view = player.camera.rotation
		_free_eye = player.camera.position.y
		_free_yaw = player.rotation.y


func checkpoint(data: Dictionary) -> void:
	data.position = _origin
	data.yaw = _yaw
	data.pitch = _pitch
	data.eye = _eye


func _finish(world) -> void:
	var player = world.player
	world.river_life.pulling = null
	_animal = null
	if outcome > 0:
		player.position = _origin
		player.rotation.y = _yaw
		player.camera.rotation = Vector3(_pitch,0.,0.)
		player.camera.position.z = _lean
		player.set_height(_eye)
		player.body.reset()
		player.body.show()
		# Start the stagger when control returns, even for a last-HP escape.
		player.health.restore(player.health.points, player.health.STUN)
		player.health.protection = player.health.GRACE
		player.health.message = "Broke free   ·   %d HP" % player.health.points
		player.health.remaining = 2.4
	else:
		player.camera.rotation.z = 0.
		player.health.rescue()
		player.recover()
		world.stream_ground(player.position)
	player.set_physics_process(_physics)
	player.set_process_input(_input)
	active = false


func _escape(world, dt: float) -> void:
	var player = world.player
	var ease := smoothstep(0.,1.,finish_blend)
	var at := _free_from.lerp(_origin, ease)
	at.y = maxf(at.y, world.surface_point(at).y) + .11 * sin(PI * ease)
	player.position = at
	player.rotation.y = lerp_angle(_free_yaw, _yaw, ease)
	player.camera.rotation = _free_view.lerp(Vector3(_pitch, 0., 0.), ease)
	player.camera.position.y = lerpf(_free_eye, _eye, ease)
	player.camera.position.z = _lean * ease
	if finish_blend == 0.:
		world.step_ring(_animal.position, (_origin - _destination).normalized() * 4.)
		_animal.withdraw(5.)
	_animal.rotation.y = rotate_toward(_animal.rotation.y, atan2(_origin.x - _destination.x, _origin.z - _destination.z), 4.2 * dt)
	world.river_life._place(_animal, dt)


func advance(world, dt: float) -> bool:
	var player = world.player
	if not is_instance_valid(_animal) or _animal not in world.river_life.active:
		if outcome == 0:
			outcome = 1
		_finish(world)
		return true
	if outcome == 0:
		remaining = maxf(0., remaining - dt)
		progress = LAST_CHANCE * (1. - remaining / WINDOW)
		if remaining < .00001:
			remaining = 0.
			outcome = -1
			player.health.points = 0
	elif outcome > 0:
		_escape(world, dt)
		finish_blend = minf(1., finish_blend + dt / RELEASE)
		if finish_blend >= 1.:
			_finish(world)
		return not active
	else:
		finish_blend = minf(1., finish_blend + dt / SUBMERGE)
		progress = lerpf(LAST_CHANCE, 1., finish_blend)
		if finish_blend >= 1.:
			_finish(world)
			return true
	# Spread most of the drag over the four seconds of playable time.
	# The player fights the current with each tap, without resetting it.
	_kick = maxf(0., _kick - dt * 4.8)
	var t := progress
	var travel := .70 * (1. - remaining / WINDOW) + .30 * finish_blend
	travel = maxf(0., travel - .022 * sin(_kick * PI))
	var along := (_destination - _origin).normalized()
	var start := (_from - _origin).slide(Vector3.UP).normalized()
	if start.is_zero_approx():
		start = along
	var dir := start.rotated(Vector3.UP, start.signed_angle_to(along, Vector3.UP)*smoothstep(.05,.76,t))
	var at := _origin.lerp(_destination, travel)
	var floor_y: float = world.surface_point(at).y
	at.y = lerpf(_origin.y, maxf(floor_y,-.63), smoothstep(0.,.21,t))
	player.position = at
	var resident = _animal
	var body: Vector3 = at + dir * (1.76 * resident.rig.scale.y)
	resident.position = _from.lerp(body, smoothstep(0.,.065,t))
	resident.rotation.y = rotate_toward(resident.rotation.y, atan2(dir.x,dir.z), 6.2*dt)
	resident.display = 1. - smoothstep(.14,.73,t)
	resident.speed = 2.1
	world.river_life._place(resident,dt)
	var sink := smoothstep(.075,.85,t)
	player.rotation.y = lerp_angle(_yaw, atan2(-dir.x,-dir.z), smoothstep(0.,.07,t))
	player.camera.position.z = 0.
	player.camera.position.y = lerpf(_eye, .18, sink)
	player.camera.rotation.x = lerpf(_pitch, -.59, smoothstep(0.,.09,t)) + .46 * sink
	player.camera.rotation.z = sin(t * 8.) * (.11 + .13 * sink) * smoothstep(0.,.18,t)
	if t >= _next_wake:
		_next_wake = t + (.077 if outcome == 0 else .17)
		world.step_ring(resident.position, dir * 3.)
		if floor_y < .04:
			world.step_ring(at, dir * 4.)
			if t < .71:
				world.weather.footstep(at, "water", .85)
	return false


func paint(c: Control) -> void:
	var t := progress
	if outcome >= 0:
		return
	var cover := smoothstep(LAST_CHANCE,.83,t)
	var bounds := Rect2(Vector2.ZERO,c.size)
	c.draw_rect(bounds,Color("075469",cover*.78))
	# Rising foam and bubbles drift with the immersion, independent of FPS.
	for i in 36:
		var phase := fposmod(i*.671 + t*.85,1.)
		var angle := i*3.87+t*3.
		var p := c.size * Vector2(fposmod(i*.382 + .028*sin(angle),1.),1.-phase)
		var radius := (1.8 + 5.*absf(cos(angle*.27))) * (c.size.y/640.)
		var alpha := cover * sin(PI*phase)
		c.draw_arc(p,radius,.08,TAU-.12,16,Color("88dccb",alpha*.55),1.3,true)
		c.draw_arc(p,radius,3.6,4.9,8,Color("e7fff4",alpha*.83),1.6,true)
	c.draw_rect(bounds,Color("05111e",smoothstep(.65,.98,t)))
