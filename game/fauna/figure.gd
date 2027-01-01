extends Node3D
## Original procedural rigs. Each articulated piece has one vertex-painted mesh.
## Instances of the same species reuse the baked meshes across the forest.
const Appearance := preload("res://fauna/appearance.gd")
const COAT := preload("res://fauna/coat.gdshader")
const BAKED := "res://fauna/baked/"
# Eye layers occupy separate UV2 regions of the existing face surface.
# The coat shader can light an iris while preserving a dark pupil.
const Eye := preload("res://fauna/eye.gd")
var _material: ShaderMaterial
var coat_mark
static var _library := {}
var _meshes: Array = []
var _parts: Array[MeshInstance3D] = []
var _draft := {}
var _key := ""
var appetite := 1.0
var drinking := 0.
var juvenile := false
# Stable proportions are applied to joint transforms, never to the shared mesh.
var traits := Vector3.ZERO
# Grounded = -1, otherwise takeoff to landing in [0, 1].
var jump_phase := -1.0
var compression := 0.0
# Signed turn effort and ascent are measured from the actual path of this
# individual. Static poses and cabinet miniatures keep neutral values.
var steer := 0.
var climb := 0.
var _contact := Vector4.ZERO


class Piece:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var pigment := PackedColorArray()
	var indices := PackedInt32Array()
	var eye_ranges: Array[Vector3i] = []
	var eye_uv := PackedVector3Array()

	func vertex(v: Vector3, n: Vector3, c: Color):
		points.append(v)
		normals.append(n)
		pigment.append(c)

	func stitch(first: int, sides: int):
		for i in sides:
			var left := first + i
			var right := first + (i + 1) % sides
			indices.append_array([left, right, right + sides, left, right + sides, left + sides])

	func bake(region: int) -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		if region > 0 or not eye_ranges.is_empty():
			# Coordinates in the resting joint, shared by all instances. Stripes
			# follow the skin through turns, branch sway and grooming.
			var box := AABB(points[0], Vector3.ZERO)
			for v in points:
				box = box.expand(v)
			var uv := PackedVector2Array()
			var side := PackedVector2Array()
			var span := box.size.max(Vector3.ONE * .00001)
			for v in points:
				var q: Vector3 = (v - box.position) / span
				uv.append(Vector2(q.z, q.y))
				side.append(Vector2(q.x, float(region)))
			var cursor := 0
			for mark in eye_ranges:
				for i in range(mark.x, mark.y):
					var eye := eye_uv[cursor]
					uv[i] = Vector2(eye.x, eye.y)
					side[i] = Vector2(eye.z, float(mark.z))
					cursor += 1
			data[Mesh.ARRAY_TEX_UV] = uv
			data[Mesh.ARRAY_TEX_UV2] = side
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = pigment
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		if not eye_ranges.is_empty():
			# Preserve the small animated details that use a separate paint
			# layer. Store its mask once on the shared mesh, including Web.
			var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
			var unprinted := PackedByteArray()
			for i in range(0, indices.size(), 3):
				unprinted.append(int(tags[indices[i]].y > 3.5))
			mesh.set_meta("unprinted", unprinted)
		return mesh


static func baked_path(key: String) -> String:
	return BAKED + key.replace("/", "_") + ".res"


func prepare(id: String):
	# Horn growth, facial pigment and other age details are baked per cohort.
	_key = id + "/young" if juvenile else id
	if not _library.has(_key):
		# Web exports include the same meshes the source rig would construct.
		# Pay for just the first encounter of this species at this age.
		var path := baked_path(_key)
		if ResourceLoader.exists(path):
			var bundle := load(path)
			if bundle and bundle.has_meta("joints"):
				_library[_key] = bundle.get_meta("joints")
	_meshes = _library.get(_key, [])
	_material = ShaderMaterial.new()
	_material.shader = COAT
	_material.set_shader_parameter("colouring", traits)
	build(id)
	if not _draft.is_empty():
		bake()
	_parts.clear()
	_material.set_shader_parameter("markings", Appearance.stage(self, id))


# The social controller turns the same joint used for feeding and scanning.
# Mammals name it _face, while the bird rigs use _head.
func get_focus() -> Node3D:
	return get("_face") if "_face" in self else get("_head")


func build(_id: String) -> void:
	pass


func animate(_time: float, _phase: float, _motion: float, _alert: float, _flight: float) -> void:
	pass


func part(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.position = at
	node.material_override = _material
	parent.add_child(node)
	if not _meshes.is_empty():
		node.mesh = _meshes[_parts.size()]
	else:
		_draft[node] = Piece.new()
	_parts.append(node)
	return node


func sculpt_eye(
	node: MeshInstance3D, at: Vector3, radius: float, gaze: Vector3, iris: Color,
	shape: Vector3, pupil: Vector2, blinks := true
):
	if _draft.has(node):
		Eye.build(_draft[node], at, radius, gaze, iris, shape, pupil, blinks)


# A little oval of pigment, recessed at the edges. Compared with a
# complete ellipsoid this costs nine vertices and sits against the skin.
func fleck(
	node: MeshInstance3D, at: Vector3, normal: Vector3, axes: Vector2, colour: Color, roll := 0., recess := .22
):
	if not _draft.has(node):
		return
	var piece: Piece = _draft[node]
	var n := normal.normalized()
	var axis := Vector3.BACK if absf(n.y) > .95 else Vector3.UP
	var x := n.cross(axis).normalized().rotated(n, roll)
	var y := x.cross(n)
	var width := minf(axes.x, axes.y)
	var start := piece.points.size()
	piece.vertex(at + n * width * .31, n, colour)
	for i in 8:
		var q := Vector2.from_angle(i * TAU / 8.)
		var offset := x * axes.x * q.x + y * axes.y * q.y
		piece.vertex(at + offset - n * width * recess, n, colour)
		piece.indices.append_array([start, start + 1 + i, start + 1 + (i + 1) % 8])


func ell(
	p: MeshInstance3D,
	center: Vector3,
	radii: Vector3,
	color: Color,
	rotation := Vector3.ZERO,
	sides := 10,
	rings := 7
):
	if not _draft.has(p):
		return
	var piece: Piece = _draft[p]
	# Rounded heads, joints and chests get finer silhouettes. Keep tiny
	# details such as iris glints and claw tips at their authored density.
	var size := radii.length_squared()
	if size >= .01 and sides >= 8:
		sides = maxi(sides, 14 if size > .036 else 12)
		rings = maxi(rings, 8 if size > .036 else 7)
	var basis := Basis.from_euler(rotation)
	for j in rings + 1:
		var angle := PI * (float(j) / rings - 0.5)
		for i in sides:
			var a := TAU * i / sides
			var dir := Vector3(cos(angle) * cos(a), sin(angle), cos(angle) * sin(a))
			var normal := (dir / radii.max(Vector3.ONE * 0.00001)).normalized()
			piece.vertex(center + basis * (dir * radii), basis * normal, color)
		if j:
			piece.stitch(piece.points.size() - 2 * sides, sides)


func _radii(w) -> Vector2:
	return w if w is Vector2 else Vector2.ONE * w


func tube(p: MeshInstance3D, points: Array, widths: Array, color: Color, sides := 7):
	if not _draft.has(p):
		return
	var piece: Piece = _draft[p]
	var axis := Vector3.RIGHT
	if sides >= 8 and sides < 12 and _radii(widths[widths.size() / 2]).length_squared() > .004:
		sides = 12
	for j in points.size():
		var next := mini(j + 1, points.size() - 1)
		var previous := maxi(0, j - 1)
		var tangent: Vector3 = points[next] - points[previous]
		var dir := tangent.normalized()
		# A taper tilts the surface normal along the axis of the limb.
		var taper := _radii(widths[next]) - _radii(widths[previous])
		var slope := taper / maxf(tangent.length(), .00001)
		if absf(axis.dot(dir)) > 0.99:
			axis = Vector3.UP if absf(dir.y) < 0.9 else Vector3.BACK
		axis = axis.slide(dir).normalized()
		var across := axis.cross(dir)
		var scale2 := _radii(widths[j])
		for i in sides:
			var circle := Vector2.from_angle(TAU * i / sides)
			var offset := circle * scale2
			var normal := circle / scale2.max(Vector2.ONE * 0.00001)
			piece.vertex(
				points[j] + axis * offset.x + across * offset.y,
				(axis * normal.x + across * normal.y - dir * normal.dot(slope * circle)).normalized(),
				color
			)
		if j:
			piece.stitch(piece.points.size() - 2 * sides, sides)
		if j == 0 or j == points.size() - 1:
			var base := piece.points.size() - sides
			for i in range(1, sides - 1):
				piece.indices.append_array([base, base + i, base + i + 1])


func tri(p: MeshInstance3D, a: Vector3, b: Vector3, c: Vector3, color: Color):
	if not _draft.has(p):
		return
	var piece: Piece = _draft[p]
	var first := piece.points.size()
	var normal := (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		piece.vertex(v, normal, color)
	piece.indices.append_array([first, first + 1, first + 2])


func bake():
	var head := get_focus()
	var wings: Array = get("_fold") if "_fold" in self else []
	for node in _parts:
		if not _draft[node].points.is_empty():
			var region := (
				1 if node == _parts[0] else 2 if node == head else 3 if node in wings else 0
			)
			node.mesh = _draft[node].bake(region)
		_meshes.append(node.mesh)
	_library[_key] = _meshes
	_draft.clear()


# All joints on one animal share a coat and the same wind transform.
func follow_branch(at: Vector3, flex: float):
	var contact := Vector4(at.x, at.y, at.z, flex)
	if _contact == contact:
		return
	_contact = contact
	_material.set_shader_parameter("support", contact)
	if coat_mark and coat_mark.part:
		coat_mark.part.material_override.set_shader_parameter("support", contact)
