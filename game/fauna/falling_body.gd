extends "res://fauna/resting_body.gd"
## A single-use handover. The owner supplies elapsed game time, including
## time dilation, and may keep this node as a normal resting body afterwards.
const GRAVITY := 9.81
var duration := 0.
var elapsed := 0.
var impact := 0.
var _rig
var _kind: int
var _side: float
var _start: Transform3D
var _finish: Transform3D
var _centre: MeshInstance3D
var _pivot: Vector3
var _from: Vector3
var _to: Vector3
var _up: Vector3
var _support := Vector4.ZERO
var _shadow_scale: Vector3
var _shadow_start: Vector3
var _airborne := false
var _floating := false
var _height := 0.
var _settle_time := 0.
var _speed := 0.
var _joints: Dictionary = {}


class Joint:
	var part: MeshInstance3D
	var initial: Transform3D
	var final: Transform3D
	var first_visible: bool
	var last_visible: bool
	var delay := 0.
	var swing := Vector3.ZERO
	var wing := false
	var crest: Transform3D

	func _init(copy: MeshInstance3D, source: MeshInstance3D):
		part = copy
		initial = source.transform
		final = part.transform
		first_visible = source.visible
		last_visible = part.visible

	func sample(p: float, recoil: float):
		# Early buckling of the near leg, then the far leg, jaw and ears.
		var blend := smoothstep(maxf(0., delay * .7), 1. + delay, p)
		var frame := initial.interpolate_with(final, blend)
		if wing:
			# One passive lift as air catches the fan, then the wrists
			# sweep back and the folded coverts settle over the flank.
			if p < .38:
				frame = initial.interpolate_with(crest, smoothstep(0., .38, p))
			else:
				frame = crest.interpolate_with(final, smoothstep(.38, 1. + delay, p))
			part.visible = p < 1. + delay or last_visible
		else:
			part.visible = first_visible if blend < .5 else last_visible
		if swing != Vector3.ZERO:
			var deflect := sin(PI * blend) + .46 * recoil
			frame.basis = Basis.from_euler(swing * deflect) * frame.basis
		part.transform = frame


# landing is in the parent's coordinates. A callable can use the finished
# dimensions for the same slope sample that will be used after Continue.
func begin(a: Animal, landing, record: Dictionary, floating := false) -> void:
	_floating = floating
	_rig = setup(record, true)
	transform = landing.call(dimensions) if landing is Callable else landing
	_kind = a.kind
	_side = -1. if int(String(record.id).get_slice("/", 1)) & 1 else 1.
	_body.hide()
	_shadow_scale = _shade.scale
	add_child(_rig)
	_finish = _rig.transform
	_start = global_transform.affine_inverse() * a.rig.global_transform
	_up = global_basis.inverse() * Vector3.UP
	_support = a.rig._contact
	_speed = clampf(a.speed / 6., 0., 1.)
	_capture(_rig, a.rig)
	if _kind in H.BIRDS:
		_centre = _rig._chest
	elif _kind in H.SNAKES:
		_centre = _rig._segments[_rig._segments.size() / 3]
	elif _rig.get("_torso") is MeshInstance3D:
		_centre = _rig._torso
	else:
		_centre = _rig._body
	_pivot = _centre.get_aabb().get_center()
	_to = _finish * _torso()
	_pose_at_start()
	_from = _start * _torso()
	_height = (_from - _to).dot(_up)
	var origin := to_local(a.global_position)
	_airborne = origin.y > maxf(.14, dimensions.y * .45)
	_shadow_start = origin - _up * origin.y / maxf(.01, _up.y)
	# Vertical travel follows gravity. Grounded animals take an extra
	# moment to lose their footing before the unsupported part of the fall.
	var radius := clampf(dimensions.y, .04, 1.55)
	var drop := sqrt(2. * maxf(0., _height) / GRAVITY)
	var give := .084 + .136 * sqrt(radius)
	impact = maxf(drop, .18) if _airborne else give + maxf(drop, .083)
	_settle_time = .22 + .22 * sqrt(radius)
	if _floating:
		# The live rig rolls as it rises. Deeper swimmers take longer.
		impact = clampf(.42 - _height * 1.35, .48, 2.1)
	duration = impact + _settle_time
	_dynamics()
	_pose_at_start()
	if record.has("coat_mark"):
		Paint.apply(_rig, record.coat_mark)
	_cast_shade(0.)


# Both models use the same age, species and shared joint meshes. Copy only
# the local transforms and flags. The source can be retired immediately.
func _capture(copy: Node3D, source: Node3D) -> void:
	for i in copy.get_child_count():
		var part := copy.get_child(i)
		var live := source.get_child(i)
		_joints[part] = Joint.new(part, live)
		_capture(part, live)


func _torso() -> Vector3:
	var p := _pivot
	var node: Node3D = _centre
	while node != _rig:
		p = node.transform * p
		node = node.get_parent()
	return p


func _pose_at_start() -> void:
	_rig.transform = _start
	for joint: Joint in _joints.values():
		joint.part.transform = joint.initial
		joint.part.visible = joint.first_visible
	_rig.follow_branch(Vector3(_support.x, _support.y, _support.z), _support.w)


func _mark(part, delay: float, swing: Vector3) -> void:
	if not part:
		return
	var joint: Joint = _joints[part]
	joint.delay = delay
	joint.swing = swing


func _dynamics() -> void:
	var aquatic := _kind in H.FISH
	var soft := _kind in H.FROGS or _kind in H.REPTILES
	var effort := .36 if soft else (.54 if _kind == H.ELEPHANT else 1.)
	_mark(_rig.get_focus(), .17, Vector3(-.09, -.12 * _side, .15 * _side) * effort)
	if _rig.get("_neck") is MeshInstance3D:
		_mark(_rig._neck, .098, Vector3(-.16, .07 * _side, .04) * effort)
	if _rig.get("_tail") is MeshInstance3D:
		_mark(_rig._tail, .19, Vector3(-.21, (.67 if aquatic else .32) * _side, .08))
	if _rig.get("_tip") is MeshInstance3D:
		_mark(_rig._tip, .29, Vector3(-.24, .22 * _side, 0.))
	if _rig.get("_ears") is Array:
		for ear in _rig._ears:
			_mark(ear, .23, Vector3(-.17, .08, .27 * _side))
	for chain in ["_plume", "_trunk"]:
		if _rig.get(chain) is Array:
			var links: Array = _rig.get(chain)
			for i in links.size():
				_mark(links[i], .08 + .22 * i / links.size(), Vector3(.059, -.032 * _side, 0.))
	# All leg rotations are about the original sockets. The upper side
	# stays extended a little longer and moves through a broader arc.
	for key in ["_upper", "_legs", "_thighs", "_lower", "_hooves", "_paws", "_feet"]:
		if not _rig.get(key) is Array:
			continue
		var legs: Array = _rig.get(key)
		for i in legs.size():
			var s := 1. if i % 2 else -1.
			var hind := i >= 2
			if _rig is Animal.Small:
				s = 1. if i >= 2 else -1.
				hind = i % 2 == 1
			var late := .24 if s == _side else 0.
			var delay := -.34 + late + (.062 if hind else 0.)
			var bend := .26 if hind else -.31
			if key == "_lower":
				bend *= -1.32
				delay += .07
			elif key in ["_hooves", "_paws", "_feet"]:
				delay += .21
				bend *= .7
			_mark(legs[i], delay, Vector3(bend, .046 * s, .12 * s) * effort)
	if _kind in H.BIRDS or _kind in H.BATS:
		_wings()
	elif _kind in H.SNAKES:
		for i in _rig._segments.size():
			var f: float = float(i) / _rig._segments.size()
			_mark(_rig._segments[i], .28 * f, Vector3(0., .12 * sin(f * TAU), 0.))


func _wings() -> void:
	var bird := _kind in H.BIRDS
	var arms: Array = _rig._arms if bird else _rig._fore
	var hands: Array = _rig._hands if bird else _rig._hand
	var coats: Array = _rig._fold if bird else _rig._cloak
	# Sample the species' own extended wing. Only these three joints
	# per side are kept. All other transforms come from live and rest.
	_rig.animate(3.81, 1.19, .1, 0., 1.)
	for i in 2:
		var s := 1. if i else -1.
		var upper := s == _side
		var extension := (.95 if upper else .76) if _airborne else (.41 if upper else .14)
		for node in [arms[i], hands[i], coats[i]]:
			var j: Joint = _joints[node]
			j.wing = true
			j.delay = .054 if upper else -.28
			if node == coats[i]:
				j.crest = j.final
				j.crest.basis = j.final.basis.scaled(Vector3.ONE * (1. - .85 * extension))
				j.swing = Vector3(0., .29 * s, .49 * s) * extension
				if not j.first_visible:
					j.initial = j.crest
			elif node == arms[i]:
				j.crest = node.transform
				var turn := Vector3(.14, -s * (1. - extension), s * (.44 if upper else .23))
				j.crest.basis = Basis.from_euler(turn).scaled(Vector3.ONE * extension)
				j.final = j.crest
				j.final.basis = Basis.from_euler(Vector3(0., -1.35 * s, .21 * s)).scaled(Vector3.ONE * .053)
				if not j.first_visible:
					j.initial = j.final
				j.swing = Vector3(.07, .18 * s, .17 * s)
			else:
				j.crest = node.transform
				j.swing = Vector3(.16, -.24 * s, -.31 * s)


func advance(dt: float) -> bool:
	if not _rig:
		return true
	elapsed = clampf(elapsed + dt, 0., duration)
	if elapsed >= duration:
		_joints.clear()
		_centre = null
		# A single long frame can skip the entire descent. Clear wind
		# support on the shared coat even if no interim poses were drawn.
		_rig.follow_branch(Vector3.ZERO, 0.)
		_rig.free()
		_rig = null
		_body.show()
		_shade.visible = not _floating
		_shade.scale = _shadow_scale
		_shade.position = Vector3.ZERO
		return true
	if elapsed == 0.:
		return false
	var t := minf(1., elapsed / impact)
	var after := maxf(0., (elapsed - impact) / _settle_time)
	var recoil := sin(3.12 * PI * after) * exp(-4.2 * after) * (1. - after)
	var phase := t + .36 * after
	for j: Joint in _joints.values():
		j.sample(phase, recoil)
	_reconnect()
	if _support.w > 0.:
		_rig.follow_branch(Vector3(_support.x, _support.y, _support.z),
			_support.w * (1. - smoothstep(0., .14, elapsed)))
	_fall(t, after, recoil)
	if _rig.coat_mark:
		Paint.origin(_rig)
	_cast_shade(t)
	return false


# The walking solvers draw some linked bones as siblings. After turning
# each link, place the next socket at the actual end of the preceding one.
# Bird and rodent links use different local units from river species.
func _reconnect():
	if _kind in H.BIRDS:
		_link(_rig._thighs, _rig._shins, _rig._feet, Vector3.DOWN * .1)
	elif _rig is Animal.Small:
		_link(_rig._legs, _rig._shins, _rig._paws, Vector3.DOWN * 14.)
	elif _kind in H.SNAKES:
		var links: Array = _rig._segments
		for i in range(1, links.size()):
			links[i].position = links[i - 1].transform * (Vector3.BACK * _rig.STEP)
		_rig._head.position = links[0].position
	elif _kind in H.REPTILES:
		_link(_rig._legs, _rig._forearms, _rig._feet, Vector3.BACK)
	elif _kind in H.FROGS:
		_link(_rig._upper, _rig._lower, _rig._feet, Vector3.BACK)


func _link(upper: Array, lower: Array, feet: Array, tip: Vector3) -> void:
	for i in upper.size():
		lower[i].position = upper[i].transform * tip
		feet[i].position = lower[i].transform * tip


func _fall(t: float, after: float, recoil: float) -> void:
	# The pivot is inside the torso, never at the feet or at the origin
	# of an animated branch. Resolve altitude separately from lateral sway.
	var lean := smoothstep(.0 if _airborne else .13, 1.12, t + .3 * after)
	var frame := _start.interpolate_with(_finish, lean)
	var swing := sin(t * PI)
	var pitch := (.32 if _airborne else .136) + .06 * _speed
	if _kind in H.SNAKES or _kind in H.REPTILES or _kind in H.FROGS:
		pitch *= .18
	var rotation := Vector3(-pitch * (swing - .44 * recoil), .094 * swing * _side, .17 * recoil * _side)
	frame.basis *= Basis.from_euler(rotation)
	var travel := t * (2. - t) if _airborne else smoothstep(.0, 1.07, t + .3 * after)
	var point := _from.lerp(_to, travel)
	var gravity := t * t if _height > .0 else smoothstep(.0, 1., t)
	point += _up * _height * (travel - gravity)
	var bounce := maxf(0., recoil) * minf(.085, dimensions.y * .102)
	point.y += bounce
	frame.origin = point - frame.basis * _torso()
	_rig.transform = frame


func _cast_shade(t: float) -> void:
	if _floating:
		_shade.hide()
		return
	var extent := smoothstep(.0, 1., t)
	_shade.position = _shadow_start * (1. - (t * (2. - t) if _airborne else extent))
	if _airborne:
		extent = smoothstep(.43, 1., t)
		_shade.visible = extent > .015
	_shade.scale = _shadow_scale * maxf(.01, lerpf(0. if _airborne else .64, 1., extent))
