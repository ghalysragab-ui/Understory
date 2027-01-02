extends "res://fauna/birds.gd"
## AVONET tail and bill measurements anchor the silhouettes. Reuse the
## existing shoulder, wrist and hock solver for the new flight surfaces.
enum { THIGH, TRUMPET, CROWN, PALM, EAGLE, SPOT, GOLIATH, PURPLE, SADDLE, WOOL, DARTER }
# Tail and culmen in mm, span, chest pivot, width, depth, half length,
# neck rise, wing angular frequency, breast, coverts, neck, head, beak.
const SPEC := {
	"bycanistes_albotibialis":
	[
		268.1,
		132.8,
		1.17,
		.168,
		.086,
		.103,
		.188,
		.201,
		20.,
		"23253b",
		"232945",
		"242b47",
		"25263a",
		"d5b66f"
	],
	"bycanistes_bucinator":
	[
		232.2,
		113.7,
		1.02,
		.148,
		.073,
		.088,
		.157,
		.159,
		22.,
		"e4e3cd",
		"282744",
		"26243b",
		"231f35",
		"57414a"
	],
	"stephanoaetus_coronatus":
	[
		367.1,
		53.3,
		1.78,
		.258,
		.124,
		.144,
		.212,
		.202,
		15.5,
		"d3a36a",
		"48333c",
		"78422f",
		"563839",
		"332e3a"
	],
	"gypohierax_angolensis":
	[
		196.8,
		57.5,
		1.47,
		.184,
		.103,
		.117,
		.17,
		.18,
		18.3,
		"efeacf",
		"eee4ca",
		"f7eccd",
		"f7ebcc",
		"b6ad8f"
	],
	"icthyophaga_vocifer":
	[
		228.,
		58.4,
		1.99,
		.224,
		.117,
		.14,
		.206,
		.227,
		14.4,
		"9d4024",
		"362531",
		"f8f2d8",
		"fff3d8",
		"25273b"
	],
	"bostrychia_rara":
	[
		104.,
		120.1,
		.94,
		.193,
		.071,
		.086,
		.132,
		.144,
		27.4,
		"3f3240",
		"2d554f",
		"673d37",
		"553333",
		"786069"
	],
	"ardea_goliath":
	[
		228.6,
		198.8,
		2.19,
		.592,
		.154,
		.173,
		.325,
		.562,
		13.1,
		"934b36",
		"56637b",
		"ae5535",
		"943d30",
		"594144"
	],
	"ardea_purpurea":
	[
		113.2,
		125.9,
		1.4,
		.352,
		.09,
		.102,
		.202,
		.334,
		17.2,
		"733948",
		"4e5269",
		"ce8049",
		"652e2c",
		"e49a46"
	],
	"ephippiorhynchus_senegalensis":
	[
		280.8,
		288.1,
		2.51,
		.677,
		.153,
		.192,
		.314,
		.569,
		12.2,
		"f5f0e1",
		"143945",
		"14323f",
		"112634",
		"e6382e"
	],
	"ciconia_microscelis":
	[
		193.,
		152.8,
		1.72,
		.394,
		.1,
		.117,
		.201,
		.337,
		16.8,
		"202a40",
		"184543",
		"f1edd8",
		"f5ebcc",
		"514049"
	],
	"anhinga_rufa":
	[
		242.7,
		86.9,
		1.23,
		.136,
		.081,
		.094,
		.213,
		.355,
		19.6,
		"302b37",
		"2a2738",
		"945538",
		"834434",
		"eca144"
	]
}
var _k: int
var _radius: Vector3
var _face_size: float
var _crest: MeshInstance3D
var _jaw: MeshInstance3D
var _reach: float
var _neck_len: float
var _dark: Color
var _cape: Color
var _beak: Color
var _breast: Color
var _miter: Color
var _crown: Color
var _water := 0.


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_head.scale *= Vector3(1.12, 1.071, .91)
		_tail.scale.z *= .72
		for p in _hands:
			p.scale.x *= .871
	if _crest:
		_crest.scale = (
			Vector3.ONE
			* (.53 if juvenile else 1.)
			* Vector3(1., 1. + traits.z * .15, 1. + traits.y * .11)
		)
	_material.set_shader_parameter("pattern_shift", .0018)
	return Vector4(
		1., .69, float(juvenile), fposmod(traits.dot(Vector3(3.1, 1.8, 4.2)) + id.hash() % 289, TAU)
	)


func swim(depth: float):
	_water = smoothstep(0., .13, depth) if _k == DARTER else 0.


func build(id: String):
	var a: Array = SPEC[id]
	_k = SPEC.keys().find(id)
	_horn = _k <= TRUMPET
	_ibis = _k == SPOT
	_height = a[3]
	_half = a[2] * .5
	_radius = Vector3(a[4], a[5], a[6])
	_face_size = _radius.x * (.64 if _k <= EAGLE else .54)
	if _k == DARTER:
		_face_size *= .74
	_reach = a[1] * .001
	_neck_len = a[7]
	_breast = Color(a[9])
	_cape = Color(a[10])
	_miter = Color(a[11])
	_crown = Color(a[12])
	_beak = Color(a[13])
	_dark = _cape.darkened(.38)
	if juvenile and _k in [EAGLE, PALM, CROWN]:
		_crown = Color("b08d69")
		_miter = Color("a78467")
		_cape = Color("714835")
		_breast = Color("c09769")
	_chest = part(self, Vector3.UP * _height)
	ell(_chest, Vector3.ZERO, _radius, _breast, Vector3(.117, 0, 0), 16, 11)
	ell(
		_chest,
		Vector3.UP * _radius.y * .256,
		_radius * Vector3(1.02, .83, 1.02),
		_cape,
		Vector3(.058, 0, 0),
		16,
		10
	)
	_neck = part(_chest, Vector3(0, _radius.y * .255, -_radius.z * .668))
	_throat()
	_bill()
	_fan(a[0] * .001)
	for s: float in [-1., 1.]:
		_profile(s)
		_flight_feathers(s)
		_claws(s)
	_configure(id, _radius, a[8])
	_wader = _k >= SPOT
	_roost = not _wader


func _throat():
	var r := _radius.x
	var duck := _k >= GOLIATH
	var end := Vector3(0, _neck_len, -r * (1.11 if duck else .78))
	var turn := _k in [GOLIATH, PURPLE, DARTER]
	var radius := r * (.29 if turn else .53 if duck else .70)
	var path := [
		Vector3(0, -r * .09, r * .21),
		end * .27 - Vector3.BACK * r * .13,
		end * .55 + Vector3.BACK * (r if turn else .029),
		end * .81 + Vector3.BACK * r * (.91 if turn else .16),
		end
	]
	# Refine the S of the neck between five anatomical landmarks. Skin
	# and plumage follow the same curve, including at full extension.
	var widths := [r * .76, radius * 1.42, radius * 1.11, radius * .939, radius * .851]
	var line := []
	var girth := []
	for i in 4:
		for j in 4:
			var f := j * .25
			line.append(
				path[i].cubic_interpolate(
					path[i + 1], path[maxi(0, i - 1)], path[mini(4, i + 2)], f
				)
			)
			girth.append(lerpf(widths[i], widths[i + 1], f))
	line.append(end)
	girth.append(widths[-1])
	tube(_neck, line, girth, _miter, 13)
	ell(_neck, path[0], Vector3(r * .79, r * .671, r * .802), _miter)
	if _horn or _k == EAGLE:
		for j in 12:
			var a := j * .5236
			var p: Vector3 = path[0] + Vector3(sin(a), 0., cos(a)) * r * .79
			_feather(
				_neck,
				p,
				p + Vector3(0., -.62, .21) * r,
				r * Vector3(.23 * cos(a), 0, -.23 * sin(a)),
				_miter,
				_miter.darkened(.18)
			)
	if _k == EAGLE or _k == WOOL:
		for i in 17:
			var a := TAU * i / 17.
			var p := end * .39 + Vector3(cos(a), 0, sin(a)) * radius * 1.04
			_feather(
				_neck,
				p,
				p - Vector3(0, r * (.71 + .13 * sin(i)), r * .36),
				Vector3(-sin(a), 0, cos(a)) * r * .272,
				_miter,
				_miter.darkened(.112)
			)
	if turn:
		for s: float in [-1., 1.]:
			for side in [0, 1]:
				var detail := []
				var bands := []
				for j in range(2, line.size()):
					var axis: Vector3 = (
						(line[mini(j + 1, line.size() - 1)] - line[j - 1]).normalized()
					)
					var q := Vector3.RIGHT.cross(axis).normalized()
					detail.append(
						(
							line[j]
							+ (
								(Vector3.RIGHT * s * (.783 + .115 * side) - q * (.62 - .19 * side))
								* girth[j]
							)
						)
					)
					bands.append(girth[j] * (.161 if side == 0 else .093))
				tube(_neck, detail, bands, IVORY if side == 0 else INK, 6)
	if _k in [SPOT, CROWN]:
		for i in 7:
			for j in 8:
				var a: float = j * .339 - 1.14

				var p: Vector3 = line[i + 3] + Vector3(sin(a), 0, -cos(a)) * girth[i + 3]
				ell(
					_neck,
					p,
					Vector3(.0046, .0076, .0047) * r / .073,
					IVORY if _ibis else _dark,
					Vector3(.224, 0, -.34 * a),
					6,
					4
				)
	_head = part(_neck, end)
	var h := _face_size
	ell(_head, Vector3.ZERO, Vector3(.979, 1., 1.276) * h, _crown, Vector3(.13, 0, 0), 14, 10)
	ell(
		_head,
		Vector3(.0, h * .36, h * .138),
		Vector3(.95, .79, 1.218) * h,
		INK if _k in [WOOL, PURPLE] else _crown.lightened(.069),
		Vector3.ZERO,
		12,
		9
	)
	if _k in [CROWN, PURPLE, GOLIATH, TRUMPET]:
		_crest = part(_head, Vector3(0, h * .679, h * .372))
		for j in range(-3, 4):
			var tip: Vector3
			var length := 2.6 if _k == CROWN else 3.75 if _k == PURPLE else 1.95
			tip = (
				Vector3(
					.152 * j,
					(1.26 if _k == CROWN else .17) - .096 * abs(j),
					length - .42 * abs(j % 2)
				)
				* h
			)
			_feather(
				_crest, Vector3(.115 * j, -.17, 0) * h, tip, Vector3(h * .242, 0, 0), _dark, INK
			)


func _bill():
	var r := _face_size
	var c := Vector3(0, .081, -.777) * r
	var l := _reach
	var tip := Vector3(0, -.078, -1.) * l
	var thick := l * .09
	if _horn:
		tip.y = -.36 * l
		thick = l * .205
		tube(
			_head,
			[c, c + Vector3(0, .055, -.39) * l, c + Vector3(0, -.06, -.77) * l, c + tip],
			[thick, thick * .879, thick * .54, thick * .067],
			_beak,
			12
		)
		var tall := .37 if _k == THIGH else .433
		if juvenile:
			tall *= .52
		tube(
			_head,
			[
				c + Vector3(0, .184, .087) * l,
				c + Vector3(0, tall, -.274) * l,
				c + Vector3(0, .93 * tall, -.579) * l,
				c + Vector3(0, .147, -.744) * l
			],
			[thick * .63, Vector2(thick * .72, thick * .872), thick * .52, thick * .045],
			Color("edba57") if _k == THIGH else Color("413646"),
			12
		)
	elif _k <= EAGLE:
		thick = l * .345
		tip.y = -.46 * l
		tube(
			_head,
			[
				c,
				c + Vector3(0, .13, -.39) * l,
				c + Vector3(0, .045, -.786) * l,
				c + Vector3(0, -.143, -1.) * l,
				c + Vector3(0, -.46, -.94) * l
			],
			[thick, thick * .97, thick * .74, thick * .411, .0008],
			_beak,
			12
		)
		ell(
			_head,
			c + Vector3.UP * thick * .36,
			Vector3(1.118, .96, 1.31) * thick,
			GOLD if _k != PALM else RUSSET
		)
	elif _ibis:
		tip.y = -.466 * l
		tube(
			_head,
			[c, c + Vector3(0, -.03, -.373) * l, c + Vector3(0, -.18, -.73) * l, c + tip],
			[thick, thick * .89, thick * .63, thick * .257],
			_beak
		)
	else:
		if _k == SADDLE:
			tip.y = .048 * l
		tube(
			_head,
			[c, c.lerp(c + tip, .42), c + tip],
			[Vector2(thick * .81, thick), Vector2(thick * .49, thick * .73), thick * .023],
			_beak,
			9
		)
		if _k == SADDLE:
			tube(
				_head,
				[c + tip * .26, c + tip * .453, c + tip * .62],
				[thick * .951, thick * .797, thick * .643],
				INK,
				12
			)
			ell(
				_head,
				c + Vector3(0, .064, -.088) * l,
				Vector3(1., .79, 1.65) * thick,
				Color("ffd326")
			)
	_jaw = part(_head, c - Vector3.UP * thick * .844)
	var mid := tip * .467 + Vector3.UP * thick * (.83 if _horn or _ibis else .26)
	if _k in [CROWN, PALM, EAGLE]:
		mid.y = 0.
	var point := tip * .91 + Vector3.UP * thick * .76
	tube(
		_jaw,
		[Vector3.ZERO, mid, point],
		[thick * .548, thick * .414, thick * .081],
		_beak.darkened(.24),
		9
	)


func _profile(s: float):
	var h := _face_size
	var iris := (
		GOLD
		if _k not in [DARTER, WOOL, SPOT, THIGH, TRUMPET]
		else Color("67cec3") if _k in [DARTER, THIGH] else Color("b74434")
	)
	var at := Vector3(.926 * s, .184, -.322) * h
	if _k in [PALM, EAGLE, THIGH, TRUMPET, SADDLE]:
		var skin := (
			Color("df4836")
			if _k in [PALM, TRUMPET]
			else GOLD if _k == EAGLE else Color("396986") if _k == THIGH else INK
		)
		ell(
			_head,
			at - Vector3.UP * .11 * h,
			Vector3(.118, .483, .667) * h,
			skin,
			Vector3(.23, 0, 0)
		)
	if _k in [CROWN, PALM, EAGLE]:
		tube(
			_head,
			[
				Vector3(.814 * s, .32, -.987) * h,
				Vector3(1.048 * s, .43, -.378) * h,
				Vector3(.871 * s, .437, .32) * h
			],
			[.081 * h, .136 * h, .066 * h],
			_crown,
			7
		)
	if _k in [PURPLE, GOLIATH, DARTER]:
		tube(
			_head,
			[
				Vector3(.64 * s, .017, -.989) * h,
				Vector3(.99 * s, -.077, -.315) * h,
				Vector3(.899 * s, -.227, .581) * h
			],
			[h * .124, h * .094, h * .055],
			IVORY
		)
	if _k in [PALM, EAGLE, THIGH, TRUMPET, SADDLE]:
		at.x = s * h * 1.031
	var raptor := _k in [CROWN, PALM, EAGLE]
	if raptor:
		at.z -= h * .175
		at.y -= h * .048
		var cere := Vector3(0, .081, -.777) * h + Vector3(.348 * s, .189, -.137) * _reach
		fleck(_head, cere, Vector3(.89 * s, .19, -.41), Vector2(.095, .045) * _reach, INK)
	_eye(s, at, h * (.199 if _k in [SADDLE, GOLIATH] else .231), iris, raptor)
	if _k == THIGH:
		ell(
			_chest,
			Vector3(.49 * s, -.692, .251) * _radius,
			_radius * Vector3(.389, .481, .419),
			IVORY
		)
	if _k == CROWN:
		for row in range(5):
			var p := Vector3(.854 * s, -.341, .55 - row * .25) * _radius
			ell(_chest, p, Vector3(.008, .029, .012), _dark, Vector3(.31, 0, 0))


func _fan(length_m: float):
	_tail = part(_chest, Vector3(0, .109 * _radius.y, .606 * _radius.z))
	if not _draft.has(_tail):
		return
	for j in range(-5, 6):
		var end := Vector3(_radius.x * j * .152, -.007 * abs(j), length_m * (1. - .023 * abs(j)))
		var base := Vector3(_radius.x * .09 * j, 0, 0)
		var edge := Vector3(_radius.x * .23, 0, 0)
		var light := IVORY if _k in [THIGH, TRUMPET, EAGLE, CROWN] else _cape.lightened(.176)
		var body := light if _k == EAGLE else _dark
		_feather(_tail, base, end, edge, body, light)
		if _k == CROWN:
			for i in 4:
				var c := base.lerp(end, .088 + .183 * i) + Vector3.UP * .004
				_feather(_tail, c, c + Vector3.BACK * length_m * .143, edge * 1.124, _dark, INK)


func _flight_feathers(s: float):
	var v := _radius
	var pivot := Vector3(v.x * s * .641, v.y * .332, -v.z * .562)
	var fold := part(_chest, pivot)
	_fold.append(fold)
	var arm := part(_chest, pivot)
	var l := _half - absf(pivot.x)
	var hand := part(arm, Vector3(.48 * s, 0, -.045) * l)
	_arms.append(arm)
	_hands.append(hand)
	if not _draft.has(fold):
		return
	ell(
		fold,
		Vector3(.224 * s, -.056, .616) * v,
		v * Vector3(.36, .76, 1.058),
		_cape,
		Vector3(.121, 0, 0),
		13,
		9
	)
	for j in 8:
		for row in 3:
			var base := Vector3(.524 * s, .463 - .152 * j, .047 + j * .079 + .311 * row) * v
			var end := base + Vector3(-.23 * s, -.273, .448 + row * .142) * v
			var tip := _cape.lightened(.146 if (j + row) % 2 else .036)
			if _k == DARTER:
				tip = PEARL
			if _k == PALM and row > 0:
				tip = INK
			if _k == EAGLE and row == 0:
				tip = Color("783932")
			if _k == SADDLE and row == 1:
				tip = IVORY
			if _horn and row == 2:
				tip = IVORY
			_feather(
				fold, base, end, Vector3(.083 * s, .131, 0) * v, _dark if row > 0 else _cape, tip
			)
	var panel := INK if _k in [PALM, SADDLE] else _dark
	var bar := IVORY if _horn or _k in [SADDLE, PALM] else _cape
	ell(arm, Vector3(.212 * s, 0, .033) * l, Vector3(.31, .043, .166) * l, _cape)
	ell(hand, Vector3(.14 * s, 0, .074) * l, Vector3(.217, .032, .14) * l, _cape)
	for j in 11:
		var f := j * .1
		var edge := Vector3(s * .047, 0, 0) * l
		var a := Vector3(.454 * f * s, 0, -.038 * f) * l
		var b := Vector3((.053 + .575 * f) * s, -.012, .353 + .042 * sin(PI * f)) * l
		_feather(arm, a, b, edge, bar, panel)
		var u := Vector3(.015 * s, 0, .142 * f) * l
		var vtip := Vector3(s * (.52 - .298 * f * f), -.023 * f, .047 + .429 * f) * l
		_feather(hand, u, vtip, Vector3(-s * f * .041, 0, .041) * l, bar, INK if j % 2 else panel)
		if _k == CROWN:
			for k in 3:
				var p := u.lerp(vtip, .31 + .18 * k) + Vector3.UP * .004
				_feather(
					hand,
					p,
					p + (vtip - u) * .135,
					Vector3(-s * f * .049, 0, .05) * l,
					Color("c19974"),
					IVORY
				)


func _claws(s: float):
	var bone := part(self, Vector3.ZERO)
	var shin := part(self, Vector3.ZERO)
	var paw := part(self, Vector3.ZERO)
	_thighs.append(bone)
	_shins.append(shin)
	_feet.append(paw)
	if not _draft.has(paw):
		return
	var foot := _radius.x
	var col := (
		GOLD
		if _k in [CROWN, PALM, EAGLE]
		else Color("b34438") if _k in [SADDLE, WOOL, SPOT] else Color("625451")
	)
	tube(
		bone,
		[Vector3.ZERO, Vector3.DOWN * .055, Vector3.DOWN * .1],
		[.258 * foot, .104 * foot, .074 * foot],
		col if _k >= GOLIATH else _breast
	)
	tube(
		shin,
		[Vector3.ZERO, Vector3.DOWN * .051, Vector3.DOWN * .1],
		[.081 * foot, .052 * foot, .069 * foot],
		col
	)
	for j in range(-1, 3):
		var toe := (
			Vector3(.39 * j, .002, -.869 + absf(j) * .222) * foot
			if j < 2
			else Vector3(0, 0, .41) * foot
		)
		tube(
			paw,
			[Vector3.ZERO, toe * .46 + Vector3.UP * .009, toe * .835],
			[.057 * foot, .047 * foot, .028 * foot],
			col
		)
		tube(
			paw,
			[toe * .826, toe * .94 + Vector3.UP * .003, toe + Vector3.DOWN * .006],
			[.037 * foot, .028 * foot, .0006],
			INK
		)


func _posture(t: float, idle: float, alert: float, flight: float):
	var feeding := appetite * idle * smoothstep(-.51, .84, sin(t * 1.7))
	var reach: float = 1.43 if _wader else .77
	_chest_turn.x -= feeding * (.146 if _wader else .22)
	_neck_turn.x += .056 * alert - feeding * reach
	_neck_turn.x -= flight * (.71 if _k in [GOLIATH, PURPLE] else 1.19 if _wader else .594)
	_head_turn.x -= feeding * (.94 if _wader else .711)
	if _k == EAGLE:
		_head_turn.x += .532 * alert
	if _k == PURPLE:
		_head_turn.x += .79 * alert * (1. - flight)
	if _k == DARTER:
		_neck_turn.x += .21 * _water
		_head_turn.x += .19 * _water
	var call := smoothstep(.75, .99, sin(3. * t)) * alert
	_jaw.rotation.x = -.19 * feeding - .227 * call
	if _crest:
		_crest.rotation.x = -.507 * alert + .11 * sin(t * 3.)
	_tail_turn.x += .126 * (1. - flight)
