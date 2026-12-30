extends "res://fauna/carnivores.gd"
## Panthera pardus. The rosettes are broken loops following the surface of
## the back. They narrow towards the spine and become spots on face and limbs.
const OCHRE := Color("de903d")
const AMBER := Color("ae5729")
const CREAM := Color("ffe3b2")
const SOFT_BLACK := Color("261824")


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	_barrel(
		OCHRE,
		[
			Vector4(-.396, .383, .533, .075),
			Vector4(-.302, .286, .651, .149),
			Vector4(-.182, .256, .664, .176),
			Vector4(-.072, .235, .613, .189),
			Vector4(.083, .247, .592, .18),
			Vector4(.231, .284, .621, .163),
			Vector4(.363, .271, .681, .169),
			Vector4(.474, .306, .659, .142),
			Vector4(.54, .354, .579, .089),
			Vector4(.562, .427, .533, .051)
		]
	)
	if _draft.has(_body):
		for s: float in [-1., 1.]:
			_coat_pattern(s)
	_skull_cat()
	_padded_feet()
	_spotted_tail()
	_proportions(1.074, .819, .174)
	_tail.scale.z = 1. + .077 * traits.z


func _coat_pattern(s: float):
	for j in 5:
		for i in 10:
			var z := -.293 + .079 * i + (j % 2) * .037 + .009 * cos(i * 5.97 + j * 1.312)
			var a := .163 + .497 * j + .064 * sin(i * 1.82 + s + 2.36 * j)
			var r := .034 + .006 * cos(i * 3.621 + j * 1.36)
			var h := .191 + .024 * sin(i + j * 2.17)
			var salt := i * 3.21 - j * 1.98 + s
			if j == 0 or i == 0 or i == 9:
				_spot(z, a, s, r * .588, h * .629, SOFT_BLACK, .32 * sin(salt))
				continue
			_spot(z, a, s, r * .816, h * .821, AMBER, .21 * sin(salt))
			var prev := Vector2.ZERO
			var inner := Vector2.ZERO
			for p in 12:
				var ang := p / 11. * TAU + salt
				var delta := Vector2(cos(ang) * r, sin(ang) * h)
				var edge := Vector2(z, a) + delta * (1. + .144 * sin(3. * ang + salt))
				var core := Vector2(z, a) + delta * (.61 + .112 * cos(2. * ang))
				if p > 0 and p != 4 and (p != 9 or i % 2):
					_stripe(s, prev, inner, edge, core, SOFT_BLACK)
				prev = edge
				inner = core
	for i in 18:
		var z := -.289 + i * .041
		var a := 2.53 + .082 * sin(1.11 * i)
		_stripe(
			s, Vector2(z, a), Vector2(z + .044, a), Vector2(z, PI), Vector2(z + .044, PI), CREAM
		)


func _skull_cat():
	_neck = part(_body, Vector3(0, .477, -.287))
	tube(
		_neck,
		[Vector3.BACK * .059, Vector3.ZERO, Vector3(0, .019, -.157), Vector3(0, .041, -.316)],
		[.132, .164, .131, .124],
		OCHRE,
		13
	)
	_face = part(_neck, Vector3(0, .043, -.304))
	ell(_face, Vector3(0, .006, -.021), Vector3(.144, .129, .156), OCHRE, Vector3.ZERO, 15, 10)
	tube(
		_face,
		[Vector3.ZERO, Vector3(0, -.013, -.103), Vector3(0, -.036, -.183)],
		[.112, .093, .049],
		OCHRE,
		12
	)
	_jaw = part(_face, Vector3(0, -.076, -.071))
	ell(_jaw, Vector3(0, -.025, -.047), Vector3(.078, .038, .087), CREAM, Vector3.ZERO, 12, 8)
	ell(
		_face,
		Vector3(0, -.036, -.202),
		Vector3(.051, .031, .022),
		Color("652d34"),
		Vector3(.21, 0, 0), 14, 9
	)
	for s: float in [-1., 1.]:
		_round_ear(s, .159, .069)
		ell(_face, Vector3(s * .053, -.067, -.162), Vector3(.063, .051, .051), CREAM, Vector3.ZERO, 12, 8)
		tube(
			_face,
			[
				Vector3(.041 * s, -.042, -.214),
				Vector3(.026 * s, -.052, -.219),
				Vector3(.004 * s, -.065, -.214)
			],
			[.001, .005, .003],
			INK
		)
		tube(
			_face,
			[
				Vector3(.113 * s, .017, -.096),
				Vector3(.088 * s, .008, -.137),
				Vector3(.071 * s, -.041, -.152)
			],
			[.023, .021, .003],
			INK
		)
		tube(
			_face,
			[
				Vector3(.103 * s, .049, -.103),
				Vector3(.082 * s, .054, -.142),
				Vector3(.043 * s, .031, -.156)
			],
			[.011, .014, .004],
			CREAM
		)
		sculpt_eye(
			_face, Vector3(.077 * s, .022, -.143), .0247, Vector3(.39 * s, .018, -.92),
			Color("96ba58"), Vector3(1.19, .93, .13), Vector2(.562, .701)
		)
		_face_spots(s)
		for i in 8:
			var p := Vector3(s * (.118 + i * .002), .034 + .063 * sin(i * 3.89), -.278 + i * .024)
			ell(
				_neck,
				p,
				Vector3(.011, .012 + .003 * sin(i), .012 + .004 * cos(3. * i)),
				SOFT_BLACK,
				Vector3.ZERO,
				6,
				4
			)
		for j in 5:
			var p := Vector3(s * .114, -.038 - .009 * j, -.092 + .015 * j)
			tri(
				_face,
				p,
				p + Vector3(0, .023, .031),
				p + Vector3(s * .018, -.041, .032),
				CREAM if j % 3 else OCHRE
			)
		_cat_muzzle(s, Vector3(0, -.036, -.202), .144, Vector3(s * .053, -.067, -.162), Vector3(.063, .051, .051))


# The bigger flank rosettes become close-set, solid flecks along the
# forehead, breaking into a pair of lines down the bridge of the nose.
func _face_spots(s: float):
	if not _draft.has(_face):
		return
	var radii := Vector3(.144, .129, .156)
	for row in 5:
		var rise := -.39 + .285 * row
		for j in (7 if row >= 3 else 4):
			var theta := .3 - .254 * j + .048 * sin(j * 7. + row * 2.623)
			var h := rise + .049 * sin(1.6 * j + row)
			var u := Vector3(s * cos(h) * cos(theta), sin(h), cos(h) * sin(theta))
			var p := Vector3(0, .006, -.021) + radii * u
			var axes := Vector2(.008 + .0028 * sin(1.37 * j + row), .011 + .003 * cos(2.83 * row + j))
			fleck(_face, p, u / radii, axes, SOFT_BLACK, s * (h * -.73 + sin(theta * 3.)))
	for i in 3:
		var p := Vector3(s * (.018 + .004 * i), .031 - .014 * i, -.175 - .007 * i)
		fleck(_face, p, Vector3(s * .24, .41, -.86), Vector2(.004, .007), AMBER, s * .236)


func _padded_feet():
	_leg = .225
	_foot = .047
	for i in 4:
		var fore := i < 2
		var s := 1. if i % 2 else -1.
		_chain(Vector3(.101 * s, .453, -.243 if fore else .366))
		var r := .097 if fore else .114
		tube(
			_upper[i],
			[Vector3.UP * .123, Vector3.UP * .043, Vector3.DOWN * .103, Vector3.DOWN * .231],
			[r * .612, r, r * .824, .049],
			OCHRE,
			11
		)
		tube(
			_lower[i],
			[Vector3.UP * .027, Vector3.DOWN * .054, Vector3.DOWN * .099],
			[.054, .053, .046],
			OCHRE,
			9
		)
		tube(
			_cannons[i],
			[Vector3.UP * .013, Vector3.DOWN * .122, Vector3.DOWN * .146],
			[.048, .035, .039],
			OCHRE,
			9
		)
		for j in 11:
			var a := .805 * sin(j * 2.396)
			var w := lerpf(r, .049, pow(j * .087, 1.26))
			var p := Vector3(s * w * cos(a), .025 - .021 * j, w * sin(a))
			ell(_upper[i], p, Vector3(.009, .014, .017), SOFT_BLACK, Vector3(0, -s * a, 0), 6, 3)
		for j in 5:
			var p := Vector3(s * .041, -.023 * j, .013 * cos(j * 2.43))
			ell(_cannons[i], p, Vector3(.006, .008, .009), SOFT_BLACK, Vector3.ZERO, 6, 3)
		ell(_hooves[i], Vector3(0, 0, -.018), Vector3(.053, .046, .064), OCHRE)
		for j in 4:
			var toe := Vector3((j - 1.5) * .024, -.024, -.067 + .009 * absf(j - 1.5))
			ell(
				_hooves[i],
				toe,
				Vector3(.017, .023, .031),
				CREAM if j == 0 else OCHRE,
				Vector3.ZERO,
				7,
				4
			)


func _spotted_tail():
	var parent := _body
	var step := Vector3.BACK * .124
	for i in LINKS:
		var link := part(parent, Vector3(0, .496, .49) if i == 0 else step)
		_plume.append(link)
		parent = link
		for j in 4:
			var r := .039 - .0013 * i
			var tint := OCHRE if i < 4 else CREAM
			if j == 1 or i > 3 and j == 2 or i == 6 and j > 1:
				tint = INK
			tube(
				link,
				[step * (.25 * j - .04), step * .25 * (j + 1)],
				[r, .007 if i == 6 and j == 3 else r],
				tint,
				9
			)
	_tail = _plume[0]


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_stride(time, phase, motion)
	var t := time * (.887 + .054 * traits.z)
	var idle := 1. - smoothstep(.01, .407, motion)
	var bite := appetite * idle * (1. - alert) * smoothstep(-.29, .62, sin(t * 1.82))
	var tear := sin(t * 9.8) * bite
	var beat := motion * sin(phase)
	var neck_turn := Vector3(
		-1.012 * bite + .077 * alert - .17 * motion + .091 * beat, .203 * idle * sin(1.26 * t), 0.
	)
	var face_turn := Vector3(
		.48 * bite + .067 * tear + .111 * motion, .218 * alert * sin(1.91 * t), .071 * tear
	)
	_jaw.rotation.x = -.17 * bite - .132 * tear
	for i in 2:
		var flick := pow(.5 + .5 * cos(t * 4.8 + 3.7 * i), 17.)
		_ear_turns[i] = Vector3(
			-.36 * motion + .084 * alert, (1. if i else -1.) * (.061 + .651 * flick), 0.
		)
	_follow(time, phase, motion, neck_turn, face_turn)
	for j in LINKS:
		var u := j / float(LINKS - 1)
		var lash := sin(t * (2.84 + 1.36 * alert) - 1.894 * u)
		var tilt := (
			.591 - .618 * motion - .213 * alert
			if j == 0
			else -.362 * u * u + .087 * sin(phase - 2. * u) * motion
		)
		_plume[j].rotation = Vector3(
			tilt, .154 * lash + .179 * sin(phase - u) * motion + .153 * u * u * lash, 0.
		)
