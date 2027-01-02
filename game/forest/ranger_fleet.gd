extends Node3D
## A car can be audible before it needs any visible bodywork.
const Art := preload("res://forest/patrol_car_art.gd")
const HORIZON := 200.
var _chassis: ArrayMesh
var _wheel: ArrayMesh
var _steering: ArrayMesh
var _lamps: ArrayMesh
var _paint: ShaderMaterial
var _light: StandardMaterial3D
var _loop: AudioStreamWAV
var _grounding
var _cars := {}


func setup(haul) -> void:
	_grounding = haul


func _part(parent: Node3D, shape: Mesh, at: Vector3, paint: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = paint
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _build(group: int) -> Node3D:
	if not _chassis:
		_chassis = Art.new().build()
		_wheel = Art.new().wheels(false)
		_lamps = Art.new().lamps()
		_steering = Art.new().steering()
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://forest/wheelbarrow.gdshader")
		_paint.set_shader_parameter("ink", preload("res://forest/ink.png"))
		_light = StandardMaterial3D.new()
		_light.vertex_color_use_as_albedo = true
		_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var body := Node3D.new()
	_cars[group].shell = _part(body, _chassis, Vector3.ZERO, _paint)
	_part(body, _steering, Art.HELM + Vector3.LEFT*.32, _paint).rotation.x = Art.TILT
	var wheels := []
	for front in [true, false]:
		wheels.append(_part(body, _wheel, Art.axle(false, front), _paint))
	var glow := _part(body, _lamps, Vector3.ZERO, _light)
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(1.94, 3.59)
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://fauna/shadow.gdshader")
	_part(body, shadow, Vector3(0., .018, .21), shade)
	_cars[group].wheels = wheels
	_cars[group].glow = glow
	_cars[group].motor.add_child(body)
	return body


func _add(group: int) -> void:
	if not _loop:
		_loop = _grounding.engine_note()
	var motor := AudioStreamPlayer3D.new()
	motor.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	motor.stream = _loop
	motor.volume_db = -60.
	add_child(motor)
	_cars[group] = {"motor": motor, "visual": null, "slope": Basis.IDENTITY,
		"last": Vector3.INF, "next": 0., "active": false}


func visual(group: int) -> Node3D:
	return _cars[group].visual if _cars.has(group) else null


func occludes(eye: Vector3, view: Vector3, distance: float) -> bool:
	const Ring := preload("res://forest/ranger_ring.gd")
	for entry in _cars.values():
		if entry.visual and Ring._depth(entry.shell, eye, view) < distance:
			return true
	return false


func transfer(group: int, car_id: int) -> void:
	if _cars.has(group):
		_cars[car_id] = _cars[group]
		_cars.erase(group)


func sync(cars: Array, player: Vector3, dt: float, night: bool, sound: bool) -> void:
	for entry in _cars.values():
		entry.active = false
	for car in cars:
		var group: int = car.group
		var p: Vector3 = car.position
		var dist := Vector2(player.x - p.x, player.z - p.z).length()
		if dist > HORIZON:
			continue
		if not _cars.has(group):
			_add(group)
		var entry: Dictionary = _cars[group]
		entry.active = true
		var motor: AudioStreamPlayer3D = entry.motor
		motor.position = p
		var v: float = absf(car.speed)
		if sound and car.mounted:
			motor.pitch_scale = .97 + .03 * (group%3) + .051 * minf(10., v)
			motor.volume_db = -23. - 16.*sqrt(dist/HORIZON) - 10.*smoothstep(182., HORIZON, dist)
			if not motor.playing:
				motor.play()
		elif motor.playing:
			motor.stop()
		if dist > 106.:
			if entry.visual:
				entry.visual.hide()
			continue
		if not entry.visual:
			entry.visual = _build(group)
		var body: Node3D = entry.visual
		body.show()
		entry.glow.visible = night or car.investigating or car.pursuing
		if car.get("driving", false):
			body.basis = _grounding.patrol_basis
			for wheel in entry.wheels:
				wheel.rotation.x = wrapf(wheel.rotation.x - car.speed * dt / Art.wheel_radius(false), -PI, PI)
			continue
		var yaw := atan2(-car.forward.x, -car.forward.z)
		# Fit the wheelbase to the road at low frequency. Avoid new
		# ground queries for parked vehicles or at large distances.
		entry.next -= dt
		if entry.next <= 0. and entry.last.distance_squared_to(p) > .0144:
			entry.slope = _grounding.road_basis(p, yaw, .88)
			if not entry.last.is_finite() or entry.last.distance_squared_to(p) > 12.:
				body.basis = entry.slope
			entry.last = p
			entry.next = .085 if dist < 40. else .21
		var up: Vector3 = entry.slope.y
		body.basis = body.basis.slerp(Basis.looking_at(car.forward, up), minf(1., dt * 17.))
		for wheel in entry.wheels:
			wheel.rotation.x = wrapf(wheel.rotation.x - v * dt / Art.wheel_radius(false), -PI, PI)
	for group in _cars.keys():
		var entry: Dictionary = _cars[group]
		if not entry.active:
			entry.motor.stop()
			entry.motor.queue_free()
			_cars.erase(group)
