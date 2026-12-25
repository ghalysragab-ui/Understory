extends "res://fauna/ungulates.gd"
## Four forest browsers and grazers. Units and sources in docs/herbivores.md.
const YELLOW := "cephalophus_silvicultor"
const BONGO := "tragelaphus_eurycerus"
const BUFFALO := "syncerus_caffer_nanus"
const OKAPI := "okapia_johnstoni"
const SMOKE := Color("393043")
const CAROB := Color("592c32")
const CHESTNUT := Color("c74922")
const CLAY := Color("9e4227")
const STRAW := Color("ffc461")
const BONE := Color("ffebce")
const HORN := Color("453142")
const SOLE := Color("201a2a")
const SIDES := 28

const YELLOW_SOCKET := Vector3(0, 0.621, -0.258)

var _coat: Color
var _sections: Array[Vector4] = []
var _jaw: MeshInstance3D
var _crest: MeshInstance3D
var _hooves: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	match id:
		YELLOW:
			_yellow_back()
		BONGO:
			_bongo()
		BUFFALO:
			_forest_buffalo()
		OKAPI:
			_okapi()


# Each section specifies distance along the spine, belly, back and half-width.
# The pigment and silhouette both follow the changing section of the barrel.
func _barrel(color: Color, profiles: Array) -> void:
	_coat = color
	_sections.assign(profiles)
	if not _draft.has(_body):
		return
	var skin: Piece = _draft[_body]
	for j in _sections.size():
		var s := _sections[j]
		for i in SIDES:
			var a := i * TAU / SIDES
			var p := _surface(s, a)
			var front := _surface(_sections[maxi(0, j - 1)], a)
			var rear := _surface(_sections[mini(j + 1, _sections.size() - 1)], a)
			var n := (
				(rear - front)
				. cross(Vector3(s.w * cos(a), 0.5 * (s.y - s.z) * sin(a), 0))
				. normalized()
			)
			var shade := color.lerp(INK, 0.27 * smoothstep(0.0, 1.0, cos(a)))
			shade = shade.lerp(Color("eaa363"), 0.25 * smoothstep(0.72, 1., -cos(a)))
			if _kind == BUFFALO:
				shade = shade.lerp(
					SMOKE,
					(1. - smoothstep(-0.57, 0.05, s.x)) * smoothstep(-0.16, 0.75, cos(a)) * 0.81
				)
			skin.vertex(p, n, shade)
		if j:
			skin.stitch(skin.points.size() - 2 * SIDES, SIDES)
		if j == 0 or j == _sections.size() - 1:
			var base := skin.points.size() - SIDES
			for i in range(1, SIDES - 1):
				skin.indices.append_array([base, base + i, base + i + 1])


func _surface(s: Vector4, a: float) -> Vector3:
	return Vector3(sin(a) * s.w, lerpf(s.y, s.z, 0.5 + 0.5 * cos(a)), s.x)


# Coordinates of pigment strokes on the faceted skin, including angular interpolation.
func _skin(z: float, arc: float, side: float) -> Vector3:
	var s := _sections[-1]
	for j in range(1, _sections.size()):
		if z <= _sections[j].x:
			var a := _sections[j - 1]
			s = a.lerp(_sections[j], clampf(inverse_lerp(a.x, _sections[j].x, z), 0., 1.))
			break
	var sector := arc * SIDES / TAU
	var p := _surface(s, floorf(sector) * TAU / SIDES).lerp(
		_surface(s, ceilf(sector) * TAU / SIDES), fposmod(sector, 1.)
	)
	p.x *= side
	return p + Vector3(sin(arc) * side, cos(arc), 0) * 0.006


func _stripe(side: float, a: Vector2, b: Vector2, c: Vector2, d: Vector2, pigment: Color) -> void:
	var p := _skin(a.x, a.y, side)
	var q := _skin(b.x, b.y, side)
	var r := _skin(c.x, c.y, side)
	var s := _skin(d.x, d.y, side)
	tri(_body, p, q, r, pigment)
	tri(_body, q, s, r, pigment)


func _yellow_back() -> void:
	_barrel(
		SMOKE,
		[
			Vector4(-0.39, 0.47, 0.65, 0.054),
			Vector4(-0.29, 0.353, 0.772, 0.158),
			Vector4(-0.155, 0.342, 0.784, 0.19),
			Vector4(0.018, 0.362, 0.797, 0.203),
			Vector4(0.18, 0.378, 0.827, 0.214),
			Vector4(0.322, 0.361, 0.843, 0.223),
			Vector4(0.457, 0.37, 0.792, 0.185),
			Vector4(0.543, 0.466, 0.698, 0.101),
			Vector4(0.572, 0.542, 0.57, 0.018)
		]
	)
	# An anterior point widens to the golden cape on the rump. The hinged
	# tuft above it rises independently of the back when the animal alarms.
	for side: float in [-1., 1.]:
		for i in 24:
			var u := i / 24.
			var v := (i + 1) / 24.
			var z0 := lerpf(0.018, 0.493, u)
			var z1 := lerpf(0.018, 0.493, v)
			var width0 := 0.06 + u * (1. - 0.47 * smoothstep(0.86, 1., u))
			var width1 := 0.06 + v * (1. - 0.47 * smoothstep(0.86, 1., v))
			for k in 5:
				_stripe(
					side,
					Vector2(z0, width0 * k / 5.),
					Vector2(z0, width0 * (k + 1) / 5.),
					Vector2(z1, width1 * k / 5.),
					Vector2(z1, width1 * (k + 1) / 5.),
					STRAW if k < 4 else Color("d78d43")
				)
	_crest = part(_body, Vector3(0, 0.79, 0.121))
	for i in 17:
		var x := (i - 8) * 0.011
		var root := Vector3(x, 0.015 - absf(x) * 0.46, 0.064 + absf(x) * 0.5)
		var plume := Vector3(
			x * 1.4, 0.054 - absf(x) * 0.81 + 0.011 * cos(2.7 * i), 0.292 + sin(i * 2.4) * 0.026
		)
		tri(
			_crest,
			root - Vector3.RIGHT * 0.027,
			root + Vector3.RIGHT * 0.027,
			plume,
			BONE if i % 5 == 0 else STRAW
		)
	_head(YELLOW_SOCKET, Vector3(0, 0.191, -0.232), 0.149, Vector3(0, -0.143, -0.221), 0.101, SMOKE)
	for side: float in [-1., 1.]:
		_leaf_ear(side, 0.098, Vector3(0.114, 0.137, 0.063), 0.058)
		tube(
			_face,
			[
				Vector3(side * 0.036, 0.072, 0),
				Vector3(side * 0.046, 0.128, 0.039),
				Vector3(side * 0.051, 0.178, 0.128)
			],
			[0.024, 0.017, 0.0019],
			INK
		)
		for j in 6:
			var root := Vector3(side * j * 0.008, 0.064, -0.079)
			tri(
				_face,
				root,
				root + Vector3.RIGHT * 0.018,
				root + Vector3(-0.004, 0.079 - 0.006 * j, 0.056),
				Color("ed8637")
			)
		tube(
			_face,
			[
				Vector3(side * 0.098, 0.026, -0.055),
				Vector3(side * 0.069, 0.004, -0.117),
				Vector3(side * 0.038, -0.043, -0.174)
			],
			[0.015, 0.014, 0.003],
			Color("e2ab79")
		)
	_switch(Vector3(0, 0.642, 0.519), 0.20, 0.029, INK)
	_limbs(0.54, 0.126, -0.257, 0.317, 0.033, 0.071)


func _bongo() -> void:
	_barrel(
		CHESTNUT,
		[
			Vector4(-0.683, 0.72, 1.02, 0.091),
			Vector4(-0.567, 0.54, 1.19, 0.246),
			Vector4(-0.418, 0.512, 1.257, 0.29),
			Vector4(-0.247, 0.515, 1.244, 0.317),
			Vector4(0.036, 0.54, 1.202, 0.335),
			Vector4(0.289, 0.597, 1.196, 0.315),
			Vector4(0.519, 0.563, 1.226, 0.317),
			Vector4(0.694, 0.564, 1.194, 0.277),
			Vector4(0.834, 0.652, 1.076, 0.179),
			Vector4(0.875, 0.811, 0.932, 0.049)
		]
	)
	for side: float in [-1., 1.]:
		# Twelve irregular, tapering bands travel over the rounded ribs.
		for i in 12:
			var z := -0.54 + 0.11 * i + 0.013 * sin(i * 3.56 + side)
			var end := 1.72 + 0.59 * absf(sin(i * 1.41 + side * 0.34))
			var a := Vector2(z - 0.016, 0.)
			var b := Vector2(z + 0.016, 0.)
			for k in range(1, 15):
				var t := k / 14.
				var middle := z + 0.034 * sin(t * PI + i * 0.52) + 0.017 * t - 0.023 * t * t
				var w := (0.015 + 0.003 * cos(i * 3.)) * pow(1. - t, 0.51)
				var c := Vector2(middle - w, t * end)
				var d := Vector2(middle + w, t * end)
				_stripe(side, a, b, c, d, BONE)
				a = c
				b = d
	# Narrow erect mane and dark ridge.
	for i in 42:
		var z := -0.52 + i * 0.03
		var root := _skin(z, 0., 1.)
		tri(
			_body,
			root + Vector3.FORWARD * 0.042,
			root + Vector3.BACK * 0.017,
			root + Vector3(0, 0.04 + 0.012 * sin(i), 0.034),
			BONE if i % 4 else INK
		)
	_head(
		Vector3(0, 0.946, -0.458),
		Vector3(0, 0.301, -0.485),
		0.234,
		Vector3(0, -0.239, -0.387),
		0.164,
		Color("923321")
	)
	# Throat chevron under the jaw.
	tube(
		_neck,
		[Vector3(0, 0.101, -0.458), Vector3(0, 0.063, -0.377), Vector3(0, -0.047, -0.221)],
		[0.091, 0.068, 0.009],
		BONE,
		8
	)
	for side: float in [-1., 1.]:
		_leaf_ear(side, 0.143, Vector3(0.207, 0.156, 0.044), 0.085)
		_spiral(side)
		tube(
			_face,
			[
				Vector3(side * 0.145, 0.039, -0.095),
				Vector3(side * 0.113, 0.042, -0.159),
				Vector3(side * 0.072, 0.040, -0.241),
				Vector3(0, 0.004, -0.307)
			],
			[0.013, 0.024, 0.023, 0.021],
			BONE
		)
		for i in 2:
			ell(
				_face,
				Vector3(side * 0.149, -0.067 - 0.033 * i, -0.105 + 0.041 * i),
				Vector3(0.018, 0.022, 0.035),
				BONE,
				Vector3(-0.47, 0, 0),
				8,
				5
			)
	_switch(Vector3(0, 1.031, 0.792), 0.52, 0.046, CHESTNUT)
	_limbs(0.866, 0.198, -0.422, 0.559, 0.054, 0.117)


func _spiral(side: float) -> void:
	var curve: Array = []
	var ridge: Array = []
	var widths: Array = []
	var raised: Array = []
	for i in 20:
		var t := i / 19.
		var twist := t * TAU * 1.16
		var profile := 0.063 * pow(1. - t, 0.74) + 0.002
		var point := Vector3(
			side * (0.066 + 0.20 * t + 0.089 * (1. - cos(twist))),
			0.105 + t * 0.521,
			0.014 + t * 0.492 + 0.071 * sin(twist)
		)
		curve.append(point)
		widths.append(profile)
		ridge.append(
			(
				point
				+ (
					Vector3(cos(twist * 1.6), 0.49 * sin(twist * 1.6), -0.87 * sin(twist * 1.6))
					* profile
				)
			)
		)
		raised.append(0.002 + profile * 0.18)
	tube(_face, curve.slice(0, 16), widths.slice(0, 16), HORN, 9)
	tube(_face, ridge, raised, Color("b58969"), 5)
	tube(_face, curve.slice(15), widths.slice(15), Color("d8aa77"), 9)


func _forest_buffalo() -> void:
	_barrel(
		CLAY,
		[
			Vector4(-0.712, 0.503, 0.933, 0.201),
			Vector4(-0.582, 0.397, 1.059, 0.325),
			Vector4(-0.442, 0.361, 1.104, 0.349),
			Vector4(-0.166, 0.352, 1.077, 0.382),
			Vector4(0.123, 0.343, 1.046, 0.394),
			Vector4(0.395, 0.399, 1.054, 0.346),
			Vector4(0.634, 0.388, 1.085, 0.359),
			Vector4(0.824, 0.504, 1.008, 0.238),
			Vector4(0.909, 0.619, 0.816, 0.058)
		]
	)
	_head(
		Vector3(0, 0.768, -0.466),
		Vector3(0, 0.018, -0.421),
		0.31,
		Vector3(0, -0.324, -0.299),
		0.211,
		Color("603133")
	)
	# Loose dewlap and heavy neck.
	tube(
		_neck,
		[
			Vector3(0, -0.204, -0.034),
			Vector3(0, -0.293, -0.153),
			Vector3(0, -0.312, -0.232),
			Vector3(0, -0.217, -0.376)
		],
		[0.14, 0.093, 0.076, 0.087],
		Color("78332e"),
		10
	)
	for side: float in [-1., 1.]:
		_leaf_ear(side, 0.203, Vector3(0.232, -0.046, 0.047), 0.089)
		# Compact horns bend out, up and back, with a gap across the forehead.
		var path := [
			Vector3(side * 0.076, 0.107, -0.025),
			Vector3(side * 0.181, 0.139, -0.014),
			Vector3(side * 0.265, 0.171, 0.031),
			Vector3(side * 0.315, 0.246, 0.087),
			Vector3(side * 0.325, 0.322, 0.138),
			Vector3(side * 0.33, 0.382, 0.193)
		]
		tube(_face, path.slice(0, 4), [0.083, 0.086, 0.067, 0.052], Color("49394a"), 12)
		tube(_face, path.slice(3), [0.052, 0.033, 0.003], INK, 12)
		for i in 4:
			var center: Vector3 = path[0].lerp(path[2], 0.26 + 0.168 * i)
			tube(
				_face,
				[center, center + Vector3(side * 0.011, 0.004, 0.003)],
				[0.09 - i * 0.005, 0.091 - i * 0.005],
				Color("7f655b"),
				9
			)
		ell(
			_body,
			Vector3(side * 0.226, 0.691, -0.468),
			Vector3(0.138, 0.292, 0.215),
			Color("863729"),
			Vector3(0.29, 0, 0)
		)
		ell(
			_body,
			Vector3(side * 0.218, 0.664, 0.611),
			Vector3(0.16, 0.307, 0.223),
			CLAY,
			Vector3(-0.31, 0, 0)
		)
		tube(
			_face,
			[
				Vector3(side * 0.198, 0.025, -0.139),
				Vector3(side * 0.158, 0.023, -0.207),
				Vector3(side * 0.094, -0.052, -0.235)
			],
			[0.024, 0.021, 0.003],
			Color("bd693e"),
			7
		)
	_switch(Vector3(0, 0.923, 0.829), 0.763, 0.051, Color("732631"))
	_limbs(0.729, 0.247, -0.469, 0.577, 0.062, 0.142)


func _okapi() -> void:
	_barrel(
		CAROB,
		[
			Vector4(-0.567, 1.066, 1.372, 0.063),
			Vector4(-0.474, 0.901, 1.539, 0.197),
			Vector4(-0.334, 0.856, 1.564, 0.24),
			Vector4(-0.172, 0.86, 1.511, 0.263),
			Vector4(0.058, 0.873, 1.441, 0.288),
			Vector4(0.234, 0.897, 1.407, 0.261),
			Vector4(0.394, 0.841, 1.405, 0.264),
			Vector4(0.531, 0.832, 1.383, 0.271),
			Vector4(0.664, 0.90, 1.331, 0.219),
			Vector4(0.733, 0.998, 1.239, 0.14),
			Vector4(0.762, 1.067, 1.146, 0.034)
		]
	)
	# Follow the haunch with asymmetric horizontal slashes. Gaps in the
	# dark bands continue over the white stockings on the articulated thighs.
	for side: float in [-1., 1.]:
		for i in 10:
			var a := Vector2.ZERO
			var b := Vector2.ZERO
			var start := 0.242 + 0.031 * sin(i * 2.3 + side) + 0.035 * absf(i - 4.)
			for k in 23:
				var t := k / 22.
				var arc := (
					0.45
					+ i * 0.216
					+ 0.29 * sin(t * 2.58 + 0.073 * i)
					- 0.37 * t
					+ 0.048 * sin(t * 6.4 + side + i * 0.29)
				)
				var z := lerpf(start, 0.761, t)
				var width := (
					(0.047 + 0.007 * i) * smoothstep(0., 0.23, t) * (1. + 0.20 * sin(i + 7.6 * t))
				)
				var c := Vector2(z, arc - width)
				var d := Vector2(z, arc + width)
				if k > 0:
					_stripe(side, a, b, c, d, BONE)
				a = c
				b = d
	_head(
		Vector3(0, 1.268, -0.352),
		Vector3(0, 0.557, -0.453),
		0.218,
		Vector3(0, -0.263, -0.372),
		0.143,
		Color("664039")
	)
	# The nape has a short, upright black mane.
	for i in 29:
		var t := i / 28.
		var base := Vector3(0, 0.226 + 0.435 * t, 0.015 - 0.422 * t)
		tri(
			_neck,
			base + Vector3.DOWN * 0.047,
			base + Vector3.FORWARD * 0.057,
			base + Vector3(0, 0.057 + 0.011 * cos(i * 1.8), 0.021),
			INK
		)
	for side: float in [-1., 1.]:
		_leaf_ear(side, 0.13, Vector3(0.179, 0.224, 0.071), 0.108)
		# Short ossicones and a broad ivory cheek contrasting with the dark face.
		tube(
			_face,
			[
				Vector3(side * 0.061, 0.087, 0.017),
				Vector3(side * 0.078, 0.145, 0.053),
				Vector3(side * 0.084, 0.201, 0.083)
			],
			[0.041, 0.03, 0.016],
			CAROB,
			8
		)
		ell(
			_face,
			Vector3(side * 0.084, 0.198, 0.084),
			Vector3(0.017, 0.018, 0.017),
			Color("d3af82"),
			Vector3.ZERO,
			7,
			5
		)
		tube(
			_face,
			[
				Vector3(side * 0.081, 0.052, -0.005),
				Vector3(side * 0.122, -0.07, -0.092),
				Vector3(side * 0.099, -0.151, -0.215),
				Vector3(side * 0.068, -0.231, -0.321)
			],
			[0.03, 0.063, 0.05, 0.024],
			Color("e9ceb3"),
			9
		)
		tube(
			_face,
			[
				Vector3(side * 0.141, -0.006, -0.101),
				Vector3(side * 0.136, -0.074, -0.147),
				Vector3(side * 0.101, -0.127, -0.217)
			],
			[0.033, 0.028, 0.009],
			INK,
			7
		)
		_eye(side, Vector3(side * 0.163, -0.023, -0.113), 0.025)
	tube(
		_jaw,
		[Vector3(0, 0, -0.166), Vector3(0, -0.018, -0.249), Vector3(0, 0.015, -0.277)],
		[0.017, 0.013, 0.008],
		Color("64314f"),
		6
	)
	_switch(Vector3(0, 1.24, 0.68), 0.398, 0.038, CAROB)
	_limbs(1.034, 0.16, -0.342, 0.477, 0.055, 0.095)


# Shoulder socket, throat, head, muzzle and a separate chewing mandible.
func _head(socket: Vector3, end: Vector3, breadth: float, nose: Vector3, r: float, color: Color):
	_neck = part(_body, socket)
	tube(
		_neck,
		[end * (-0.19), Vector3.ZERO, end * 0.34, end * 0.71, end],
		[breadth * 0.73, breadth, breadth * 0.9, r * 1.03, r * 0.88],
		_coat,
		14
	)
	_face = part(_neck, end)
	var slope := Vector3(0, nose.y * 0.31, nose.z * 0.55)
	var mask := color.lerp(INK, 0.34)
	tube(
		_face,
		[Vector3.BACK * r * 0.55, Vector3.ZERO, nose * 0.26, slope, nose * 0.8, nose],
		[r * 0.64, r, r * 0.97, r * 0.81, r * 0.51, r * 0.43],
		color,
		13
	)
	var width := r * (0.76 if _kind == BUFFALO else 0.52)
	ell(
		_face,
		nose,
		Vector3(width, 0.44 * r, 0.41 * r),
		mask if _kind == YELLOW else INK,
		Vector3(-0.26, 0, 0)
	)
	_jaw = part(_face, nose * 0.33 - Vector3.UP * r * 0.51)
	var chin := nose - _jaw.position - Vector3(0, 0.38 * r, -0.031)
	tube(
		_jaw,
		[Vector3.BACK * r * 0.45, Vector3.ZERO, chin * 0.83, chin],
		[r * 0.5, r * 0.63, r * 0.368, r * 0.28],
		PALE if _kind in [BONGO, OKAPI] else color.lerp(PALE, 0.24),
		9
	)
	for side: float in [-1., 1.]:
		var nostril := nose + Vector3(width * 0.48 * side, r * 0.052, -0.343 * r)
		ell(
			_face,
			nostril,
			Vector3(0.14 * r, 0.192 * r, 0.062 * r),
			BLACK,
			Vector3(-0.4, 0, 0.33 * side),
			8,
			5
		)
		if _kind != OKAPI:
			_eye(
				side,
				Vector3(side * r * 0.933, -0.047 * r, nose.z * 0.347),
				r * (0.135 if _kind == BUFFALO else 0.177)
			)


func _leaf_ear(side: float, radius: float, span: Vector3, width: float):
	var pin := part(
		_face,
		Vector3(side * radius * 0.72, radius * (0.29 if _kind == BUFFALO else 0.51), radius * 0.19)
	)
	_ears.append(pin)
	span.x *= side
	var edge := Vector3(-span.y * side, absf(span.x), 0).normalized() * width
	var bowl := Vector3.FORWARD * width * 0.37
	var back := Vector3.BACK * width * 0.23
	var centre := span * 0.47
	var rim: Array = []
	for i in 13:
		var a := i * TAU / 12.
		var p := centre + span * 0.56 * cos(a) + edge * sin(a) * (1. + 0.12 * cos(a))
		rim.append(p)
		if i > 0:
			var q: Vector3 = rim[i - 1]
			tri(pin, p, q, centre + back, INK)
			tri(pin, p, q, centre + bowl, EAR if i < 7 else Color("6d373f"))
			if _kind == BUFFALO and i >= 7:
				for j in 3:
					var at := p.lerp(q, j / 3.)
					tri(
						pin,
						at,
						at + Vector3(side * 0.024, 0, 0),
						at + Vector3(side * 0.018, -0.046 + 0.018 * sin(i + j), 0.008),
						PALE if j == 2 else INK
					)
	var widths: Array = []
	widths.resize(13)
	widths.fill(width * 0.10)
	tube(pin, rim, widths, INK, 6)
	widths.fill(width * 0.121)
	tube(pin, rim.slice(0, 6), widths.slice(0, 6), PALE, 6)


func _switch(at: Vector3, length: float, r: float, c: Color):
	_tail = part(_body, at)
	var axis := Vector3(0, -length, 0.11)
	tube(
		_tail,
		[
			Vector3.ZERO,
			axis * 0.17 + Vector3.BACK * 0.063,
			axis * 0.50 + Vector3.BACK * 0.054,
			axis * 0.84
		],
		[r, r * 0.71, r * 0.51, r * 0.49],
		c
	)
	tube(_tail, [axis * 0.71, axis * 0.89, axis], [r * 0.52, r * 1.11, 0.004], INK)
	for j in 7:
		var tip := axis + Vector3(sin(2.4 * j), -0.67, cos(2.4 * j)) * r
		tri(
			_tail,
			axis * 0.73 + Vector3.RIGHT * r * 0.44,
			axis * 0.83 - Vector3.RIGHT * r * 0.61,
			tip,
			PALE if _kind == YELLOW else INK
		)


func _limbs(hip: float, x: float, front: float, rear: float, hoof: float, r: float):
	_foot = hoof
	_leg = (hip - hoof) * 0.526
	for j in 4:
		var fore := j < 2
		var side := 1. if j % 2 else -1.
		var upper := part(_body, Vector3(x * side, hip, front if fore else rear))
		var lower := part(upper, Vector3.DOWN * _leg)
		var foot := part(lower, Vector3.DOWN * _leg)
		_upper.append(upper)
		_lower.append(lower)
		_hooves.append(foot)
		var radius := r * (0.84 if fore else 1.13)
		var black := _coat.lerp(INK, 0.68)
		var start := Vector3.UP * radius * 0.77
		var knee := Vector3.DOWN * _leg
		var hock := knee * 0.35 + Vector3.BACK * radius * (0.19 if fore else 0.57)
		if _kind == OKAPI:
			# Uneven white garters around the upper legs. Each stripe
			# rotates with its bone and meets the continuous pale sock.
			for i in 13:
				var t0 := i / 13.
				var t1 := (i + 1) / 13.
				var a := start.lerp(knee, t0)
				var b := start.lerp(knee, t1)
				var r0 := (
					radius
					* lerpf(1.17, 0.48, smoothstep(0.17, 0.81, t0))
					* lerpf(0.48, 1., smoothstep(0., 0.155, t0))
				)
				var r1 := (
					radius
					* lerpf(1.17, 0.48, smoothstep(0.17, 0.81, t1))
					* lerpf(0.48, 1., smoothstep(0., 0.155, t1))
				)
				var light := i % 2 == 0 and i > 1
				tube(upper, [a, b], [r0, r1], BONE if light else CAROB if i < 2 else INK, 9)
			tube(
				lower,
				[Vector3.UP * 0.04, hock, knee * 0.83, knee],
				[radius * 0.54, radius * 0.46, radius * 0.32, radius * 0.42],
				BONE,
				9
			)
			tube(lower, [hock.lerp(knee, 0.81), knee], [radius * 0.42, radius * 0.44], INK, 8)
		else:
			tube(
				upper,
				[start, knee * 0.13, knee * 0.49, knee],
				[radius * 0.73, radius * 1.08, radius * 0.76, radius * 0.43],
				_coat,
				10
			)
			var shin := radius * (1.21 if _kind == BUFFALO else 1.)
			tube(
				lower,
				[Vector3.UP * 0.018, hock, knee * 0.83, knee],
				[shin * 0.46, shin * 0.37, shin * 0.257, shin * 0.32],
				black,
				8
			)
			if _kind == BONGO:
				tube(upper, [knee * 0.64, knee * 0.80], [radius * 0.706, radius * 0.605], BONE, 9)
				tube(lower, [hock.lerp(knee, 0.67), knee], [radius * 0.332, radius * 0.38], BONE, 9)
		# Separate cloven toes, with a flatter bearing surface than a sphere.
		for lobe: float in [-1., 1.]:
			var toe := Vector3(lobe * hoof * 0.39, -hoof * 0.37, -hoof * 0.48)
			tube(
				foot,
				[toe + Vector3(0, 0.9, 0.38) * hoof, toe, toe - Vector3(0, 0.63, 0.0) * hoof],
				[
					Vector2(0.36, 0.56) * hoof,
					Vector2(0.46, 0.89) * hoof,
					Vector2(0.41, 0.91) * hoof
				],
				SOLE,
				7
			)


func _walk(phase: float, motion: float):
	var sprint := smoothstep(0.43, 0.97, motion)
	var bound := sprint if _kind == YELLOW else 0.
	var inertia := 0.39 if _kind == BUFFALO else 0.72 if _kind == OKAPI else 1.
	var moving := smoothstep(0., 0.24, motion)
	_body.position.y = (
		_leg * motion * (0.05 * inertia * sin(phase * 2.) + 0.096 * bound * cos(phase))
	)
	for j in 4:
		var fore := j < 2
		var turn := PI if j % 2 else 0.
		if not fore:
			# Okapi can walk with both limbs on one side swinging together.
			turn += lerpf(0.21 if _kind == OKAPI else 1.49, PI, sprint)
		turn = lerpf(turn, (0. if fore else PI) + (0.37 if j % 2 else 0.), bound)
		var cycle := phase + turn
		var pitch := -1. if fore else 1.
		var rest := pitch * (0.15 if j % 2 else -0.15)
		var step := lerpf(0.355, 0.83, sprint) * moving
		var advance := _leg * (step * sin(cycle) + rest * (1. - moving))
		var rise := _leg * step * maxf(0., cos(cycle)) * lerpf(0.48, 0.74, inertia)
		var drop := _upper[j].position.y + _body.position.y - _foot - rise
		var knee := acos(clampf(Vector2(advance, drop).length() / (2. * _leg), 0., 1.))
		var root := atan2(advance, drop) + pitch * knee
		_upper[j].rotation.x = root
		_lower[j].rotation.x = -2. * pitch * knee
		_hooves[j].rotation.x = -root + 2. * pitch * knee - 0.52 * rise / _leg


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_walk(phase, motion)
	var calm := (1. - alert) * (1. - smoothstep(0., 0.47, motion))
	var beat := motion * sin(phase)
	var feed := appetite * calm * smoothstep(-0.13, 0.69, sin(time * 1.14))
	var chew := sin(time * 7.6) * feed
	var toss := sin(3.71 * time) * pow(maxf(0., sin(time * 1.41)), 9.)
	_jaw.rotation.x = -0.058 * (feed + chew)
	_jaw.rotation.y = 0.039 * chew
	_tail.rotation.z = 0.36 * toss + 0.13 * beat
	_tail.rotation.x = -0.27 * alert - 0.24 * motion
	_neck.rotation.y = calm * 0.128 * sin(1.53 * time) + 0.04 * beat
	_face.rotation.y = 0.13 * alert * sin(time * 1.77)
	for j in 2:
		var side := 1. if j else -1.
		var flick := pow(maxf(0., cos(time * 2.29 + 3.4 * j)), 17.)
		var twitch := 0.2 * alert + 0.54 * flick
		if _kind == OKAPI:
			twitch += 0.33 * sin(time * 2.76 + j * 3.56)
		_ears[j].rotation.y = side * (0.17 + twitch + 0.27 * motion)
		_ears[j].rotation.x = -0.41 * motion - 0.14 * flick + 0.23 * alert
		if _kind == BUFFALO:
			_ears[j].rotation.z = side * (0.38 * sin(time * 28.) * flick + 0.07 * beat)
	match _kind:
		YELLOW:
			_neck.position = YELLOW_SOCKET + Vector3(0, -0.037, -0.07) * feed
			_neck.rotation.x = -1.54 * feed + 0.16 * alert - 0.21 * motion + 0.093 * beat
			_face.rotation.x = 0.52 * feed + 0.04 * chew
			_crest.rotation.x = -0.236 * alert - 0.044 * beat
			_tail.rotation.x -= 0.92 * alert
		BONGO:
			_neck.rotation.x = -1.24 * feed + 0.087 * alert - 0.22 * motion + 0.063 * beat
			_face.rotation.x = 0.51 * feed + 0.40 * motion + 0.049 * chew
			_face.rotation.z = -0.15 * motion + 0.082 * toss
		BUFFALO:
			_neck.rotation.x = -0.65 * feed + 0.16 * alert + 0.061 * beat
			_face.rotation.x = 0.15 * feed + 0.064 * chew - 0.12 * motion
			_face.rotation.z = 0.063 * toss
		OKAPI:
			# Browse at shoulder height and reach sideways into foliage.
			_neck.rotation.x = -0.674 * feed + 0.12 * alert - 0.18 * motion + 0.052 * beat
			_neck.rotation.y += 0.47 * feed * sin(time * 1.24)
			_face.rotation.x = 0.51 * feed + 0.085 * chew - 0.061 * alert
			_face.rotation.y += 0.22 * feed * cos(time * 2.5)
