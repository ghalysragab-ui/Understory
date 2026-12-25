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

var _kind: String
var _body: MeshInstance3D
var _neck: MeshInstance3D
var _face: MeshInstance3D
var _tail: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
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
		HOG:
			_hog()
			_body.scale.z = 1.0935
		BRUSH:
			_porcupine()
			_body.scale.z = 0.854


func _eye(side: float, at: Vector3, r: float) -> void:
	var x := Vector3.RIGHT * side * r
	var y := Vector3.UP * r
	var f := Vector3.FORWARD * r
	ell(_face, at, Vector3(0.65, 1.12, 1.43) * r, INK, Vector3(-0.19, 0, 0), 8, 5)
	ell(_face, at + 0.38 * x + 0.05 * f, Vector3(0.55, 0.87, 0.98) * r, Color("ee9b32"), Vector3.ZERO, 8, 5)
	ell(_face, at + 0.62 * x + 0.18 * f, Vector3(0.43, 0.72, 0.80) * r, BLACK, Vector3.ZERO, 8, 5)
	ell(_face, at + 0.98 * x + 0.33 * y + 0.27 * f, Vector3.ONE * 0.245 * r, PEARL, Vector3.ZERO, 6, 4)


# A folded ear with a dark rolled rim, a pink hollow and a pale leading edge.
func _pinna(side: float, root: Vector3, span: Vector3, w: float, tassel: bool) -> void:
	var pin := part(_face, root)
	_ears.append(pin)
	var r := Vector3(-side * span.y, absf(span.x), 0).normalized() * w
	var a := span * 0.41 + r
	var b := span * 0.46 - r
	var c := span * 0.56 + Vector3.BACK * w * 0.64
	var tip := span
	for edge in [[Vector3.ZERO, a], [a, tip], [tip, b], [b, Vector3.ZERO]]:
		tri(pin, edge[0], edge[1], c, INK)
		tri(
			pin,
			edge[0],
			edge[1],
			c * 0.87 + Vector3.FORWARD * w * 0.63,
			EAR if not tassel else Color("43213b")
		)
	tube(pin, [Vector3.ZERO, a, tip], [w * 0.24, w * 0.16, w * 0.07], PEARL, 5)
	tube(pin, [Vector3.ZERO, b, tip], [w * 0.19, w * 0.16, w * 0.08], INK, 5)
	if tassel:
		for i in 5:
			var end := tip + Vector3(side * (0.044 + 0.01 * i), 0.021 - 0.014 * i, 0.052 + 0.013 * i)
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
		[Vector3.ZERO, Vector3(0, 0.072, -0.076), Vector3(0, 0.16, -0.16), Vector3(0, 0.182, -0.195)],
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
	ell(_face, Vector3(0, -0.098, -0.15), Vector3(0.038, 0.023, 0.027), INK)
	for side: float in [-1., 1.]:
		ell(
			_face,
			Vector3(side * 0.021, -0.097, -0.17),
			Vector3(0.011, 0.006, 0.007),
			BLACK,
			Vector3.ZERO,
			6,
			4
		)
		_eye(side, Vector3(side * 0.066, -0.003, -0.057), 0.016)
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
		_pinna(side, Vector3(side * 0.046, 0.037, 0.018), Vector3(side * 0.083, 0.104, 0.042), 0.039, false)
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
		ell(_body, Vector3(side * 0.104, 0.374, 0.227), Vector3(0.068, 0.135, 0.113), Color("a64827"))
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
	for j in 6:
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
	ell(
		_face,
		Vector3(0, -0.122, -0.253),
		Vector3(0.082, 0.061, 0.031),
		Color("9f525a"),
		Vector3(-0.21, 0, 0)
	)
	tube(
		_face,
		[Vector3(0, -0.1, -0.083), Vector3(0, -0.164, -0.189), Vector3(0, -0.161, -0.222)],
		[0.076, 0.048, 0.034],
		Color("743344")
	)
	for side: float in [-1., 1.]:
		ell(
			_face,
			Vector3(side * 0.033, -0.115, -0.281),
			Vector3(0.017, 0.023, 0.006),
			BLACK,
			Vector3.ZERO,
			7,
			4
		)
		_eye(side, Vector3(side * 0.118, 0.03, -0.098), 0.015)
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
		for i in 8:
			var start := Vector3(side * 0.125, 0.009 - i * 0.009, -0.078)
			tri(
				_face,
				start,
				start + Vector3(0, -0.037, 0.023),
				start + Vector3(side * (0.092 + 0.016 * sin(i)), 0.006 - i * 0.007, 0.13),
				PEARL if i < 5 else Color("ef973c")
			)
		_pinna(side, Vector3(side * 0.082, 0.112, 0.024), Vector3(side * 0.099, 0.112, 0.028), 0.061, true)
		ell(_body, Vector3(side * 0.136, 0.375, 0.308), Vector3(0.095, 0.161, 0.161), Color("c95121"))
		for i in 14:
			var start := Vector3(
				side * (0.187 + 0.035 * sin(i * 0.226)), 0.35 + 0.021 * sin(i * 2.), -0.25 + 0.038 * i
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
		[Vector3.ZERO, Vector3(0, -0.064, 0.089), Vector3(0, -0.237, 0.102), Vector3(0, -0.318, 0.123)],
		[0.021, 0.017, 0.012, 0.01],
		RUSSET
	)
	tube(
		_tail,
		[Vector3(0, -0.266, 0.107), Vector3(0, -0.353, 0.139), Vector3(0, -0.375, 0.141)],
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
			tri(_body, mid - w * 0.54 + d * 0.001, mid + w * 0.54 + d * 0.001, end + d * 0.001, tone)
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
		ell(_face, Vector3(side * 0.026, -0.04, -0.064), Vector3(0.017, 0.018, 0.025), Color("cc966b"))
		for i in 6:
			var base := Vector3(side * 0.031, -0.035, -0.069)
			var tip := Vector3(
				side * (0.088 + 0.013 * cos(i)), 0.002 - 0.015 * i, -0.095 + 0.015 * sin(i * 2.)
			)
			tri(_face, base, base + Vector3.UP * 0.0028, tip, PALE)
	_tail = part(_body, Vector3(0, 0.109, 0.185))
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, -0.037, 0.061), Vector3(0, -0.051, 0.134), Vector3(0, -0.038, 0.18)],
		[0.018, 0.012, 0.009, 0.007],
		Color("764451")
	)
	for i in 17:
		var dir := Vector3(cos(i * 2.4), sin(i * 2.4), 0)
		var base := Vector3(0, -0.047, 0.155)
		var tip := base + dir * (0.015 + 0.009 * sin(i * 2.2)) + Vector3(0, 0.037, 0.081 + 0.018 * cos(i))
		tube(_tail, [base, tip.lerp(base, 0.35), tip], [0.002, 0.005, 0.001], PALE if i % 3 else PEARL, 4)
	_legs(0.107, 0.052, -0.082, 0.124, 0.012, 0.022, mantle)


func _legs(
	hip: float, width: float, front: float, back: float, foot: float, radius: float, coat: Color
) -> void:
	_foot = foot
	_leg = (hip - foot) * 0.553
	for i in 4:
		var fore := i < 2
		var x := width if i % 2 else -width
		var upper := part(_body, Vector3(x, hip, front if fore else back))
		var lower := part(upper, Vector3.DOWN * _leg)
		_upper.append(upper)
		_lower.append(lower)
		var r := radius * (0.81 if fore else 1.)
		tube(
			upper,
			[Vector3.UP * r * 0.5, Vector3.DOWN * _leg * 0.36, Vector3.DOWN * _leg],
			[r, r * 0.92, r * 0.42],
			coat,
			8
		)
		var bend := Vector3.BACK * r * (0.24 if fore else 0.49)
		tube(
			lower,
			[Vector3.UP * r * 0.21, Vector3.DOWN * _leg * 0.34 + bend, Vector3.DOWN * _leg],
			[r * 0.48, r * 0.35, r * 0.31],
			Color("542636") if _kind != BRUSH else INK
		)
		var count := 4 if _kind == BRUSH else 2
		for j in count:
			var toe := Vector3(foot * 0.45 * (j - (count - 1) * 0.5), -_leg, -foot * 0.37)
			ell(
				lower,
				toe,
				Vector3(foot * (0.28 if count == 4 else 0.52), foot, foot * 1.18),
				INK,
				Vector3.ZERO,
				6,
				4
			)


# Equal-link inverse kinematics. Lift is restricted to the forward swing.
# The fore elbow and hind stifle fold in opposite directions.
func _stride(phase: float, motion: float) -> void:
	var run := smoothstep(0.35, 0.98, motion)
	var bound := run if _kind == DUIKER else 0.0
	var stride := smoothstep(0., 0.23, motion) * (0.41 + 0.43 * run)
	var bob := 0.056 * motion * sin(2. * phase) + bound * 0.18 * cos(phase)
	_body.position.y = _leg * bob
	for i in 4:
		var fore := i < 2
		var shift := PI if i % 2 else 0.
		if not fore:
			shift += lerpf(PI / 2., PI, run)
		shift = lerpf(shift, (0.0 if fore else PI) + (0.46 if i % 2 else 0.), bound)
		var cycle := phase + shift
		# Offset the resting feet to keep both pairs visible from the side.
		var rest := (0.19 if i % 2 else -0.19) * (1.0 if fore else -1.0)
		var advance := _leg * (stride * sin(cycle) + rest * (1.0 - smoothstep(0., 0.23, motion)))
		var rise := _leg * stride * 0.68 * maxf(0., cos(cycle))
		var drop := _upper[i].position.y + _body.position.y - _foot - rise
		var knee := acos(clampf(Vector2(advance, drop).length() / (2.0 * _leg), 0., 1.))
		var direction := -1. if fore else 1.
		_upper[i].rotation.x = atan2(advance, drop) + direction * knee
		_lower[i].rotation.x = -2. * direction * knee


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_stride(phase, motion)
	var calm := (1. - alert) * (1. - smoothstep(0., 0.48, motion))
	var down := appetite * smoothstep(-0.1, 0.63, sin(time * 1.32)) * calm
	var rhythm := sin(phase) * motion
	var nose := sin(time * 8.7) * down
	_neck.rotation.y = calm * 0.18 * sin(time * 1.6) + 0.054 * rhythm
	_face.rotation.y = alert * 0.176 * sin(time * 2.21)
	for j in 2:
		var flick := pow(maxf(0., cos(time * 2.81 + j * 3.3)), 19.)
		_ears[j].rotation.y = (1. if j == 0 else -1.) * (0.12 + 0.51 * flick + 0.15 * alert)
		_ears[j].rotation.x = -0.31 * motion - 0.14 * flick + 0.21 * alert
	match _kind:
		DUIKER:
			_neck.rotation.x = (-1.64 * down + 0.041 * nose - 0.17 * motion + 0.11 * alert + 0.081 * rhythm)
			_face.rotation.x = 0.99 * down + 0.034 * nose - 0.06 * alert
			_tail.rotation.x = -1.7 * alert - 0.13 * rhythm
			_tail.rotation.z = 0.21 * sin(time * 4.5)
		HOG:
			_neck.rotation.x = -0.65 * down + 0.061 * nose + 0.24 * alert + 0.05 * rhythm
			_face.rotation.x = -0.083 * down + 0.087 * nose + 0.04 * rhythm
			_tail.rotation.z = 0.23 * sin(4. * time) + 0.23 * rhythm
			_tail.rotation.x = -0.41 * alert
		BRUSH:
			_neck.rotation.x = -0.20 * down + 0.029 * nose + 0.19 * alert + 0.052 * rhythm
			_face.rotation.x = -0.046 * down + 0.045 * sin(time * 11.)
			_tail.rotation.y = 0.44 * sin(time * 44.) * alert + 0.13 * sin(time * 3.5)
			_tail.rotation.x = -0.54 * alert + 0.032 * rhythm
