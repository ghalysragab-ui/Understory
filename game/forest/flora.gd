extends Node3D
## One bent, ribbed mesh per growth habit. Variation is deterministic and local.
## The plants deliberately have no physics bodies.
enum { ROSETTE, PADDLE, PURPLE, FERN, SEEDLING, SEDGE, PALM, GINGER }
const CELL := 12.0
const HEIGHT := [0.55, 1.9, 1.35, 1.1, 0.26, 1.35, 2.45, 1.1]
const REACH := [29.0, 42.0, 33.0, 31.0, 23.0, 29.0, 43.0, 28.0]
const INK := preload("res://forest/flora.gdshader")
const UP := Vector3.UP

var _cells := {}
var _kind: int
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _pigment := PackedColorArray()
var _indices := PackedInt32Array()
var _coarse := PackedInt32Array()
var _distant := PackedInt32Array()


func plant(kind: int, pos: Vector3, scale_factor: float, yaw: float) -> void:
	var key := Vector3i(floori(pos.x / CELL), kind, floori(pos.z / CELL))
	if not _cells.has(key):
		_cells[key] = []
	var lift := 1.0 + sin(yaw * 7.0) * 0.14
	var basis := Basis(UP, yaw).scaled(Vector3(1.0, lift, 1.0) * scale_factor)
	_cells[key].append(Transform3D(basis, pos))


func finish() -> void:
	var meshes := []
	for kind in HEIGHT.size():
		meshes.append(_make_plant(kind))
	for cell in _cells:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[cell.y]
		batch.instance_count = _cells[cell].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, _cells[cell][i])
		var stand := MultiMeshInstance3D.new()
		stand.multimesh = batch
		stand.visibility_range_end = REACH[cell.y]
		stand.extra_cull_margin = 0.4
		if cell.y != PADDLE and cell.y != PURPLE:
			stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_cells.clear()


func _make_plant(kind: int) -> ArrayMesh:
	_kind = kind
	_points.clear()
	_normals.clear()
	_uv.clear()
	_pigment.clear()
	_indices.clear()
	_coarse.clear()
	_distant.clear()
	match kind:
		ROSETTE:
			for i in 9:
				var f := Vector3.RIGHT.rotated(UP, i * 2.4)
				var a := i / 8.0
				var spread := lerpf(0.83, 0.4, a) + 0.06 * sin(i * 4.0)
				var tip := lerpf(0.08, 0.44, a)
				_blade(Vector3(0, -0.04, 0), f, spread, tip, 0.38, 0.224 - 0.07 * a, i)
		PADDLE:
			for i in 7:
				var f := Vector3.RIGHT.rotated(UP, i * 2.4)
				var a := i / 6.0
				var base := f * (0.53 - 0.38 * a) + UP * (0.52 + 0.54 * a)
				_stalk(f * 0.11 - UP * 0.1, base, 0.019)
				_blade(base, f, 0.89 - 0.38 * a, 0.07 + 0.76 * a, 0.22, 0.284, i)
		PURPLE, SEEDLING:
			for j in 3 if kind == PURPLE else 1:
				var f := Vector3.RIGHT.rotated(UP, j * 2.25)
				var top := f * (0.36 + 0.1 * j) + UP * (1.14 - 0.24 * j)
				if kind == SEEDLING:
					top = Vector3(0.04, 0.2, 0)
				var previous := -UP * 0.08
				for i in 4:
					var side := f.rotated(UP, (1.2 if i % 2 else -1.2) + i * 0.21)
					var start := (-UP * 0.08).lerp(top, 0.50 + i / 6.0)
					_stalk(previous, start, 0.011 if kind == PURPLE else 0.004)
					previous = start
					if kind == SEEDLING:
						_blade(start, side, 0.12, 0.02, 0.044, 0.05, i)
					else:
						_blade(start, side, 0.52, -0.15 + 0.095 * i, 0.15, 0.158, i + j)
		FERN:
			_fern()
		SEDGE:
			_papyrus()
		PALM:
			_raphia()
		GINGER:
			_costus()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_COLOR] = _pigment
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	# Halve the section count, then keep only the blade silhouettes in the haze.
	var lods := {0.007: _coarse, 0.021: _distant}
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lods)
	var ink := ShaderMaterial.new()
	ink.shader = INK
	ink.set_shader_parameter("species", kind)
	mesh.surface_set_material(0, ink)
	return mesh


func _vertex(p: Vector3, normal: Vector3, u: float, v: float, hue: float, pigment := 0.0) -> void:
	_points.append(p)
	_normals.append(normal)
	_uv.append(Vector2(u, v))
	_pigment.append(Color(hue, clampf(p.y / HEIGHT[_kind], 0.0, 1.0), pigment))


# Leaves are three points per cross-section with an arched spine and rolled margins.
func _strip(a: int, b: int, list: PackedInt32Array) -> void:
	list.append_array([a, b, a + 1, b, b + 1, a + 1, a + 1, b + 1, a + 2, b + 1, b + 2, a + 2])


func _stalk(base: Vector3, end: Vector3, radius: float, keep := true) -> void:
	var axis := (end - base).normalized()
	var side := axis.cross(Vector3.FORWARD).normalized()
	var a := _points.size()
	for j in 3:
		var n := side.rotated(axis, TAU * j / 3.0)
		_vertex(base + n * radius, n, 0.0, -1.0, 0.0)
		_vertex(end + n * radius * 0.8, n, 0.0, -1.0, 0.1)
		var b := a + 2 * ((j + 1) % 3)
		var c := a + 2 * j
		var face := PackedInt32Array([c, c + 1, b, b, c + 1, b + 1])
		_indices.append_array(face)
		_coarse.append_array(face)
		if keep and j < 2:
			_distant.append_array(face)


func _blade(
	base: Vector3, f: Vector3, length: float, rise: float, arch: float, width: float, index: int
) -> void:
	var side := f.cross(UP)
	var hue := 0.5 + 0.49 * sin(index * 4.6 + _kind)
	var roll := (hue - 0.5) * (2.5 if _kind == PURPLE else 1.0)
	var steps := 8 if _kind == PADDLE else 6
	var start := _points.size() + 1
	for j in steps + 1:
		var t := float(j) / steps
		var center := base + f * length * t + UP * (rise * t + 4.0 * arch * t * (1.0 - t))
		var tangent := (f * length + UP * (rise + 4.0 * arch * (1.0 - 2.0 * t))).normalized()
		var axis := side.rotated(tangent, roll * t)
		var n := axis.cross(tangent)
		var w := width * pow(maxf(0.0001, sin(PI * t)), 0.52 if _kind == PADDLE else 0.8)
		var a := _points.size()
		for k in [-1.0, 0.0, 1.0]:
			var fold := 0.26 if _kind != PURPLE else 0.51
			var wing: Vector3 = axis * k - n * absf(k) * fold
			_vertex(center + wing * w, (n + axis * k * fold).normalized(), k, t, hue)
		if j > 0:
			_strip(a - 3, a, _indices)
			if j % 2 == 0:
				_strip(a - 6, a, _coarse)
	var mid := start + 3 * (steps >> 1)
	var tip := start + 3 * steps
	_distant.append_array([start, mid - 1, mid, start, mid, mid + 1, tip, mid + 1, mid, tip, mid, mid - 1])


# A segmented rachis with swept pinnae, each individually curved and tapered.
func _fern() -> void:
	for i in 7:
		var f := Vector3.RIGHT.rotated(UP, i * 2.4)
		var side := f.cross(UP)
		var length := 1.13 - 0.085 * i
		var rise := 0.18 + 0.13 * i
		var start := -UP * 0.08
		var previous := 0
		for j in range(3, 13):
			var t := j / 12.0
			var p := f * length * t + UP * (rise * t + 1.87 * t * (1.0 - t))
			if j == 3 or j % 2 == 0:
				_stalk(start, p, 0.013 - 0.007 * t, j == 3)
				start = p
			else:
				# Attach between two sampled points on the parabolic arc.
				p -= UP * (1.87 / 144.0)
			var dir := (f * length + UP * (rise + 1.87 * (1.0 - 2.0 * t))).normalized()
			var n := side.cross(dir)
			var size := 0.26 - 0.225 * t * t
			var section := _points.size()
			for k in [-1.0, 1.0]:
				var edge: Vector3 = side * k + 0.53 * dir
				var mid := p + edge * size * 0.40
				var end := p + (edge * 0.81 - n * 0.13) * size
				var tip := p + (edge - n * 0.33) * size
				var hue := 0.53 + 0.44 * sin(i * 3.8)
				var a := _points.size()
				_vertex(p, n, 0.0, 0.0, hue)
				_vertex(mid + k * dir * 0.069, n, -1.0, 0.40, hue)
				_vertex(mid - k * dir * 0.069, n, 1.0, 0.40, hue)
				_vertex(end + k * dir * 0.042, n, -1.0, 0.81, hue)
				_vertex(end - k * dir * 0.042, n, 1.0, 0.81, hue)
				_vertex(tip, n, 0.0, 1.0, hue)
				_indices.append_array(
					[a, a + 1, a + 2, a + 1, a + 3, a + 2, a + 2, a + 3, a + 4, a + 3, a + 5, a + 4]
				)
				_coarse.append_array([a, a + 1, a + 2, a + 1, a + 5, a + 2])
			# At distance join pairs of pinna tips into one drooping frond.
			if j % 3 == 0:
				if previous:
					_distant.append_array(
						[
							previous + 5,
							section + 5,
							previous,
							section + 5,
							section,
							previous,
							previous,
							section,
							previous + 11,
							section,
							section + 11,
							previous + 11
						]
					)
				previous = section


# Four triangles per tapering, curved strap. Preserve the bent silhouette on
# the middle LOD, and only the long rays and pinnae in the outermost cells.
func _strap(
	base: Vector3, elbow: Vector3, tip: Vector3, width: Vector3, hue: float, pigment := 0.0, keep := true
) -> void:
	var n := width.cross(tip - base).normalized()
	var a := _points.size()
	var shoulder := base.lerp(elbow, 0.48)
	_vertex(base, n, 0.0, 0.0, hue, pigment)
	_vertex(shoulder - width * 0.67, n, -1.0, 0.24, hue, pigment)
	_vertex(shoulder + width * 0.67, n, 1.0, 0.24, hue, pigment)
	_vertex(elbow - width, n, -1.0, 0.55, hue, pigment)
	_vertex(elbow + width, n, 1.0, 0.55, hue, pigment)
	_vertex(tip, n, 0.0, 1.0, hue, pigment)
	_indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2, a + 2, a + 3, a + 4, a + 3, a + 5, a + 4])
	var silhouette := PackedInt32Array([a, a + 3, a + 4, a + 3, a + 5, a + 4])
	_coarse.append_array(silhouette)
	if keep:
		_distant.append_array(silhouette)


# Cyperus papyrus. Triangular bare culms topped by sprays of golden spikelets
# with longer, broad involucral bracts falling away beneath each spray.
func _papyrus() -> void:
	for i in 4:
		var side := Vector3.RIGHT.rotated(UP, i * 2.4)
		var foot := side * 0.135 - UP * 0.12
		var apex := side * (0.16 + i * 0.082) + UP * (1.27 - 0.16 * i)
		_stalk(foot, apex, 0.024)
		for j in 19:
			var ray := Vector3.RIGHT.rotated(UP, j * 2.4 + i)
			var tier := j / 18.0
			var s := 0.32 + 0.049 * cos(11.0 * j)
			var cross_axis := ray.cross(UP).rotated(ray, 0.53 * cos(j * 1.6))
			var elbow := apex + (ray * (0.54 - 0.22 * tier) + UP * (0.14 + tier * 0.47)) * s
			var end := apex + (ray * (1.0 - tier * 0.51) + UP * (tier - 0.26)) * s
			_strap(apex, elbow, end, cross_axis * 0.022, tier, 0.23, j % 3 == 0)
		for j in 4:
			var d := Vector3.RIGHT.rotated(UP, i + 1.61 * j)
			_strap(apex, apex + d * 0.19, apex + d * 0.33 - UP * 0.22, d.cross(UP) * 0.038, 0.34)


# Raphia laurentii, a juvenile clump. Each feather has a long open petiole,
# bowed rachis, and pairs of narrow hanging blades. The new spear is upright.
func _raphia() -> void:
	for i in 6:
		var out := Vector3.RIGHT.rotated(UP, i * 2.4)
		var side := out.cross(UP)
		var radius := 1.78 - i * 0.169
		var rise := 0.74 + i * 0.307
		var start := out * 0.09 - UP * 0.145
		for j in range(3, 13):
			var t := j / 12.0
			var p := out * (t * radius) + UP * (t * rise + 3.22 * t * (1.0 - t))
			if j % 3 == 0:
				_stalk(start, p, 0.053 - t * 0.037)
				start = p
			else:
				# Linear chord between adjacent rachis nodes.
				p.y -= 3.22 * 2.0 / 144.0
			var dir := (out * radius + UP * (rise + 3.22 * (1.0 - 2.0 * t))).normalized()
			for k in [-1.0, 1.0]:
				var angle := t * 0.81 + 0.09 * sin(j * 4.1 + i + k)
				var span := (0.46 + 0.14 * sin(t * PI) - 0.21 * t) * (1.0 - 0.045 * i)
				var blade: Vector3 = (side * k + angle * dir).normalized()
				var shoulder := p + blade * span * 0.59 + UP * (0.084 - 0.13 * t)
				var tip := p + blade * span - UP * (0.31 + 0.09 * sin(j * 2.3 + k))
				var width: Vector3 = dir * k * (0.12 - t * 0.048)
				_strap(p, shoulder, tip, width, 0.52 + 0.36 * sin(j + i), 0.0, j % 2 == 0)
	_stalk(-UP * 0.11, UP * 1.07, 0.046)
	for k in [-1.0, 1.0]:
		_strap(
			UP * 1.07,
			Vector3(0.02 * k, 1.82, 0.04),
			Vector3(0.11 * k, 2.45, 0.21),
			Vector3(0.06, 0, k * 0.035),
			0.84
		)


# Costus afer. Spiral leaf sheaths, terminal bracts and curled flowers.
func _costus() -> void:
	var p := -UP * 0.09
	for i in 8:
		var dir := Vector3.RIGHT.rotated(UP, i * 1.89)
		var joint := UP * (0.22 + 0.1 * i) + dir * 0.031 + Vector3.RIGHT * (i * 0.022)
		_stalk(p, joint, 0.033 - 0.0018 * i)
		p = joint
		_blade(p, dir, 0.49 - 0.012 * i, -0.12 + 0.031 * i, 0.125, 0.132, i)
	_stalk(p, p + UP * 0.15, 0.039)
	for i in 14:
		var d := Vector3.RIGHT.rotated(UP, i * 2.4)
		var base := p + UP * (0.009 * i)
		var end := base + UP * 0.09 + d * 0.069
		_strap(base, base + d * 0.095 + UP * 0.033, end, d.cross(UP) * 0.057, i / 14.0, 0.54, i % 2 == 0)
	for i in 3:
		var d := Vector3.RIGHT.rotated(UP, i * 2.32)
		var bud := p + UP * (0.09 + i * 0.037)
		var mouth := bud + d * 0.143 + UP * 0.063
		for j in 6:
			var angle := j * TAU / 6.0
			var fold := UP.rotated(d, angle)
			var edge := d.cross(fold) * 0.072
			var lip := 0.107 - 0.018 * cos(angle)
			_strap(
				bud, mouth + fold * 0.065, mouth + d * 0.025 + fold * lip, edge, float(j % 2), 1.0, j % 2 == 0
			)
