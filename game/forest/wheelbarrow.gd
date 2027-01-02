extends Node3D
## Local -Z points down the trail. Both the body and the load pivot at
## the axle when the player lifts the handles. Only the wheels spin.
const Decay := preload("res://fauna/decay.gd")
const Resting := preload("res://fauna/resting_body.gd")
const Motor := preload("res://forest/safari_art.gd")
const Trade := preload("res://trade.gd")
const Load := preload("res://forest/barrow_load.gd")
const RADIUS := .28
const AXLE := Vector3(0, RADIUS, -.66)
const FLOOR := .591
const LIFT := .125
const CAPACITY := 4
const GRIP_START := Vector3(.29, .575, .58)
const GRIP_END := Vector3(.29, .778, 1.12)
var _frame := Node3D.new()
var _timber := MeshInstance3D.new()
var tier := 0
var _wheel := MeshInstance3D.new()
var _load := Node3D.new()
var _material := ShaderMaterial.new()
var _items: Array[String] = []
var _crate: MeshInstance3D
var _phase := 0.
var _bounce := 0.
var _last_rise := 0.
var _insert: MeshInstance3D
var _narrow := false
var _shade := MeshInstance3D.new()
var _saddle: MeshInstance3D
var _rear: MeshInstance3D
var _helm: MeshInstance3D
var _needle: MeshInstance3D
var _radius := RADIUS


func setup() -> void:
	_material.shader = preload("res://forest/wheelbarrow.gdshader")
	_material.set_shader_parameter("ink", preload("res://forest/ink.png"))
	_wheel.name = "Wheel"
	_wheel.material_override = _material
	_wheel.position = AXLE
	add_child(_wheel)
	_frame.name = "Frame"
	_frame.position = AXLE
	add_child(_frame)
	_timber.name = "Timber"
	_timber.material_override = _material
	_timber.position = -AXLE
	_frame.add_child(_timber)
	set_tier(1)
	_load.name = "Cargo"
	_load.position = Vector3.UP * FLOOR - AXLE
	_frame.add_child(_load)
	var shadow := _shade
	var ellipse := PlaneMesh.new()
	ellipse.size = Vector2(1.23, 1.93)
	shadow.mesh = ellipse
	shadow.position = Vector3(0., .012, -.085)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override = ShaderMaterial.new()
	shadow.material_override.shader = preload("res://fauna/shadow.gdshader")
	add_child(shadow)


func _instrument(at: Vector3, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	add_child(part)
	part.material_override = _material
	part.position = at
	part.mesh = mesh
	return part


func _motor(truck: bool) -> void:
	_radius = Motor.wheel_radius(truck)
	_wheel.rotation.x = 0.
	_wheel.position = Motor.axle(truck, true)
	_wheel.mesh = Motor.new().wheels(truck)
	_rear = _instrument(Motor.axle(truck, false), _wheel.mesh)
	_helm = _instrument(Motor.HELM, Motor.new().steering())
	_helm.rotation.x = Motor.TILT
	_needle = _instrument(Motor.DIAL + Vector3.BACK * .01, Motor.new().needle())
	_timber.mesh = Motor.new().chassis(truck)
	_load.position = (Motor.BED_TRUCK if truck else Motor.BED) - AXLE
	_shade.scale = Vector3(1.87, 1., 2.34) if truck else Vector3(1.44, 1., 1.96)
	_shade.position.z = .28


func steer(turn: float, speed: float) -> void:
	var dt := get_physics_process_delta_time()
	var angle := move_toward(_helm.rotation.z, turn * .38, dt * 2.1)
	_helm.basis = Basis(Vector3.RIGHT, Motor.TILT) * Basis(Vector3.BACK, angle)
	_needle.rotation.z = move_toward(_needle.rotation.z, 2.33 - 4.66 * clampf(speed, 0., 1.), dt * 9.)


func set_tier(level: int) -> void:
	# Share the cargo node across upgrades, including a loaded vehicle
	# arriving in an older walk. Rebuild the chassis only on tier changes.
	if tier == level:
		return
	tier = level
	for widget in [_rear, _helm, _needle]:
		if is_instance_valid(widget):
			widget.free()
	_frame.rotation.x = 0.
	if level >= Trade.SAFARI:
		_motor(level == Trade.TRUCK)
	else:
		_wheel.position = AXLE
		_radius = RADIUS
		_shade.scale = Vector3.ONE
		_shade.position.z = -.085
		_load.position = Vector3.UP * FLOOR - AXLE
		var wheel := Joinery.new()
		if level >= 4:
			wheel.wheel(-.205)
			wheel.wheel(.205)
		else:
			wheel.wheel()
		_wheel.mesh = wheel.finish()
		var body := Joinery.new()
		body.frame(tier)
		if tier >= 2:
			body.braces(tier)
		if tier >= 3:
			body.gates(tier)
		_timber.mesh = body.finish()
	for i in _load.get_child_count():
		_load.get_child(i).rail_height(level)
	if _insert:
		_insert.position = _load.position + Vector3.UP * (Load.support(level) - .082)
	if _crate:
		_crate.position = _load.position
	_cargo_rack()


func roll(distance: float, pushed: bool) -> void:
	if not is_zero_approx(distance):
		_wheel.rotation.x = wrapf(_wheel.rotation.x - distance / _radius, -PI, PI)
		if tier >= Trade.SAFARI:
			_rear.rotation.x = _wheel.rotation.x
	if not _items.is_empty() and (not is_zero_approx(distance) or _bounce > 0.):
		var dt := get_physics_process_delta_time()
		var rise := global_position.y - _last_rise if pushed else 0.
		var bump := clampf(absf(rise) / maxf(.001, dt), 0., 1.) if absf(rise) < .15 else 0.
		var speed := clampf(absf(distance) / maxf(dt * 3., .001), 0., 1.)
		_phase = wrapf(_phase + absf(distance) * 3.1 + dt * 5., 0., TAU)
		_bounce = move_toward(_bounce, speed + .45 * bump, dt * (7. if bump > .25 else 3.))
		for i in _load.get_child_count():
			_load.get_child(i).swing(_bounce, _phase)
	_last_rise = global_position.y
	var target := -LIFT if pushed and tier < Trade.SAFARI else 0.
	if not is_equal_approx(_frame.rotation.x, target):
		_frame.rotation.x = move_toward(_frame.rotation.x, target, .72 * get_physics_process_delta_time())


func grip(side: float) -> Vector3:
	if tier >= Trade.SAFARI:
		return _helm.to_global(Vector3(.222 * side, 0., 0.))
	var local := GRIP_START.lerp(GRIP_END, .7475)
	local.x *= side
	return _frame.to_global(local - AXLE)


func carry_crate(on: bool) -> void:
	if on and not _crate:
		_crate = preload("res://forest/post_art.gd").crate()
		_frame.add_child(_crate)
		_crate.position = _load.position
	if _crate and _crate.visible != on:
		_crate.visible = on
	_material.set_shader_parameter("loaded", on or not _items.is_empty())


func load_records(items: Array) -> void:
	# Preserve the existing meshes when a change to the pack leaves
	# the same individuals in the barrow.
	var ids: Array[String] = []
	for i in mini(items.size(), CAPACITY):
		ids.append(items[i].id)
	if ids == _items:
		for i in ids.size():
			_weather(_load.get_child(i), items[i])
		return
	_items = ids
	for child in _load.get_children():
		_load.remove_child(child)
		child.queue_free()
	_material.set_shader_parameter("loaded", not ids.is_empty())
	var row := 0
	for i in ids.size():
		var model := Load.new()
		model.stow(items[i], row)
		row += int(model._on_rails)
		_weather(model, items[i])
		_load.add_child(model)
	Load.arrange(_load.get_children(), tier)
	_pack_liner(row < ids.size(), row > 0)
	_cargo_rack()


func _cargo_rack() -> void:
	var fitted := tier >= Trade.SAFARI and not _items.is_empty()
	if fitted and not _saddle:
		_saddle = _instrument(Vector3.ZERO, Motor.new().saddle())
	if _saddle:
		_saddle.position = _load.position + AXLE
		_saddle.visible = fitted


func _pack_liner(needed: bool, narrow: bool) -> void:
	if not needed:
		if _insert:
			_insert.hide()
		return
	if not _insert:
		_insert = MeshInstance3D.new()
		_insert.material_override = _material
		_frame.add_child(_insert)
	if not _insert.mesh or _narrow != narrow:
		var mat := Joinery.new()
		mat.liner(narrow)
		_insert.mesh = mat.finish()
		_narrow = narrow
	_insert.position = _load.position + Vector3.UP * (Load.support(tier) - .082)
	_insert.show()


func _weather(model: Resting, item: Dictionary) -> void:
	model._body.material_override.set_shader_parameter("weathering", Decay.progress(item))


class Joinery:
	extends "res://forest/lodge_art.gd"
	const RUBBER := Color("23213a")
	const RUST := Color("b94829")
	const HEMP := Color("cf8c48")
	const LACQUER := [TEAL, JADE, Color("20655e"), Color("327aa4"), Color("ac452d")]
	var _hub := Vector3.ZERO

	# Revolution around X keeps the tire, metal bands, recessed sidewall
	# and hubs concentric. Each profile runs from the left rim to the right.
	func _turn(x0: float, r0: float, x1: float, r1: float, tint: Color, part := 0) -> void:
		var a := _hub + Vector3.RIGHT * x0
		var b := _hub + Vector3.RIGHT * x1
		var u := Vector3.UP
		for i in 24:
			var v := Vector3.UP.rotated(Vector3.RIGHT, (i + 1.) * TAU / 24.)
			_face(a + u * r0, a + v * r0, b + v * r1, b + u * r1, tint, part)
			u = v

	func wheel(offset := 0.) -> void:
		_hub = Vector3.RIGHT * offset
		_turn(-.047, RADIUS, .047, RADIUS, RUBBER)
		_turn(.035, .182, -.035, .182, OAK, WOOD)
		_turn(-.071, .062, .071, .062, CEDAR, WOOD)
		for s in SIDES:
			_turn(.047 * s, RADIUS, .059 * s, .264, Color("494055"))
			_turn(.059 * s, .264, .059 * s, .226, INK)
			_turn(.059 * s, .226, .043 * s, .218, GOLD, BRASS)
			_turn(.043 * s, .218, .035 * s, .182, CEDAR, WOOD)
			_turn(.071 * s, .062, .087 * s, .047, GOLD, BRASS)
		for i in 10:
			var spoke := Basis(Vector3.RIGHT, i * TAU / 10.)
			_box(_hub + spoke.y * .121, Vector3(.049, .14, .029), RIM, WOOD, spoke)
			_box(_hub + spoke.y * .159, Vector3(.052, .027, .035), TEAL, 0, spoke)
			_box(_hub + spoke.y * .171, Vector3(.054, .007, .036), GOLD, BRASS, spoke)

	func _beam(a: Vector3, b: Vector3, width: float, depth: float, tint: Color) -> void:
		var orient := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		_box((a + b) * .5, Vector3(width, a.distance_to(b), depth), tint, WOOD, orient)

	func _handles(side: float, twin: bool) -> void:
		var front := Vector3(side * .119, RADIUS, -.66)
		var corner := Vector3(side * .29, .49, .30)
		var rear := GRIP_START * Vector3(side, 1, 1)
		var tip := GRIP_END * Vector3(side, 1, 1)
		_beam(front, corner, .075, .084, CEDAR)
		_beam(Vector3(side * .19, .35, -.34), Vector3(side * .20, .49, -.30), .075, .094, OAK)
		_beam(corner, rear, .075, .084, CEDAR)
		_tube(rear, tip, .054, .036, RIM, WOOD)
		# Brass ferrules and bound handgrips.
		for h in [.50, .935]:
			_tube(rear.lerp(tip, h), rear.lerp(tip, h + .062), .051, .051, GOLD, BRASS)
		_tube(rear.lerp(tip, .555), rear.lerp(tip, .94), .047, .044, TEAL, 4)
		_tube(tip, tip + Vector3(0., .004, .01), .05, .001, INK)
		var foot := Vector3(side * .316, .029, .368)
		_beam(foot, rear, .059, .061, CEDAR)
		_beam(foot + Vector3.UP * .035, Vector3(side * .252, .452, -.12), .043, .064, OAK)
		_box(foot, Vector3(.094, .058, .13), INK)
		_box(foot + Vector3.UP * .037, Vector3(.079, .019, .108), GOLD, BRASS)
		var cap := side * Vector3.RIGHT
		if twin:
			front += cap * .152
		_tube(AXLE, front + cap * .024, .057, .057, INK)
		_tube(front + cap * .024, front + cap * .049, .059, .043, GOLD, BRASS)
		_tube(front + cap * .049, front + cap * .055, .043, .001, HEMP, BRASS)
		_box(front + cap * .055, Vector3(.018, .043, .043), INK, 0, Basis(Vector3.RIGHT, PI / 4.))

	func _tray(side: float) -> void:
		var lean := Basis(Vector3.BACK, -side * .165)
		var rake := Basis(Vector3.RIGHT, side * .26)
		for i in 3:
			var y := .593 + .068 * i
			var tint: Color = [OAK, JADE, TEAL][i]
			_box(Vector3(side * (.39 + .011 * i), y, 0), Vector3(.035, .067, 1.10 + .036 * i),
				tint, WOOD, lean)
			_box(Vector3(0, y, side * (.534 + .018 * i)), Vector3(.77 + .022 * i, .067, .04),
				CEDAR.lerp(RIM, i * .24), WOOD, rake)
		for h in [.753, .785]:
			var colour := GOLD if h < .78 else CEDAR
			var part := BRASS if h < .78 else WOOD
			_box(Vector3(side * .417, h, 0), Vector3(.069, .03, 1.228), colour, part)
			_box(Vector3(0, h, side * .58), Vector3(.77, .03, .063), colour, part)
		for z in [-.516, 0., .516]:
			var p := Vector3(.421 * side, .673, z)
			_box(p, Vector3(.022, .248, .063), INK, 0, lean)
			for h in [-.073, .073]:
				var peg := p + lean * Vector3(.015 * side, h, 0.)
				_box(peg, Vector3(.014, .027, .027), GOLD, BRASS, lean)
		for z in [-.26, .26]:
			var ornament := Basis(Vector3.BACK, -side * .165) * Basis(Vector3.RIGHT, PI / 4.)
			_box(Vector3(side * .42, .669, z), Vector3(.018, .091, .091), GOLD, BRASS, ornament)
			_box(Vector3(side * .43, .669, z), Vector3(.008, .067, .067), RUST, 0, ornament)
			_box(Vector3(side * .435, .669, z), Vector3(.004, .036, .036), EDGE, 0, ornament)

	# A shallow canvas sling keeps smaller loads visible below the rail.
	# When a large torso straddles the bed only the handle end is needed.
	func liner(narrow: bool) -> void:
		var centre := .366 if narrow else 0.
		var depth := .298 if narrow else 1.02
		_box(Vector3(0., -.014, centre), Vector3(.737, .028, depth), HEMP, CANE)
		for s in SIDES:
			var lip := Vector3(.369 * s, .01, centre)
			_box(lip, Vector3(.024, .038, depth), JADE)
			for k in SIDES:
				var anchor := lip + Vector3(0., 0., depth * .43 * k)
				var top := anchor + Vector3(.055 * s, .07, 0.)
				_tube(anchor, top, .014, .016, RIM, 4, 6)
				_box(top, Vector3(.04, .03, .035), GOLD, BRASS)

	func frame(level: int) -> void:
		for s in SIDES:
			_handles(s, level >= 4)
			_tray(s)
		for z in [-.307, .324]:
			_box(Vector3(0, .493, z), Vector3(.77, .072, .10), CEDAR, WOOD)
		_box(Vector3(0, .209, .447), Vector3(.628, .05, .051), OAK, WOOD)
		for i in 7:
			_box(Vector3((i - 3.) * .108, .552, 0), Vector3(.106, .046, 1.05),
				CEDAR.lerp(RIM, .15 + .16 * sin(i)), WOOD)
		# Padded reed mat, with a folded red and teal woven strip over the tail.
		_box(Vector3(0, .582, 0), Vector3(.73, .015, 1.02), HEMP, 5)
		var end := Basis(Vector3.RIGHT, .26)
		_box(Vector3(0, .688, .602), Vector3(.319, .239, .018), RUBY, CLOTH, end)
		_box(Vector3(0, .804, .58), Vector3(.319, .016, .107), RUBY, CLOTH)
		_box(Vector3(0, .701, .502), Vector3(.319, .212, .015), RUBY, CLOTH, end)
		for i in 15:
			var knot := Vector3((i - 7.) * .02, .58, .585)
			_tube(knot, knot - Vector3.UP * (.052 + .012 * cos(i)), .008, .004, GOLD, 0, 4)

	# Raise the rails above the woven mat. The brass collars line up
	# with the three existing straps along each side.
	func braces(level: int) -> void:
		for s in SIDES:
			var x: float = s * .417
			_box(Vector3(x, .92, 0), Vector3(.063, .066, 1.22), LACQUER[level - 1], WOOD)
			_box(Vector3(x, .952, 0), Vector3(.054, .011, 1.21), GOLD, BRASS)
			for z in [-.516, 0., .516]:
				_box(Vector3(x, .874, z), Vector3(.068, .162, .07), INK)
				_box(Vector3(x, .923, z), Vector3(.078, .08, .09), GOLD, BRASS)
				_box(Vector3(x, .966, z), Vector3(.05, .013, .05), TEAL, 0, Basis(Vector3.UP, PI * .25))
				var stud := Vector3(x + s * .04, .923, z)
				var twist := Basis(Vector3.RIGHT, PI * .25)
				_box(stud, Vector3(.008, .044, .044), INK, 0, twist)
				_box(stud + Vector3.RIGHT * s * .006, Vector3(.008, .024, .024), EDGE, BRASS, twist)
			for end in SIDES:
				_beam(Vector3(x, .799, 0), Vector3(x, .904, end * .504), .044, .043, RIM)

	# Keep the raised panels outside the bed. The top edge and inlaid
	# diamonds on the tailgate are visible from behind the handles.
	func gates(level: int) -> void:
		var enamel: Color = LACQUER[level - 1]
		var edge := Basis(Vector3.RIGHT, PI / 4.)
		for s in SIDES:
			var z: float = .581 * s
			_box(Vector3(0., .874, z), Vector3(.785, .125, .038), enamel, WOOD)
			_box(Vector3(0., .941, z), Vector3(.785, .025, .051), GOLD, BRASS)
			for i in level:
				var badge := Vector3(.105 * (i - (level - 1.) * .5), .867, z)
				_box(badge, Vector3(.066, .066, .045), GOLD, BRASS, DIAMOND)
				_box(badge, Vector3(.036, .036, .051), INK, 0, DIAMOND)
			if level >= 5:
				# Paired woven slings, clamped to the brass top rail.
				for u in SIDES:
					var p := Vector3(.414 * s, .847, .259 * u)
					_box(p, Vector3(.046, .096, .444), enamel, WOOD)
					_box(p, Vector3(.056, .094, .204), RUBY, CLOTH)
					_box(p + Vector3.UP * .114, Vector3(.067, .018, .212), GOLD, BRASS)
