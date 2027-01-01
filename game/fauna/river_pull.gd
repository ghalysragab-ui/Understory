extends RefCounted
## Short, non-interactive transition from a crocodile contact to the
## existing camp recovery. This never changes the river or the clock.
const SECONDS := 1.85
var active := false
var progress := 0.
var _animal: Node3D
var _origin := Vector3.ZERO
var _from := Vector3.ZERO
var _destination := Vector3.ZERO
var _yaw := 0.
var _pitch := 0.
var _eye := 0.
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


func advance(world, dt: float) -> bool:
	progress = minf(1., progress + dt / SECONDS)
	var t := progress
	var player = world.player
	if t >= 1. or not is_instance_valid(_animal) or _animal not in world.river_life.active:
		world.river_life.pulling = null
		_animal = null
		player.camera.rotation.z = 0.
		player.set_physics_process(_physics)
		player.set_process_input(_input)
		active = false
		return true
	var travel := smoothstep(.055,.92,t)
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
	resident.position = _from.lerp(body, smoothstep(0.,.26,t))
	resident.rotation.y = rotate_toward(resident.rotation.y, atan2(dir.x,dir.z), 6.2*dt)
	resident.display = 1. - smoothstep(.14,.73,t)
	resident.speed = 2.1
	world.river_life._place(resident,dt)
	var sink := smoothstep(.12,.84,t)
	player.rotation.y = lerp_angle(_yaw, atan2(-dir.x,-dir.z), smoothstep(0.,.29,t))
	player.camera.position.z = 0.
	player.camera.position.y = lerpf(_eye, .18, sink)
	player.camera.rotation.x = lerpf(_pitch, -.59, smoothstep(0.,.22,t)) + .46 * sink
	player.camera.rotation.z = sin(t * 8.) * (.11 + .13 * sink) * smoothstep(0.,.18,t)
	if t >= _next_wake:
		_next_wake = t + .17
		world.step_ring(resident.position, dir * 3.)
		if floor_y < .04:
			world.step_ring(at, dir * 4.)
			if t < .71:
				world.weather.footstep(at, "water", .85)
	return false


func paint(c: Control) -> void:
	var t := progress
	var cover := smoothstep(.41,.83,t)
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
