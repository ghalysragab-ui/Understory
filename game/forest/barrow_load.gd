extends "res://fauna/resting_body.gd"
## The stowed pose belongs to the cart alone. Leave the field figure, saved
## mass/genetics and the cabinet miniature independent of deck space.
const NILE := RiverArt.River.BASE + RiverArt.River.NILE
const HIPPO := RiverArt.River.BASE + RiverArt.River.HIPPO
const STRADDLE := [H.HOG, H.GIANT_HOG, H.YELLOW_BACK, H.BUFFALO, H.BONGO, H.OKAPI,
	H.SITATUNGA, H.CHIMP, H.GORILLA, H.LEOPARD, H.ELEPHANT, HIPPO]
var _joints: Array[MeshInstance3D] = []
var _pivots := PackedVector3Array()
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _tip: MeshInstance3D
var _rib_height := 0.
var _on_rails := false
var _seat_y := 0.
var _deck_width := 0.
var _above := 0.
var _tip_rest := 0.
var _phase := 0.
var _side := 1.
var _bulk := 1.


func stow(item: Dictionary, row: int) -> void:
	_side = 1. if row % 2 == 0 else -1.
	var id := String(item.id).get_slice("/", 1).to_int()
	if item.young:
		_bulk = clampf(item.get("natural_scale", .78), .78, 1.)
	_phase = float(id % 64) * TAU / 64.
	if item.kind == NILE:
		_crocodile(item, id)
		_on_rails = true
	else:
		# Use the field silhouette to test fit before unfolding the legs.
		var rig := setup(item, item.kind in STRADDLE)
		_on_rails = dimensions.z > 1.02 or dimensions.x > .72 or dimensions.y > .56
		if rig:
			if _on_rails:
				_saddle(item, rig)
			rig.free()


# Rest the ribcage across the rails. The legs fall away on opposite sides,
# with the loose lower links hanging from the knee rather than pointing out.
func _saddle(item: Dictionary, rig) -> void:
	var k: int = item.kind
	var ape := k in [H.GORILLA, H.CHIMP]
	var neck: MeshInstance3D = rig._head if k == HIPPO else rig._neck
	rig.transform = Transform3D.IDENTITY
	if k == H.LEOPARD:
		for i in rig._plume.size():
			rig._plume[i].rotation = Vector3(.47 if i == 0 else .20, .075 * _side, 0.)
	var bow := -.92
	if k in [H.BONGO, H.SITATUNGA, H.OKAPI]:
		bow = -1.52
	elif k in [H.HOG, H.GIANT_HOG, H.ELEPHANT]:
		bow = -.52
	elif k == HIPPO:
		bow = -.78
	neck.rotation = Vector3(bow, .38 * _side, -.20 * _side)
	if k != HIPPO:
		rig._face.rotation = Vector3(-.10, .22 * _side, -.09 * _side)
	var legs: Array = rig._legs if k == HIPPO else rig._upper
	for i in 4:
		var leg: MeshInstance3D = legs[i]
		var reach := 1. if leg.position.z < 0. else -1.
		var outward := signf(leg.position.x)
		# Shorter bodies have to reach farther to clear the near rail.
		var tilt := clampf(1.36 - 1.58 * absf(leg.position.z), .38, 1.02)
		if ape:
			tilt = 1.15 if reach > 0. else .94
		tilt -= .085 * outward * _side
		leg.rotation = Vector3(tilt * reach, 0., outward * .16)
		if k != HIPPO:
			rig._lower[i].rotation = Vector3(-.91 * tilt * reach, 0., -.15 * outward)
			if i < rig._cannons.size():
				rig._cannons[i].rotation.x = -.19 * reach
			rig._hooves[i].rotation = Vector3(-.28 * reach, 0., 0.)
	# Keep all six surfaces in the original model's coordinate frame. This
	# lets them share one coat, including the saved markings and weathering.
	_body.material_override = rig._material
	if item.has("coat_mark"):
		Paint.rest(rig, _body, Transform3D.IDENTITY, item.coat_mark)
	for joint in [neck, legs[0], legs[1], legs[2], legs[3]]:
		var frame: Transform3D = rig._body.transform if joint.get_parent() == rig._body else Transform3D.IDENTITY
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_collect(surface, joint, frame)
		var piece := MeshInstance3D.new()
		piece.mesh = surface.commit()
		piece.material_override = _body.material_override
		_body.add_child(piece)
		_joints.append(piece)
		_pivots.append(frame * joint.position)
		joint.hide()
	var torso := SurfaceTool.new()
	torso.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(torso, rig, Transform3D.IDENTITY)
	_body.mesh = torso.commit()
	_shade.hide()
	var body: AABB = rig._body.transform * rig._body.mesh.get_aabb()
	var span := _body.mesh.get_aabb()
	for part in _joints:
		span = span.merge(part.mesh.get_aabb())
	var size := _body.scale.x
	_rib_height = (body.position.y + .22 * body.size.y) * size
	_above = body.end.y * size - _rib_height
	_deck_width = body.size.x * size
	dimensions = span.size * size


# Fold at the animal's actual joints before merging the pieces. Keeping
# only three hinges lets the loose ends lag the axle over rough ground.
func _hinge(part: MeshInstance3D, holder: MeshInstance3D) -> MeshInstance3D:
	var pose := part.transform
	part.transform = Transform3D.IDENTITY
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(surface, part, Transform3D.IDENTITY)
	var link := MeshInstance3D.new()
	link.material_override = _body.material_override
	link.mesh = surface.commit()
	link.transform = pose
	holder.add_child(link)
	part.hide()
	return link


func _crocodile(item: Dictionary, individual: int) -> void:
	var rig := RiverArt.figure(item.kind, individual, item.young, true) as RiverArt.Giant
	rig.rotation = Vector3.ZERO
	rig._body.transform = Transform3D.IDENTITY
	rig._head.rotation = Vector3(-.65, .34 * _side, -.09 * _side)
	for leg in rig._legs:
		var s := signf(leg.position.x)
		leg.rotation = Vector3(.12 if leg.position.z > 0. else -.16, .1*s, -.55*s)
	# A continuous descending curve turns back under the foreboard. Convert
	# desired orientations in the torso frame into local joint rotations.
	var turns := [.18, .54, .97, 1.52, 2.12, 2.74]
	var dips := [.31, .73, .83, .65, .28, -.13]
	var last := Basis.IDENTITY
	for i in rig._tail.size():
		var bend := Basis(Vector3.UP, turns[i] * _side) * Basis(Vector3.RIGHT, dips[i])
		rig._tail[i].basis = last.transposed() * bend
		last = bend
	add_child(_body)
	_body.material_override = rig._material
	_head = _hinge(rig._head, _body)
	# Save the root-relative hinge before flattening the intervening links.
	var pivot := rig._tail[1].transform * rig._tail[2].transform * rig._tail[3].transform
	_tip = _hinge(rig._tail[3], _body)
	_tail = _hinge(rig._tail[0], _body)
	_tip.reparent(_tail, false)
	_tip.transform = pivot
	_tip_rest = _tip.rotation.x
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(trunk, rig, Transform3D.IDENTITY)
	_body.mesh = trunk.commit()
	var span := _body.mesh.get_aabb()
	span = span.merge(_head.transform * _head.mesh.get_aabb())
	span = span.merge(_tail.transform * _tail.mesh.get_aabb())
	span = span.merge((_tail.transform * _tip.transform) * _tip.mesh.get_aabb())
	var size: float = item.get("natural_scale", 1.)
	_body.scale = Vector3.ONE * size
	dimensions = span.size * size
	_rib_height = .14 * size
	# Only shoulders and hips compete for space in the bed. The curled tail
	# lies past the end board, below both the player and the other riders.
	_deck_width = .78 * size
	_above = .48 * size
	rig.free()
	_shade.free()
	_shade = null


static func support(level: int) -> float:
	# Bearing surface above the lower mat, rising with the side rails.
	return .209 if level == 1 else (.456 if level >= 6 else .367)


func rail_height(level: int) -> void:
	if _on_rails:
		position.y = support(level) + _seat_y
		rotation.y = _side * PI * .5
	else:
		position.y = support(level) - .082


# Side rails carry the torso. The rest of the curved silhouette drops
# under its own weight, with a rigid continuation beyond the rounded lip.
# Bake once into this private pose, including the corresponding normals.
func _hang() -> void:
	var size := _body.scale.x
	var radius := maxf(.25, dimensions.y*.86)
	var maximum := minf(.53, .49 / maxf(.1, dimensions.z*.5-.4))
	var arrays := _body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var stamp = _body.material_override.get_shader_parameter("coat_stamp")
	if stamp is Vector4 and stamp.w > 0.:
		var point := Vector3(stamp.x,stamp.y,stamp.z) * size
		point = _bend(point, radius, maximum) * point / size
		_body.material_override.set_shader_parameter("coat_stamp",Vector4(point.x,point.y,point.z,stamp.w))
	for i in points.size():
		var point := points[i] * size
		if absf(point.z) > .407:
			var pose := _bend(point, radius, maximum)
			points[i] = pose * point / size
			normals[i] = pose.basis * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_body.mesh = mesh
	_shade.hide()


func _bend(p: Vector3, radius: float, maximum: float) -> Transform3D:
	var side := signf(p.z)
	var run := maxf(0., absf(p.z)-.407)
	var angle := minf(maximum, run / radius)
	var turn := Basis(Vector3.RIGHT, side*angle)
	var pivot := Vector3(0., dimensions.y*.36, side*(.407 + angle*radius))
	var end := Vector3(0., pivot.y + radius*(cos(angle)-1.), side*(.407 + radius*sin(angle)))
	return Transform3D(turn, end - turn*pivot)


func _span(width: float, height: float, level: int) -> void:
	if _head or not _joints.is_empty():
		var allowance := 1. if _head else _bulk
		var factor := minf(1., allowance * minf(width / _deck_width, height / _above))
		if not _joints.is_empty():
			# Reserve ground clearance even on the lowest cart tier.
			factor = minf(factor, .68 / maxf(.01, _rib_height))
		_body.scale *= factor
		dimensions *= factor
		_above *= factor
		_deck_width *= factor
		_rib_height *= factor
		if _head:
			_seat_y = -_rib_height
		else:
			_body.position.y = -_rib_height
	else:
		fit(Vector3(width / .72, height * 1.15, 3.06) * _bulk)
		_deck_width = dimensions.x * .72
		_above = dimensions.y * .87
		_seat_y = -.13 * dimensions.y
		_hang()
	rail_height(level)


func swing(amount: float, phase: float) -> void:
	if not _on_rails:
		return
	var beat := amount * sin(phase + _phase)
	rotation.z = beat*.012
	for i in _joints.size():
		var wave := phase + _phase - .63 * i
		var turn := Basis(Vector3.RIGHT, (.043 if i == 0 else .072) * amount * sin(wave))
		turn *= Basis(Vector3.BACK, .034 * amount * cos(wave))
		_joints[i].transform = Transform3D(turn, _pivots[i] - turn * _pivots[i])
	if _head:
		_head.rotation.x = -.65 + .038 * beat
		_tail.rotation.x = .31 + .047 * amount * sin(phase - .65 + _phase)
		_tip.rotation.x = _tip_rest + .09 * amount * sin(phase - 1.34 + _phase)


static func arrange(loads: Array, level: int) -> void:
	var loose := []
	var across := []
	for model in loads:
		if model._on_rails:
			across.append(model)
		else:
			loose.append(model)
	# Pack small creatures on the mat without enlarging them. Share a
	# single lane when possible so long, narrow specimens retain length.
	var columns := mini(2, loose.size())
	for i in loose.size():
		var model = loose[i]
		var split := loose.size() > 2 and (i > 0 or loose.size() == 4)
		var side := 1. if i % 2 == 1 or (loose.size() == 3 and i == 2) else -1.
		var width := .72 if columns == 1 else .34
		if across.is_empty():
			model.fit(Vector3(width, .5, .49 if split else 1.02))
			model.position = Vector3(side*.184 if columns > 1 else 0., 0., (-.26 if i < 2 else .26) if split else 0.)
		else:
			# Keep the smaller load visible by the handles, behind the saddle.
			model.fit(Vector3(.27, .33, .67 / loose.size()))
			model.position = Vector3(((i+.5) / loose.size() - .5)*.69, 0., .366)
			model.rotation.y = PI*.5
		if i % 2:
			model.rotation.y += PI
		model.rail_height(level)
	if across.is_empty():
		return
	var count := across.size()
	var tiers := 2 if count > 2 else 1
	var lanes := 1 if count == 1 else 2
	var width := 1.51 if loose.is_empty() else 1.14
	for i in count:
		var model = across[i]
		model._span(width / lanes - .012, .72 / tiers, level)
		var centre := -.14 if loose.is_empty() else -.36
		model.position.z = centre + (i % lanes - (lanes-1)*.5) * width / lanes
		if i >= 2:
			model._seat_y += across[i-2]._above
			model.rail_height(level)
