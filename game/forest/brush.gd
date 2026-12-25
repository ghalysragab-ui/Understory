extends RefCounted
## Mesh builder. Pigment alpha selects bark, rock, leaf, twig or crown ink.
var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var color := PackedColorArray()
var idx := PackedInt32Array()
var root_faces := PackedVector3Array()
var coarse := PackedInt32Array()
var rng := RandomNumberGenerator.new()
const UP := Vector3.UP


func _init(seed_value: int):
	rng.seed = seed_value


func rand(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func radial(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


func add(p: Vector3, normal: Vector3, u: float, t: float, c: Color):
	v.append(p)
	n.append(normal)
	uv.append(Vector2(u, t))
	color.append(c)


func bridge(i: int, w: int):
	idx.append_array(PackedInt32Array([i - w - 1, i - w, i, i - w - 1, i, i - 1]))


# Reuse vertices for a simpler silhouette once a stand recedes into the haze.
func strip_lod(start: int, cols: int, rows: Array, steps: int):
	for j in range(1, rows.size()):
		for i in steps:
			var l := floori(float(i) * (cols - 1) / steps)
			var r := floori(float(i + 1) * (cols - 1) / steps)
			var a: int = start + rows[j - 1] * cols
			var b: int = start + rows[j] * cols
			coarse.append_array([a + l, a + r, b + r, a + l, b + r, b + l])


func mesh() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_COLOR] = color
	data[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	var lod := {0.039: coarse} if not coarse.is_empty() else {}
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lod)
	return m


# Offset each ring along the same longitudinal ridges for long brush strokes.
func limb(points: Array, widths: Array, c: Color, sides := 7, knots := 0.085):
	if widths[0] > 0.068:
		strip_lod(v.size(), sides + 1, range(points.size()), 5 if sides > 7 else 3)
	var ridges := []
	for i in sides:
		ridges.append(rand(1 - knots, 1 + knots))
	var axis := Vector3.RIGHT if absf((points[1] - points[0]).normalized().x) < 0.85 else Vector3.FORWARD
	var arc := 0.0
	for j in points.size():
		var dir: Vector3 = (points[mini(j + 1, points.size() - 1)] - points[maxi(j - 1, 0)]).normalized()
		var cross := dir.cross(axis).normalized()
		axis = cross.cross(dir)
		if j > 0:
			arc += points[j].distance_to(points[j - 1])
		for i in sides + 1:
			var a := TAU * i / sides
			var normal := axis * cos(a) + cross * sin(a)
			var u: float = float(i) / sides
			if is_equal_approx(c.a, 0.82):
				u = float(j) / (points.size() - 1)
			else:
				u *= maxf(0.26, widths[0]) * TAU
			add(points[j] + normal * widths[j] * ridges[i % sides], normal, u, arc, c)
			if i > 0 and j > 0:
				bridge(v.size() - 1, sides + 1)


# A folded plank root, with a thin light-catching ridge and a flared base.
func plank(origin: Vector3, a: float, h: float, length: float, w: float, c: Color):
	strip_lod(v.size(), 6, [0, 2, 4, 5], 2)
	var d := radial(a)
	var side := d.cross(UP)
	var first := idx.size()
	var sway := rand(-0.48, 0.48)
	for j in 6:
		var t: float = [0., 0.22, 0.45, 0.74, 0.92, 1.0][j]
		var rise: float = h * [1., 0.58, 0.33, 0.185, 0.095, 0.01][j]
		var point := origin + d * t * length + side * sin(t * PI) * sway
		for k in 6:
			var x: float = [-1.3, -0.75, -0.19, 0.19, 0.75, 1.3][k]
			var y: float = [-0.75, rise * 0.66, rise, rise, rise * 0.66, -0.75][k]
			var normal := (side * x + UP * (1. - absf(x) * 0.74) + d * 0.29).normalized()
			add(point + side * x * w * (1.0 - 0.63 * t) + UP * y, normal, k * w * 1.3, t * length * 1.6, c)
			if j and k:
				bridge(v.size() - 1, 6)
	# Capture the same curved sides and tapered crest as the visible wood.
	for i in range(first, idx.size()):
		root_faces.append(v[idx[i]])


func dome(center: Vector3, size: Vector3, c: Color, sides: int, rough := 0.21):
	var phi := rand(0, TAU)
	if c.a > 0.1:
		strip_lod(v.size(), sides + 1, [0, 1, 2, 3], 5)
	else:
		# Keep both shoulders of the crown at distance. Joining one
		# ring to a point leaves sharp peaks across the ridge view.
		var m := v.size()
		var stride := sides + 1
		var steps := 5 if sides > 5 else 4
		for i in steps:
			var a := m + stride + floori(float(i * sides) / steps)
			var b := m + stride + floori(float((i + 1) * sides) / steps)
			coarse.append_array(
				[m, b, a, a, b, b + stride, a, b + stride, a + stride, a + stride, b + stride, m + 3 * stride]
			)
	for j in 4:
		var y: float = [-0.97, -0.42, 0.48, 1.0][j]
		var radius: float = [0.001, 1.0, 0.87, 0.002][j]
		for k in sides + 1:
			var u := float(k) / sides
			var d := radial(phi + u * TAU + 0.12 * j)
			var f := rand(1. - rough, 1. + rough) if k % sides else 1.
			var p := d * radius * f + UP * y * f
			add(center + p * size, p.normalized(), u * size.x * 4, (y + 1) * size.y, c)
			if j and k:
				bridge(v.size() - 1, sides + 1)


func leaf(base: Vector3, a: float, length: float, width: float, curl: float, c: Color, parts := 4):
	if c.a > 0.1:
		strip_lod(v.size(), 3, [0, 1, parts], 1)
	var dir := radial(a)
	var side := dir.cross(UP)
	for j in parts + 1:
		var t := float(j) / parts
		var w := maxf(0.005, sin(PI * pow(t, 1.16))) * width
		for k in 3:
			var p := (
				base
				+ dir * length * t
				+ side * w * (k - 1)
				+ UP * (t * t * curl + w * (0.31 if k == 1 else 0.06) + sin(t * PI) * absf(curl))
			)
			add(p, (UP + side * (k - 1) * 0.5).normalized(), k - 1, t, c)
			if j and k:
				bridge(v.size() - 1, 3)
