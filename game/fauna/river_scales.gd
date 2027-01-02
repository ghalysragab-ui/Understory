extends RefCounted
## A single continuous hull, eye cups and layered fin rays in one surface.
## UV.x selects flank, opaque markings or flexible fin in the shared shader.

const BACK := ["312c74", "154464", "232444"]
const BELLY := ["ffebbc", "fff1cb", "876582"]
const FLANK := ["7ed4fe", "8de2db", "483b68"]
const FIN := ["b181f8", "ff6238", "593878"]
const HEIGHT := [.145, .114, .123]
const WIDTH := [.082, .077, .067]
# Shared front cross-section in the authored hull. The head is part of
# the continuous swimmer mesh, with no separate node or pivot.
const HEAD_RING := Vector4(-.4, 0., .78, .66)
const INK := Color("120f33")
var pen := SurfaceTool.new()


static func bend(v: Vector3, phase: float, fin := false) -> Vector3:
	return Surface.bend(v, phase, fin)


## One reusable copy per shoal mesh. Interpolate the two sides of the
## animated hull in rest space so its hidden center follows the wave.
class Surface:
	var rest: PackedVector3Array
	var uv: PackedVector2Array
	var indices: PackedInt32Array
	var bent := PackedVector3Array()

	func _init(mesh: Mesh):
		var arrays := mesh.surface_get_arrays(0)
		rest = arrays[Mesh.ARRAY_VERTEX]
		uv = arrays[Mesh.ARRAY_TEX_UV]
		indices = arrays[Mesh.ARRAY_INDEX]
		bent.resize(rest.size())

	# Match river_scales.gdshader for both the posed shell and its centerline.
	static func bend(v: Vector3, phase: float, fin := false) -> Vector3:
		var beat := phase * 6.283185
		var f := v.z + .5
		var flex := maxf(0., f - .16)
		v.x += sin(beat - 6.1 * f) * (.008 + flex * flex * .19)
		v.y += .008 * cos(beat - 4. * f) * flex
		if fin:
			v.y += .13 * sin(beat + .8) * absf(v.x)
		return v

	func inside(view: Transform3D, near_plane: float, phase: float) -> Vector3:
		for i in rest.size():
			bent[i] = bend(rest[i], phase, uv[i].x > 1.5)
		var origin := view.origin - view.basis.z * near_plane
		var direction := -view.basis.z.normalized()
		var start := Vector3.INF
		var finish := Vector3.INF
		var nearest := INF
		var farthest := -INF
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			if uv[a].x > .5:
				continue # Exclude decorative overlays and flat cards.
			var b := indices[i + 1]
			var c := indices[i + 2]
			var p = Geometry3D.ray_intersects_triangle(origin, direction, bent[a], bent[b], bent[c])
			if p == null:
				continue
			var depth := origin.distance_squared_to(p)
			if depth >= nearest and depth <= farthest:
				continue
			var w := Geometry3D.get_triangle_barycentric_coords(p, bent[a], bent[b], bent[c])
			var local := rest[a] * w.x + rest[b] * w.y + rest[c] * w.z
			if depth < nearest:
				nearest = depth
				start = local
			if depth > farthest:
				farthest = depth
				finish = local
		if nearest >= farthest or start.distance_squared_to(finish) < .000001:
			return Vector3.INF
		return start.lerp(finish, .5)


func build(kind: int) -> ArrayMesh:
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = HEIGHT[kind]
	var w: float = WIDTH[kind]
	var fin := Color(FIN[kind])
	var lip := -.045 if kind == 2 else -.011
	var neck := .248 if kind == 2 else .315
	# Distance along spine, centre elevation, relative width and depth.
	var spine := [
		Vector4(-.5, lip, .21, .085),
		Vector4(-.471, lip, .47, .28),
		HEAD_RING,
		Vector4(-.305, .009, .98, .93),
		Vector4(-.175, .013, 1., 1.),
		Vector4(-.04, .009, .88, .9),
		Vector4(.091, .004, .64, .68),
		Vector4(.174, 0, .42, .44),
		Vector4(neck, 0, .23, .23),
		Vector4(.323, 0, .19, .24)
	]
	var last := PackedVector3Array()
	for ring: Vector4 in spine:
		var points := PackedVector3Array()
		for i in 16:
			var a := TAU * i / 16.
			points.append(Vector3(w * ring.z * cos(a), ring.y + h * ring.w * sin(a), ring.x))
		for i in 16:
			var j := (i + 1) % 16
			var u := sin(TAU * i / 16.)
			var v := sin(TAU * j / 16.)
			var c1 := _tone(kind, u)
			var c2 := _tone(kind, v)
			if last.is_empty():
				_tri(Vector3(0, lip, -.5), points[i], points[j], INK)
				continue
			_point(last[i], c1, 0, u)
			_point(points[i], c1, 0, u)
			_point(points[j], c2, 0, v)
			_point(last[i], c1, 0, u)
			_point(points[j], c2, 0, v)
			_point(last[j], c2, 0, v)
		last = points
	var shoulder := -.135 if kind != 2 else .012
	var peak := .25 if kind == 0 else .208
	_web(Vector3(0, .088, shoulder), Vector3(0, peak, shoulder + .069), Vector3(0, .069, .179), fin)
	_web(Vector3(0, -.053, -.025), Vector3(0, -.169, .123), Vector3(0, -.03, .212), fin)
	for s: float in [-1., 1.]:
		var end := Vector3(0, .157 * s, .5)
		var fork := Vector3(0, 0, .367)
		if kind == 0:
			fork.z = .444
		if kind == 2:
			end.y *= .64
		_web(Vector3(0, 0, .256), end, fork, fin)
		_web(
			Vector3(w * .8 * s, -.022, -.25),
			Vector3(.178 * s, -.083, -.067),
			Vector3(.096 * s, -.075, -.035),
			fin
		)
		_web(
			Vector3(.025 * s, -.064, -.14),
			Vector3(.067 * s, -.158, -.041),
			Vector3(.023 * s, -.06, .009),
			fin
		)
		var eye := Vector3(w * .78 * s, .021, -.396)
		_disc(eye, .034, s, INK)
		_disc(eye + Vector3(.003 * s, 0, 0), .028, s, Color("ffd077"))
		_disc(eye + Vector3(.006 * s, 0, -.006), .02, s, INK)
		_disc(eye + Vector3(.008 * s, .009, -.012), .007, s, Color.WHITE)
		# Gilt edge behind the gill cover.
		var hinge := Vector3(w * 1.027 * s, 0, -.278)
		_tri(
			hinge,
			Vector3(w * .82 * s, .077, -.315),
			hinge + Vector3(0, .002, .012),
			Color("fffbc0")
		)
		_tri(
			hinge,
			Vector3(w * .78 * s, -.067, -.308),
			hinge + Vector3(0, .002, .012),
			Color("f5bf84")
		)
		if kind == 2:
			var chin := Vector3(.014 * s, lip - .008, -.47)
			var tip := Vector3(.004 * s, -.171, -.553)
			_tri(chin, tip, chin + Vector3(0, -.02, .038), Color("674d83"))
			_tri(chin, tip, Vector3(0, lip + .002, -.495), Color("99748e"))
			_tri(chin, tip, Vector3(.018 * s, lip, -.495), Color("95799c"))
			_tri(chin, tip, Vector3(.016 * s, -.116, -.492), Color("80648e"))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://fauna/river_scales.gdshader")
	mat.set_shader_parameter("species", kind)
	pen.generate_normals()
	pen.index()
	pen.set_material(mat)
	return pen.commit()


func _tone(k: int, h: float) -> Color:
	return Color(FLANK[k]).lerp(Color(BACK[k] if h > 0 else BELLY[k]), absf(h))


func _point(at: Vector3, c: Color, part := 1, y := 0.):
	pen.set_uv(Vector2(part, y))
	pen.set_color(c)
	pen.add_vertex(at)


func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color):
	_point(a, tint)
	_point(b, tint)
	_point(c, tint)


func _disc(center: Vector3, radius: float, s: float, tint: Color):
	for j in 12:
		var a := TAU * j / 12.
		var b := TAU * (j + 1) / 12.
		_tri(
			center + Vector3(s * .002, 0, 0),
			center + Vector3(0, cos(a), sin(a)) * radius,
			center + Vector3(0, cos(b), sin(b)) * radius,
			tint
		)


func _web(start: Vector3, end: Vector3, heel: Vector3, tint: Color):
	for i in 8:
		var t := i / 8.
		var a := end.lerp(heel, t)
		var b := end.lerp(heel, t + .125)
		var c := tint.lightened(.19 if i % 2 else 0.)
		_point(start, tint.darkened(.41), 2)
		_point(a, c.lightened(.35), 2)
		_point(b, c, 2)
