extends "res://fauna/carnivores.gd"
## The cane rat has a deep chest, rounded muzzle, coarse golden hairs and
## a thin ringed tail. Alexander's cusimanse travels low with its long nose
## extended, using each forefoot in turn to rake through disturbed litter.
const CEDAR := Color("855145")
const GRIZZLE := Color("a37e5b")
const DEEP := Color("492b30")
const CHEST := Color("c39773")
var _rat := false
var _reed: MeshInstance3D


func build(id: String) -> void:
	_kind = id
	_rat = id == "thryonomys_swinderianus"
	_body = part(self, Vector3.ZERO)
	if _rat:
		_barrel(
			GRIZZLE,
			[
				Vector4(-.144, .076, .153, .053),
				Vector4(-.101, .046, .184, .076),
				Vector4(-.043, .033, .191, .089),
				Vector4(.058, .039, .208, .094),
				Vector4(.129, .051, .199, .086),
				Vector4(.18, .076, .171, .058),
				Vector4(.209, .105, .144, .023)
			]
		)
		_cane_rat()
		_paws(.125, .051, -.09, .126, .014, .033)
		_proportions(.63, .79, .298)
	else:
		_barrel(
			DEEP,
			[
				Vector4(-.123, .075, .151, .041),
				Vector4(-.083, .053, .174, .068),
				Vector4(-.012, .043, .172, .074),
				Vector4(.052, .053, .183, .072),
				Vector4(.121, .056, .193, .074),
				Vector4(.161, .069, .17, .065),
				Vector4(.191, .098, .149, .031)
			]
		)
		_cusimanse()
		_paws(.119, .046, -.078, .123, .013, .028)
		_proportions(.823, .6, .19)
	_bristles()
	for i in 4:
		var side := 1. if i % 2 else -1.
		var x := .0041 if _rat else .005
		for j in 3:
			var toe := Vector3(x * side * (j - 1), -.007, -.014)
			var length := .017 if i < 2 else .012
			tube(
				_hooves[i],
				[
					toe,
					toe + Vector3(.002 * side, 0, -length * .52),
					toe + Vector3(.003 * side, -.005, -length)
				],
				[.003, .002, .0004],
				PEARL if not _rat else CHEST,
				5
			)


func _cane_rat():
	_neck = part(_body, Vector3(0, .124, -.101))
	tube(
		_neck,
		[Vector3.BACK * .019, Vector3.FORWARD * .038, Vector3.FORWARD * .077],
		[.063, .061, .051],
		GRIZZLE,
		11
	)
	_face = part(_neck, Vector3(0, .006, -.057))
	ell(_face, Vector3(0, -.009, -.012), Vector3(.06, .055, .064), GRIZZLE)
	ell(_face, Vector3(0, -.026, -.045), Vector3(.048, .032, .03), CHEST)
	ell(_face, Vector3(0, -.012, -.069), Vector3(.018, .012, .01), DEEP)
	_jaw = part(_face, Vector3(0, -.036, -.033))
	ell(_jaw, Vector3(0, -.009, -.012), Vector3(.029, .017, .028), Color("d8b690"))
	for s: float in [-1., 1.]:
		_eye(s, Vector3(s * .051, .004, -.043), .009)
		var ear := part(_face, Vector3(s * .046, .017, .006))
		_ears.append(ear)
		ell(
			ear,
			Vector3(s * .006, .01, 0),
			Vector3(.009, .019, .016),
			DEEP,
			Vector3(0, -.49 * s, -.23 * s)
		)
		ell(
			ear,
			Vector3(s * .012, .011, -.003),
			Vector3(.005, .013, .011),
			Color("bd7160"),
			Vector3(0, -.49 * s, -.23 * s)
		)
		tube(
			_face,
			[Vector3(s * .041, .019, -.044), Vector3(s * .049, .017, -.027)],
			[.003, .001],
			BONE
		)
		ell(_face, Vector3(s * .017, -.029, -.06), Vector3(.019, .016, .016), Color("d4a77b"))
		tube(
			_face,
			[Vector3(.004 * s, -.035, -.069), Vector3(.004 * s, -.047, -.07)],
			[.0038, .0033],
			Color("efa147")
		)
		for j in 8:
			var p := Vector3(.025 * s, -.023 - j * .001, -.067 + j * .0013)
			tri(
				_face,
				p,
				p + Vector3.UP * .0016,
				p + Vector3(.044 * s, .005 * (j - 4), .011 * sin(j * 2.54)),
				PEARL
			)
	_reed = part(_jaw, Vector3(0, -.001, -.036))
	tube(
		_reed,
		[
			Vector3(-.058, -.02, .019),
			Vector3.ZERO,
			Vector3(.054, .018, -.023),
			Vector3(.101, .016, -.035)
		],
		[.001, .002, .002, .0004],
		Color("c6ac52")
	)
	tri(
		_reed, Vector3.ZERO, Vector3(.057, .027, -.021), Vector3(.076, .029, -.027), Color("948d35")
	)
	_brush(Vector3(0, .125, .175), .197, .012, 0)


func _cusimanse():
	_skull(Vector3(0, .115, -.091), Vector3(0, .009, -.063), .059, .047, .089, CEDAR)
	ell(_face, Vector3(0, -.014, -.068), Vector3(.027, .021, .028), CEDAR, Vector3(-.18, 0., 0.))
	ell(_face, Vector3(0, -.019, -.093), Vector3(.015, .012, .009), INK)
	for s: float in [-1., 1.]:
		_round_ear(s, .046, .018)
		tube(
			_face,
			[
				Vector3(.044 * s, .014, -.011),
				Vector3(.035 * s, .016, -.032),
				Vector3(.027 * s, .002, -.046)
			],
			[.002, .004, .001],
			CHEST
		)
		for i in 6:
			var p := Vector3(s * .037, -.006 - .003 * i, -.029)
			tri(
				_face,
				p,
				p + Vector3.UP * .007,
				p + Vector3(.012 * s, -.012, .018 + .014 * cos(i)),
				Color("996045") if i % 3 else Color("613137")
			)
	_brush(Vector3(0, .139, .158), .199, .032, 0)


func _bristles():
	if not _draft.has(_body):
		return
	for s: float in [-1., 1.]:
		for j in 12:
			for i in 17:
				var z := -.103 + .016 * i + .005 * cos(2. * i + j)
				var a := .114 + .181 * j + .079 * sin(i * .91 + j * 3.8)
				var n := Vector3(s * sin(a), cos(a), 0.)
				var p := _skin(z, a, s) - .002 * n
				var q := _skin(z + .021, a + .102, s) + n * (.001 if _rat else .007)
				var color: Color
				if _rat:
					color = [CHEST, Color("674948"), Color("dfb472"), UMBER][(j * 19 + i * 13) % 4]
				else:
					color = [CEDAR, Color("6c443e"), Color("976651"), UMBER][(j * 11 + i * 17) % 4]
				tri(_body, p, _skin(z, a + .045, s), q, color)
				if not _rat:
					tri(_body, q, p, _skin(z + .008, a - .014, s), color.lerp(DEEP, .41))


func _brush_radius(u: float) -> float:
	return lerpf(1., .095, u) if _rat else .24 + .79 * sin(PI * (.251 + u * .746))


func _place(i: int, hip: Vector3, goal: Vector3, fold: float, flex: float):
	if i < 2 and not _rat:
		var a := _paw + i * PI
		goal.z += .048 * cos(a) * _feed
		goal.y += .031 * maxf(0., sin(a)) * _feed
	super._place(i, hip, goal, fold, flex * .61)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	var t := time * (1. + .071 * traits.z)
	var calm := (1. - alert) * (1. - smoothstep(0., .39, motion))
	_feed = appetite * calm * smoothstep(-.35, .46, sin(t * 2.31))
	_paw = t * 8.34
	_stride(time, phase, motion)
	var nibble := sin(t * 16.86) * _feed
	var rut := sin(_paw) * _feed
	var neck_turn := Vector3(.22 * alert - .11 * motion, .21 * sin(2.051 * t) * calm, 0.)
	var face_turn := Vector3(.031 * nibble, .26 * sin(t * 3.7) * alert, 0.)
	_jaw.rotation.x = -.108 * (_feed + nibble)
	if _rat:
		var bite := _feed * smoothstep(-.07, .92, cos(4.62 * t))
		neck_turn.x -= .35 * _feed + .112 * bite
		face_turn.x += .14 * _feed - .075 * bite
		_reed.visible = _feed > .74
		_reed.rotation.z = .22 * nibble
		_reed.scale.x = 1. - .562 * bite
	else:
		neck_turn.x -= .281 * _feed
		neck_turn.y += .242 * rut
		face_turn.z = .12 * rut
	for i in 2:
		var twitch := pow(.5 + .5 * cos(t * 7.94 + PI * i), 9.)
		_ear_turns[i] = Vector3(-.27 * motion, (1. if i else -1.) * (.087 + .397 * twitch), 0.)
	_follow(time, phase, motion, neck_turn, face_turn)
	for i in LINKS:
		var u := i / float(LINKS - 1)
		var arc := (.41 if _rat else .32) * (1. - motion) - .48 * alert
		var curl := -.138 * u + .057 * sin(phase - u * 2.12) * motion
		_plume[i].rotation = Vector3(
			arc if i == 0 else curl,
			.087 * cos(3.42 * t - u * 2.67) + .142 * motion * sin(phase - u),
			0.
		)
