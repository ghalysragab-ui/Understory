extends Node3D
## Hauling uses the walker's existing clothes and arm lengths. The two
## closed hands and woven sling have no physics bodies of their own.
const Body := preload("res://player_body.gd")
const Meshes := preload("res://player_mesh.gd")
var _body: Body
var _left_dial: Node3D
var _arms := []
var _mode := ""
var _effort := 0.


func setup(player) -> void:
	_body = player.body
	hide()


func _build() -> void:
	for i in 2:
		var original: Dictionary = _body._parts[i]
		var side := 2. * i - 1.
		# Share the mesh resources. The left forearm includes its watch.
		var sleeve: Node3D = original.arm.duplicate()
		var forearm: Node3D = original.forearm.duplicate()
		add_child(sleeve)
		add_child(forearm)
		if i == 0:
			_left_dial = forearm.get_child(0)
		var pieces := Stitching.new()
		var strap := pieces.strap(self)
		var tail := strap.duplicate()
		add_child(tail)
		_arms.append({
			"sleeve": sleeve, "forearm": forearm,
			"drag": pieces.hand(self, side, .018),
			"push": pieces.hand(self, side, .046),
			"strap": strap, "tail": tail
		})


func _switch(mode: String) -> void:
	if mode == _mode:
		return
	_mode = mode
	visible = not mode.is_empty()
	if visible and _arms.is_empty():
		_build()
	for i in 2:
		var parts: Dictionary = _body._parts[i]
		parts.arm.visible = not visible
		parts.forearm.visible = not visible
		parts.hand.visible = not visible
		_arms[i].push.visible = mode == "push"
		_arms[i].drag.visible = mode in ["drag", "drive"]
		_arms[i].strap.visible = mode == "drag"
		_arms[i].tail.hide()
	_effort = 0.


func _exit_tree() -> void:
	if _mode != "" and is_instance_valid(_body) and _body.is_inside_tree():
		_switch("")


func pose(
	mode: String, end_point: Vector3, direction: Vector3, movement: float,
	delta: float, cart_right := Vector3.ZERO
) -> void:
	_switch(mode if mode == "drive" or (mode in ["drag", "push"] and _body.visible) else "")
	if not visible:
		return
	_left_dial.get_child(0).rotation.z = _body._hour_hand.rotation.z
	_left_dial.get_child(1).rotation.z = _body._minute_hand.rotation.z
	var local := global_basis.inverse()
	var forward := (local * direction).slide(Vector3.UP).normalized()
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	var right := forward.cross(Vector3.UP)
	var anchor := to_local(end_point)
	_effort = move_toward(_effort, clampf(movement, 0., 1.), 4. * delta)
	# Transfer weight from hand to hand on alternate footfalls.
	var pulse := sin(_body._phase * PI) * _effort
	var pulling := mode == "drag"
	var trailing := smoothstep(-.74, -.04, forward.z)
	if pulling:
		right = Vector3.RIGHT
	elif not cart_right.is_zero_approx():
		right = (local * cart_right).normalized()
		forward = (local * direction).normalized()
	for i in 2:
		var side := 2. * i - 1.
		var arm: Dictionary = _arms[i]
		# A player may buy or remove protection after the first lift.
		var worn: Node3D = _body._parts[i].forearm.get_node_or_null(^"Bracer")
		if worn:
			var cuff: MeshInstance3D = arm.forearm.get_node_or_null(^"Bracer")
			if not cuff:
				cuff = worn.duplicate()
				arm.forearm.add_child(cuff)
			cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			cuff.visible = worn.visible
		var shoulder := to_local(_body._torso.to_global(Vector3(.206 * side, .493, 0.)))
		var grip := anchor + right * side * .29
		var rear := (-forward + right.cross(forward) * .24).normalized()
		if pulling:
			var lead := pulse if i == _body._moving else 0.
			# The load can trail behind a walker. Route the leather outside
			# the hips instead of crossing the torso or swapping the arms.
			grip = Vector3(lerpf(.139, .31, trailing) * side, shoulder.y - .26,
				lerpf(-.495, -.24, trailing))
			grip.x += forward.x * .12 * (1. - trailing)
			grip.y += .021 * lead - .145 * trailing
			grip.z += .048 * lead
			var guide := anchor.lerp(Vector3(.32 * side, .78, .115), trailing)
			rear = guide.direction_to(grip)
			if rear.is_zero_approx():
				rear = Vector3.BACK
			_span(arm.tail, anchor, guide, right)
			_span(arm.strap, guide, grip, right)
		elif mode == "drive":
			shoulder = Vector3(side * .215, 1.387, .066)
			grip = anchor + right * (side * .222)
			rear = forward.cross(right).normalized()
		var up := rear.cross(right).normalized()
		if up.is_zero_approx():
			up = Vector3.UP
		var axis := Basis(up.cross(rear), up, rear)
		var hand: Node3D = arm["drag" if mode == "drive" else mode]
		hand.transform = Transform3D(axis, grip)
		var wrist := grip + up * (.039 if pulling else .067) + rear * .061
		var back := Vector3.BACK if pulling else -forward
		var pole := right * (.54 * side) + back * .84 + Vector3.DOWN * .48
		var elbow := _body._bend(shoulder, wrist, pole, Meshes.ARM_LENGTH)
		_span(arm.sleeve, elbow, shoulder, right)
		_span(arm.forearm, wrist, elbow, right)
		_body.joints[4 + i] = to_global(grip)


# All three meshes use a unit local Y span and fixed cross sections.
func _span(part: Node3D, a: Vector3, b: Vector3, right: Vector3) -> void:
	var up := b - a
	if up.length_squared() < .000001:
		part.hide()
		return
	part.show()
	var x := right.slide(up.normalized()).normalized()
	if x.is_zero_approx():
		x = Vector3.UP.slide(up.normalized()).normalized()
	part.transform = Transform3D(Basis(x, up, x.cross(up).normalized()), a)


class Stitching:
	extends "res://player_mesh.gd"

	func _start() -> void:
		_index = 0
		_mesh = SurfaceTool.new()
		_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

	func _finish(parent: Node3D) -> MeshInstance3D:
		_mesh.generate_normals()
		var prop := MeshInstance3D.new()
		prop.mesh = _mesh.commit()
		prop.material_override = _material
		parent.add_child(prop)
		return prop

	# Local +Z runs back along the grip. Individual knuckles and three
	# short sections let each finger curl around either diameter.
	func hand(parent: Node3D, s: float, radius: float) -> MeshInstance3D:
		_start()
		var h := radius + .018
		_loft([
			[-.055, 0., 0., -h, SKIN],
			[-.041, .029, .019, -h, PALM],
			[-.016, .044, .024, -h, PALM],
			[.021, .042, .021, -h, SKIN],
			[.049, .034, .026, -h, SKIN],
			[.069, .030, .026, -h, PALM],
			[.079, 0., 0., -h, SKIN]
		], Vector3.ZERO, .78, 12, Basis(Vector3.RIGHT, PI * .5))
		for i in 4:
			var z := -.034 + .022 * i
			var d := radius + .01
			var thickness := .012 if i < 3 else .010
			var root := Vector3(s * .022, h, z)
			var knuckle := Vector3(s * d * .78, d * .76, z)
			var bend := Vector3(s * d, d * .18, z)
			var tip := Vector3(s * d * .85, -d * (.49 if i < 3 else .29), z)
			_cord(root, knuckle, thickness + .003, PALM)
			_button(knuckle, thickness + .002, PALM)
			_cord(knuckle, bend, thickness, SKIN)
			_button(bend, thickness, PALM)
			_cord(bend, tip, thickness * .9, SKIN)
			_button(tip, thickness * .85, TOP)
		var thumb := Vector3(-s * (radius + .004), .037, -.026)
		var end := Vector3(-s * (radius + .01), .005, -.047)
		_cord(Vector3(-s * .021, h, .016), thumb, .019, PALM)
		_button(thumb, .017, PALM)
		_cord(thumb, end, .014, SKIN)
		_button(end, .013, TOP)
		return _finish(parent)

	func strap(parent: Node3D) -> MeshInstance3D:
		_start()
		_cord(Vector3.ZERO, Vector3.UP * 1.08, .019, DARK, .009)
		_cord(Vector3(.0, .0, -.003), Vector3(.0, 1.08, -.003), .016, HIDE, .008)
		for side in [-1., 1.]:
			var x: float = .012 * side
			for i in 11:
				var y := .12 + .065 * i
				_cord(Vector3(x, y, -.009), Vector3(x, y + .033, -.009), .0016, EDGE)
		for y: float in [.055, .82, .88, 1.062]:
			_cord(Vector3.UP * y, Vector3.UP * (y + .017), .021, BRASS, .012)
		_cord(Vector3.UP * .90, Vector3.UP * 1.055, .018, HIDE)
		return _finish(parent)
