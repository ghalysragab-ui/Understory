extends Node3D
## A motionless field pose reconstructed from the saved individual. The parent
## owns terrain alignment. Local Y is up and Z spans the longest footprint.
const RiverArt := preload("res://fauna/river_specimen_art.gd")
const Paint := preload("res://fauna/coat_mark.gd")
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Primates := preload("res://fauna/primates.gd")
var dimensions := Vector3.ZERO
var _body := MeshInstance3D.new()
var _shade := MeshInstance3D.new()
var _seat := Transform3D.IDENTITY


# The short transition to the ground can keep these exact posed joints.
# Loose items restored from a save only need their two static surfaces.
func setup(record: Dictionary, keep_joints := false) -> Node3D:
	var k: int = record.kind
	var individual := String(record.id).get_slice("/", 1).to_int()
	var river := k >= RiverArt.River.BASE
	var rig := RiverArt.figure(k, individual, record.young, true) if river else Animal.model(
		k, Animal.traits_for(individual), record.young)
	var tier := Animal.Appearance.morph(individual)
	rig._material.set_shader_parameter("morph", Animal.Appearance.TINT[tier])
	var pose := Basis.IDENTITY if river else _pose(rig, k, -1. if individual & 1 else 1.)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(surface, rig, Transform3D(pose, Vector3.ZERO))
	_body.name = "Resting"
	_body.mesh = _settle(surface.commit_to_arrays())
	_body.material_override = rig._material
	# Keep the live silhouette through the fall, pickup and Continue.
	var size: float = record.get("natural_scale", 1. if river else 0.)
	if size == 0. and not river:
		# Older saves only recorded mass. Recover their original scale.
		var condition := .94 + .12 * float(hash(individual ^ 0x3CA1) % 10001) / 10000.
		size = pow(record.grams / (H.MASS_MG[k] * .001 * condition), 1. / 3.)
	if not river:
		size *= H.presentation_scale(k)
	_body.scale = Vector3.ONE * size
	if record.has("coat_mark"):
		Paint.rest(rig, _body, _seat * Transform3D(pose, Vector3.ZERO), record.coat_mark)
	dimensions *= size
	add_child(_body)
	_shade.scale = Vector3.ONE * size
	add_child(_shade)
	if keep_joints:
		var placed := _seat * Transform3D(pose, Vector3.ZERO) * rig.transform
		rig.transform = placed.scaled(Vector3.ONE * size)
		return rig
	rig.free()
	return null


# Preserve the actual body size if the load already fits between the sides.
func fit(bounds: Vector3) -> void:
	if dimensions == Vector3.ZERO or bounds[bounds.min_axis_index()] <= 0.:
		return
	var room := bounds / dimensions
	var factor := minf(1., room[room.min_axis_index()])
	_body.scale *= factor
	_shade.scale *= factor
	dimensions *= factor


func _pose(rig, k: int, side: float) -> Basis:
	rig.appetite = 0.
	rig.compression = .64
	rig.animate(1.91 + .49 * rig.traits.x, 1.76, 0., 0., 0.)
	var roll: float = side * (1.49 + .039 * rig.traits.z)
	if k in H.SNAKES:
		rig._tongue.hide()
		rig._head.rotation.x = -.14
		return Basis.IDENTITY
	if k in H.FROGS or k in H.REPTILES:
		rig._head.rotation.x -= .22
		rig._head.rotation.y += .14 * side
		return Basis(Vector3.BACK, .072 * side)
	if k in H.FISH:
		rig._head.rotation.y = .13 * side
		rig._tail.rotation.y = -.28 * side
		rig._jaw.rotation.x = -.02
	elif k in H.BATS:
		# The folded model normally hangs upside down from a branch.
		rig._body.rotation = Vector3.ZERO
		rig._face.rotation = Vector3(-.23, .19 * side, .13)
	elif k in H.BIRDS:
		_fold_bird(rig, k, side)
	elif rig is Animal.Small:
		rig._face.rotation = Vector3(-.22, .22 * side, .06)
		rig._tail.rotation.y = -.15 * side
		rig._tip.rotation.y = .12 * side
		rig._tail.rotation.x += .26
		rig._tip.rotation.x += .46
		for paw in rig._paws:
			paw.rotation.x -= .42 + .11 * side
	else:
		_fold_mammal(rig, k, side)
	return Basis(Vector3.BACK, roll)


func _fold_bird(rig, k: int, side: float):
	var wading := k in H.WADERS
	rig._neck.rotation = Vector3(-1.06 if wading else -.56, side * .126, .04)
	rig._head.rotation = Vector3(.706 if wading else .19, side * .14, -.17)
	rig._tail.rotation.y = -.143 * side
	for i in 2:
		var knee: Vector3 = rig._thighs[i].position
		var length := knee.distance_to(rig._shins[i].position)
		var upper := 1. if knee.x * side > 0. else 0.
		var thigh := Vector3.DOWN.rotated(Vector3.RIGHT, -1.1 - .12 * upper)
		var lower := Vector3.DOWN.rotated(Vector3.RIGHT, .57 + .22 * upper)
		var hock := knee + thigh * length
		var ankle := hock + lower * length
		rig._bone(rig._thighs[i], knee, hock)
		rig._bone(rig._shins[i], hock, ankle)
		rig._feet[i].position = ankle
		rig._feet[i].rotation.x = -.54


func _fold_mammal(rig, k: int, side: float):
	var elephant := k == H.ELEPHANT
	var horned := k in [H.BONGO, H.BUFFALO, H.SITATUNGA]
	rig._face.rotation = Vector3(-.13, .116 * side, .054 * side)
	rig._neck.rotation = Vector3(-.49, (.008 if horned else .11) * side, 0.)
	for i in 4:
		var upper: Node3D = rig._upper[i]
		var fore := i < 2
		var outer := 1. if upper.position.x * side > 0. else 0.
		if rig is Primates:
			# Bend each elbow about its own socket. One hand settles close
			# to the cheek while the other rests in front of the chest.
			var reach: Vector2 = rig._bones[i]
			var arm := Vector3(.036 * side, -.56 + .23 * outer, -.45 + .51 * outer)
			var leg := Vector3(.041 * side, -.71 + .11 * outer, -.066 - .12 * outer)
			var goal := upper.position + (arm if fore else leg) * (reach.x + reach.y)
			rig._reach(i, upper.position, goal, .018)
			rig._hooves[i].rotation.x += -.29 if fore else .196
		else:
			# Fold the upper and lower links in opposite directions. Keep
			# some separation between the upper and lower pair in profile.
			var bend: float = .23 * outer + .076 * rig.traits.y
			var shoulder := -.34 - bend if fore else .72 + bend
			var elbow := 1.36 + bend if fore else -1.46 - bend
			if elephant:
				shoulder *= .52
				elbow *= .43
			upper.rotation = Vector3(shoulder, .04 * side, -.104 * side)
			rig._lower[i].rotation.x = elbow
			if rig._cannons.size() > i:
				rig._cannons[i].rotation.x = -.58 if fore else .73
			rig._hooves[i].rotation.x = -.36 if fore else .16
	if elephant:
		rig._neck.rotation = Vector3(-.057, .086 * side, 0)
		for i in rig._trunk.size():
			rig._trunk[i].rotation = Vector3(.62 if i == 0 else -.118, 0., -.037 * side)
	elif k in [H.HOG, H.GIANT_HOG]:
		# The muzzle already curves downward. Keep it clear of the folded
		# front legs while the jaw rests on the ground.
		rig._neck.rotation = Vector3(-.034, .104 * side, 0.)
		rig._face.rotation.x = .038
	elif k == H.LEOPARD:
		for i in rig._plume.size():
			rig._plume[i].rotation = Vector3(.54 if i == 0 else -.196, -.038 * side, .0)


func _collect(surface: SurfaceTool, node: Node3D, frame: Transform3D):
	if not node.visible:
		return
	frame *= node.transform
	if node is MeshInstance3D and node.mesh:
		surface.append_from(node.mesh, 0, frame)
	for child in node.get_children():
		_collect(surface, child, frame)


# A stray feather, toe or ear should not hold the torso in the air. Seat
# the lowest 2% of vertices against the floor on this private mesh only.
func _settle(arrays: Array) -> ArrayMesh:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var levels := PackedFloat32Array()
	levels.resize(vertices.size())
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for i in vertices.size():
		levels[i] = vertices[i].y
		bounds = bounds.expand(vertices[i])
	levels.sort()
	var center := bounds.get_center()
	center.y = levels[levels.size() / 50]
	var frame := Basis(Vector3.UP, PI * .5) if bounds.size.x > bounds.size.z else Basis.IDENTITY
	_seat = Transform3D(frame, -(frame * center))
	for i in vertices.size():
		var p := frame * (vertices[i] - center)
		vertices[i] = Vector3(p.x, maxf(0., p.y), p.z)
		normals[i] = (frame * normals[i]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	dimensions = mesh.get_aabb().size
	_shadow(vertices)
	return mesh


const SECTIONS := 18


# Trace the silhouette along its length. Taper the contact shadow around
# tails and beaks instead of placing a dark oval under empty space.
func _shadow(vertices: PackedVector3Array):
	_shade.name = "Contact"
	var extent := dimensions.x * .5
	var profile: Array[Vector2] = []
	profile.resize(SECTIONS + 1)
	profile.fill(Vector2(extent, -extent))
	for p in vertices:
		var i := clampi(roundi((p.z / dimensions.z + .5) * SECTIONS), 0, SECTIONS)
		profile[i].x = minf(profile[i].x, p.x)
		profile[i].y = maxf(profile[i].y, p.x)
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SECTIONS + 1:
		var t := float(i) / SECTIONS
		var ends := profile[i]
		if ends.x >= ends.y:
			ends = Vector2(-extent, extent) * .28
		var width := maxf(extent * .18, (ends.y - ends.x) * .65)
		for s in [-1., 1.]:
			var x := clampf((ends.x + ends.y) * .5 + width * s, -extent, extent)
			strip.set_uv(Vector2(.5 + .5 * s, .5 + (t - .5) * .66))
			strip.add_vertex(Vector3(x, minf(.005, .023 * dimensions.y), (t - .5) * dimensions.z))
		if i > 0:
			for j in [-2, 0, 1, -2, 1, -1]:
				strip.add_index(i * 2 + j)
	var ink := ShaderMaterial.new()
	ink.shader = Animal.Shadow
	_shade.material_override = ink
	_shade.mesh = strip.commit()
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
