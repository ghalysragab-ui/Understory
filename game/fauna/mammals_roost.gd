extends "res://fauna/figure.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")
## Fruit bats hang by the hind claws. One unit is one head-body length.
## The wrist axis is the shared seam of the proximal and distal membranes.
const HAMMER := "hypsignathus_monstrosus"
const STRAW := "eidolon_helvum"
const ROUS := "rousettus_aegyptiacus"
const EPAULET := "epomops_franqueti"
const INK := Color("191426")
const GOLD := Color("e9a157")
const GLINT := Color("fff9df")
const VEIN := Color("91514f")
const SKIN := Color("5e3545")
const BODY := {
	HAMMER: ["56404a", "c37b52", "392234", .904],
	STRAW: ["805249", "f9ae45", "362438", .82],
	ROUS: ["664645", "c47d51", "3a2031", .618],
	EPAULET: ["a55a38", "e49852", "4e2c34", .551]
}
var _kind: String
var _fur: Color
var _bib: Color
var _skin: Color
var _half: float
var _body: MeshInstance3D
var _face: MeshInstance3D
var _chin: MeshInstance3D
var _chest: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _fore: Array[MeshInstance3D] = []
var _hand: Array[MeshInstance3D] = []
var _cloak: Array[MeshInstance3D] = []
var _hips: Array[MeshInstance3D] = []


func build(id: String):
	_kind = id
	var info: Array = BODY[id]
	_fur = Color(info[0])
	_bib = Color(info[1])
	_skin = Color(info[2])
	var m: Vector3 = Sizes.DIM[id]
	scale = Vector3.ONE * m.z * .001
	_half = info[3] / (2. * scale.z)
	_body = part(self, Vector3.ZERO)
	tube(
		_body,
		[
			Vector3(0, 0, -.337),
			Vector3(0, 0, -.217),
			Vector3(0, 0, -.063),
			Vector3(0, 0, .113),
			Vector3(0, 0, .25),
			Vector3(0, 0, .329)
		],
		[.086, .164, .178, .149, .093, .023],
		_fur,
		13
	)
	ell(
		_body,
		Vector3(0, -.059, -.054),
		Vector3(.144, .131, .248),
		_fur.lightened(.171),
		Vector3.ZERO,
		13,
		7
	)
	_chest = part(_body, Vector3(0, -.105, -.22))
	ell(_chest, Vector3.ZERO, Vector3(.155, .083, .117), _bib)
	for s: float in _draft_sides():
		for i in 8:
			var at := Vector3(i * .0181 * s, -.078 + .005 * i, -.021)
			var tip := at + Vector3(s * .046, -.006, .122 + .034 * cos(i * 3.74))
			tri(
				_chest,
				at,
				at + Vector3(.033 * s, -.011, .023),
				tip,
				_bib.lightened(.199) if i % 2 else _bib
			)
		if id == EPAULET:
			ell(_chest, Vector3(.151 * s, .013, -.007), Vector3(.047, .054, .061), GLINT)
			for j in 9:
				var a := Vector3(.14 * s, -.042 + .006 * j, -.038)
				tri(
					_chest,
					a,
					a + Vector3(.014 * s, .013, .059),
					a + Vector3(.088 * s, -.028 + .004 * j, .014 + .041 * sin(3. * j)),
					GLINT
				)
	if id == HAMMER:
		ell(_chest, Vector3(0, -.06, -.036), Vector3(.107, .09, .128), _fur)
	for i in 25:
		var a := i * TAU / 25.
		var dir := Vector3(cos(a), sin(a), 0.)
		var p := dir * .157 + Vector3.FORWARD * .228
		var l := .164 if id == STRAW else .098
		tri(
			_body,
			p - dir * .035,
			p + Vector3(-dir.y, dir.x, 0.) * .064,
			p + dir * .024 + Vector3.BACK * (l + .047 * cos(6.84 * i)),
			_bib if i % 3 else _bib.lightened(.136)
		)
	_portrait()
	for s: float in [-1., 1.]:
		_foot(s)
		_wing(s)
		_wrap(s)


func _portrait():
	var hammer := _kind == HAMMER
	_face = part(_body, Vector3(0, 0, -.328))
	var r := .116 if hammer else .143 if _kind == STRAW else .134
	ell(_face, Vector3(0, .02, -.021), Vector3(r, r * .996, r * .947), _fur, Vector3.ZERO, 13, 9)
	var nose := Vector3(0, -.045, -.304)
	if hammer:
		tube(
			_face,
			[
				Vector3(0, .04, -.041),
				Vector3(0, .034, -.139),
				Vector3(0, .021, -.218),
				Vector3(0, .005, -.292)
			],
			[.087, Vector2(.084, .119), Vector2(.089, .121), Vector2(.102, .087)],
			_skin,
			12
		)
		ell(_face, Vector3(0, -.019, -.287), Vector3(.116, .097, .052), _skin)
		nose = Vector3(0, .024, -.314)
	else:
		tube(
			_face,
			[Vector3.ZERO, Vector3(0, -.008, -.124), Vector3(0, -.018, -.211), nose],
			[.119, .091, .066, .038],
			_fur,
			12
		)
		ell(_face, nose, Vector3(.057, .034, .031), INK)
	_chin = part(_face, Vector3(0, -.076, -.096))
	tube(
		_chin,
		[Vector3.ZERO, Vector3(0, -.016, -.109), Vector3(0, -.029, -.195)],
		[.064, .064 if hammer else .048, .052 if hammer else .026],
		_skin if hammer else _bib
	)
	for s: float in [-1., 1.]:
		var ear := part(_face, Vector3(.094 * s, .082, .008))
		_ears.append(ear)
		var rise := .121 if _kind == ROUS else .091
		var tip := Vector3(.043 * s, rise, .03)
		ell(ear, tip * .594, Vector3(.053, rise * .739, .031), _skin, Vector3(.034, 0, -.348 * s))
		ell(
			ear,
			tip * .593 + Vector3.FORWARD * .012,
			Vector3(.033, rise * .574, .029),
			Color("b97367"),
			Vector3(.034, 0, -.348 * s)
		)
		if _kind == EPAULET:
			ell(ear, Vector3(0, .011, -.019), Vector3(.056, .04, .037), GLINT)
			for j in 9:
				var a := Vector3(.133 * s, -.072 + j * .013, -.194)
				tri(
					_body,
					a,
					a + Vector3(.047 * s, .043, 0),
					a + Vector3(.118 * s, .019 + j * .002, .082),
					GLINT if j % 2 else Color("ffe6c4")
				)
		var eye := Vector3((.089 if hammer else .109) * s, .044, -.104)
		var radius := .029 if hammer else .049 if _kind == ROUS else .041
		var axis := Vector3(s * .6, .12, -.84)
		sculpt_eye(
			_face, eye, radius * 1.13, axis, GOLD, Vector3(1., 1., .016), Vector2(.82, .82)
		)
		tube(
			_face,
			[eye + Vector3(-.41 * s, 1.09, -.93) * radius,
			 eye + Vector3(.071 * s, 1.48, -.32) * radius,
			 eye + Vector3(.54 * s, 1.1, .61) * radius],
			[.001, .005, .001], _fur.lerp(_bib, .41), 5
		)
		var hole := nose + Vector3(s * (.047 if hammer else .023), 0, -.024)
		ell(_face, hole, Vector3(.032, .023, .012) if hammer else Vector3(.012, .009, .008), INK)
		if hammer:
			tube(
				_face,
				[Vector3(0, -.065, -.335), Vector3(.044 * s, -.068, -.327),
				 Vector3(.093 * s, -.054, -.302)],
				[.004, .005, .001], INK, 5
			)
			tube(
				_face,
				[
					Vector3(.059 * s, .054, -.109),
					Vector3(.08 * s, .069, -.222),
					hole + Vector3.UP * .026
				],
				[.022, .028, .009],
				Color("724753")
			)
			ell(_face, Vector3(.101 * s, -.059, -.275), Vector3(.038, .061, .046), _skin)
		else:
			ell(
				_face,
				Vector3(.036 * s, -.061, -.221),
				Vector3(.031, .034, .071),
				_bib,
				Vector3(.107, -.178 * s, 0)
			)
			for j in 3:
				var p := Vector3(.052 * s, -.054 + j * .008, -.245)
				tri(
					_face,
					p,
					p + Vector3.UP * .005,
					p + Vector3(.084 * s, j * .02 - .025, -.01 * j),
					GLINT
				)


func _foot(s: float):
	var leg := part(_body, Vector3(.064 * s, 0., .237))
	_hips.append(leg)
	if not _draft.has(leg):
		return
	tube(
		leg,
		[Vector3.ZERO, Vector3(.056 * s, .021, .101), Vector3(.021 * s, .003, .203)],
		[.05, .025, .014],
		_skin
	)
	for j in 4:
		var p := Vector3(s * (.007 + j * .009), 0, .202)
		tube(
			leg,
			[
				p,
				p + Vector3(0, -.034, .049),
				p + Vector3(0, .012, .073),
				p + Vector3(0, .029, .039)
			],
			[.009, .008, .006, .001],
			INK,
			5
		)


func _wrap(s: float):
	# Accordion folds beside the ribs. A small projecting thumb retains its
	# claw even with all four finger rays folded around the abdomen.
	var fold := part(_body, Vector3(.117 * s, 0, -.208))
	_cloak.append(fold)
	if not _draft.has(fold):
		return
	var prev := Vector3.ZERO
	var last := Vector3.ZERO
	var middle := Vector3.ZERO
	for j in 7:
		var q := j / 6.
		var a := Vector3(s * (.11 - .198 * q * q), .087 - .228 * q, -.035 + .104 * q)
		var b := Vector3(s * (.051 - .168 * q), -.051 - .149 * q, .557 - .116 * q)
		var c := a.lerp(b, .37) + Vector3(.021 * s, -.059, 0)
		tube(fold, [Vector3.ZERO, a, c, b], [.019, .016, .011, .004], _skin if j % 2 else INK, 6)
		if j:
			tri(fold, prev, a, c, SKIN if j % 2 else INK)
			tri(fold, prev, c, middle, _skin)
			tri(fold, middle, c, b, SKIN if j % 2 else _skin)
			tri(fold, middle, b, last, _skin)
		middle = c
		last = b
		prev = a
	tube(
		fold,
		[Vector3.ZERO, Vector3(.099 * s, .082, -.063), Vector3(.088 * s, .073, -.112)],
		[.019, .01, .002],
		INK
	)


func _wing(s: float):
	# Rods and adjoining scallops share all wrist and knuckle positions.
	var arm := part(_body, Vector3(s * .132, 0, -.151))
	_fore.append(arm)
	var hand := part(arm, Vector3(s * .838, 0, -.161))
	_hand.append(hand)
	if not _draft.has(arm):
		return
	var elbow := Vector3(s * .337, .062, .115)
	var wrist := hand.position
	var chord := (
		1.165 if _kind == ROUS else 1.08 if _kind == HAMMER else .89 if _kind == STRAW else .978
	)
	var back := Vector3(.838 * s, 0., .518 * chord)
	var ankle := Vector3(.001 * s, 0., .59)
	var center := Vector3(.458 * s, .092, .263)
	tube(arm, [Vector3.ZERO, elbow, wrist], [.059, .033, .024], _skin, 9)
	tube(
		arm,
		[wrist, wrist + Vector3(s * .069, .019, -.074), wrist + Vector3(s * .023, .044, -.113)],
		[.019, .01, .002],
		INK
	)
	# The leading web spans the folded elbow and the mobile wrist.
	tri(arm, Vector3.ZERO, elbow, wrist, SKIN)
	tube(arm, [Vector3.ZERO, wrist], [.019, .009], _skin, 6)
	tri(arm, Vector3.ZERO, Vector3(-.082 * s, 0, .368), ankle, SKIN)
	# Short tensile lines fan out from the wrist across the propatagium.
	for j in 5:
		var distal := back.lerp(ankle, .147 + .176 * j)
		var proximal := wrist.lerp(elbow, .113 * j)
		tube(
			arm,
			[proximal, center.lerp(distal, .31) + Vector3.UP * .021, distal],
			[.008, .006, .003],
			VEIN,
			4
		)
	for pair in [
		[Vector3.ZERO, elbow], [elbow, wrist], [wrist, back], [back, ankle], [ankle, Vector3.ZERO]
	]:
		tri(arm, pair[0], center, pair[1], _skin)
	tube(arm, [Vector3.ZERO, ankle], [.046, .011], _skin)
	var length := _half - .97
	var rake := .32 if _kind == STRAW else .22 if _kind == HAMMER else .18
	var rays := [
		Vector3(length * s, 0., rake),
		Vector3(length * .811 * s, 0., .57 * chord),
		Vector3(length * .464 * s, 0., .695 * chord),
		back - wrist
	]
	var before := Vector3.ZERO
	var edge := Vector3.ZERO
	for j in rays.size():
		var tip: Vector3 = rays[j]
		var middle := tip * .58 + Vector3(.025 * s, .076, -.111 if j == 0 else -.027)
		if j == 3:
			middle = tip * .58
		tube(hand, [Vector3.ZERO, middle, tip], [.023, .011, .003], _skin, 6)
		if j:
			tri(hand, Vector3.ZERO, before, middle, _skin)
			var last := edge
			var root := before
			for section in 6:
				var u := float(section + 1) / 6.
				var p := edge.lerp(tip, u) * (1. - .106 * sin(PI * u))
				var q := before.lerp(middle, u)
				var hue := _skin.lerp(VEIN, .226 + .223 * sin(u * PI))
				tri(hand, root, last, p, hue)
				tri(hand, root, q, p, hue)
				tube(hand, [last, p], [.007, .007], INK, 4)
				last = p
				root = q
		edge = tip
		before = middle


func stage_traits(id: String) -> Vector4:
	_face.scale = Vector3(1. + .046 * traits.y, 1., 1. + .035 * traits.x)
	if juvenile:
		_face.scale *= Vector3(1.122, 1.089, .72 if id == HAMMER else .87)
	for pin in _ears:
		pin.scale *= 1. + .119 * traits.z
	for hand in _hand:
		hand.scale.x *= 1. + .046 * traits.y - (.1 if juvenile else 0.)
	return Sizes.coat(self, id, Appearance.Coat.HIDE, .816)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	var f := smoothstep(.008, .923, flight)
	var t := time * (1. + .048 * traits.z)
	var folded := 1. - f
	var stroke := sin(phase)
	var sway := sin(t * 2.14) * .56
	var bite := appetite * folded * (1. - alert)
	var call := pow(maxf(0., sin(7.47 * t)), 4.) * folded if _kind == HAMMER else 0.
	_body.rotation = Vector3(
		-PI * .5 * folded + f * (.037 + .067 * stroke),
		.043 * sway * folded,
		.108 * sway * folded + .055 * motion * f
	)
	_body.position = -_body.basis.z * .515 * folded + Vector3.UP * (.039 * cos(phase)) * f
	_face.rotation = Vector3(
		-.494 * folded + .14 * bite - .061 * stroke * f, .306 * sin(t * 1.48) * folded, -.086 * sway
	)
	_chin.rotation.x = -.226 * bite * (.61 + .39 * sin(11.38 * t)) - .365 * call
	_chest.scale = Vector3.ONE * (1. + .028 * sin(t * 4.87) + .381 * call)
	for i in 2:
		var s := 1. if i else -1.
		_ears[i].rotation.y = s * (.23 * alert + .164 * pow(maxf(0., sin(t * 3.54 + 2.76 * i)), 6.))
		_hips[i].rotation.z = .15 * s * f
		_cloak[i].visible = f < .755
		_cloak[i].scale = Vector3.ONE * (1. - .968 * smoothstep(.216, .782, f))
		_cloak[i].rotation.y = s * (.066 * sway + .11 * alert + .47 * f)
		_fore[i].visible = f > .027
		_fore[i].scale.x = .081 + .919 * f
		_fore[i].rotation.z = s * (-1.13 * folded + .843 * stroke * f)
		_hand[i].rotation.z = s * (.462 * sin(phase - .998) - .16) * f
