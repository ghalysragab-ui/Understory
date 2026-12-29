extends "res://fauna/herbivores.gd"
## Two small forest ungulates, a reed-bed antelope and the giant forest hog.
## Measurements in metres. All pieces use the same four planted leg chains.
const BLUE := "philantomba_monticola"
const WATER := "hyemoschus_aquaticus"
const REED := "tragelaphus_spekii"
const BOAR := "hylochoerus_meinertzhageni"
const SLATE := Color("525068")
const FAWN := Color("a74b27")
const HIDE := Color("683038")
const SOOT := Color("2d2131")
const SNOUT := Color("92504c")
var _horns: Array[MeshInstance3D] = []


func build(id: String) -> void:
	_kind = id
	_body = part(self, Vector3.ZERO)
	match id:
		BLUE:
			_blue()
			_proportions(1.07, 1.)
		WATER:
			_chevrotain()
			_proportions(0.98, 0.9)
		REED:
			_sitatunga()
			_proportions(0.95, 0.72, 0.21)
		BOAR:
			_giant_hog()
			_proportions(0.62, 0.23)
	for horn in _horns:
		horn.scale.y = 1. + 0.13 * traits.y
		horn.rotation.x = 0.069 * traits.x
		if juvenile:
			horn.scale *= Vector3(.38, .173, .239)


func _blue():
	_barrel(
		SLATE,
		[
			Vector4(-.197, .208, .286, .026),
			Vector4(-.143, .161, .34, .079),
			Vector4(-.067, .153, .339, .089),
			Vector4(.014, .157, .35, .096),
			Vector4(.123, .172, .378, .103),
			Vector4(.169, .169, .376, .099),
			Vector4(.232, .192, .344, .075),
			Vector4(.265, .247, .298, .029)
		]
	)
	_head(
		Vector3(0, .267, -.133),
		Vector3(0, .083, -.135),
		.068,
		Vector3(0, -.094, -.133),
		.062,
		Color("514555")
	)
	# Slate flanks, silver chin, dark forehead, copper eyebrow and tiny horns.
	tube(
		_neck,
		[Vector3(0, -.043, -.036), Vector3(0, .006, -.107), Vector3(0, .055, -.145)],
		[.038, .032, .021],
		Color("cf9a7b")
	)
	for side: float in [-1., 1.]:
		_leaf_ear(side, .061, Vector3(.062, .082, .017), .032)
		tube(
			_face,
			[
				Vector3(.05 * side, .018, -.016),
				Vector3(.056 * side, .013, -.048),
				Vector3(.041 * side, -.005, -.084),
				Vector3(.026 * side, -.039, -.113)
			],
			[.009, .009, .006, .001],
			Color("ffb46a")
		)
		var horn := part(_face, Vector3(.022 * side, .043, -.018))
		_horns.append(horn)
		tube(
			horn,
			[Vector3.ZERO, Vector3(.006 * side, .04, .021), Vector3(.009 * side, .059, .051)],
			[.012, .008, .001],
			INK
		)
		for i in 5:
			var tuft := Vector3(.004 * i * side, .044, -.057)
			tri(
				_face,
				tuft,
				tuft + Vector3.RIGHT * .009,
				tuft + Vector3(.001, .033 - i * .001, .049),
				INK
			)
		var streak := _skin(.131, 1.6, side)
		tri(_body, streak, _skin(.229, 1.56, side), _skin(.203, 1.82, side), Color("776577"))
	_tail = part(_body, Vector3(0, .307, .232))
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, -.032, .042), Vector3(0, -.076, .06), Vector3(0, -.097, .06)],
		[.014, .018, .012, .001],
		INK
	)
	tube(
		_tail,
		[Vector3(0, -.018, .01), Vector3(0, -.052, .033), Vector3(0, -.101, .051)],
		[.012, .018, .002],
		BONE
	)
	_limbs(.227, .061, -.123, .146, .016, .032)
	for i in 4:
		var l := _leg * (1. - SHIN)
		tube(
			_cannons[i],
			[Vector3.DOWN * l * .46, Vector3.DOWN * l * .91],
			[.012, .013],
			Color("b76643"),
			8
		)


func _chevrotain():
	_barrel(
		FAWN,
		[
			Vector4(-.202, .206, .292, .043),
			Vector4(-.158, .153, .336, .086),
			Vector4(-.09, .143, .344, .103),
			Vector4(.02, .137, .368, .116),
			Vector4(.125, .152, .393, .119),
			Vector4(.195, .146, .389, .111),
			Vector4(.247, .175, .36, .092),
			Vector4(.282, .211, .312, .056),
			Vector4(.297, .241, .273, .022)
		]
	)
	_head(
		Vector3(0, .251, -.149),
		Vector3(0, .051, -.12),
		.083,
		Vector3(0, -.071, -.156),
		.066,
		Color("873b28")
	)
	# The horizontal white bands split into rows of pale droplets on the rump.
	for side: float in [-1., 1.]:
		for j in 3:
			var a := 1.61 + .24 * j
			for i in 13:
				var z := -.149 + i * .025
				var w := .055 + .012 * cos(float(i) * 2.)
				var b := a + .04 * sin(float(i) * .6) - .13 * i / 13.
				_stripe(
					side,
					Vector2(z, b - w),
					Vector2(z, b + w),
					Vector2(z + .026, b - w - .012),
					Vector2(z + .026, b + w - .012),
					BONE
				)
		for j in 5:
			for i in 9:
				var z := -.133 + .046 * i + .012 * sin(float(j) * 3.7 + i)
				var a := .48 + j * .285 + .044 * sin(float(i) * 3.4 + side)
				if z < .174 and a > 1.47:
					continue
				var mark := _skin(z, a, side) - Vector3(sin(a) * side, cos(a), 0.) * .005
				ell(
					_body,
					mark,
					Vector3(.004, .008, .013),
					BONE,
					Vector3(0, 0, -side * (PI * .5 - a)),
					6,
					4
				)
		_leaf_ear(side, .061, Vector3(.057, .059, .052), .033)
		# Pale jaw, short canine and throat stripe.
		tube(
			_face,
			[
				Vector3(.058 * side, -.022, -.052),
				Vector3(.044 * side, -.055, -.113),
				Vector3(.025 * side, -.075, -.145)
			],
			[.008, .009, .002],
			BONE
		)
		tube(
			_face,
			[
				Vector3(.032 * side, -.064, -.128),
				Vector3(.032 * side, -.086, -.123),
				Vector3(.031 * side, -.105, -.11)
			],
			[.006, .004, .001],
			BONE
		)
		tube(
			_neck,
			[
				Vector3(.069 * side, .002, -.036),
				Vector3(.049 * side, -.038, -.059),
				Vector3(0, -.077, -.055)
			],
			[.012, .011, .008],
			BONE
		)
	_tail = part(_body, Vector3(0, .311, .251))
	tube(
		_tail,
		[Vector3.ZERO, Vector3(0, -.034, .05), Vector3(0, -.082, .066)],
		[.014, .019, .004],
		FAWN
	)
	tube(_tail, [Vector3(0, -.031, .032), Vector3(0, -.086, .061)], [.014, .006], BONE)
	_limbs(.216, .077, -.137, .182, .016, .037)


func _sitatunga():
	_barrel(
		HIDE,
		[
			Vector4(-.435, .57, .811, .078),
			Vector4(-.357, .452, .932, .185),
			Vector4(-.235, .439, .974, .207),
			Vector4(-.085, .452, .956, .235),
			Vector4(.05, .457, .949, .244),
			Vector4(.237, .504, .97, .232),
			Vector4(.36, .46, .988, .22),
			Vector4(.47, .538, .92, .179),
			Vector4(.54, .656, .789, .046)
		]
	)
	_head(
		Vector3(0, .72, -.302), Vector3(0, .291, -.368), .184, Vector3(0, -.137, -.264), .111, HIDE
	)
	for side: float in [-1., 1.]:
		# Faint broken bars over a long, shaggy coat.
		for i in 7:
			var z := -.26 + i * .104
			for j in 9:
				var t := j * .19
				var v := z + .033 * sin(t + i * .46)
				var w := .01 * (1. - j / 10.)
				_stripe(
					side,
					Vector2(v - w, t),
					Vector2(v + w, t),
					Vector2(v - w * .87, t + .21),
					Vector2(v + w * .87, t + .21),
					Color("c07b60")
				)
			for j in 4:
				var pt := _skin(z + .013 * j, 1.43 + sin(float(i) * 1.7) * .26 + 0.15 * j, side)
				tri(
					_body,
					pt,
					pt + Vector3.BACK * .021,
					pt + Vector3(side * .006, -.056, .012),
					Color("81403a")
				)
		for i in 26:
			var v := _skin(-.34 + i * .03, 2.54 + sin(float(i) * 1.4) * .18, side)
			tri(
				_body,
				v,
				v + Vector3.BACK * .052,
				v + Vector3(.012 * side, -.11 + .025 * sin(i), .036),
				Color("743534") if i % 3 else Color("522332")
			)
		_leaf_ear(side, .10, Vector3(.154, .117, .022), .069)
		var horn := part(_face, Vector3(.054 * side, .061, 0))
		_horns.append(horn)
		var path: Array = []
		var thickness: Array = []
		for i in 20:
			var t := i / 19.
			var angle := t * TAU * .94
			path.append(
				Vector3(
					side * (.12 * t + .049 * (1. - cos(angle))),
					.52 * t - .054 * sin(angle),
					.27 * t + .058 * sin(angle)
				)
			)
			thickness.append(.047 * pow(1. - t, .74) + .001)
		tube(horn, path, thickness, Color("483441"), 10)
		for i in range(1, 14, 2):
			tube(
				horn,
				[path[i], path[i].lerp(path[i + 1], .46)],
				[thickness[i] + .003, thickness[i]],
				Color("90675a"),
				9
			)
		tube(
			_face,
			[
				Vector3(.098 * side, .022, -.066),
				Vector3(.055 * side, .034, -.139),
				Vector3(0, .029, -.175)
			],
			[.013, .016, .014],
			BONE
		)
		ell(
			_face,
			Vector3(.102 * side, -.042, -.055),
			Vector3(.017, .017, .028),
			BONE,
			Vector3(-.6, 0, 0),
			8,
			5
		)
		tube(
			_neck,
			[
				Vector3(.119 * side, .118, -.235),
				Vector3(.091 * side, .114, -.304),
				Vector3(0, .15, -.377)
			],
			[.029, .032, .021],
			BONE
		)
	_switch(Vector3(0, .819, .479), .253, .033, HIDE)
	_limbs(.693, .14, -.267, .337, .043, .074)
	for i in 4:
		var length := _leg * (1. - SHIN)
		tube(
			_cannons[i],
			[Vector3.DOWN * length * .72, Vector3.DOWN * length * .98],
			[.034, .037],
			BONE
		)
		for side: float in [-1., 1.]:
			# Long splaying toes spread the load on wet ground.
			tube(
				_hooves[i],
				[
					Vector3(.016 * side, -.017, -.021),
					Vector3(.034 * side, -.025, -.068),
					Vector3(.042 * side, -.027, -.101)
				],
				[.022, .016, .006],
				INK
			)


func _giant_hog():
	_barrel(
		Color("734033") if juvenile else SOOT,
		[
			Vector4(-.636, .47, .874, .154),
			Vector4(-.515, .352, .985, .297),
			Vector4(-.335, .303, 1.023, .347),
			Vector4(-.141, .263, 1.014, .36),
			Vector4(.11, .259, .962, .362),
			Vector4(.36, .279, .951, .349),
			Vector4(.57, .335, .936, .309),
			Vector4(.72, .412, .832, .223),
			Vector4(.806, .516, .686, .082)
		]
	)
	_crest = part(_body, Vector3(0, .987, -.44))
	for i in 42:
		var z := -.476 + .027 * i
		for j in 5:
			var x := (j - 2) * .031
			var root := _skin(z, .025, 1.) - _crest.position + Vector3(x, -.047 - absf(x) * .21, 0)
			var tip := root + Vector3(x * .41, .157 + .024 * sin(i * 4.2 - j) - absf(x) * .58, .087)
			if juvenile:
				tip = root.lerp(tip, .545)
			tri(
				_crest,
				root - Vector3.RIGHT * .04,
				root + Vector3.RIGHT * .04,
				tip,
				Color("564050") if i % 4 == 0 else INK
			)
	_neck = part(_body, Vector3(0, .702, -.439))
	ell(_neck, Vector3(0, -.031, -.12), Vector3(.315, .298, .329), Color("3a2633"))
	_face = part(_neck, Vector3(0, -.02, -.304))
	tube(
		_face,
		[
			Vector3.BACK * .103,
			Vector3.ZERO,
			Vector3(0, -.02, -.107),
			Vector3(0, -.077, -.26),
			Vector3(0, -.199, -.41)
		],
		[.147, .235, .24, .178, .122],
		Color("442f38"),
		14
	)
	ell(_face, Vector3(0, -.19, -.42), Vector3(.153, .106, .059), SNOUT, Vector3(-.16, 0, 0))
	_jaw = part(_face, Vector3(0, -.147, -.102))
	ell(
		_jaw,
		Vector3(0, -.055, -.137),
		Vector3(.145, .101, .171),
		Color("5a3038"),
		Vector3(-.37, 0, 0)
	)
	for side: float in [-1., 1.]:
		_leaf_ear(side, .219, Vector3(.191, .166, .024), .104)
		ell(
			_face,
			Vector3(.076 * side, -.184, -.473),
			Vector3(.029, .036, .011),
			BLACK,
			Vector3(-.18, 0, .34 * side),
			8,
			5
		)
		ell(_face, Vector3(.205 * side, -.069, -.148), Vector3(.112, .101, .124), Color("322335"))
		ell(
			_face,
			Vector3(.191 * side, .051, -.132),
			Vector3(.056, .057, .131),
			Color("6b4343"),
			Vector3(-.15, .12 * side, 0)
		)
		_eye(side, Vector3(.233 * side, .036, -.169), .022)
		if juvenile:
			tube(
				_face,
				[
					Vector3(.109 * side, -.214, -.317),
					Vector3(.152 * side, -.202, -.342),
					Vector3(.165 * side, -.181, -.341)
				],
				[.028, .019, .002],
				BONE,
				8
			)
		else:
			tube(
				_face,
				[
					Vector3(.109 * side, -.214, -.317),
					Vector3(.188 * side, -.21, -.356),
					Vector3(.242 * side, -.159, -.347),
					Vector3(.269 * side, -.089, -.311)
				],
				[.048, .041, .029, .002],
				BONE,
				9
			)
		for i in 22:
			var root := Vector3(.223 * side, -.08 - .113 * sin(float(i) * .13), -.109 + i * .009)
			tri(
				_face,
				root - Vector3.BACK * .019,
				root + Vector3.BACK * .026,
				root + Vector3(side * .087, -.14 + .036 * cos(i * 3.7), .11),
				Color("8b6651") if i % 3 else Color("614648")
			)
		for i in 27:
			var root := _skin(-.445 + i * .042, 1.69 + .28 * sin(i * 1.13), side)
			tri(
				_body,
				root,
				root + Vector3.BACK * .048,
				root + Vector3(.007 * side, -.072, .076),
				Color("594051") if i % 4 else INK
			)
	_switch(Vector3(0, .746, .714), .361, .049, SOOT)
	_limbs(.576, .226, -.376, .466, .059, .143)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	_stride(time, phase, motion)
	var calm := (1. - alert) * (1. - smoothstep(0., .39, motion)) * (1. - _tuck) * (1. - _load)
	var beat := motion * sin(phase)
	var feed := appetite * calm * smoothstep(-.18, .73, sin(time * 1.76 + traits.y))
	var chew := sin(time * 8.2) * feed
	var flash := pow(maxf(0., cos(time * 4.1 + traits.x)), 11.)
	var tail_turn := Vector3.ZERO
	tail_turn.x = -.18 * alert - .23 * motion
	tail_turn.z = .28 * sin(time * 3.5)
	_jaw.rotation.x = -.057 * (feed + chew)
	_jaw.rotation.y = .046 * chew
	var neck_turn := Vector3.ZERO
	neck_turn.y = .154 * calm * sin(time * 1.37) + .036 * beat
	var face_turn := Vector3.ZERO
	face_turn.y = .15 * alert * sin(time * 2.23)
	for j in 2:
		var side := 1. if j else -1.
		var flick := pow(maxf(0., sin(4.4 * time + 3.7 * j)), 13.)
		_ear_turns[j] = Vector3(
			.26 * alert - .32 * motion, side * (.23 + .19 * alert + .58 * flick), 0
		)
	match _kind:
		BLUE:
			neck_turn.x = -1.09 * feed + .19 * alert - .21 * motion + .11 * beat
			face_turn.x = .63 * feed + .051 * chew - .07 * alert
			tail_turn.x -= .55 * flash + 1.37 * alert
		WATER:
			neck_turn.x = -.94 * feed + .11 * alert - .15 * motion + .084 * beat
			face_turn.x = .52 * feed + .049 * chew
			tail_turn.z += .26 * flash
		REED:
			neck_turn.x = -1.39 * feed + .163 * alert - .11 * motion + .073 * beat
			face_turn.x = .83 * feed + .042 * chew + .23 * motion
			face_turn.z = .15 * feed * sin(time * 2.08)
		BOAR:
			neck_turn.x = -.52 * feed + .19 * alert + .054 * beat
			neck_turn.y += .22 * feed * sin(time * 3.73)
			face_turn.x = -.06 * feed + .07 * chew + .053 * beat
			_crest.rotation.x = -.027 * alert + .014 * beat
	_follow(time, phase, motion, neck_turn, face_turn, tail_turn)
