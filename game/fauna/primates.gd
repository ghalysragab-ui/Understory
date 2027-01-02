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
var defending := 0.
var striking := 0.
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
	_bare_skin()
	for pin in _ears:
		pin.scale *= 1. + traits.x * .117
	_face.scale = Vector3(1. + .046 * traits.y, 1. + .039 * traits.z, 1. - .035 * traits.x)
	if juvenile:
		_face.scale *= Vector3(1.113, 1.097, 1.051)
	_palm = .063 if _ape else .017


func _chimp():
	# Deep, front-heavy thorax above a short lumbar region. The shoulder
	# blades sit far out from the spine. The hips stay narrow and low.
	var skin := Color("af7566") if juvenile else Color("453542")
	var muzzle := Color("d39175") if juvenile else Color("765151")
	var fur := Color("2c202d") if juvenile else Color("211c2b")
	_barrel(
		fur,
		[
			Vector4(-.268, .561, .812, .11),
			Vector4(-.21, .441, .939, .215),
			Vector4(-.112, .39, .94, .253),
			Vector4(.028, .327, .846, .226),
			Vector4(.153, .3, .729, .183),
			Vector4(.249, .322, .651, .171),
			Vector4(.324, .385, .553, .124),
			Vector4(.348, .429, .511, .064)
		]
	)
	_shag()
	# A bare sternum framed by a hanging ruff. The upper arms move around
	# this broad chest, leaving a visible gap above the smaller hind feet.
	ell(
		_body, Vector3(0, .558, -.191), Vector3(.17, .196, .078), Color(skin, 0.), Vector3(.39, 0, 0)
	)
	for s: float in _draft_sides():
		ell(
			_body,
			Vector3(.104 * s, .67, -.218),
			Vector3(.147, .127, .089),
			fur,
			Vector3(-.37, 0, -.27 * s)
		)
		ell(_body, Vector3(.107 * s, .522, .25), Vector3(.101, .141, .115), fur)
		for i in 16:
			var a := i * .102
			var p := Vector3(s * (.094 + .054 * sin(a)), .721 - i * .016, -.289 + .09 * sin(a))
			tri(
				_body,
				p,
				p + Vector3(.033 * s, .039, .023),
				p + Vector3(.034 * s, -.081, .047),
				Color("39303a") if i % 3 else FUR
			)
	if juvenile:
		for i in 10:
			var at := Vector3(.004 * i - .02, .472, .342)
			tri(
				_body,
				at,
				at + Vector3.RIGHT * .013,
				at + Vector3(.006 * sin(i), -.042 + .013 * sin(i), .022),
				BIB
			)
	_neck = part(_body, Vector3(0, .812, -.17))
	tube(
		_neck,
		[Vector3.BACK * .11, Vector3.ZERO, Vector3(0, .041, -.093), Vector3(0, .068, -.129)],
		[.122, .162, .131, .114],
		fur,
		14
	)
	_face = part(_neck, Vector3(0, .091, -.131))
	# Sloping crown, deep brow and prognathous muzzle, without the guenon's
	# contrasting bib, high almond eyes or pointed fur on the cheeks.
	ell(_face, Vector3(0, .041, .014), Vector3(.149, .162, .164), fur, Vector3(-.29, 0, 0), 16, 11)
	ell(
		_face, Vector3(0, .014, -.068), Vector3(.119, .134, .106), skin, Vector3(-.29, 0, 0), 14, 10
	)
	ell(_face, Vector3(0, -.031, -.113), Vector3(.103, .094, .068), skin, Vector3.ZERO, 13, 8)
	tube(
		_face,
		[Vector3(0, -.013, -.117), Vector3(0, -.063, -.153), Vector3(0, -.104, -.173)],
		[Vector2(.088, .05), Vector2(.092, .061), Vector2(.079, .044)],
		muzzle,
		14
	)
	ell(_face, Vector3(0, -.107, -.179), Vector3(.076, .023, .039), skin, Vector3.ZERO, 12, 7)
	_jaw = part(_face, Vector3(0, -.089, -.052))
	ell(_jaw, Vector3(0, -.04, -.083), Vector3(.079, .049, .072), muzzle)
	ell(_jaw, Vector3(0, -.04, -.117), Vector3(.071, .022, .044), skin)
	ell(_face, Vector3(0, -.001, -.163), Vector3(.024, .059, .038), skin)
	for s: float in [-1., 1.]:
		tube(
			_face,
			[
				Vector3(0, -.119, -.216),
				Vector3(.028 * s, -.119, -.214),
				Vector3(.063 * s, -.115, -.196),
				Vector3(.075 * s, -.109, -.169)
			],
			[.0033, .0045, .004, .001],
			EBONY
		)
		var brow := part(_face, Vector3(.004 * s, .061, -.17))
		_brows.append(brow)
		tube(
			brow,
			[
				Vector3(-s * .013, .004, 0),
				Vector3(.021 * s, .008, -.012),
				Vector3(.049 * s, .01, -.013),
				Vector3(.079 * s, .001, .009),
				Vector3(.106 * s, -.022, .05)
			],
			[.016, .024, .026, .023, .008],
			skin,
			11
		)
		ell(_face, Vector3(.048 * s, .026, -.162), Vector3(.044, .031, .018), EBONY)
		_forward_eye(s, Vector3(.045 * s, .021, -.178), .0152)
		_ape_folds(s, Vector3(0, -.026, -.207), .099, skin, muzzle)
		# Small wiry hairs outside the receding temple.
		for i in 9:
			var p := Vector3(.095 * s, .068 - i * .014, -.103 + .008 * sin(i * 1.72))
			tri(
				_face, p, p + Vector3(.016 * s, .019, .007),
				p + Vector3(.043 * s, -.045 - .009 * sin(i), .019),
				CHEEK if i % 3 == 0 else EBONY
			)
		tube(
			_face,
			[
				Vector3(.076 * s, .007, -.14),
				Vector3(.056 * s, .001, -.168),
				Vector3(.027 * s, -.001, -.169)
			],
			[.003, .007, .003],
			muzzle
		)
		ell(_face, Vector3(.021 * s, -.026, -.187), Vector3(.028, .019, .024), skin)
		ell(
			_face,
			Vector3(.018 * s, -.029, -.206),
			Vector3(.012, .007, .006),
			BLACK,
			Vector3(0, 0, .25 * s)
		)
		tube(
			_face,
			[
				Vector3(.047 * s, -.021, -.182),
				Vector3(.071 * s, -.059, -.173),
				Vector3(.08 * s, -.089, -.164)
			],
			[.002, .004, .0007],
			DEEP_FOLD
		)
		var ear := part(_face, Vector3(.126 * s, .023, -.026))
		_ears.append(ear)
		ell(
			ear,
			Vector3(.012 * s, .0, 0),
			Vector3(.033, .055, .045),
			muzzle,
			Vector3(0, .42 * s, .07 * s)
		)
		ell(ear, Vector3(.023 * s, .003, -.012), Vector3(.024, .042, .036), skin)
		ell(ear, Vector3(.031 * s, .001, -.023), Vector3(.015, .032, .028), FUR)
		tube(
			ear,
			[
				Vector3(.032 * s, -.019, -.039),
				Vector3(.043 * s, .012, -.037),
				Vector3(.029 * s, .023, -.04),
				Vector3(.014 * s, .014, -.043)
			],
			[.006, .005, .006, .004],
			muzzle
		)
		for i in 12:
			var p := Vector3(.105 * s, .064 - .011 * i, -.119 + .006 * i)
			var tip := p + Vector3(.031 * s, -.094 + .018 * sin(3.7 * i), .059)
			tri(_face, p, p + Vector3(.043 * s, .008, .034), tip, fur if i % 3 else Color("483747"))
		for i in 11:
			var p := Vector3(s * i * .0057, -.071, -.111)
			tri(
				_jaw,
				p,
				p + Vector3(.012 * s, .011, .004),
				p + Vector3(.002 * s, -.032 + .011 * sin(3.97 * i), .025),
				Color("76625b") if i % 3 else CHEEK
			)
		for i in 16:
			var p := Vector3(s * .006 * i, .166 - .00026 * i * i, -.081)
			tri(
				_face,
				p,
				p + Vector3(.017 * s, 0, .082),
				p + Vector3(.018 * s, .044 + .011 * sin(i * 3.12), .074),
				fur if i % 2 else Color("302436")
			)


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
	for s: float in _draft_sides():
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


# Fine vertical grooves between nose and lip and a few pale whisker roots.
# Positions follow each ape's own muzzle depth and width.
func _ape_folds(s: float, nose: Vector3, w: float, dark: Color, light: Color):
	if not _draft.has(_face):
		return
	tube(
		_face,
		[nose + Vector3(.093 * s, -.117, .028) * w,
		 nose + Vector3(.053 * s, -.351, -.059) * w,
		 nose + Vector3(.124 * s, -.673, -.024) * w],
		[.009 * w, .02 * w, .004 * w], dark, 5
	)
	for i in 5:
		var x := .213 + .094 * (i % 3) + .031 * (i / 3)
		var y := -.524 - .114 * (i / 3) + x * .15
		var p := nose + Vector3(s * x, y, -.074 + x * x * .51) * w
		fleck(_face, p, Vector3(.45 * s, 0., -.87), Vector2(.022, .017) * w, light.lerp(BIB, .53))


func _forward_eye(s: float, p: Vector3, r: float):
	var profile := Vector3(1.43, .92, .111) if _ape else Vector3(1.12, .97, .097)
	var pupil := Vector2(.426, .652) if _ape else Vector2(.551, .615)
	sculpt_eye(
		_face, p, r, Vector3(.12 * s, .056, -.99), Color("b35928") if _ape else Color("ce7b31"),
		profile, pupil
	)


func _shag():
	if not _draft.has(_body):
		return
	for s: float in [-1., 1.]:
		for i in 22:
			for j in 8:
				var z := -.216 + .024 * i
				var a := .142 + .254 * j + .123 * sin(i * 3.21 + j)
				var p := _skin(z, a, s)
				var tip := (
					p
					+ Vector3(s * .007, -.066 + .021 * sin(i * 3.86 + j), .041 + .019 * sin(i + j))
				)
				var c: Color = [Color("3e3040"), FUR, Color("454052"), EBONY][(i * 7 + j * 3) % 4]
				tri(_body, p, _skin(z + .032, a + .029, s), tip, c)


# Pigment alpha stores the strength of the nap, never transparency.
# Allow dense hair at the sideburns and none on the muzzle or digits.
func _bare_skin():
	if _draft.is_empty():
		return
	for node in _ears + _brows + _hooves + [_jaw, _face]:
		if not _draft.has(node):
			continue
		var piece: Piece = _draft[node]
		for i in piece.points.size():
			var p := piece.points[i]
			var weight := 0.
			if node == _face:
				weight = smoothstep(-.11, -.035, p.z)
			piece.pigment[i] = Color(piece.pigment[i], weight)


# Place tapered locks by skin area, not vertex count. They live in the
# existing joint mesh, sharing its movement, material and draw call.
func _locks(node: MeshInstance3D, flow: Vector3, length: float, density: float):
	if not _draft.has(node):
		return
	var piece: Piece = _draft[node]
	var rng := RandomNumberGenerator.new()
	rng.seed = piece.points.size() * 373 + piece.indices.size()
	var carry := 0.
	var count := piece.indices.size()
	for j in range(0, count, 3):
		var a := piece.indices[j]
		var b := piece.indices[j + 1]
		var c := piece.indices[j + 2]
		var ab := piece.points[b] - piece.points[a]
		var ac := piece.points[c] - piece.points[a]
		carry += ab.cross(ac).length() * .5 * density
		var number := floori(carry)
		carry -= number
		for k in number:
			var u := rng.randf()
			var v := rng.randf()
			if u + v > 1.:
				u = 1. - u
				v = 1. - v
			var p := piece.points[a] + ab * u + ac * v
			# Leave the bridge of the nose, eye sockets and forehead bare.
			if node == _face and p.z < -.08 and absf(p.x) < .14 and p.y < .14:
				continue
			if node == _body and p.z < -.2 and absf(p.x) < .178:
				continue
			var n := (
				piece.normals[a] * (1. - u - v) + piece.normals[b] * u + piece.normals[c] * v
			).normalized()
			var lay := flow.slide(n)
			if lay.length_squared() < .05:
				lay = Vector3.RIGHT.slide(n)
			var side := n.cross(lay).normalized()
			lay = (lay + side * rng.randf_range(-.24, .24)).normalized()
			var size := length * rng.randf_range(.65, 1.26)
			var width := side * size * rng.randf_range(.09, .17)
			var root := p - n * .045 * size
			var bend := p + (lay * .42 + n * .22) * size
			var tip := p + (lay + n * rng.randf_range(.1, .29)) * size
			var shade := piece.pigment[a].lightened(rng.randf_range(.004, .092))
			var left := (n - side * .24).normalized()
			var right := (n + side * .24).normalized()
			var i := piece.points.size()
			piece.vertex(root - width, n, piece.pigment[a])
			piece.vertex(root + width, n, piece.pigment[a])
			piece.vertex(bend - width * .72, left, shade)
			piece.vertex(bend + width * .72, right, shade)
			piece.vertex(tip, n, shade.lightened(.056))
			piece.indices.append_array(
				[i, i + 1, i + 2, i + 1, i + 3, i + 2, i + 2, i + 3, i + 4]
			)


# Arms use a different pair of bone lengths from the legs. The ape's knuckle
# pads contact the ground while the monkey's four fingers lie flat on it.
func _hands(powerful := false):
	for i in 4:
		var arm := i < 2
		var s := 1. if i % 2 else -1.
		var socket := Vector3(.067 * s, .248, -.107) if arm else Vector3(.063 * s, .243, .152)
		var lengths := Vector2(.126, .129) if arm else Vector2(.143, .135)
		var radius := .032 if arm else .049
		if powerful:
			socket = Vector3(.286 * s, .862, -.193) if arm else Vector3(.146 * s, .566, .288)
			lengths = Vector2(.421, .438) if arm else Vector2(.319, .316)
			radius = .172 if arm else .152
		elif _ape:
			socket = Vector3(.194 * s, .776, -.162) if arm else Vector3(.119 * s, .525, .232)
			lengths = Vector2(.364, .386) if arm else Vector2(.284, .277)
			radius = .126 if arm else .124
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
		if _ape:
			_locks(upper, Vector3(0, -1., .24), r * .54, 540. if arm else 290.)
		ell(upper, Vector3.ZERO, Vector3.ONE * r, FUR if _ape else EBONY)
		tube(
			lower,
			[Vector3.UP * r * .42, Vector3.ZERO, wrist * .31, wrist * .73, wrist],
			[r * .36, r * .58, r * .635, r * .424, r * .337 if _ape else r * .242],
			EBONY,
			10
		)
		if _ape and arm:
			if powerful:
				# Broader forearm muscles under the gorilla's coat.
				ell(lower, Vector3(.008 * s, -.135, -.021), Vector3(.112, .179, .109), FUR)
			_locks(lower, Vector3(0, -1., .14), r * .42, 495.)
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
	if not _draft.has(hand):
		return
	var unit := .063 if _ape else .019
	var hide := LEATHER if _ape else Color("51404a")
	var knuckles := arm and _ape
	ell(
		hand,
		Vector3(0, -.11, -.26) * unit,
		Vector3(1.01 if knuckles else .91, .681, 1.21) * unit,
		hide
	)
	for j in 4:
		var x := (j - 1.5) * (.477 if knuckles else .39)
		var reach := 1.761 - .174 * absf(j - 1.5)
		var tip := Vector3(x, -.66, -.318) if knuckles else Vector3(x * 1.129, -.72, -reach)
		var hinge := Vector3(x, -.742, -.992) if knuckles else Vector3(x, -.54, -1.31)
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
	var swing := 0.
	var reach := 0.
	var lift := 0.
	if walk != 0.:
		var lag := .0 if arm else lerpf(.19, .468, run)
		if i % 2:
			lag += lerpf(.50, .095, run)
		var u := fposmod(phase / TAU + lag, 1.)
		var contact := lerpf(.581, .337, run)
		swing = clampf((u - contact) / (1. - contact), 0., 1.)
		var stride := _distance * contact * (.465 + .367 * run)
		reach = stride * ((1. - 2. * u / contact) if u < contact else -cos(swing * PI))
		lift = sin(swing * PI) * walk
	var stance := (.071 if i % 2 else -.071) * (1. if arm else -1.)
	if _ape:
		stance += .091 if arm else -.061
	var socket := _sockets[i]
	var base := _body.transform * socket
	var step := lerpf(stance * _distance, reach, walk)
	base.z -= step * (.27 if arm and _ape else .22 if arm else .063)
	if _ape and arm:
		base.y += .038 * lift
		base.z -= .032 * lift
	var goal := Vector3(socket.x, _palm, socket.z - step)
	goal.y += lift * (.109 + .119 * run) * _distance
	var bend := .0
	if _ape:
		var sign_x := 1. if i % 2 else -1.
		goal.x += sign_x * (.041 if arm else -.011) * lift
		if arm:
			bend = lift * (.71 - .56 * swing)
			goal.z -= .06 * walk
		else:
			goal.z += .021 * walk
	if i == 0 and (_groom != 0. or _grasp != 0.):
		var mouth := _body.transform * _neck.transform * _face.transform
		var p := mouth * (Vector3(-.046, -.13, -.172) if _ape else Vector3(-.019, -.056, -.076))
		var groom := base + Vector3(.91, .09, .41) * _distance * .214
		groom.y += .021 * sin(13.4 * t) * _distance
		goal = goal.lerp(groom, _groom)
		goal = goal.lerp(p, _grasp)
		bend += 1.16 * maxf(_groom, _grasp)
	if _ape and arm and defending > 0.:
		# During the display both hands leave the ground. Alternating contact
		# follows the ribcage, including its tilt and the caller’s turn.
		var lift_arms := smoothstep(0., .23, defending) * (1. - smoothstep(.76, 1., defending))
		var side := 1. if i else -1.
		var swing_out := .5 + .5 * side * sin((defending - .23) * TAU * 4.5)
		var chest := Vector3(socket.x * (.47 + .82 * swing_out), socket.y * .785,
			socket.z - (.149 + .177 * swing_out) * _distance)
		goal = goal.lerp(_body.transform * chest, lift_arms)
		bend += 1.95 * lift_arms
	if _ape and i == 1 and striking > 0.:
		var swing_arm := smoothstep(.36, .97, striking)
		var outstretched := base + Vector3(-.064, -.086, -(_bones[i].x + _bones[i].y) * .94)
		goal = goal.lerp(outstretched, swing_arm)
		bend += 1.1 * swing_arm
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
	_crouch = maxf(_crouch, .76 * drinking)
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
	var display := 0.
	if _ape:
		if defending > 0.:
			display = smoothstep(0., .27, defending) * (1. - smoothstep(.73, 1., defending))
			tilt += display * (.54 + .029 * sin(defending * TAU * 9.))
		tilt += .049 * alert - .047 * motion - .031 * (_grasp + _groom)
	tilt -= .23 * drinking
	var shoulder := Basis.from_euler(
		Vector3(tilt, (.136 if _ape else .093) * swing + .16 * steer,
			(-.087 if _ape else -.046) * swing + .077 * steer)
	)
	var rise := (
		.004 * cos(2.7 * t) - .139 * _crouch + .031 * _jump - .023 * walk * sin(2. * phase - .89)
	)
	var center := (
		pivot + _distance * Vector3(.032 * swing + .024 * (_grasp + _groom), rise, .027 * _crouch)
	)
	if _ape:
		center += Vector3(0., .167, .139) * _distance * display
		center.x += .027 * swing + .042 * (_grasp + _groom)
		center.y += .007 * sin(t * 2.18) - .036 * walk * (1. - run)
	_body.transform = Transform3D(shoulder, center - shoulder * pivot)
	var look := .501 * sin(1.46 * t) * home
	var neck_turn := Vector3(
		.18 * alert - .151 * motion - .364 * reach, .286 * look + .051 * swing, .052 * swing
	)
	var face_turn := Vector3(
		-.19 * reach + .119 * _grasp + .112 * alert, look * (1. - reach) * (1. - display), .127 * _groom
	)
	if _ape:
		face_turn.x -= tilt * .741 + .041 + .046 * walk * sin(phase * 2.)
		face_turn.y *= .664
		face_turn.z -= .06 * swing
		neck_turn.x -= .11 * alert
	neck_turn.y += .17 * steer
	face_turn.z -= .065 * steer
	_neck.rotation = neck_turn
	_face.rotation = face_turn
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
			.099 * sin(t * 2.76 - 1.87 * u) + .081 * swing - .077 * steer * (1. - u),
			0.
		)
