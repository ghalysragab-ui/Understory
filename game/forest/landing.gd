extends Node3D
## All the joinery, trapped litter and lantern fittings share one surface.
const LAMP := Vector3(-1.42, 1.92, 29.28)
const IRON := Color("0f0f21")
const METAL := Color("38304b")
const WOOD := 0
const DETAIL := 1
const GLASS := 2
const LEAF := 3
const ROPE := 4
const FACE := -0.203
const OAK := [Color("603549"), Color("482f48"), Color("664054"), Color("58344e")]

var _rng := RandomNumberGenerator.new()
var _st := SurfaceTool.new()


func setup(world: Node3D) -> void:
	_rng.seed = 16271
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_deck()
	_post(LAMP, 1.685, 0.146)
	_lantern()
	for i in 46:
		_leaf()
	var landing := MeshInstance3D.new()
	landing.mesh = _st.commit()
	_st.clear()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://forest/landing.gdshader")
	mat.set_shader_parameter("ink", preload("res://forest/ink.png"))
	landing.material_override = mat
	add_child(landing)
	world.box_at(Vector3(0, 0.475, 31.25), Vector3(4.5, 0.15, 6.5))
	world.box_at(Vector3(LAMP.x, 1.46, LAMP.z), Vector3(0.329, 1.91, 0.329))
	var halo := MeshInstance3D.new()
	halo.mesh = QuadMesh.new()
	halo.mesh.size = Vector2(1.55, 1.55)
	halo.position = LAMP
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.material_override = ShaderMaterial.new()
	halo.material_override.shader = preload("res://forest/landing_glow.gdshader")
	halo.material_override.render_priority = 2
	add_child(halo)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, part: int) -> void:
	_st.set_normal((b - a).cross(d - a).normalized())
	_st.set_color(color)
	_st.set_uv2(Vector2(part, 0.0))
	for i in [0, 1, 2, 0, 2, 3]:
		_st.set_uv([Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT][i])
		_st.add_vertex([a, b, c, d][i])


func _tube(a: Vector3, b: Vector3, r0: float, r1: float, color: Color, n := 6, part := DETAIL) -> void:
	var frame := Quaternion(Vector3.UP, (b - a).normalized())
	for i in n:
		var u := frame * Vector3.BACK.rotated(Vector3.UP, FACE + i * TAU / n)
		var v := frame * Vector3.BACK.rotated(Vector3.UP, FACE + (i + 1) * TAU / n)
		var tint := color.darkened(0.24 * (1.0 - absf(v.x)))
		_quad(a + u * r0, a + v * r0, b + v * r1, b + u * r1, tint, part)


func _deck() -> void:
	var z := 28.0
	for i in 25:
		var gap := _rng.randf_range(0.004, 0.013)
		var x0 := -2.25 + _rng.randf_range(-0.04, 0.04)
		var x1 := 2.25 + _rng.randf_range(-0.057, 0.013)
		var z1 := 28.0 + (i + 1) * 0.26 + _rng.randf_range(-0.025, 0.025)
		var y := 0.55 + _rng.randf_range(-0.003, 0.003)
		var plank: Color = OAK[_rng.randi() % OAK.size()]
		var corners := [
			Vector3(x0, y, z), Vector3(x0, y, z1 - gap), Vector3(x1, y, z1 - gap), Vector3(x1, y, z)
		]
		_quad(corners[0], corners[1], corners[2], corners[3], plank, WOOD)
		# Slightly bevel the plank rims, leaving a line of deep ink below.
		for j in 4:
			var a: Vector3 = corners[j]
			var b: Vector3 = corners[(j + 1) % 4]
			var bevel := (b - a).normalized().cross(Vector3.UP) * gap * 0.47 + Vector3.DOWN * 0.009
			_quad(a + bevel, b + bevel, b, a, plank.lightened(0.076), DETAIL)
			_quad(a + Vector3.DOWN * 0.19, b + Vector3.DOWN * 0.19, b + bevel, a + bevel, IRON, DETAIL)
		for x in [-1.99, 1.99]:
			var nail := Vector3(x + _rng.randf_range(-0.02, 0.02), y, (z + z1) * 0.5)
			_tube(nail, nail + Vector3.UP * 0.006, 0.019, 0.013, IRON)
			_tube(nail + Vector3.UP * 0.006, nail + Vector3.UP * 0.007, 0.013, 0.0001, METAL)
		z = z1
	for x in [-2.05, 2.05]:
		for p in [28.23, 31.25, 34.27]:
			_tube(Vector3(x, -0.52, p), Vector3(x, 0.48, p), 0.115, 0.102, OAK[0], 8)


func _post(where: Vector3, height: float, radius: float) -> void:
	var base := Vector3(where.x, 0, where.z)
	for i in 8:
		var u := Vector3.BACK.rotated(Vector3.UP, FACE + i * TAU / 8)
		var v := Vector3.BACK.rotated(Vector3.UP, FACE + (i + 1) * TAU / 8)
		var top := base + Vector3.UP * height
		_quad(base + u * radius, base + v * radius, top + v * radius, top + u * radius, OAK[i % 4], WOOD)
	for y in [0.595, height - 0.102]:
		var p: Vector3 = base + Vector3.UP * y
		_tube(p, p + Vector3.UP * 0.063, radius + 0.012, radius + 0.012, IRON, 8)
		_tube(p, p + Vector3.UP * 0.006, radius + 0.014, radius + 0.014, METAL, 8)
	# Three turns of twisted cord, rising to meet the upper collar.
	for i in 84:
		var a := i * TAU / 28.0
		var b := (i + 1) * TAU / 28.0
		var p := base + Vector3.UP * (height - 0.235 + i * 0.0013)
		var u := Vector3.BACK.rotated(Vector3.UP, a) * (radius + 0.007)
		var v := Vector3.BACK.rotated(Vector3.UP, b) * (radius + 0.007)
		_tube(p + u, p + v + Vector3.UP * 0.0013, 0.019, 0.019, Color("904c34"), 5, ROPE)


func _lantern() -> void:
	# Turned foot, amber glass, overhanging cap, chimney and a folded bail.
	var profile := [
		[-0.24, 0.174, IRON],
		[-0.204, 0.20, METAL],
		[-0.181, 0.20, IRON],
		[-0.158, 0.155, METAL],
		[-0.144, 0.149, IRON],
		[0.134, 0.17, Color.WHITE],
		[0.142, 0.207, IRON],
		[0.162, 0.207, METAL],
		[0.229, 0.123, METAL],
		[0.243, 0.118, IRON],
		[0.244, 0.085, METAL],
		[0.296, 0.085, METAL],
		[0.303, 0.106, IRON],
		[0.322, 0.106, METAL],
		[0.355, 0.0001, IRON]
	]
	for i in range(1, profile.size()):
		var a: Array = profile[i - 1]
		var b: Array = profile[i]
		_tube(
			LAMP + Vector3.UP * a[0],
			LAMP + Vector3.UP * b[0],
			a[1],
			b[1],
			b[2],
			6,
			GLASS if i == 5 else DETAIL
		)
	for i in 6:
		var u := Vector3.BACK.rotated(Vector3.UP, FACE + i * TAU / 6)
		var v := Vector3.BACK.rotated(Vector3.UP, FACE + (i + 1) * TAU / 6)
		var p := LAMP - Vector3.UP * 0.144
		var q := LAMP + Vector3.UP * 0.134
		_tube(p + u * 0.153, q + u * 0.173, 0.014, 0.014, IRON)
		_tube(p + u * 0.157, q + v * 0.177, 0.0038, 0.0038, IRON, 4)
		_tube(p + v * 0.157, q + u * 0.177, 0.0038, 0.0038, IRON, 4)
		var h := LAMP + u * 0.085 + Vector3.UP * 0.258
		_tube(h, h + Vector3.UP * 0.025, 0.009, 0.009, IRON)
	var side := Vector3.RIGHT.rotated(Vector3.UP, 0.60)
	var p := LAMP + Vector3.UP * 0.197
	for i in 14:
		var a := PI * i / 14
		var b := PI * (i + 1) / 14
		var u := side * cos(a) * 0.154 + Vector3.UP * sin(a) * 0.292
		var v := side * cos(b) * 0.154 + Vector3.UP * sin(b) * 0.292
		_tube(p + u, p + v, 0.011, 0.011, IRON)


func _leaf() -> void:
	var p := Vector3(_rng.randf_range(-2.1, 2.1), 0.556, _rng.randf_range(28.11, 34.28))
	if _rng.randf() < 0.7:
		p.x = _rng.randf_range(1.42, 2.13) * signf(p.x)
	var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * _rng.randf()) * _rng.randf_range(0.08, 0.23)
	var wing := axis.cross(Vector3.UP) * _rng.randf_range(0.13, 0.25)
	var tint := Color("78323f").lerp(Color("c47126"), _rng.randf())
	var up := Vector3.UP * _rng.randf_range(0.014, 0.04)
	var vein := Vector3.ZERO
	var leaf_edge := Vector3.ZERO
	var last_far := Vector3.ZERO
	for j in 5:
		var t := j * 0.25
		var mid := p + axis * t + up * (0.96 * t * t + 0.24 * cos(2.0 * PI * t))
		var width := 0.028 + sin(t * PI)
		var lift := Vector3.UP * (0.013 * width)
		var edge := mid + wing * width + lift
		var far := mid - wing * width + lift * 0.45
		if j > 0:
			_quad(vein, mid, edge, leaf_edge, tint, LEAF)
			_quad(vein, mid, far, last_far, tint.darkened(0.31), LEAF)
		vein = mid
		leaf_edge = edge
		last_far = far
