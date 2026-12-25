extends "res://fauna/herbivores.gd"
## African forest primates. An ape's knuckles, a monkey's palms and both
## sets of hind feet have different footprints, joint lengths and swing arcs.
const FUR := Color("242033")
const EBONY := Color("1c1929")
const LEATHER := Color("533b40")
const UMBER := Color("80564c")
const BIB := Color("f4e8c8")
const AGOUTI := Color("855037")
const DEEP_FOLD := Color("422e36")
const CHEEK := Color("575265")
var _ape := false
var _brush: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _pick: MeshInstance3D
var _bones: Array[Vector2] = []
var _palm := .02
var _grasp := 0.
var _groom := 0.
var _jump := 0.
var _crouch := 0.


func build(id: String) -> void:
	_kind = id
	_ape = id == "pan_troglodytes"
	_distance = Habitats.STRIDE[Habitats.IDS.find(_kind)]
	_body = part(self, Vector3.ZERO)
	if _ape:
		_chimp()
	else:
		_lhoest()
	_hands()
	for pin in _ears:
		pin.scale *= 1. + traits.x * .117
	_face.scale = Vector3(1. + .046 * traits.y, 1. + .039 * traits.z, 1. - .035 * traits.x)
	if juvenile:
		_face.scale *= Vector3(1.113, 1.097, 1.051)
	_palm = .049 if _ape else .017


func _chimp():
	var skin := Color("ab6f5f") if juvenile else LEATHER
	var cheek := Color("d69978") if juvenile else UMBER
	_barrel(
		FUR,
		[
			Vector4(-.224, .564, .756, .107),
			Vector4(-.17, .478, .832, .167),
			Vector4(-.097, .392, .805, .194),
			Vector4(.028, .307, .723, .195),
			Vector4(.126, .274, .661, .173),
			Vector4(.221, .282, .591, .154),
			Vector4(.285, .333, .514, .116),
			Vector4(.322, .388, .482, .045)
		]
	)
	_shag()
	_neck = part(_body, Vector3(0, .702, -.151))
	tube(
		_neck,
		[Vector3.BACK * .046, Vector3(0, .018, -.062), Vector3(0, .063, -.14)],
		[.151, .148, .11],
		FUR,
		13
	)
	_face = part(_neck, Vector3(0, .077, -.122))
	ell(_face, Vector3(0, .024, .011), Vector3(.137, .155, .142), EBONY, Vector3.ZERO, 14, 10)
	ell(_face, Vector3(0, .018, -.046), Vector3(.119, .128, .111), skin, Vector3.ZERO, 14, 10)
	ell(_face, Vector3(0, -.032, -.076), Vector3(.098, .081, .069), cheek)
	tube(
		_face,
		[Vector3(0, -.019, -.07), Vector3(0, -.056, -.122), Vector3(0, -.073, -.154)],
		[.09, .076, .061],
		Color("735051"),
		12
	)
	ell(_face, Vector3(0, -.09, -.166), Vector3(.069, .019, .027), skin)
	_jaw = part(_face, Vector3(0, -.081, -.055))
	ell(_jaw, Vector3(0, -.032, -.061), Vector3(.074, .041, .065), cheek)
	ell(_jaw, Vector3(0, -.024, -.103), Vector3(.064, .015, .029), skin)
	for s: float in [-1., 1.]:
		ell(
			_face,
			Vector3(.05 * s, .035, -.134),
			Vector3(.046, .039, .032),
			Color("3f2a37"),
			Vector3(.0, 0, .07 * s)
		)
		var ridge := part(_face, Vector3(.005 * s, .076, -.142))
		_brows.append(ridge)
		tube(
			ridge,
			[
				Vector3.ZERO,
				Vector3(.044 * s, .009, -.007),
				Vector3(.079 * s, .001, .009),
				Vector3(.103 * s, -.015, .036)
			],
			[.017, .021, .017, .005],
			Color("694747"),
			9
		)
		_forward_eye(s, Vector3(.047 * s, .032, -.158), .019)
		ell(_face, Vector3(.024 * s, -.017, -.162), Vector3(.03, .022, .026), skin)
		ell(
			_face,
			Vector3(.022 * s, -.021, -.182),
			Vector3(.012, .007, .006),
			BLACK,
			Vector3(0, 0, .276 * s)
		)
		tube(
			_face,
			[
				Vector3(.102 * s, -.007, -.082),
				Vector3(.095 * s, -.039, -.104),
				Vector3(.069 * s, -.068, -.152)
			],
			[.004, .006, .002],
			DEEP_FOLD
		)
		var ear := part(_face, Vector3(.117 * s, .005, -.003))
		_ears.append(ear)
		ell(
			ear,
			Vector3(.014 * s, .009, 0),
			Vector3(.036, .059, .046),
			cheek,
			Vector3(0, .27 * s, .07 * s)
		)
		ell(ear, Vector3(.026 * s, .012, -.016), Vector3(.026, .044, .034), skin)
		ell(ear, Vector3(.029 * s, .012, -.024), Vector3(.024, .032, .028), EBONY)
		tube(
			ear,
			[
				Vector3(.041 * s, -.008, -.045),
				Vector3(.048 * s, .019, -.042),
				Vector3(.032 * s, .031, -.042),
				Vector3(.019 * s, .022, -.039)
			],
			[.007, .006, .006, .004],
			cheek
		)
		for i in 9:
			var p := Vector3(.115 * s, .019 - .011 * i, -.063 + .006 * i)
			tri(
				_face,
				p,
				p + Vector3.BACK * .043,
				p + Vector3(.021 * s, -.079, .027),
				FUR if i % 2 else Color("3c3141")
			)
		for i in 8:
			var p := Vector3(i * .007 * s, -.061, -.078)
			tri(
				_jaw,
				p,
				p + Vector3.RIGHT * .014,
				p + Vector3(0, -.031 + .007 * cos(i), .028),
				Color("a09282") if i % 2 else CHEEK
			)
		for i in 11:
			var p := Vector3(s * .008 * i, .143, -.051)
			tri(
				_face,
				p,
				p + Vector3(.015 * s, 0, .06),
				p + Vector3(s * .008, .037 - .002 * i, .072),
				EBONY
			)
	ell(_face, Vector3(0, .027, -.163), Vector3(.019, .054, .023), skin)


func _lhoest():
	var skin := Color("86554e") if juvenile else LEATHER
	_barrel(
		EBONY,
		[
			Vector4(-.172, .19, .262, .032),
			Vector4(-.133, .153, .312, .069),
			Vector4(-.052, .141, .327, .084),
			Vector4(.036, .153, .331, .088),
			Vector4(.144, .157, .352, .091),
			Vector4(.203, .191, .326, .066),
			Vector4(.231, .229, .275, .028)
		]
	)
	# Russet saddle curves across the crown of an otherwise charcoal back.
	for s: float in [-1., 1.]:
		for j in 16:
			var z := -.119 + j * .019
			for i in 7:
				var a := i * .178
				var fade := .271 * cos(z * 12.) + .079 * sin(3.14 * j + i)
				var color := AGOUTI if a < .819 + fade else Color("503843")
				_stripe(
					s,
					Vector2(z, a),
					Vector2(z + .021, a),
					Vector2(z, a + .191),
					Vector2(z + .021, a + .191),
					color
				)
				var point := _skin(z, a, s) + Vector3.UP * .001
				tri(
					_body,
					point,
					point + Vector3(.001 * s, -.003, .012),
					_skin(z + .017, a + .084, s),
					Color("b57047") if i < 5 else CHEEK
				)
		ell(
			_body,
			Vector3(s * .028, .212, -.129),
			Vector3(.051, .059, .065),
			BIB,
			Vector3(-.41, 0, 0)
		)
	_neck = part(_body, Vector3(0, .266, -.121))
	tube(
		_neck,
		[Vector3.BACK * .028, Vector3(0, .008, -.019), Vector3(0, .037, -.073)],
		[.078, .081, .061],
		CHEEK,
		12
	)
	_face = part(_neck, Vector3(0, .045, -.072))
	ell(_face, Vector3(0, .008, .008), Vector3(.071, .077, .074), CHEEK, Vector3.ZERO, 13, 9)
	ell(_face, Vector3(0, .002, -.031), Vector3(.058, .06, .043), skin if juvenile else EBONY)
	ell(
		_face,
		Vector3(0, -.022, -.05),
		Vector3(.047, .037, .038),
		skin if juvenile else Color("352837")
	)
	_jaw = part(_face, Vector3(0, -.042, -.036))
	ell(_jaw, Vector3(0, -.003, -.017), Vector3(.036, .019, .029), DEEP_FOLD)
	ell(_face, Vector3(0, -.021, -.083), Vector3(.022, .011, .011), INK)
	for s: float in [-1., 1.]:
		ell(_face, Vector3(s * .009, -.023, -.093), Vector3(.004, .003, .002), BLACK)
		ell(
			_face,
			Vector3(.051 * s, -.019, -.036),
			Vector3(.021, .041, .027),
			BIB,
			Vector3(0, 0, .17 * s)
		)
		var ear := part(_face, Vector3(.064 * s, .016, -.001))
		_ears.append(ear)
		ell(ear, Vector3(.006 * s, 0, 0), Vector3(.017, .027, .021), INK)
		ell(ear, Vector3(.009 * s, 0, -.007), Vector3(.014, .018, .016), skin)
		var ridge := part(_face, Vector3(.003 * s, .031, -.065))
		_brows.append(ridge)
		tube(
			ridge,
			[Vector3.ZERO, Vector3(.021 * s, .003, -.001), Vector3(.046 * s, -.003, .022)],
			[.006, .008, .004],
			Color("8e806e")
		)
		_forward_eye(s, Vector3(.023 * s, .012, -.067), .011)
		for i in 15:
			var p := Vector3(.057 * s, .022 - .004 * i, -.037 + .002 * i)
			var tone := CHEEK if i < 3 else BIB if i % 3 else Color("baa899")
			tri(
				_face,
				p,
				p + Vector3(0, -.013, .029),
				p + Vector3(s * (.036 + .013 * cos(i * 2.34)), -.031 - .003 * i, -.026),
				tone
			)
		ell(_neck, Vector3(.018 * s, -.029, -.043), Vector3(.049, .051, .044), BIB)
		for i in 8:
			var p := Vector3(s * .006 * i, -.046, -.072)
			tri(
				_neck,
				p,
				p + Vector3(s * .012, 0, .017),
				p + Vector3(.002 * s, -.068 + .012 * sin(i * 4.1), .027),
				BIB
			)
	var parent := _body
	for i in 8:
		var link := part(parent, Vector3(0, .284, .174) if i == 0 else Vector3.BACK * .083)
		var radius := .019 - i * .001
		tube(
			link,
			[Vector3.FORWARD * .006, Vector3.BACK * .059, Vector3.BACK * .088],
			[radius, radius, radius * .955],
			EBONY if i < 7 else CHEEK,
			9
		)
		_brush.append(link)
		parent = link
	_tail = _brush[0]
	_tail.scale.z = 1. + traits.y * .076


func _forward_eye(s: float, p: Vector3, r: float):
	ell(_face, p, Vector3(1.13, 1., .79) * r, INK)
	ell(
		_face,
		p + Vector3.FORWARD * r * .359,
		Vector3(.84, .79, .58) * r,
		Color("c4803e") if _ape else Color("e6782d")
	)
	ell(_face, p + Vector3.FORWARD * r * .76, Vector3(.59, .61, .34) * r, BLACK)
	ell(
		_face,
		p + Vector3(-s * .111, .274, -1.06) * r,
		Vector3.ONE * .192 * r,
		PEARL,
		Vector3.ZERO,
		6,
		4
	)


func _shag():
	for s: float in [-1., 1.]:
		for i in 22:
			for j in 8:
				var z := -.193 + .021 * i
				var a := .142 + .254 * j + .123 * sin(i * 3.21 + j)
				var p := _skin(z, a, s)
				var tip := (
					p
					+ Vector3(s * .007, -.066 + .021 * sin(i * 3.86 + j), .041 + .019 * sin(i + j))
				)
				var c: Color = [Color("3e3040"), FUR, Color("454052"), EBONY][(i * 7 + j * 3) % 4]
				tri(_body, p, _skin(z + .032, a + .029, s), tip, c)


# Arms use a different pair of bone lengths from the legs. The ape's knuckle
# pads contact the ground while the monkey's four fingers lie flat on it.
func _hands():
	for i in 4:
		var arm := i < 2
		var s := 1. if i % 2 else -1.
		var socket := Vector3(.067 * s, .248, -.107) if arm else Vector3(.063 * s, .243, .152)
		var lengths := Vector2(.126, .129) if arm else Vector2(.143, .135)
		var radius := .032 if arm else .049
		if _ape:
			socket = Vector3(.153 * s, .651, -.136) if arm else Vector3(.117 * s, .459, .204)
			lengths = Vector2(.317, .326) if arm else Vector2(.252, .249)
			radius = .102 if arm else .115
		_sockets.append(socket)
		_bones.append(lengths)
		var upper := part(self, socket)
		var lower := part(upper, Vector3.DOWN * lengths.x)
		var hand := part(lower, Vector3.DOWN * lengths.y)
		_upper.append(upper)
		_lower.append(lower)
		_hooves.append(hand)
		var knee := Vector3.DOWN * lengths.x
		var wrist := Vector3.DOWN * lengths.y
		var r := radius
		tube(
			upper,
			[Vector3.UP * r * .993, Vector3.ZERO, knee * .43, knee * .763, knee],
			[r * .38, r * 1.07, r * .91, r * .66, r * .519],
			FUR if _ape else EBONY,
			11
		)
		ell(upper, Vector3.ZERO, Vector3.ONE * r, FUR if _ape else EBONY)
		tube(
			lower,
			[Vector3.UP * r * .42, Vector3.ZERO, wrist * .31, wrist * .73, wrist],
			[r * .36, r * .58, r * .635, r * .424, r * .337 if _ape else r * .242],
			EBONY,
			10
		)
		for j in 7:
			var p := Vector3(r * .71 * s, -lengths.x * .073 * j, .045 * sin(j * 4.) * r)
			tri(
				upper,
				p,
				p + Vector3.BACK * r * .47,
				p + Vector3(r * .331 * s, -r * .734, r * .44),
				CHEEK if j % 3 == 0 else Color("3d3040")
			)
		_digits(hand, s, arm)
	_pick = part(_hooves[0], Vector3.ZERO)
	ell(
		_pick,
		Vector3(0, 0, -.043 if _ape else -.023),
		Vector3.ONE * (.026 if _ape else .013),
		Color("e17b37")
	)


func _digits(hand: MeshInstance3D, s: float, arm: bool):
	var unit := .049 if _ape else .019
	var hide := LEATHER if _ape else Color("51404a")
	var knuckles := arm and _ape
	ell(hand, Vector3(0, -.11, -.26) * unit, Vector3(.91, .681, 1.14) * unit, hide)
	for j in 4:
		var x := (j - 1.5) * .39
		var reach := 1.761 - .174 * absf(j - 1.5)
		var tip := Vector3(x, -.66, -.318) if knuckles else Vector3(x * 1.129, -.72, -reach)
		var hinge := Vector3(x, -.742, -.886) if knuckles else Vector3(x, -.54, -1.31)
		tube(
			hand,
			[Vector3(x, -.25, -.56) * unit, hinge * unit, tip * unit],
			[unit * .241, unit * .239, unit * .162],
			hide,
			7
		)
		ell(hand, hinge * unit, Vector3.ONE * .258 * unit, hide, Vector3.ZERO, 7, 4)
	tube(
		hand,
		[
			Vector3(-s * .69, 0., 0.) * unit,
			Vector3(-s * .96, -.37, -.446) * unit,
			Vector3(-s * .81, -.59, -.833) * unit
		],
		[unit * .32, unit * .267, unit * .113],
		hide
	)


# Aim two unscaled bones between the socket and palm. The elbow pole points
# behind and outwards, and swings wider while reaching across the chest.
func _reach(i: int, base: Vector3, goal: Vector3, spread: float):
	var arm := i < 2
	var side := 1. if i % 2 else -1.
	var lengths := _bones[i]
	var delta := goal - base
	var distance := minf(lengths.x + lengths.y - .00001, delta.length())
	var axis := delta.normalized()
	base = goal - axis * distance
	var pole := Vector3(side * (.176 + spread), -.16, 1. if arm else -1.)
	var out := pole.slide(axis).normalized()
	var along := (
		(lengths.x * lengths.x - lengths.y * lengths.y + distance * distance) / (2. * distance)
	)
	var bend := sqrt(maxf(0., lengths.x * lengths.x - along * along))
	var elbow := base + axis * along + out * bend
	var a := Basis(Quaternion(Vector3.DOWN, (elbow - base).normalized()))
	var b := Basis(Quaternion(Vector3.DOWN, (goal - elbow).normalized()))
	_upper[i].transform = Transform3D(a, base)
	_lower[i].basis = a.transposed() * b
	var turn := Basis.from_euler(Vector3(.0, -.127 * side, 0))
	if arm:
		turn = turn.rotated(Vector3.RIGHT, .542 * spread)
	_hooves[i].basis = b.transposed() * turn


func _step(i: int, t: float, phase: float, walk: float, run: float):
	var arm := i < 2
	var lag := .0 if arm else lerpf(.19, .468, run)
	if i % 2:
		lag += lerpf(.50, .095, run)
	var u := fposmod(phase / TAU + lag, 1.)
	var contact := lerpf(.581, .337, run)
	var swing := clampf((u - contact) / (1. - contact), 0., 1.)
	var stride := _distance * contact * (.465 + .367 * run)
	var reach := stride * ((1. - 2. * u / contact) if u < contact else -cos(swing * PI))
	var lift := sin(swing * PI) * walk
	var stance := (.071 if i % 2 else -.071) * (1. if arm else -1.)
	var socket := _sockets[i]
	var base := _body.transform * socket
	var step := lerpf(stance * _distance, reach, walk)
	base.z -= step * (.22 if arm else .063)
	var goal := Vector3(socket.x, _palm, socket.z - step)
	goal.y += lift * (.109 + .119 * run) * _distance
	var bend := .0
	if i == 0:
		var mouth := _body.transform * _neck.transform * _face.transform
		var p := mouth * (Vector3(-.052, -.109, -.147) if _ape else Vector3(-.019, -.056, -.076))
		var groom := base + Vector3(.91, .09, .41) * _distance * .214
		groom.y += .021 * sin(13.4 * t) * _distance
		goal = goal.lerp(groom, _groom)
		goal = goal.lerp(p, _grasp)
		bend = 1.16 * maxf(_groom, _grasp)
	if _jump > 0.:
		var drive := sin(TAU * jump_phase)
		goal.y += _jump * _distance * (.264 if arm else .226)
		goal.z += _jump * _distance * (.136 * drive + (-.081 if arm else .087))
	_reach(i, base, goal, bend)


func animate(time: float, phase: float, motion: float, alert: float, _flight: float) -> void:
	var t := time * (.97 + .076 * traits.z)
	var home := 1. - smoothstep(.023, .296, motion)
	var idle := home * (1. - alert)
	_jump = sin(maxf(0., jump_phase) * PI)
	_crouch = (
		compression
		if jump_phase < 0.
		else 1. - smoothstep(0., .19, minf(jump_phase, 1. - jump_phase))
	)
	var walk := (1. - home) * (1. - _jump) * (1. - _crouch)
	var run := smoothstep(.431, .96, motion)
	var reach := idle * appetite
	var pick := .5 - .5 * cos(t * (2.83 if _ape else 3.93))
	_grasp = smoothstep(.12, .81, pick) * reach
	_groom = idle * (1. - appetite) * smoothstep(.33, .673, sin(t * 1.23))
	var swing := sin(phase) * walk
	var tilt := (
		.026 * cos(phase * 2.) * walk + .08 * swing * run + .138 * sin(TAU * maxf(0., jump_phase))
	)
	var pivot := Vector3.UP * _sockets[0].y
	var shoulder := Basis.from_euler(Vector3(tilt, .093 * swing, -.046 * swing))
	var rise := (
		.004 * cos(2.7 * t) - .139 * _crouch + .031 * _jump - .023 * walk * sin(2. * phase - .89)
	)
	var center := (
		pivot + _distance * Vector3(.032 * swing + .024 * (_grasp + _groom), rise, .027 * _crouch)
	)
	_body.transform = Transform3D(shoulder, center - shoulder * pivot)
	var look := .501 * sin(1.46 * t) * home
	_neck.rotation = Vector3(
		.18 * alert - .151 * motion - .364 * reach, .286 * look + .051 * swing, .052 * swing
	)
	_face.rotation = Vector3(
		-.19 * reach + .119 * _grasp + .112 * alert, look * (1. - reach), .127 * _groom
	)
	_jaw.rotation.x = -.163 * (_grasp * (.61 + .39 * sin(14.9 * t)) + .29 * alert)
	_pick.visible = (
		reach > .54 and pick > .13 and pick < .81 and sin(t * (2.83 if _ape else 3.93)) > 0.
	)
	for i in 2:
		_brows[i].rotation.z = (1. if i else -1.) * (.258 * alert + .059 * sin(t * 3.3 + i))
		_ears[i].rotation.y = (1. if i else -1.) * (.179 * alert + .096 * sin(t * 4.74 + i))
	for i in 4:
		_step(i, t, phase, walk, run)
	for i in _brush.size():
		var u := i / 7.
		var arc := -.687 + .276 * motion if i == 0 else .336 * cos(PI * u - .284)
		_brush[i].rotation = Vector3(
			arc + .051 * sin(phase - 2.71 * u) * motion,
			.099 * sin(t * 2.76 - 1.87 * u) + .081 * swing,
			0.
		)
