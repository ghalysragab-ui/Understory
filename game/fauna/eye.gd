extends RefCounted
## One continuous convex eye attached to a moving head or eye turret.
## The lid and cornea share an outline. Pigment seams have duplicate
## vertices so no triangle interpolates between different material tags.
const IRIS := 4
const PUPIL := 5
const GLINT := 6
const SIDES := 16
const RING_WIDTH := [.82, 1.33, 1.175, 1.]
const RING_DEPTH := [-.56, -.026, .51, .45]
const RING_NORMAL := [-.54, .28, 1.39, 2.6]
const INK := Color("191129")


# The outer corner of the eyelid is positive x on both sides of the face.
# Shape gives the opening's half width, half height and rise at the temple.
# Pupil axes are fractions of the opening, from a slit to a wide dark disk.
static func build(
	piece, at: Vector3, radius: float, gaze: Vector3, iris: Color,
	shape: Vector3, pupil: Vector2, blinks: bool
):
	var forward := gaze.normalized()
	var across := forward.cross(Vector3.UP).normalized()
	var up := across.cross(forward)
	var side := signf(gaze.x)
	var outward := across * side
	var frame := Basis(outward, up, forward)
	var almond := clampf((shape.x / shape.y - 1.) * .73, .0, .41)
	var start: int = piece.points.size()
	# Back, raised orbital fold, lid crest and dark lash line.
	for j in 4:
		for i in SIDES:
			var d := Vector2.from_angle(TAU * i / SIDES)
			var x := d.x * shape.x
			var y := d.y * shape.y * (1. - almond * d.x * d.x) + shape.z * d.x
			var r: float = RING_WIDTH[j]
			var depth: float = RING_DEPTH[j]
			var lift: float = RING_NORMAL[j]
			var normal := frame * Vector3(x, y, lift).normalized()
			var edge := INK
			if j == 1 or j == 2:
				edge = INK.lerp(iris, (.24 if j == 1 else .47) * maxf(.0, -d.y))
			piece.vertex(at + frame * Vector3(x * r, y * r, depth) * radius, normal, edge)
		if j:
			piece.stitch(start + (j - 1) * SIDES, SIDES)
	# Close the rear of the orbit where it stands proud of the skull.
	_cap(piece, start, SIDES)

	# The dark pupil and coloured iris lie on one curved lens. Lids use
	# their own local coordinates even on a turning chameleon's eye.
	for region in [IRIS, PUPIL]:
		start = piece.points.size()
		var count := 3 if region == IRIS else 2
		for j in count:
			# Reuse the exact axes on each side of the iris-pupil seam.
			var axes := pupil
			if region == IRIS and j < 2:
				axes = Vector2.ONE.lerp(pupil, j * .5)
			elif region == PUPIL and j > 0:
				axes *= .45
			for i in SIDES:
				var d := Vector2.from_angle(TAU * i / SIDES)
				var uv := d * axes
				var pos := _lens(uv, shape, almond)
				var normal := frame * Vector3(uv.x, uv.y, pos.z + .18).normalized()
				var pigment := iris if region == IRIS else INK
				piece.vertex(at + frame * pos * radius, normal, pigment)
				piece.eye_uv.append(Vector3(uv.x, uv.y, float(blinks)))
			if j:
				piece.stitch(start + (j - 1) * SIDES, SIDES)
		if region == PUPIL:
			_cap(piece, start + SIDES, SIDES)
		piece.eye_ranges.append(Vector3i(start, piece.points.size(), region))

	# A small catchlight lies flush with the cornea. Both eyes face the
	# same patch of sky, including on animals with forward-facing eyes.
	start = piece.points.size()
	var offset := Vector2(.223 * side if absf(gaze.x) < .55 else -.22, .29)
	for i in 9:
		var uv := offset + Vector2.from_angle(TAU * i / 9.) * Vector2(.178, .20)
		var pos := _lens(uv, shape, almond)
		pos.z += .036
		piece.vertex(at + frame * pos * radius, forward, Color("ffffe1"))
		piece.eye_uv.append(Vector3(uv.x, uv.y, float(blinks)))
	_cap(piece, start, 9)
	piece.eye_ranges.append(Vector3i(start, piece.points.size(), GLINT))


static func _lens(uv: Vector2, shape: Vector3, almond: float) -> Vector3:
	var y := uv.y * shape.y * (1. - almond * uv.x * uv.x) + shape.z * uv.x
	return Vector3(uv.x * shape.x, y, 1. - .55 * uv.length_squared())


static func _cap(piece, start: int, count: int):
	for i in range(1, count - 1):
		piece.indices.append_array([start, start + i, start + i + 1])
