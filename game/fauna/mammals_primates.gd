extends "res://fauna/primates.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")
## The long-tailed monkeys, olive baboon and potto share an arm solver, but
## differ in skull profile, face pattern, pelage, tail anatomy and stride.
const GUEREZA := "colobus_guereza"
const ANGOLA := "colobus_angolensis"
const ASCANIUS := "cercopithecus_ascanius"
const MITIS := "cercopithecus_mitis"
const NEGLECTUS := "cercopithecus_neglectus"
const HAMLYNI := "cercopithecus_hamlyni"
const PAPIO := "papio_anubis"
const MANGABEY := "lophocebus_albigena"
const POTTO := "perodicticus_edwardsi"
# Back, cheeks, face, brow, tail and outer arm.
const CLOTH := {
	GUEREZA: ["221f31", "fff1c7", "231e2b", "fff9df", "241f31", "302939"],
	ANGOLA: ["292134", "ffeed6", "1b1725", "251a27", "30253a", "211b2b"],
	ASCANIUS: ["9c5834", "ffddb0", "32202f", "724330", "ca4923", "494353"],
	MITIS: ["54617a", "8796a1", "322e44", "e2d8c8", "33304b", "333345"],
	NEGLECTUS: ["74604b", "cb8054", "37273a", "ef6923", "54404c", "443848"],
	HAMLYNI: ["59443f", "513a3d", "362334", "d9ac6a", "372131", "4f3735"],
	PAPIO: ["73653c", "a37e4b", "42333d", "645335", "6a5741", "877148"],
	MANGABEY: ["3e3544", "a79c96", "342b3f", "6e6570", "302432", "4c3b43"],
	POTTO: ["9f5533", "d78d57", "875447", "f9cc95", "ac704e", "9b583f"]
}
var _fur: Color
var _tufts: Color
var _mask: Color
var _front: Color
var _brush_color: Color
var _arm_color: Color
var _cape: Array[MeshInstance3D] = []
var _mane: bool
var _slow: bool
var _dog: bool
var _beard: MeshInstance3D


func build(id: String):
	_kind = id
	_mane = id in [GUEREZA, ANGOLA]
	_slow = id == POTTO
	_dog = id == PAPIO
	var cloth: Array = CLOTH[id]
	_fur = Color(cloth[0])
	_tufts = Color(cloth[1])
	_mask = Color(cloth[2])
	_front = Color(cloth[3])
	_brush_color = Color(cloth[4])
	_arm_color = Color(cloth[5])
	if juvenile:
		_mask = _mask.lerp(Color("bd6753"), .359)
		_fur = _fur.lerp(Color("ffc084"), .19 if _mane else .077)
	var m: Vector3 = Sizes.DIM[id]
	scale = Vector3(m.y / 91., m.x / 327., m.z / (596. if _dog else 520.))
	var idx := Habitats.IDS.find(id)
	_distance = clampf(Habitats.STRIDE[idx] / scale.z, .276, .59) if idx >= 0 else .438
	_body = part(self, Vector3.ZERO)
	_barrel(
		_fur,
		[
			Vector4(-.172, .19, .262, .036),
			Vector4(-.133, .153, .312, .068),
			Vector4(-.052, .141, .327, .083),
			Vector4(.036, .153, .331, .087),
			Vector4(.144, .157, .35, .091),
			Vector4(.203, .191, .326, .066),
			Vector4(.231, .229, .275, .028)
		]
	)
	_drape()
	_portrait()
	_train()
	_hands()
	_palm = .017
	for j in 4:
		var limb := _upper[j]
		if _draft.has(limb):
			var piece: Piece = _draft[limb]
			for i in piece.pigment.size():
				piece.pigment[i] = _arm_color if j < 2 else _fur
	for pin in _ears:
		pin.scale *= 1. + .127 * traits.x
	_face.scale = Vector3(1. + .043 * traits.y, 1. + .048 * traits.z, 1. - .032 * traits.x)
	_tail.scale.z = 1. + .078 * traits.y
	if _mane:
		var leaf := Vector3(.011, .006, -.007)
		for s: float in [-1., 1.]:
			tri(
				_pick,
				leaf,
				leaf + Vector3(.026 * s, .019, -.019),
				leaf + Vector3(.017, .011, -.068),
				Color("87af37")
			)


func _drape():
	for s: float in [-1., 1.]:
		ell(
			_body,
			Vector3(.029 * s, .205, -.105),
			Vector3(.05, .061, .069),
			BIB if _kind in [ASCANIUS, NEGLECTUS] else _fur.lightened(.14),
			Vector3(-.43, 0, 0)
		)
		if _mane:
			# An unbroken shoulder-to-rump fringe in guereza. The Angolan
			# form has two epaulettes spilling down the front of the arm.
			var front := Vector3(.069 * s, .281, -.097)
			var mantle := part(_body, front)
			_cape.append(mantle)
			if not _draft.has(mantle):
				continue
			var n := 22 if _kind == GUEREZA else 11
			for i in n:
				var u := float(i) / (n - 1.)
				var z := -.14 + (.341 if _kind == GUEREZA else .142) * u
				var a := .714 + .103 * sin(i * .93)
				var p := _skin(z, a, s) - front
				var fall := .136 + .079 * sin(PI * u) + .017 * sin(i * 4.72)
				if juvenile:
					fall *= .587
				var k := p + Vector3(s * (.049 - .021 * u), -.038, .013)
				var tip := p + Vector3(s * (.07 - .026 * u), -fall, .057 + .024 * sin(i * 1.52))
				tube(
					mantle,
					[p - Vector3.UP * .017, p, k, k.lerp(tip, .63), tip],
					[.009, .017, .015, .009, .0003],
					BIB if i % 3 else Color("e4cca9"),
					6
				)
				tri(
					mantle,
					k,
					k + Vector3(.012 * s, -.043, .011),
					tip + Vector3(.008 * s, -.011, .014),
					Color("fff4dc")
				)
		elif _draft.has(_body):
			var shag := _kind in [PAPIO, MANGABEY]
			for i in 19:
				for j in 4:
					var z := -.136 + i * .0174
					var a := .304 + j * .394 + .128 * cos(i * 2.157 + j)
					var p := _skin(z, a, s)
					var long := 1.82 if shag and i < 11 else 1.
					var chord := Vector3(.007 * s, -.017, .029) * long
					var c := _fur.lightened(.18 if (j * 5 + i) % 3 else .072)
					if _kind == MITIS and j < 2:
						c = Color("93a4ae")
					tri(
						_body,
						p,
						p + Vector3(.002 * s, -.014, .004),
						p + chord + Vector3.BACK * .009 * cos(i * 2.8),
						c
					)


func _portrait():
	_neck = part(_body, Vector3(0, .266, -.121))
	tube(
		_neck,
		[Vector3.BACK * .028, Vector3(0, .008, -.019), Vector3(0, .037, -.073)],
		[.078, .081, .061],
		_fur,
		12
	)
	_face = part(_neck, Vector3(0, .045, -.072))
	ell(_face, Vector3(0, .008, .009), Vector3(.071, .077, .074), _fur, Vector3.ZERO, 14, 9)
	ell(_face, Vector3(0, .002, -.031), Vector3(.058, .062, .044), _mask, Vector3.ZERO, 12, 8)
	var lip := .133 if _dog else .059
	var nose := lip + .024
	var lower := Vector3(0, -.059 if _dog else -.022, -nose)
	_jaw = part(_face, Vector3(0, -.041, -.036))
	tube(
		_face,
		[Vector3(0, -.021 if _dog else -.015, -.032), Vector3(0, -.029, -lip), lower],
		[.045, .034, .023],
		_mask,
		12
	)
	tube(
		_jaw,
		[
			Vector3.ZERO,
			Vector3(0, -.009, -lip + .041),
			lower - _jaw.position + Vector3(0, -.018, .007)
		],
		[.031, .026, .014],
		DEEP_FOLD,
		10
	)
	ell(_face, lower, Vector3(.022, .012, .012), INK)
	if _kind == ASCANIUS:
		ell(_face, Vector3(0, -.016, -.088), Vector3(.019, .017, .011), Color("fff4df"))
	if _kind in [NEGLECTUS, ASCANIUS, GUEREZA]:
		_beard = part(_jaw, Vector3(0, -.012, -.018))
		for i in 13:
			var u: float = (i - 6.) / 6.
			var a := Vector3(u * .036, .012, .008)
			var l := (.096 if _kind == NEGLECTUS else .033) * (.966 - .52 * absf(u))
			tube(
				_beard,
				[
					a,
					a + Vector3(.005 * u, -.018, -.014),
					Vector3(.015 * u, -l - .013 + sin(i * 4.79) * .006, .004)
				],
				[.014, .012, .001],
				BIB if i % 3 else PEARL,
				6
			)
	if _kind == HAMLYNI or _slow:
		tube(
			_face,
			[Vector3(0, .049, -.053), Vector3(0, .021, -.074), Vector3(0, -.018, -.093)],
			[.005, .006, .004],
			PEARL
		)
	for s: float in [-1., 1.]:
		var socket := Vector3(.023 * s, .012, -.069)
		if _slow:
			socket.x *= 1.237
		elif _dog:
			socket = Vector3(.029 * s, .021, -.076)
		ell(
			_face,
			socket + Vector3.BACK * .013,
			Vector3(.027, .029, .014) if _slow else Vector3(.019, .015, .012),
			DEEP_FOLD
		)
		_forward_eye(s, socket, .0199 if _slow else .0126)
		# Fold under the eye, turning into the cheek fur.
		var depth_lid := .022 if _slow else .013
		tube(
			_face,
			[socket + Vector3(0., -1.13, -.41) * depth_lid,
			 socket + Vector3(.86 * s, -.97, -.08) * depth_lid,
			 socket + Vector3(1.36 * s, -.25, .72) * depth_lid],
			[.001, .0026, .0004], _mask.lerp(_tufts, .48), 5
		)
		var ear := part(_face, Vector3(.064 * s, .014, .0))
		_ears.append(ear)
		ell(ear, Vector3(.006 * s, 0, 0), Vector3(.017, .026, .019), _fur)
		ell(
			ear,
			Vector3(.008 * s, 0, -.007),
			Vector3(.014, .019, .016),
			Color("bd7c61") if _slow else LEATHER
		)
		var tuft := Vector3(.057 * s, -.002, -.034)
		var depth := .039 if _mane or _kind in [ASCANIUS, MANGABEY] else .02
		ell(_face, tuft, Vector3(depth * .567, .044, .033), _tufts, Vector3(0, 0, .31 * s))
		for i in 16:
			var p := tuft + Vector3(.001 * s, .038 - .0047 * i, -.019 + .0018 * i)
			var point := (
				p
				+ Vector3(
					s * depth * (1.18 + .249 * cos(3.85 * i)),
					-.027 - .0017 * i,
					.004 * cos(i * 3.9)
				)
			)
			tri(
				_face,
				p,
				p + Vector3(.011 * s, -.015, .026),
				point,
				_tufts if i % 3 else _tufts.darkened(.164)
			)
		var brow := part(_face, Vector3(.002 * s, .032, -.065))
		_brows.append(brow)
		tube(
			brow,
			[Vector3(0, .004 if _dog else .0, 0),
			 Vector3(.024 * s, .014 if _dog else .004, -.009 if _dog else 0.),
			 Vector3(.049 * s, -.002, .026)],
			[.005, .009, .004],
			_front
		)
		if _kind == NEGLECTUS:
			tube(
				_face,
				[
					Vector3(0, .051, -.049),
					Vector3(s * .034, .052, -.043),
					Vector3(s * .057, .033, -.023)
				],
				[.016, .015, .008],
				_front
			)
		if _kind == MANGABEY or _dog or _kind == ANGOLA:
			for i in 10:
				var p := Vector3(i * .0061 * s, .065 - i * .0017, -.026)
				var c := _tufts if i > 4 and _kind == ANGOLA else _fur
				tri(
					_face,
					p,
					p + Vector3(.017 * s, -.007, .037),
					p + Vector3(.029 * s, .042 - .0015 * i + .011 * sin(i * 4.81), .043),
					c
				)
		if _dog:
			tube(
				_face,
				[
					Vector3(.031 * s, .014, -.064),
					Vector3(.026 * s, -.021, -.118),
					lower + Vector3(.018 * s, 0, 0)
				],
				[.012, .016, .008],
				Color("644b43")
			)
		ell(_face, lower + Vector3(.009 * s, -.001, -.01), Vector3(.004, .003, .002), BLACK)


func _train():
	var parent := _body
	var length := .021 if _slow else .064 if _dog else .096 if _mane else .089
	for i in 3 if _slow else 8:
		var link := part(parent, Vector3(0, .284, .174) if i == 0 else Vector3.BACK * length)
		var tip := (_kind == GUEREZA and i >= 5) or (_kind == ANGOLA and i >= 6)
		var r := .019 - .001 * i
		if _slow:
			r = .022 - .006 * i
		if tip:
			r *= 1.746
		var shade := BIB if tip else _brush_color
		tube(
			link,
			[Vector3.FORWARD * .008, Vector3.BACK * length * .671, Vector3.BACK * length * 1.05],
			[r, r, r * .955],
			shade,
			9
		)
		if tip:
			for j in 8:
				var radial := Vector3(cos(j * PI * .25), sin(j * PI * .25), 0.)
				tri(
					link,
					radial * r * .88,
					radial * r * .95 + Vector3.UP * .013,
					radial * r * 1.536 + Vector3.BACK * length * 1.27,
					shade
				)
		_brush.append(link)
		parent = link
	_tail = _brush[0]


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_face.scale *= Vector3(1.119, 1.09, .941)
		_tail.scale.z *= .796
		for pin in _ears:
			pin.scale *= 1.084
		if _beard:
			_beard.scale.y *= .42
	return Sizes.coat(self, id, Appearance.Coat.APE, .61 if _mane else .884)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	var frequency := .423 if _slow else .82 if _dog else 1.12 if _kind == ASCANIUS else 1.
	super.animate(time * frequency, phase, motion, alert, flight)
	var t := time * (1. + traits.z * .069)
	var still := (1. - motion) * (1. - alert)
	if _kind == NEGLECTUS:
		_face.rotation.y *= 1. - .86 * alert
	if _dog:
		_neck.rotation.x -= .29 * _grasp
		_jaw.rotation.x *= .71
		_brush[0].rotation.x -= .376
		_brush[2].rotation.x += .742
	if _slow:
		_face.rotation.z = .197 * sin(t * .81) * still
		_neck.rotation.y += .31 * cos(t * .91) * still
		_brush[0].rotation.x = .664
	if _mane or _kind == MANGABEY:
		# The second hand draws the food in as the first reaches the chin.
		if _grasp > .001:
			var hand := (
				_body.transform * _neck.transform * _face.transform * Vector3(.028, -.067, -.063)
			)
			_reach(
				1,
				_body.transform * _sockets[1],
				Vector3(.078, .017, -.13).lerp(hand, _grasp),
				_grasp
			)
		for j in _cape.size():
			var s := 1. if j else -1.
			_cape[j].rotation = Vector3(
				-.157 * sin(phase + .76) * motion - .651 * _jump,
				.074 * s * _jump,
				-s * (.097 * motion + .017 * sin(2.46 * t + j))
			)
	if _beard:
		_beard.rotation.x = .113 * sin(t * 2.52) + .132 * motion
	if _kind == ASCANIUS:
		_brush[0].rotation.x -= .285 * motion
	if _kind == MITIS:
		_neck.rotation.x -= .146 * still
