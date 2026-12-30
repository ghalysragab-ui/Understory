extends "res://fauna/primates.gd"
## Grauer’s gorilla. A broad brow, tall crown, short muzzle and conspicuously
## long forearms distinguish these eastern gorillas from the chimpanzees.
const COAL := Color("201f32")
const IRON := Color("434252")
const SLATE := Color("343447")
const HIGHLIGHT := Color("656371")
const SILVER := Color("aeafbd")
const NOSE := Color("151525")
var _mantle: MeshInstance3D


func stage_traits(id: String) -> Vector4:
	var seed := fposmod(traits.dot(Vector3(3.73, 1.29, 5.71)) + float(id.hash() % 127) * .237, TAU)
	return Vector4(Appearance.Coat.APE, .93, float(juvenile), seed)


func build(id: String) -> void:
	_kind = id
	_ape = true
	_distance = Habitats.STRIDE[Habitats.GORILLA]
	_body = part(self, Vector3.ZERO)
	_trunk()
	_gorilla_head()
	_hands(true)
	_knuckles()
	_bare_skin()
	_palm = .077
	_face.scale = Vector3(1. + .041 * traits.y, 1. + .04 * traits.z, 1. - .037 * traits.x)
	if juvenile:
		_face.scale *= Vector3(1.109, 1.075, 1.043)
	silverback(true)


func silverback(male: bool):
	# The mantle is a pigment layer. Females and young keep the dark
	# undercoat. Adjust the skull crest without rebuilding a shared mesh.
	if _mantle:
		_mantle.visible = male
		_crest.scale.y = 1. if male else .57


func _trunk():
	_barrel(
		COAL,
		[
			Vector4(-.351, .542, .858, .118),
			Vector4(-.277, .468, 1.031, .268),
			Vector4(-.155, .377, 1.063, .329),
			Vector4(-.019, .313, 1.008, .312),
			Vector4(.121, .277, .89, .272),
			Vector4(.272, .316, .799, .224),
			Vector4(.406, .407, .678, .207),
			Vector4(.479, .492, .603, .111),
			Vector4(.495, .528, .553, .043)
		]
	)
	_locks(_body, Vector3(0, -1., .61), .063, 285.)
	ell(
		_body, Vector3(0, .621, -.281), Vector3(.224, .209, .092),
		Color(SLATE, .18), Vector3(-.19, 0, 0), 16
	)
	for side: float in [-1., 1.]:
		ell(
			_body, Vector3(.135 * side, .728, -.29), Vector3(.147, .123, .104),
			Color(IRON, .19), Vector3(-.22, -.13 * side, .12 * side), 16
		)
		ell(_body, Vector3(.156 * side, .542, .322), Vector3(.132, .175, .126), COAL)
	if juvenile:
		return
	_mantle = part(_body, Vector3.ZERO)
	if not _draft.has(_body):
		return
	# Interpolated silver streaks flow over both shoulders. The arc and
	# spine tangents supply a continuous normal across the changing width.
	var mantle: Piece = _draft[_mantle]
	for side: float in [-1., 1.]:
		for i in 20:
			var a := i * .08
			var front := -.069 + .068 * a + .014 * sin(i * 3.31)
			var back := .404 - .116 * a + .027 * cos(i * 1.91)
			for j in 12:
				var z := lerpf(front, back, j / 11.)
				var along := _skin(z + .018, a, side) - _skin(z - .018, a, side)
				var across := _skin(z, a + .041, side) - _skin(z, a - .041, side)
				var n := along.cross(across).normalized() * side
				var tone := .17 * sin(i * 1.29 + j * .47) + .24 * a + .18
				mantle.vertex(_skin(z, a, side), n, SILVER.lerp(HIGHLIGHT, tone))
			if i:
				# Connect adjacent rows without closing the gap at the hips.
				for j in 11:
					var k := mantle.points.size() - 24 + j
					mantle.indices.append_array([k, k + 1, k + 12, k + 1, k + 13, k + 12])
	_locks(_mantle, Vector3(0, -1., .82), .079, 940.)


func _gorilla_head():
	_neck = part(_body, Vector3(0, .891, -.236))
	ell(
		_neck,
		Vector3(0, .032, -.009),
		Vector3(.275, .238, .261),
		SLATE,
		Vector3(-.23, 0, 0),
		16,
		10
	)
	_locks(_neck, Vector3(0, -1., .48), .076, 540.)
	_face = part(_neck, Vector3(0, .089, -.159))
	ell(_face, Vector3(0, .029, .011), Vector3(.193, .221, .203), COAL, Vector3(-.23, 0, 0), 17, 12)
	_locks(_face, Vector3(0, -1., .32), .06, 960.)
	if not juvenile:
		_crest = part(_face, Vector3.UP * .132)
		ell(
			_crest,
			Vector3(0, .031, .052),
			Vector3(.148, .139, .173),
			SLATE,
			Vector3(-.22, 0, 0),
			15
		)
		_locks(_crest, Vector3(0, -.62, 1.), .046, 850.)
		for i in range(-7, 8):
			var p := Vector3(.013 * i, .158 - .0017 * i * i, .018)
			tri(_crest, p, p + Vector3(.028, .004, .047), p + Vector3(.015, .022, .089), IRON)
	ell(_face, Vector3(0, .021, -.091), Vector3(.162, .154, .124), IRON, Vector3.ZERO, 17)
	# Broad, flat nose above the short muzzle, with an articulated lower lip.
	ell(_face, Vector3(0, -.075, -.154), Vector3(.123, .089, .077), SLATE, Vector3.ZERO, 15)
	ell(_face, Vector3(0, -.015, -.211), Vector3(.078, .044, .043), COAL)
	ell(_face, Vector3(0, .002, -.231), Vector3(.046, .009, .021), IRON)
	_jaw = part(_face, Vector3(0, -.081, -.095))
	ell(_jaw, Vector3(0, -.059, -.065), Vector3(.104, .067, .076), SLATE)
	ell(_jaw, Vector3(0, -.047, -.116), Vector3(.084, .027, .032), IRON, Vector3.ZERO, 13)
	tube(
		_face,
		[
			Vector3(-.096, -.124, -.19),
			Vector3(-.071, -.113, -.228),
			Vector3(0, -.109, -.244),
			Vector3(.071, -.113, -.228),
			Vector3(.096, -.124, -.19)
		],
		[.002, .005, .006, .005, .002],
		BLACK
	)
	for s: float in [-1., 1.]:
		_ape_folds(s, Vector3(0, -.015, -.226), .123, COAL, SLATE)
		ell(_face, Vector3(s * .039, -.024, -.236), Vector3(.032, .029, .021), COAL)
		ell(
			_face,
			Vector3(s * .039, -.028, -.253),
			Vector3(.019, .013, .006),
			BLACK,
			Vector3(0, 0, .49 * s)
		)
		tube(
			_face,
			[
				Vector3(s * .077, -.015, -.202),
				Vector3(s * .097, -.064, -.206),
				Vector3(s * .103, -.126, -.174)
			],
			[.004, .007, .002],
			NOSE
		)
		var brow := part(_face, Vector3(0, .084, -.196))
		_brows.append(brow)
		tube(
			brow,
			[
				Vector3(s * -.009, 0, 0),
				Vector3(s * .025, .007, -.008),
				Vector3(s * .061, .011, -.004),
				Vector3(s * .099, .009, .024),
				Vector3(s * .144, -.019, .093)
			],
			[.026, .036, .039, .036, .019],
			SLATE,
			13
		)
		tube(
			brow,
			[
				Vector3(0, .021, -.019),
				Vector3(s * .046, .031, -.036),
				Vector3(s * .083, .033, -.018),
				Vector3(s * .128, .019, .039)
			],
			[.002, .005, .005, .002],
			HIGHLIGHT
		)
		ell(_face, Vector3(.063 * s, .029, -.186), Vector3(.054, .031, .026), NOSE)
		_forward_eye(s, Vector3(s * .06, .025, -.208), .02 if not juvenile else .0224)
		# Deep-set eyes under a low upper lid.
		tube(
			_face,
			[
				Vector3(.034 * s, .03, -.214),
				Vector3(.055 * s, .046, -.22),
				Vector3(.074 * s, .045, -.218),
				Vector3(.105 * s, .02, -.191)
			],
			[.003, .006, .006, .003],
			SLATE
		)
		tube(
			_face,
			[
				Vector3(.035 * s, -.004, -.213),
				Vector3(.077 * s, -.004, -.193),
				Vector3(.109 * s, .01, -.165)
			],
			[.004, .008, .003],
			HIGHLIGHT
		)
		var ear := part(_face, Vector3(.165 * s, .026, .008))
		_ears.append(ear)
		ell(ear, Vector3(.018 * s, 0, -.006), Vector3(.034, .043, .047), IRON)
		ell(ear, Vector3(.03 * s, 0, -.018), Vector3(.027, .034, .033), COAL)
		for i in 17:
			var p := Vector3(s * (.127 - .0014 * i), .087 - .013 * i, -.122 + .013 * sin(2.71 * i))
			tri(
				_face,
				p,
				p + Vector3(.056 * s, -.012, .061),
				p + Vector3(.041 * s, -.096 - .014 * sin(1.68 * i), .058),
				SLATE if i % 3 else IRON
			)
		for i in 11:
			var p := Vector3(s * .008 * i, -.108 + i * .003, -.11)
			tri(
				_jaw,
				p,
				p + Vector3(s * .019, .018, .052),
				p + Vector3(.017 * s, -.061 - .015 * sin(4.32 * i), .046),
				COAL if i % 4 else SLATE
			)


func _knuckles():
	for i in 4:
		var s := 1. if i % 2 else -1.
		var arm := i < 2
		var top := _upper[i]
		# The IK step writes the hand basis, so bake the extra width locally.
		ell(_hooves[i], Vector3(0, -.013, -.022), Vector3(.077, .056, .074), SLATE)
		if not arm:
			continue
		ell(top, Vector3(.016 * s, -.112, .01), Vector3(.158, .218, .159), COAL)
		for j in 14:
			var p := Vector3(s * (.139 + .01 * sin(j)), -.018 * j, -.072)
			tri(
				top,
				p,
				p + Vector3(.029 * s, .027, .108),
				p + Vector3(.015 * s, -.121, .082),
				IRON if j % 3 else SLATE
			)
	for j in 3:
		# Fresh shoots held briefly while browsing.
		var offset := Vector3(-.025 + j * .026, .057, -.042)
		ell(
			_pick,
			offset,
			Vector3(.023, .073, .009),
			Color("82a849"),
			Vector3(.11, 0, .56 * (1 - j))
		)
