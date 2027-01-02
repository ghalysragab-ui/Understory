extends "res://fauna/herbivores.gd"
## Cephalophus nigrifrons stands on long split toes, with a sharply marked
## black crown. C. dorsalis is barrel-shaped with a broad dorsal mantle.
const RUST := Color("b64323")
const AUBURN := Color("883129")
const COCOA := Color("402032")
const NIGHT := Color("211629")
var _bay := false
var _horns: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_kind = id
	_bay = id == "cephalophus_dorsalis"
	_body = part(self, Vector3.ZERO)
	if _bay:
		_barrel(
			AUBURN,
			[
				Vector4(-.257, .286, .401, .057),
				Vector4(-.192, .192, .468, .117),
				Vector4(-.093, .178, .479, .133),
				Vector4(.032, .181, .508, .147),
				Vector4(.126, .196, .536, .142),
				Vector4(.215, .186, .513, .128),
				Vector4(.284, .211, .463, .098),
				Vector4(.33, .312, .398, .044)
			]
		)
		_head(
			Vector3(0, .336, -.171),
			Vector3(0, .083, -.151),
			.11,
			Vector3(0, -.089, -.161),
			.084,
			Color("75312c")
		)
		_limbs(.302, .092, -.161, .212, .025, .052)
		_mantle()
	else:
		_barrel(
			RUST,
			[
				Vector4(-.273, .313, .413, .049),
				Vector4(-.214, .245, .478, .108),
				Vector4(-.115, .221, .496, .128),
				Vector4(-.017, .226, .494, .134),
				Vector4(.116, .245, .531, .136),
				Vector4(.222, .234, .524, .119),
				Vector4(.315, .254, .475, .083),
				Vector4(.355, .337, .403, .026)
			]
		)
		_head(
			Vector3(0, .382, -.183),
			Vector3(0, .111, -.185),
			.091,
			Vector3(0, -.129, -.182),
			.083,
			Color("b43f22")
		)
		_limbs(.347, .083, -.175, .229, .023, .043)
		for i in 4:
			for s: float in [-1., 1.]:
				tube(
					_hooves[i],
					[
						Vector3(.009 * s, -.007, 0),
						Vector3(.012 * s, -.01, -.032),
						Vector3(.017 * s, -.018, -.062)
					],
					[.012, .011, .003],
					BLACK
				)
			tube(
				_cannons[i],
				[Vector3.DOWN * .006, Vector3.DOWN * _leg * (1. - SHIN)],
				[.016, .014],
				NIGHT,
				8
			)
	var r := .084
	for s: float in [-1., 1.]:
		_leaf_ear(s, r, Vector3(.078, .091, .038) if _bay else Vector3(.094, .102, .026), .041)
		_brow(s)
		_horn(s)
		# The warm eye ring and pale throat remain visible in deep shade.
		tube(
			_face,
			[
				Vector3(.079 * s, .004, -.013),
				Vector3(.076 * s, .015, -.047),
				Vector3(.062 * s, .009, -.079),
				Vector3(.043 * s, -.026, -.109)
			],
			[.006, .008, .005, .001],
			Color("e48649")
		)
		var drop := .071 if _bay else .109
		tube(
			_neck,
			[
				Vector3(s * .061, -.058, -.052),
				Vector3(s * .057, drop - .064, -.139),
				Vector3(s * .014, drop - .073, -.176)
			],
			[.016, .016, .024],
			Color("c8825c") if _bay else Color("ffd394")
		)
	_tail = part(_body, Vector3(0, .405, .285) if _bay else Vector3(0, .42, .311))
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, -.027, .054), Vector3(0, -.094, .071), Vector3(0, -.143, .066)],
		[.017, .022, .021, .004],
		NIGHT
	)
	tube(
		_tail,
		[Vector3(0, -.018, .016), Vector3(0, -.052, .038), Vector3(0, -.137, .057)],
		[.011, .02, .006],
		BONE
	)
	_proportions(.88 if _bay else 1.085, .81 if _bay else .95, .231 if _bay else .26)
	for horn in _horns:
		horn.rotation.x = .087 * traits.x
		horn.scale.y = 1. + .127 * traits.y
		if juvenile:
			horn.scale *= Vector3(.61, .19, .27)


func _mantle():
	if _draft.is_empty():
		return
	for s: float in [-1., 1.]:
		for j in 17:
			var z := -.202 + j * .029
			var a := .529 + .183 * cos(z * 8.) + .043 * sin(j * 3.96)
			for i in 5:
				var t := i * .2
				_stripe(
					s,
					Vector2(z, a * t),
					Vector2(z + .03, a * t),
					Vector2(z, (t + .239) * a),
					Vector2(z + .03, (t + .239) * a),
					NIGHT if i < 4 else COCOA
				)
			var p := _skin(z, a, s)
			tri(_body, p, _skin(z + .022, a, s), _skin(z + .035, a + .141, s), COCOA)
		var p := Vector3(s * .031, .094, -.01)
		tube(
			_neck,
			[p, Vector3(s * .025, .13, -.098), Vector3(s * .023, .153, -.139)],
			[.026, .021, .016],
			NIGHT
		)


func _brow(s: float):
	var mask := COCOA if _bay else INK
	var stripe := .024 if _bay else .033
	tube(
		_face,
		[
			Vector3(s * .017, .067, .012),
			Vector3(s * .018, .063, -.052),
			Vector3(s * .016, .034, -.089),
			Vector3(s * .009, -.026, -.133),
			Vector3(s * .004, -.069, -.152)
		],
		[stripe, stripe, stripe * .76, stripe * .59, .004],
		mask
	)
	for j in 9:
		var a := Vector3(.004 * s * j, .068, -.038)
		var tip := a + Vector3(.003 * s, .047 - .002 * j + .012 * sin(j * 3.), .049)
		tri(_face, a, a + Vector3(.012 * s, 0., .02), tip, NIGHT if j % 3 else Color("53242b"))


func _horn(s: float):
	var horn := part(_face, Vector3(s * .033, .062, .002))
	_horns.append(horn)
	var end := Vector3(s * .027, .079, .074) if _bay else Vector3(s * .021, .091, .065)
	tube(
		horn,
		[Vector3.ZERO, .42 * end + Vector3.UP * .011, .79 * end + Vector3.UP * .008, end],
		[.018, .013, .009, .001],
		NIGHT,
		9
	)
	for i in 4:
		var p := end * (.102 * i) + Vector3.UP * .0024 * i
		tube(horn, [p, p + end * .045], [.019 - .0013 * i, .018 - .0013 * i], Color("674039"))


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_stride(time, phase, motion)
	var calm := (1. - alert) * (1. - smoothstep(.02, .44, motion)) * (1. - _tuck) * (1. - _load)
	var t := time * (1. + .071 * traits.z)
	var dip := calm * appetite * smoothstep(-.32, .52, sin(t * (1.39 if _bay else 1.73)))
	var snip := sin(t * 9.63) * dip
	var turn := .36 * calm * sin(1.67 * t)
	var flash := pow(.5 + .5 * cos(t * 4.), 15.)
	var beat := sin(phase) * motion
	var neck_turn := Vector3(
		.217 * alert - .116 * motion + .092 * beat, turn * (.58 if _bay else .713), 0.
	)
	var face_turn := Vector3(.026 * snip, .19 * alert * sin(t * 2.39), 0.)
	_jaw.rotation.x = -.089 * (snip + dip)
	var tail_turn := Vector3(
		-.748 * flash - .82 * alert - .226 * motion, .281 * sin(3.7 * t), .135 * beat
	)
	if _bay:
		neck_turn.x -= 1.194 * dip
		face_turn.x += .524 * dip
		face_turn.y += .17 * dip * sin(4.7 * t)
	else:
		neck_turn.x -= 1.163 * dip
		face_turn.x += .682 * dip
		neck_turn.y += .19 * dip * sin(4.1 * t)
	for i in 2:
		var swivel := pow(.5 + .5 * sin(3.48 * t + 3.016 * i), 8.)
		_ear_turns[i] = Vector3(
			.241 * alert - .371 * motion,
			(1. if i else -1.) * (.39 + .612 * swivel + .08 * snip),
			0.
		)
	_follow(time, phase, motion, neck_turn, face_turn, tail_turn)
