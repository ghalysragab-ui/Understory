extends Node3D
## Small damp-ground clusters. Group by the forest grid, not the camera,
## so a bend in the trail or a saved walk brings back the same cluster.
const CELL := 8.
const SIZE := 5
const BANKS := [
	Vector2(.62, 26.14), Vector2(-.64, 24.64), Vector2(-2.85, 25.53),
	Vector2(-1.42, 21.75), Vector2(2.27, 20.08), Vector2(2.13, 24.56), Vector2(4.13, 22.49), Vector2(-30.6, 3.86),
	Vector2(-74.3, 31.4)
]
var _caps: MultiMesh
var _lights: MultiMesh
var _cell := Vector2i.MAX
var _seeded := RandomNumberGenerator.new()
var _forest


func setup(world) -> void:
	_forest = world
	var capacity := SIZE * SIZE + BANKS.size()
	_caps = _batch(_mushroom(), preload("res://forest/cap.gdshader"), capacity * 6)
	_lights = _batch(QuadMesh.new(), preload("res://forest/firelight.gdshader"), capacity * 5)
	update_patches(world.player.position)


func _batch(shape: Mesh, shader: Shader, count: int) -> MultiMesh:
	var field := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_custom_data = true
	data.mesh = shape
	data.instance_count = count
	data.visible_instance_count = 0
	field.multimesh = data
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = shader
	field.material_override = paint
	field.extra_cull_margin = 1.8
	add_child(field)
	return data


# Fluted bell, thin turned lip, recessed gills and a curving stalk.
func _mushroom() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 16
	const SHAPE := [
		Vector2(.012,-.045), Vector2(.008,.074), Vector2(.007,.148),
		Vector2(.066,.135), Vector2(.064,.144), Vector2(.045,.175),
		Vector2(.021,.19), Vector2(0.,.194)
	]
	for j in SHAPE.size():
		var row: Vector2 = SHAPE[j]
		var bend := .018 * sin(12. * row.y)
		for i in SIDES + 1:
			var a := i * TAU / SIDES
			var fluting := sin(a * 3.) + .55 * cos(a * 5.)
			var r := row.x * (1. + .06 * fluting)
			var lift := maxf(r - .027, 0.) * .15 * fluting
			tool.set_uv(Vector2(float(i) / SIDES, float(j)))
			tool.add_vertex(Vector3(cos(a) * r + bend, row.y + lift, sin(a) * r))
			if j and i:
				var k := i + j * (SIDES + 1)
				for n in [k-1, k-SIDES-2, k, k, k-SIDES-2, k-SIDES-1]:
					tool.add_index(n)
	return tool.commit()


func update_patches(eye: Vector3) -> void:
	var cell := Vector2i(floori(eye.x / CELL), floori(eye.z / CELL))
	if _cell == cell:
		return
	_cell = cell
	var counts := Vector2i.ZERO
	for i in SIZE * SIZE + BANKS.size():
		var p: Vector2
		var bank := i >= SIZE * SIZE
		if bank:
			p = BANKS[i - SIZE * SIZE]
			if p.distance_squared_to(Vector2(cell) * CELL + Vector2.ONE * 4.) > 20. * 20.:
				continue
			_seeded.seed = i * 29209
		else:
			var key := cell + Vector2i(i % SIZE - 2, i / SIZE - 2)
			_seeded.seed = 2741 + key.x * 57503 + key.y * 461
			p = (Vector2(key) + Vector2(_seeded.randf(), _seeded.randf())) * CELL
			if absf(p.x) < 4. and absf(p.y - 30.) < 5.:
				continue
		var ground: Vector3 = _forest.surface_point(Vector3(p.x, 0., p.y))
		var hue := _seeded.randf()
		if bank or (ground.y > .075 and ground.y < 2.6 and _seeded.randf() < .42):
			var spin := _seeded.randf() * TAU
			for j in 6:
				var aim := spin + j * 2.4
				var foot: Vector3 = _forest.surface_point(ground + Vector3(cos(aim),0.,sin(aim)) * sqrt(j) * .13)
				if foot.y < .025:
					continue
				var s := (1.47 - .15 * j) * _seeded.randf_range(.82, 1.23)
				var basis := Basis(Vector3.UP, aim) * Basis(Vector3.RIGHT, _seeded.randf_range(-.32, .32))
				_caps.set_instance_transform(counts.x, Transform3D(basis.scaled(Vector3.ONE * s), foot))
				_caps.set_instance_custom_data(counts.x, Color(hue, _seeded.randf(), 0., 1.))
				counts.x += 1
		if bank or ground.y < 1.4:
			for j in 5:
				var origin := ground + Vector3(_seeded.randf_range(-1.9,1.9), 0., _seeded.randf_range(-1.9,1.9))
				origin.y = maxf(0.,ground.y) + _seeded.randf_range(.52,2.42)
				_lights.set_instance_transform(counts.y, Transform3D(Basis.IDENTITY, origin))
				_lights.set_instance_custom_data(counts.y, Color(_seeded.randf(),_seeded.randf(),hue,1.))
				counts.y += 1
	_caps.visible_instance_count = counts.x
	_lights.visible_instance_count = counts.y
