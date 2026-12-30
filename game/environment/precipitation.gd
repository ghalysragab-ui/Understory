extends MultiMeshInstance3D
## Place streaks and their impact marks in a single batch. The impact is the
## first solid hit on the rain's trajectory, or the river surface if higher.
const CAPACITY := 1460
const RADIUS := 14.0

var _camera: Camera3D
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.create(Vector3.UP, Vector3.DOWN, 1)
var _count := 0
var _cursor := 0
var _wind := 0.0
var _direction := Vector2.RIGHT


func setup(camera: Camera3D) -> void:
	_camera = camera
	_rng.seed = 81399
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _build_drop()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	# World-space raindrops have one camera-relative instance budget.
	multimesh.custom_aabb = AABB(Vector3(-3080, -12, -3080), Vector3(6160, 112, 6160))
	material_override = ShaderMaterial.new()
	material_override.render_priority = 1
	material_override.shader = preload("res://environment/precipitation.gdshader")


func set_intensity(
	rain: float, drips: float, wind: float, direction := Vector2.RIGHT, cell := Vector3.ZERO
) -> void:
	_count = roundi(maxf(rain * CAPACITY, drips * 46.0))
	_wind = wind
	_direction = direction
	# After a cell has passed, canopy drips persist independently of its position.
	material_override.set_shader_parameter("cell", cell if rain > 0.0 else Vector3.ZERO)
	visible = _count > 0
	multimesh.visible_instance_count = mini(multimesh.visible_instance_count, _count)


func _physics_process(_delta: float) -> void:
	if _count == 0:
		return
	# Spread collision work over frames. New drops get priority. Replace
	# established streaks as the player walks out of their patch of forest.
	var space := get_world_3d().direct_space_state
	var eye := _camera.global_position
	var active := multimesh.visible_instance_count
	for j in mini(_count, 18):
		var id := active
		if id < _count:
			active += 1
		else:
			_cursor = (_cursor + 1) % _count
			id = _cursor
			var old := multimesh.get_instance_transform(id).origin
			if old.distance_squared_to(eye) < RADIUS * RADIUS and _rng.randf() < 0.84:
				continue
		var offset := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		var center := eye + offset * (1.0 + (RADIUS - 1.0) * sqrt(_rng.randf()))
		var lean := _rng.randf_range(0.054, 0.095)
		var slope := Vector3(-_direction.x * lean * _wind, 1.0, -_direction.y * lean * _wind)
		_ray.from = center + slope * 13.0
		_ray.to = center - slope * (center.y + 5.0)
		var hit := space.intersect_ray(_ray)
		var point := center - slope * center.y
		var normal := Vector3.UP
		if hit and hit.position.y > 0.0:
			point = hit.position
			normal = hit.normal
		var basis := Basis(Quaternion(Vector3.UP, normal))
		multimesh.set_instance_transform(id, Transform3D(basis, point + normal * 0.021))
		var data := Color(_rng.randf(), _rng.randf_range(0.75, 1.28), _rng.randf_range(0.6, 1.1), lean)
		multimesh.set_instance_custom_data(id, data)
	multimesh.visible_instance_count = active


func _build_drop() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# UV distinguishes the line, expanding ring and kicked-up droplets.
	for uv in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_uv(uv)
		st.add_vertex(Vector3.ZERO)
	for i in 8:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 8.0)
		st.set_uv(Vector2(2, 0))
		for v in [a, b, b * 0.77, a, b * 0.77, a * 0.77]:
			st.add_vertex(v)
		if i % 2 == 0:
			st.set_uv(Vector2(3, 0))
			for v in [a * 0.4, a * 0.9 + Vector3.UP, b * 0.61]:
				st.add_vertex(v)
	st.index()
	return st.commit()
