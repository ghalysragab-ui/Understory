extends "res://fauna/figure.gd"
## Forest-floor mammals. Dimensions are in metres. See docs/ungulates.md.
const DUIKER := "cephalophus_callipygus"
const HOG := "potamochoerus_porcus"
const BRUSH := "atherurus_africanus"
const INK := Color("191529")
const BLACK := Color("0a1023")
const PALE := Color("ffdeaf")
const PEARL := Color("fff1ce")
const EAR := Color("b95b57")
const RUSSET := Color("bd5227")
const COPPER := Color("a84223")

const Habitats := preload("res://fauna/habitats.gd")
const SHIN := 0.41
var _hooves: Array[MeshInstance3D] = []
var _cannons: Array[MeshInstance3D] = []
var _sockets := PackedVector3Array()
var _distance: float
var _spring: float
var _bound: float
var _length: float
var _lag: float
var _load := 0.
var _tuck := 0.
var _kind: String
var _body: MeshInstance3D
var _neck: MeshInstance3D
var _face: MeshInstance3D
var _tail: MeshInstance3D
var _tuft: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _ear_turns: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _upper: Array[MeshInstance3D] = []
var _lower: Array[MeshInstance3D] = []
var _leg: float
var _foot: float


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	match id:
		DUIKER:
			_duiker()
			_body.scale.z = 1.083
			_proportions(1.02, 1.)
		HOG:
			_hog()
			_body.scale.z = 1.0935
			_proportions(0.73, 0.26)
		BRUSH:
			_porcupine()
			_body.scale.z = 0.877
			_proportions(0.74, 0.17)


func _eye(side: float, at: Vector3, r: float, grazer := false) -> void:
	# A wide horizontal pupil for the forest browsers. Sink the back of
	# each orbital ridge into the cheek and turn the gaze slightly forward.
	var pupil := Vector2(.81, .576) if grazer else Vector2(.69, .76)
	var look := Vector3(.74 * side, .046, -.67)
	var shape := Vector3(1.25, .988, .112) if grazer else Vector3(1.076, .956, .09)
	sculpt_eye(_face, at - look * r * .24, r * 1.18, look, Color("bd7439"), shape, pupil)


# Fit the nostril folds, philtrum and mouth seam to the muzzle so they
# follow both the long taper of a duiker and a buffalo's broad nose.
func _muzzle(nose: Vector3, radii: Vector3, pitch: float, pigment: Color, boar := false):
	ell(_face, nose, radii, pigment, Vector3(pitch, 0, 0), 14, 9)
	if not _draft.has(_face):
		return
	var turn := Basis(Vector3.RIGHT, pitch)
	var depth := radii.y
	var line := pigment.lerp(PALE, .36 if boar else .25)
	for side: float in [-1., 1.]:
		var x := radii.x * side
		var n := nose + turn * Vector3(x * .49, depth * .104, -radii.z * .89)
		var facing := turn * (Vector3(side * .49, .104, -.89) / radii)
		var scale2 := Vector2(.225 * radii.x, depth * .395)
		fleck(_face, n, facing, scale2, Color("070a18"), -.41 * side, .078)
		tube(
			_face,
			[n + turn * Vector3(-x * .17, depth * .022, -radii.z * .092),
			 n + turn * Vector3(x * .042, depth * .346, -radii.z * .004),
			 n + turn * Vector3(x * .248, depth * .213, radii.z * .224)],
			[.022 * depth, .062 * depth, .009 * depth], line, 5
		)
		# Taper to the cheeks, keeping the centre of the lip in shade.
		tube(
			_face,
			[nose + turn * Vector3(0., -depth * .883, -radii.z * .49),
			 nose + turn * Vector3(x * .451, -depth * .787, -radii.z * .43),
			 nose + turn * Vector3(x * .796, -depth * .64, radii.z * .019),
			 nose + turn * Vector3(x * 1.047, -depth * .34, radii.z * 1.27)],
			[.062 * depth, .089 * depth, .069 * depth, .02 * depth], BLACK, 5
		)
		for j in 3:
			var q := Vector3(side * (.36 + .151 * j), -.51 + .076 * j, -.8).normalized()
			fleck(_face, nose + turn * (q * radii), turn * q, Vector2(.048, .069) * depth, line)
	tube(
		_face,
		[nose + turn * Vector3(0., -depth * .204, -radii.z * .973),
		 nose + turn * Vector3(0., -depth * .627, -radii.z * .792),
		 nose + turn * Vector3(0., -depth * .883, -radii.z * .477)],
		[.025 * depth, .053 * depth, .041 * depth], BLACK, 5
	)


# A folded ear with a dark rolled rim, a pink hollow and a pale leading edge.
func _pinna(side: float, root: Vector3, span: Vector3, w: float, tassel: bool) -> void:
	var pin := part(_face, root)
	_ears.append(pin)
	var r := Vector3(-side * span.y, absf(span.x), 0).normalized() * w
	# Vary the height and curvature across the cup. The pale rolled lip
	# and the dark back meet at one point beside the ear tassel.
	var tip := span
	var rim: Array = []
	var rim_width: Array = []
	var bowl := span * .49 + Vector3.BACK * w * .069
	var back := span * .46 + Vector3.BACK * w * .69
	for i in 17:
		var a := TAU * i / 16.
		var t := .5 + .5 * cos(a)
		var profile := sin(a) * (.97 - .376 * smoothstep(.54, 1., t))
		var p := span * t + r * profile + Vector3.FORWARD * w * (.36 * sin(a) * sin(a))
		rim.append(p)
		rim_width.append(w * (.067 + .066 * absf(sin(a))))
		if i:
			var previous: Vector3 = rim[i - 1]
			tri(pin, previous, p, back, INK)
			tri(pin, previous, p, bowl, (EAR if not tassel else Color("43213b")).darkened(.38 * t))
	tube(pin, rim.slice(0, 9), rim_width.slice(0, 9), PALE, 5)
	tube(pin, rim.slice(8), rim_width.slice(8), INK, 5)
	for j in 4:
		var p: Vector3 = rim[j + 3]
		tri(pin, p, p.lerp(rim[j + 4], .64), bowl.lerp(p, .27) + Vector3.FORWARD * w * .156, PALE)
	if tassel:
		for i in 5:
			var end := (
				tip + Vector3(side * (0.044 + 0.01 * i), 0.021 - 0.014 * i, 0.052 + 0.013 * i)
			)
			tube(
				pin,
				[tip, tip.lerp(end, 0.56) + Vector3.UP * 0.023, end],
				[0.01, 0.006, 0.0006],
				INK if i % 2 else PALE,
				4
			)


func _duiker() -> void:
	# Deep hindquarters slope towards the narrow chest. The saddle spreads
	# over the croup and narrows to a sharp point over the shoulders.
	tube(
		_body,
		[
			Vector3(0, 0.387, -0.287),
			Vector3(0, 0.38, -0.216),
			Vector3(0, 0.386, -0.068),
			Vector3(0, 0.411, 0.095),
			Vector3(0, 0.407, 0.234),
			Vector3(0, 0.406, 0.337),
			Vector3(0, 0.41, 0.392)
		],
		[
			Vector2(0.05, 0.071),
			Vector2(0.118, 0.14),
			Vector2(0.135, 0.152),
			Vector2(0.149, 0.15),
			Vector2(0.149, 0.164),
			Vector2(0.102, 0.132),
			Vector2(0.013, 0.036)
		],
		RUSSET,
		14
	)
	ell(_body, Vector3(0, 0.414, 0.195), Vector3(0.147, 0.166, 0.197), Color("432036"))
	tube(
		_body,
		[
			Vector3(0, 0.508, -0.227),
			Vector3(0, 0.533, -0.11),
			Vector3(0, 0.545, 0.082),
			Vector3(0, 0.502, 0.258)
		],
		[0.009, Vector2(0.035, 0.013), Vector2(0.089, 0.027), Vector2(0.131, 0.063)],
		Color("462034")
	)
	ell(_body, Vector3(0, 0.283, -0.056), Vector3(0.091, 0.05, 0.157), Color("e99d5d"))
	_neck = part(_body, Vector3(0, 0.415, -0.177))
	tube(
		_neck,
		[
			Vector3.ZERO,
			Vector3(0, 0.072, -0.076),
			Vector3(0, 0.16, -0.16),
			Vector3(0, 0.182, -0.195)
		],
		[0.104, 0.099, 0.072, 0.062],
		Color("c65a2d"),
		10
	)
	tube(
		_neck,
		[Vector3(0, 0.021, -0.158), Vector3(0, 0.075, -0.178), Vector3(0, 0.14, -0.222)],
		[0.039, 0.032, 0.023],
		Color("f2a660")
	)
	_face = part(_neck, Vector3(0, 0.18, -0.19))
	ell(
		_face,
		Vector3(0, -0.017, -0.019),
		Vector3(0.076, 0.089, 0.092),
		Color("bf5429"),
		Vector3(-0.33, 0, 0)
	)
	tube(
		_face,
		[Vector3(0, 0.018, -0.043), Vector3(0, -0.039, -0.084), Vector3(0, -0.097, -0.142)],
		[0.057, 0.052, 0.03],
		Color("9f4027"),
		9
	)
	tube(_face, [Vector3(0, -0.055, -0.072), Vector3(0, -0.118, -0.135)], [0.041, 0.025], PALE)
	_muzzle(Vector3(0, -.098, -.15), Vector3(.038, .023, .027), -.14, INK)
	for side: float in [-1., 1.]:
		_eye(side, Vector3(side * .064, -.003, -.057), .016, true)
		tube(
			_face,
			[
				Vector3(side * 0.071, 0.022, -0.039),
				Vector3(side * 0.059, 0.019, -0.077),
				Vector3(side * 0.038, -0.025, -0.115)
			],
			[0.008, 0.01, 0.002],
			Color("ffb760"),
			5
		)
		_pinna(
			side,
			Vector3(side * 0.046, 0.037, 0.018),
			Vector3(side * 0.083, 0.104, 0.042),
			0.039,
			false
		)
		if not juvenile:
			tube(
				_face,
				[
					Vector3(side * 0.029, 0.044, -0.018),
					Vector3(side * 0.033, 0.087, 0.006),
					Vector3(side * 0.038, 0.111, 0.042)
				],
				[0.017, 0.011, 0.0014],
				INK
			)
		for i in 4:
			var tip := Vector3(side * 0.009 * i, 0.088 - 0.004 * i, 0.012)
			tri(
				_face,
				Vector3(side * 0.009 * i, 0.04, -0.068),
				tip,
				Vector3(side * 0.011 * (i + 1), 0.049, -0.049),
				Color("522236")
			)
		ell(
			_body,
			Vector3(side * 0.104, 0.374, 0.227),
			Vector3(0.068, 0.135, 0.113),
			Color("a64827")
		)
	_tail = part(_body, Vector3(0, 0.448, 0.365))
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, -0.059, 0.051), Vector3(0, -0.133, 0.044)],
		[0.024, 0.021, 0.012],
		INK
	)
	tube(
		_tail,
		[Vector3(0, -0.029, 0.024), Vector3(0, -0.104, 0.022), Vector3(0, -0.157, 0.049)],
		[0.011, 0.021, 0.001],
		PEARL
	)
	_legs(0.369, 0.092, -0.188, 0.218, 0.024, 0.048, RUSSET)


# Red river piglets have pale longitudinal bands before acquiring the
# white dorsal crest and long white cheek whiskers of adults.
func _piglet_bands() -> void:
	var rings := [
		Vector4(-.291, .46, .196, .218),
		Vector4(-.123, .436, .222, .257),
		Vector4(.115, .427, .244, .249),
		Vector4(.32, .438, .226, .214),
		Vector4(.462, .425, .139, .161)
	]
	for s: float in [-1., 1.]:
		for i in 3:
			var points: Array = []
			for r: Vector4 in rings:
				var a := .631 + .37 * i
				points.append(Vector3(s * r.z * sin(a), r.y + r.w * cos(a), r.x))
			tube(_body, points, [.005, .016, .019, .016, .003], PALE, 6)


func _hog() -> void:
	tube(
		_body,
		[
			Vector3(0, 0.46, -0.405),
			Vector3(0, 0.46, -0.291),
			Vector3(0, 0.436, -0.123),
			Vector3(0, 0.427, 0.115),
			Vector3(0, 0.438, 0.32),
			Vector3(0, 0.425, 0.462),
			Vector3(0, 0.413, 0.51)
		],
		[
			Vector2(0.134, 0.14),
			Vector2(0.196, 0.218),
			Vector2(0.222, 0.257),
			Vector2(0.244, 0.249),
			Vector2(0.226, 0.214),
			Vector2(0.139, 0.161),
			Vector2(0.04, 0.052)
		],
		Color("cd4925"),
		14
	)
	if juvenile:
		_piglet_bands()
	var ridge: Array = [
		Vector3(0, 0.537, -0.467),
		Vector3(0, 0.674, -0.292),
		Vector3(0, 0.689, -0.123),
		Vector3(0, 0.672, 0.11),
		Vector3(0, 0.65, 0.32),
		Vector3(0, 0.565, 0.457),
		Vector3(0, 0.482, 0.482)
	]
	tube(_body, ridge, [0.018, 0.036, 0.029, 0.024, 0.02, 0.018, 0.011], PALE)
	for j in 0 if juvenile else 6:
		for k in 5:
			var a: Vector3 = ridge[j].lerp(ridge[j + 1], k / 5.)
			var tip := a + Vector3(0, 0.052 + 0.011 * sin(k * 2.), 0.047)
			tri(_body, a + Vector3.RIGHT * 0.02, a - Vector3.RIGHT * 0.02, tip, PEARL)
	_neck = part(_body, Vector3(0, 0.451, -0.281))
	tube(
		_neck,
		[Vector3.ZERO, Vector3(0, -0.017, -0.109), Vector3(0, -0.043, -0.192)],
		[0.184, 0.172, 0.13],
		Color("bc3822"),
		10
	)
	_face = part(_neck, Vector3(0, -0.04, -0.161))
	tube(
		_face,
		[
			Vector3(0, 0, 0.046),
			Vector3(0, 0.019, -0.048),
			Vector3(0, -0.033, -0.137),
			Vector3(0, -0.09, -0.199),
			Vector3(0, -0.122, -0.25)
		],
		[
			Vector2(0.135, 0.137),
			Vector2(0.142, 0.161),
			Vector2(0.111, 0.108),
			Vector2(0.08, 0.068),
			Vector2(0.074, 0.061)
		],
		Color("402034"),
		12
	)
	_muzzle(Vector3(0, -.122, -.253), Vector3(.082, .061, .031), -.21, Color("9f525a"), true)
	tube(
		_face,
		[Vector3(0, -0.1, -0.083), Vector3(0, -0.164, -0.189), Vector3(0, -0.161, -0.222)],
		[0.076, 0.048, 0.034],
		Color("743344")
	)
	for side: float in [-1., 1.]:
		_eye(side, Vector3(side * .118, .03, -.099), .019)
		tube(
			_face,
			[
				Vector3(side * 0.143, 0.05, -0.045),
				Vector3(side * 0.106, 0.071, -0.113),
				Vector3(side * 0.043, 0.057, -0.151)
			],
			[0.009, 0.017, 0.006],
			PEARL,
			6
		)
		tube(
			_face,
			[
				Vector3(side * 0.077, -0.073, -0.199),
				Vector3(side * 0.137, -0.035, -0.074),
				Vector3(side * 0.147, 0.015, 0.036)
			],
			[0.009, 0.029, 0.017],
			PALE
		)
		for i in 0 if juvenile else 8:
			var start := Vector3(side * 0.125, 0.009 - i * 0.009, -0.078)
			tri(
				_face,
				start,
				start + Vector3(0, -0.037, 0.023),
				start + Vector3(side * (0.092 + 0.016 * sin(i)), 0.006 - i * 0.007, 0.13),
				PEARL if i < 5 else Color("ef973c")
			)
		_pinna(
			side,
			Vector3(side * 0.082, 0.112, 0.024),
			Vector3(side * 0.099, 0.112, 0.028),
			0.061,
			true
		)
		ell(
			_body,
			Vector3(side * 0.136, 0.375, 0.308),
			Vector3(0.095, 0.161, 0.161),
			Color("c95121")
		)
		for i in 14:
			var start := Vector3(
				side * (0.187 + 0.035 * sin(i * 0.226)),
				0.35 + 0.021 * sin(i * 2.),
				-0.25 + 0.038 * i
			)
			tri(
				_body,
				start,
				start + Vector3(0, 0, 0.021),
				start + Vector3(side * 0.005, -0.046, 0.038),
				COPPER
			)
	_tail = part(_body, Vector3(0, 0.494, 0.469))
	tube(
		_tail,
		[
			Vector3.ZERO,
			Vector3(0, -0.064, 0.089),
			Vector3(0, -0.237, 0.102),
			Vector3(0, -0.318, 0.123)
		],
		[0.021, 0.017, 0.012, 0.01],
		RUSSET
	)
	_tuft = part(_tail, Vector3(0, -0.266, 0.107))
	tube(
		_tuft,
		[Vector3.ZERO, Vector3(0, -0.087, 0.032), Vector3(0, -0.109, 0.034)],
		[0.014, 0.031, 0.002],
		INK
	)
	_legs(0.386, 0.136, -0.265, 0.306, 0.039, 0.088, Color("ad3924"))


func _porcupine() -> void:
	var mantle := Color("4e3540")
	ell(_body, Vector3(0, 0.123, 0.047), Vector3(0.102, 0.095, 0.166), mantle, Vector3.ZERO, 12, 8)
	ell(_body, Vector3(0, 0.111, -0.065), Vector3(0.083, 0.081, 0.103), Color("755150"))
	# Broad flat blades with pale tips swept back across the spine.
	for j in 9:
		for i in 15:
			var a := (i - 7.0) * 0.191 + 0.059 * sin(53. * j + 2. * i)
			var z := (j - 4.) * 0.027
			var d := Vector3(sin(a), cos(a), 0)
			var w := Vector3(cos(a), -sin(a), 0) * 0.0086
			var r := sqrt(1. - pow(z / 0.164, 2.))
			var at := Vector3(0, 0.121, z + 0.024) + d * 0.094 * r
			var end := (
				at
				+ Vector3.BACK * (0.058 + 0.019 * sin(i * 0.79 + j * 1.33))
				+ d * (0.031 + 0.009 * cos(j * 11. + i * 3.))
			)
			var mid := at.lerp(end, 0.56)
			var tone := Color("c4a080") if (i + j) % 3 else Color("7e6160")
			tri(_body, at - w, at + w, end, INK)
			tri(
				_body, mid - w * 0.54 + d * 0.001, mid + w * 0.54 + d * 0.001, end + d * 0.001, tone
			)
	_neck = part(_body, Vector3(0, 0.126, -0.095))
	ell(_neck, Vector3(0, 0.001, -0.025), Vector3(0.071, 0.06, 0.075), Color("815448"))
	_face = part(_neck, Vector3(0, -0.004, -0.077))
	tube(
		_face,
		[
			Vector3(0, 0, 0.029),
			Vector3(0, 0.006, -0.012),
			Vector3(0, -0.012, -0.051),
			Vector3(0, -0.044, -0.091)
		],
		[0.059, 0.055, 0.042, 0.023],
		Color("865e4e"),
		10
	)
	ell(_face, Vector3(0, -0.044, -0.089), Vector3(0.021, 0.017, 0.015), INK)
	for side: float in [-1., 1.]:
		var ear := part(_face, Vector3(side * 0.046, 0.022, 0.014))
		_ears.append(ear)
		ell(ear, Vector3(side * 0.012, 0.019, 0.0), Vector3(0.024, 0.027, 0.009), INK)
		ell(ear, Vector3(side * 0.012, 0.017, -0.006), Vector3(0.018, 0.02, 0.006), Color("af6859"))
		_eye(side, Vector3(side * 0.044, 0.012, -0.037), 0.011)
		ell(
			_face,
			Vector3(side * 0.026, -0.04, -0.064),
			Vector3(0.017, 0.018, 0.025),
			Color("cc966b")
		)
		for i in 6:
			var base := Vector3(side * 0.031, -0.035, -0.069)
			var tip := Vector3(
				side * (0.088 + 0.013 * cos(i)), 0.002 - 0.015 * i, -0.095 + 0.015 * sin(i * 2.)
			)
			tri(_face, base, base + Vector3.UP * 0.0028, tip, PALE)
	_tail = part(_body, Vector3(0, 0.109, 0.185))
	tube(
		_tail,
		[
			Vector3.ZERO,
			Vector3(0, -0.037, 0.061),
			Vector3(0, -0.051, 0.134),
			Vector3(0, -0.038, 0.18)
		],
		[0.018, 0.012, 0.009, 0.007],
		Color("764451")
	)
	_tuft = part(_tail, Vector3(0, -0.047, 0.155))
	for i in 17:
		var dir := Vector3(cos(i * 2.4), sin(i * 2.4), 0)
		var base := Vector3.ZERO
		var tip := (
			base + dir * (0.015 + 0.009 * sin(i * 2.2)) + Vector3(0, 0.037, 0.081 + 0.018 * cos(i))
		)
		tube(
			_tuft,
			[base, tip.lerp(base, 0.35), tip],
			[0.002, 0.005, 0.001],
			PALE if i % 3 else PEARL,
			4
		)
	_legs(0.107, 0.052, -0.082, 0.124, 0.012, 0.022, mantle)


func _legs(
	hip: float, width: float, front: float, back: float, foot: float, radius: float, coat: Color
) -> void:
	_foot = foot
	_leg = (hip - foot) * 0.547
	for i in 4:
		var fore := i < 2
		var x := width if i % 2 else -width
		_chain(Vector3(x, hip, front if fore else back))
		var upper := _upper[i]
		var lower := _lower[i]
		var r := radius * (0.81 if fore else 1.)
		tube(
			upper,
			[Vector3.UP * r * 0.5, Vector3.DOWN * _leg * 0.36, Vector3.DOWN * _leg],
			[r, r * 0.92, r * 0.42],
			coat,
			8
		)
		var sock := Color("542636") if _kind != BRUSH else INK
		tube(lower, [Vector3.UP * r * 0.21, Vector3.DOWN * _leg * SHIN], [r * 0.48, r * 0.37], sock)
		tube(
			_cannons[i],
			[
				Vector3.UP * r * 0.18,
				Vector3.DOWN * _leg * (1. - SHIN) * 0.72,
				Vector3.DOWN * _leg * (1. - SHIN)
			],
			[r * 0.39, r * 0.26, r * 0.33],
			sock
		)
		var count := 4 if _kind == BRUSH else 2
		for j in count:
			var toe := Vector3(foot * 0.45 * (j - (count - 1) * 0.5), 0., -foot * 0.37)
			ell(
				_hooves[i],
				toe,
				Vector3(foot * (0.28 if count == 4 else 0.52), foot, foot * 1.18),
				INK,
				Vector3.ZERO,
				6,
				4
			)


# A full cycle covers the same distance as the wildlife controller. The
# lateral walk of the okapi, diagonal trot and staggered bounds share the
# foot solver. Relative timing and the compliance of the trunk differ.
func _proportions(spring: float, bound: float, hind_lag := 0.25):
	_distance = Habitats.STRIDE[Habitats.IDS.find(_kind)]
	_spring = spring
	_bound = bound
	_lag = hind_lag
	_length = _body.scale.z
	# The pinnae and switch pivot at their roots. Change only node transforms
	# so two copies of a species can safely share all baked vertex data.
	for ear in _ears:
		ear.scale = Vector3(1. + 0.075 * traits.x, 1. + 0.12 * traits.x, 1. + 0.055 * traits.x)
	_tail.scale = Vector3(1., 1. + 0.10 * traits.y, 1. + 0.09 * traits.y)
	_face.scale = Vector3(1. + 0.05 * traits.y, 1. + 0.035 * traits.y, 1. - 0.027 * traits.x)
	for i in 4:
		_sockets[i].z *= _length


# Keep the legs in the rig's unscaled frame. Their origins are attached to
# the rotating trunk, while each supporting hoof stays square to the ground.
func _chain(socket: Vector3):
	var upper := part(self, socket)
	var lower := part(upper, Vector3.DOWN * _leg)
	var cannon := part(lower, Vector3.DOWN * _leg * SHIN)
	_sockets.append(socket)
	_upper.append(upper)
	_lower.append(lower)
	_cannons.append(cannon)
	_hooves.append(part(cannon, Vector3.DOWN * _leg * (1. - SHIN)))


func _stride(time: float, phase: float, motion: float):
	var moving := smoothstep(0., 0.28, motion)
	var run := smoothstep(0.41, 0.93, motion)
	var pace := lerpf(0.57, 0.33, run)
	var bound := _bound * run
	var impact := sin(phase * 2. - 0.55)
	var breath := sin(time * (1.96 + traits.z * 0.28))
	var in_air := jump_phase >= 0.
	_tuck = sin(PI * jump_phase) if in_air else 0.
	_load = 1. - smoothstep(0., 0.22, minf(jump_phase, 1. - jump_phase)) if in_air else compression
	var ground := 0. if in_air else 1. - _load
	var effort := _spring * (1. + 0.07 * traits.z)
	var sway := lerpf(0.018 * breath, 0.078 * cos(phase - 0.7), moving) * ground
	var tilt := 0.023 * moving * impact + 0.073 * bound * sin(phase + 0.4)
	tilt = ground * tilt * effort + 0.19 * effort * sin(TAU * maxf(0., jump_phase))
	var bob := lerpf(0.011 * breath, -0.052 - 0.067 * impact, moving)
	bob += 0.12 * bound * cos(phase + 1.14)
	bob = bob * ground * effort - 0.26 * _load + 0.046 * _tuck
	# Fold the planted forelegs to lower the shoulder during each sip.
	tilt -= .137 * drinking
	bob -= .172 * drinking
	var pivot := Vector3.UP * _sockets[0].y
	# Shift the shoulders into the bend and open the stride of the
	# outside pair while solving all four ankles from the same ground.
	var lean := steer * ground * (.36 + .64 * moving)
	var turn := Basis.from_euler(Vector3(tilt, .038 * moving * ground * sin(phase) + .105 * lean, -.48 * sway + .092 * lean))
	var center := pivot + _leg * Vector3(sway, bob, 0.063 * _load)
	_body.transform = Transform3D(
		turn.scaled_local(Vector3(1., 1., _length)), center - turn * pivot
	)
	# Planted feet still follow the breathing torso and feeding motions.
	# With zero stride the swing, lift and toe flex all vanish.
	if moving == 0. and not in_air and _load == 0.:
		for i in 4:
			var socket := _sockets[i]
			var rest := -.15 if i == 0 or i == 3 else .15
			var reach := _leg * rest * (1. + signf(socket.x) * .21 * lean)
			var hip := center + turn * (socket - pivot)
			_place(i, hip, Vector3(socket.x, _foot, socket.z - reach), 0., 0.)
		return
	var sweep := minf(_distance * pace * (0.5 + 0.3 * run), _leg * (0.91 + 0.13 * run))
	for i in 4:
		var fore := i < 2
		var alternate := i % 2 != 0
		var lag := 0. if fore else lerpf(_lag, 0.5, run)
		if alternate:
			lag += lerpf(0.5, 0.07, bound)
		var u := fposmod(phase / TAU + lag, 1.)
		# A supporting foot travels backwards at walking speed. Lift, fold the
		# wrist/hock, pass under the body, then open the toes before contact.
		var swing := clampf((u - pace) / (1. - pace), 0., 1.)
		var lift := sin(swing * PI)
		var travel := 1. - 2. * u / pace if u < pace else -cos(swing * PI)
		var rest := (0.15 if alternate else -0.15) * (1. if fore else -1.)
		var reach := lerpf(_leg * rest, travel * sweep, moving)
		reach *= 1. + signf(_sockets[i].x) * .21 * lean
		var raise := moving * lift * (0.28 + 0.35 * run) * effort
		var fold := moving * lift * (0.86 - 0.40 * swing)
		var flex := moving * lift * (1.13 * swing - 0.89)
		if in_air or _load > 0.:
			# Forefeet draw up against the chest before reaching out for
			# landing. The hind pair follows later, after the push off.
			var t := clampf(jump_phase, 0., 1.)
			var airborne := sin(PI * t)
			var kick := (0.39 - 0.63 * sin(TAU * t)) if fore else (-0.51 - 0.74 * sin(TAU * t))
			var delay := 0.14 if alternate else -0.14
			var height := (0.85 if fore else 0.70) + (0.35 if fore else -0.32) * cos(PI * t)
			height *= 0.46 if _kind == BRUSH else 0.7 if _kind == HOG else 1.
			reach = lerpf(_leg * (rest + airborne * (kick + delay)), reach, ground)
			raise = lerpf(height * airborne, raise, ground)
			fold = lerpf(0.93 * airborne + 0.24 * _load, fold, ground)
			flex = lerpf(-0.89 * airborne, flex, ground)
		var socket := _sockets[i]
		var hip := center + turn * (socket - pivot)
		# Scapulae glide farther than the pelvis as the front foot reaches.
		hip.z -= reach * (0.18 if fore else 0.06) * moving
		raise = maxf(raise, absf(sin(flex)) * 1.6 * _foot / _leg)
		var goal := Vector3(socket.x, _foot + _leg * raise, socket.z - reach)
		_place(i, hip, goal, fold, flex)


# Solve the two-link triangle to the ankle with an articulated lower leg.
# The wrist folds backwards, the hock forwards. The resultant of the short
# shin and cannon sets the effective length, with no stretching of bones.
func _place(i: int, hip: Vector3, goal: Vector3, fold: float, flex: float):
	var fore := i < 2
	var sign_leg := -1. if fore else 1.
	var displacement := (goal - hip) / _leg
	var roll := atan2(displacement.x, -displacement.y)
	var forward := atan2(-displacement.z, Vector2(displacement.x, displacement.y).length())
	var distance := displacement.length()
	# Open the lower joint as the leg extends, keeping a slight bend at the elbow.
	var minimum := maxf(0., distance - 0.97)
	var limit := acos(clampf(1. + (minimum * minimum - 1.) / (2. * SHIN * (1. - SHIN)), -1., 1.))
	var angle := sign_leg * minf(limit, (0.73 if fore else 0.85) + fold)
	var shin := Vector2(SHIN, 0) + Vector2.from_angle(angle) * (1. - SHIN)
	var length := shin.length()
	var shoulder := acos(
		clampf((1. + distance * distance - length * length) / (2. * distance), -1., 1.)
	)
	var joint := acos(clampf((distance * distance - 1. - length * length) / (2. * length), -1., 1.))
	var a := forward + sign_leg * shoulder
	var b := -sign_leg * joint - shin.angle()
	var bank := Basis(Vector3.BACK, roll)
	_upper[i].transform = Transform3D(bank * Basis(Vector3.RIGHT, a), hip)
	_lower[i].rotation = Vector3(b, 0., 0.)
	_cannons[i].rotation = Vector3(angle, 0., 0.)
	var flat := Basis(Vector3.RIGHT, -(a + b + angle)) * bank.transposed()
	_hooves[i].basis = flat if flex == 0. else flat * Basis(Vector3.RIGHT, flex)


# Combine each species' pose with the shared gait, writing each rotation
# only once. Multi-link tails animate independently after this step.
func _follow(
	time: float, phase: float, motion: float, neck_turn: Vector3, face_turn: Vector3,
	tail_turn := Vector3.INF
):
	var swing := sin(phase - 0.79) * motion
	var lag := sin(phase * 2. - 1.21) * motion
	var airborne := maxf(jump_phase, 0.)
	var relaxed := 1. - appetite
	neck_turn.x += (0.052 * lag + 0.045 * traits.z * relaxed - 0.097 * _load) * _spring
	face_turn.x += 0.12 * _tuck - 0.11 * sin(TAU * airborne) - 0.044 * lag
	face_turn.z += 0.037 * swing + 0.032 * sin(time * 1.94) * relaxed
	neck_turn.y += .139 * steer
	face_turn.z -= .067 * steer
	_neck.rotation = neck_turn
	_face.rotation = face_turn
	if tail_turn != Vector3.INF:
		tail_turn.z += .23 * swing - .24 * steer
		tail_turn.x -= 0.15 * lag + 0.38 * _tuck
		_tail.rotation = tail_turn
		if _tuft:
			var drift := sin(time * (3.7 + 0.24 * traits.z)) * 0.17
			var tuft_turn := _tuft.rotation
			tuft_turn.z = drift + 0.31 * sin(phase - 1.47) * motion
			tuft_turn.x = 0.19 * sin(phase * 2. - 2.4) * motion + 0.22 * _tuck
			if _kind == BRUSH:
				tuft_turn.y = 0.48 * cos(time * 44. - 0.57) * absf(tail_turn.x)
			_tuft.rotation = tuft_turn
	var pitch := 0.09 * lag + 0.31 * _tuck
	var roll := 0.087 * traits.x + 0.077 * swing
	for i in 2:
		var turn := _ear_turns[i]
		turn.x += pitch
		turn.z += -roll if i == 0 else roll
		_ears[i].rotation = turn


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_stride(time, phase, motion)
	var calm := (1. - _tuck) * (1. - _load) * (1. - alert) * (1. - smoothstep(0., 0.48, motion))
	var down := appetite * smoothstep(-0.1, 0.63, sin(time * 1.32)) * calm
	var rhythm := sin(phase) * motion
	var nose := sin(time * 8.7) * down
	var neck_turn := Vector3.ZERO
	neck_turn.y = calm * 0.18 * sin(time * 1.6) + 0.054 * rhythm
	var face_turn := Vector3.ZERO
	face_turn.y = alert * 0.176 * sin(time * 2.21)
	for j in 2:
		var flick := pow(maxf(0., cos(time * 2.81 + j * 3.3)), 19.)
		_ear_turns[j] = Vector3(
			-0.31 * motion - 0.14 * flick + 0.21 * alert,
			(1. if j == 0 else -1.) * (0.12 + 0.51 * flick + 0.15 * alert),
			0.
		)
	var tail_turn := Vector3.ZERO
	match _kind:
		DUIKER:
			neck_turn.x = (
				-1.64 * down + 0.041 * nose - 0.17 * motion + 0.11 * alert + 0.081 * rhythm
			)
			face_turn.x = 0.99 * down + 0.034 * nose - 0.06 * alert
			tail_turn.x = -1.7 * alert - 0.13 * rhythm
			tail_turn.z = 0.21 * sin(time * 4.5)
		HOG:
			neck_turn.x = -0.65 * down + 0.061 * nose + 0.24 * alert + 0.05 * rhythm
			face_turn.x = -0.083 * down + 0.087 * nose + 0.04 * rhythm
			tail_turn.z = 0.23 * sin(4. * time) + 0.23 * rhythm
			tail_turn.x = -0.41 * alert
		BRUSH:
			neck_turn.x = -0.20 * down + 0.029 * nose + 0.19 * alert + 0.052 * rhythm
			face_turn.x = -0.046 * down + 0.045 * sin(time * 11.)
			tail_turn.y = 0.44 * sin(time * 44.) * alert + 0.13 * sin(time * 3.5)
			tail_turn.x = -0.54 * alert + 0.032 * rhythm
	_follow(time, phase, motion, neck_turn, face_turn, tail_turn)
