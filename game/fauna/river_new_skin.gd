extends "res://fauna/figure.gd"
## Dimensions in these rigs are fractions of one body length. Scale once
## at the root, so growing individuals and the mesh cache stay independent.
const INK := Color("171a32")
const DARK := Color("0d1120")
const BONE := Color("f9edbd")
const HONEY := Color("ffbe54")
const JADE := Color("4c9881")
const SIDES := [-1., 1.]
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _depth := 0.
var _length := 1.
var _coat := .45


func measure(length_m: float):
	_length = length_m
	scale = Vector3.ONE * length_m


func swim(depth: float):
	_depth = smoothstep(0., _length * .095, depth)


func stage_traits(id: String) -> Vector4:
	_head.scale *= Vector3(1. + traits.x * .041, 1. + traits.z * .039, 1. + traits.y * .03)
	if juvenile:
		_head.scale *= Vector3(1.106, 1.073, .94)
	if _tail:
		_tail.scale.z *= (1. + traits.y * .04) * (.83 if juvenile else 1.)
	var pattern := fposmod(traits.dot(Vector3(2.3, 4.7, 3.7)) + float(id.hash() % 953) * .47, TAU)
	return Vector4(6., _coat, float(juvenile), pattern)


# A graded, smooth cross-section from pale belly through side to back.
# Rings store Z, centre Y, horizontal and vertical radius respectively.
func hide_strip(
	p: MeshInstance3D, rings: Array[Vector4], belly: Color, side: Color, back: Color, n := 16
):
	if not _draft.has(p):
		return
	var piece: Piece = _draft[p]
	for j in rings.size():
		var ring := rings[j]
		var delta := rings[mini(j + 1, rings.size() - 1)] - rings[maxi(j - 1, 0)]
		for i in n:
			var q := Vector2.from_angle(i * TAU / n)
			var r := Vector3(q.x * ring.z, ring.y + q.y * ring.w, ring.x)
			var tangent := Vector3(delta.z * q.x, delta.y + delta.w * q.y, delta.x)
			var normal := Vector3(-q.y * ring.z, q.x * ring.w, 0).cross(tangent).normalized()
			var color := side.lerp(back, smoothstep(.06, .82, q.y)).lerp(
				belly, 1. - smoothstep(-.59, -.29, q.y)
			)
			piece.vertex(r, normal, color)
		if j:
			piece.stitch(piece.points.size() - 2 * n, n)
		if j == 0 or j == rings.size() - 1:
			var k := piece.points.size() - n
			for i in range(1, n - 1):
				piece.indices.append_array([k, k + i, k + i + 1])


func eye(p: MeshInstance3D, at: Vector3, r: float, iris: Color, pupil := Vector2(.56, .56)):
	var sign_x := signf(at.x)
	ell(p, at, Vector3(.67, 1.12, 1.12) * r, DARK, Vector3.ZERO, 11, 8)
	var c := at + Vector3(.39 * sign_x, 0, -.073) * r
	eye_layer(Eye.IRIS, p, c, Vector3(.42, .95, .95) * r, iris, Vector3.ZERO, 12, 8)
	eye_layer(Eye.PUPIL,
		p,
		c + Vector3(.32 * sign_x, .03, -.085) * r,
		Vector3(.17, pupil.y, pupil.x) * r,
		DARK,
		Vector3.ZERO,
		10,
		6
	)
	eye_layer(Eye.GLINT,
		p,
		c + Vector3(.49 * sign_x, .34, -.39) * r,
		Vector3.ONE * r * .164,
		BONE,
		Vector3.ZERO,
		7,
		5
	)


# Local +Z is the long axis of a leg segment.
func joint(p: MeshInstance3D, a: Vector3, b: Vector3):
	var line := b - a
	p.transform = Transform3D(
		Basis(Quaternion(Vector3.BACK, line.normalized())).scaled_local(
			Vector3(1., 1., line.length())
		),
		a
	)


func limb(p: MeshInstance3D, r: float, col: Color):
	tube(
		p,
		[Vector3(0, 0, -.05), Vector3(0, 0, .27), Vector3(0, 0, .78), Vector3(0, 0, 1.045)],
		[r * .81, r * 1.19, r * .9, r * .61],
		col,
		8
	)
	ell(p, Vector3.ZERO, Vector3(r * .93, r * .93, .102), col, Vector3.ZERO, 8, 4)
