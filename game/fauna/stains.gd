extends MultiMeshInstance3D
## One shared silhouette. Only nearby marks need terrain samples or draw slots.
const Prints := preload("res://fauna/footprints.gd")
const CAPACITY := 1024
const RANGE := 80.
const FADE_SECONDS := 90.
var _world
var _near := PackedVector2Array()
var _slots: Array[Dictionary] = []


func setup(world) -> void:
	_world = world
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _silhouette()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://fauna/stains.gdshader")


# UV.x identifies the centre, each rim point and the three small satellite drops.
static func _silhouette() -> ImmediateMesh:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		shape.surface_set_uv(Vector2.ZERO)
		shape.surface_add_vertex(Vector3.ZERO)
		for j in [i, (i + 1) % 13]:
			var point := Vector2.from_angle(TAU * j / 13.)
			shape.surface_set_uv(Vector2(j + 1, 0.))
			shape.surface_add_vertex(Vector3(point.x, 0., point.y))
	shape.surface_set_uv(Vector2(-1., 0.))
	for offset in [Vector2(-.74, .46), Vector2(.93, .16), Vector2(.52, -1.22)]:
		var centre := Vector3(offset.x, 0., offset.y)
		var x := Vector3.RIGHT * .17
		var y := Vector3.BACK * .21
		for corner in [y, -x, -y, -y, x, y]:
			shape.surface_add_vertex(centre + corner)
	shape.surface_end()
	return shape


static func _on_deck(p: Vector3) -> bool:
	return absf(p.x) < 2.25 and absf(p.z - 31.25) < 3.25


func _frame(mark: Dictionary) -> Transform3D:
	var p: Vector3 = mark.at
	var direction: Vector3 = mark.direction
	var size: float = mark.radius * 2.
	if _on_deck(p):
		p.y = .569
		var yaw := atan2(-direction.x, -direction.z)
		return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(size, 1., size)), p)
	var frame := Prints.ground_frame(_world, p, direction, Vector2.ONE * size)
	frame.origin.y += .009
	return frame


func sync(marks: Array, eye: Vector3) -> void:
	_near.clear()
	for i in marks.size():
		var mark: Dictionary = marks[i]
		var p: Vector3 = mark.at
		var d2 := eye.distance_squared_to(p)
		if d2 >= RANGE * RANGE or mark.left <= 0. or (p.y <= .017 and not _on_deck(p)):
			continue
		_near.append(Vector2(d2, i))
	# The usual case needs no sort. In a crowded clearing, nearest marks win.
	if _near.size() > CAPACITY:
		_near.sort()
	var count := mini(_near.size(), CAPACITY)
	_slots.resize(count)
	for i in count:
		var mark: Dictionary = marks[int(_near[i].y)]
		# Keep the reserved slot invisible while its droplet falls. A new
		# slot assignment on landing will refresh the transform and colour.
		if mark.has("airborne"):
			_slots[i] = {}
			multimesh.set_instance_custom_data(i, Color.TRANSPARENT)
			continue
		# Skip GPU writes while a stationary impression occupies the same
		# slot at full opacity. Only its colour changes during the fade.
		if is_same(mark, _slots[i]):
			if mark.left >= FADE_SECONDS:
				continue
		else:
			_slots[i] = mark
			if not mark.has("frame"):
				mark.frame = _frame(mark)
			multimesh.set_instance_transform(i, mark.frame)
		var phase: float = mark.seed
		var data := Color(1. if mark.minor else 0., fposmod(phase, TAU) / TAU,
			fposmod(phase * 1.7, TAU) / TAU, smoothstep(0., FADE_SECONDS, mark.left))
		multimesh.set_instance_custom_data(i, data)
	multimesh.visible_instance_count = count
