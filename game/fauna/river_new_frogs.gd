extends "res://fauna/river_new_skin.gd"
## SVL, chest breadth as a fraction of SVL, dorsal field, flanks, flash colour,
## dorsal marking. Pipids have heads like low wedges and dorsal eyes.
enum { SPECKLE, MASK, MIRROR, LINES, MARBLE, SADDLE, PLAIN, CHEVRON }
const SPEC := {
	"hymenochirus_boulengeri": [.031, .45, "857d66", "595052", "bfa06c", SPECKLE],
	"xenopus_petersii": [.073, .54, "645b43", "a68e6d", "d2ba8f", MARBLE],
	"xenopus_epitropicalis": [.048, .51, "786d53", "998772", "d9bc95", SADDLE],
	"phrynobatrachus_auritus": [.031, .53, "9c7650", "674638", "d4a443", MASK],
	"afrixalus_equatorialis": [.025, .475, "e3c958", "916637", "fff0a0", MIRROR],
	"afrixalus_fulvovittatus": [.028, .50, "f6e491", "8c4b35", "ffb434", LINES],
	"afrixalus_laevis": [.024, .455, "dfdf9d", "b9c687", "fff4ce", PLAIN],
	"hyperolius_langi": [.029, .49, "90bd57", "2c7967", "ffd66a", SADDLE],
	"hyperolius_platyceps": [.030, .557, "c6a579", "714a42", "f7c768", MARBLE],
	"hyperolius_rossii": [.028, .502, "92c862", "399b66", "ef914d", PLAIN],
	"leptopelis_christyi": [.048, .54, "b27649", "604237", "f4bc66", CHEVRON],
	"leptopelis_millsoni": [.066, .59, "79a155", "426251", "ffd77a", MARBLE],
	"arthroleptis_variabilis": [.035, .53, "a56749", "6e423e", "d89948", CHEVRON]
}
var _water: bool
var _climb: bool
var _call: MeshInstance3D
var _upper: Array[MeshInstance3D] = []
var _lower: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _h: float
var _w: float
var _rate: float
var _timbre: float


func build(id: String):
	var index := SPEC.keys().find(id)
	_water = index < 3
	_climb = index in range(4, 12)
	_rate = 3.21 + .28 * (index % 7) + .36 * traits.z
	_timbre = .68 if index == 9 else .417 if _climb else .26
	var spec: Array = SPEC[id]
	measure(spec[0])
	_w = spec[1] * .5
	_h = .13 if _water else .172 if index == 8 else .202
	var back := Color(spec[2])
	var side := Color(spec[3])
	if juvenile:
		back = back.lerp(Color("bcad65"), .176)
		side = side.lerp(Color("94874d"), .194)
	var tips := Color(spec[4])
	var pattern: int = spec[5]
	var trim := side.darkened(.49)
	var belly := BONE.lerp(side, .26)
	var w := _w
	var h := _h
	_torso = part(self, Vector3.UP * h * 1.18)
	hide_strip(
		_torso,
		[
			Vector4(-.32, 0, .67 * w, .54 * h),
			Vector4(-.14, 0, .93 * w, .89 * h),
			Vector4(.047, 0, w, h),
			Vector4(.227, 0, w * .89, h * .95),
			Vector4(.396, -.014, w * .57, h * .58),
			Vector4(.49, -.026, w * .18, h * .26)
		],
		belly,
		side,
		back
	)
	_head = part(_torso, Vector3(0, .033, -.158))
	hide_strip(
		_head,
		[
			Vector4(-.343, -.022, w * .23, h * .17),
			Vector4(-.307, -.021, w * .67, h * .39),
			Vector4(-.209, .004, w * .942, h * .70),
			Vector4(-.118, .004, w, h * .786),
			Vector4(.032, 0, w * .84, h * .71)
		],
		belly,
		side,
		back,
		20
	)
	_call = part(_head, Vector3(0, -.036, -.135))
	ell(_call, Vector3(0, -.069, -.028), Vector3(w * .75, .089, .134), belly)
	# Crescent jaw-line and parotoid ridges on the cheeks.
	for s: float in SIDES:
		var x := w * s
		tube(
			_head,
			[
				Vector3(0, -.04, -.343),
				Vector3(.64 * x, -.044, -.307),
				Vector3(.942 * x, -.047, -.206),
				Vector3(1.01 * x, -.029, -.115),
				Vector3(.94 * x, -.019, -.036)
			],
			[.005, .0075, .009, .009, .003],
			trim
		)
		ell(_head, Vector3(x * .335, .033, -.307), Vector3(.011, .009, .016), INK)
		var socket := Vector3((.62 if _water else .78) * x, h * .584, -.171)
		var r := .045 if _water else .091 if index in [10, 11] else .078
		if not _water:
			ell(_head, Vector3(x * .936, .029, -.017), Vector3(.022, .052, .053), trim)
			ell(_head, Vector3(x * .965, .032, -.019), Vector3(.021, .045, .045), side)
		ell(_head, socket, Vector3(.96, 1.21, 1.29) * r, back)
		sculpt_eye(
			_head,
			socket + Vector3(.47 * s, .209, -.13) * r,
			r,
			Vector3(.48 * s, .782, -.34) if _water else Vector3(.79 * s, .28, -.52),
			Color("de9d46") if index % 3 else Color("dcca94"), Vector3(.97, .97, .0),
			Vector2(.36, .84) if index in [4, 5, 6, 10, 11] else Vector2(.86, .43), not _water
		)
		if not _water:
			tube(
				_head,
				[socket + Vector3(.99 * s, .44, .65) * r,
				 socket + Vector3(.54 * s, 1.31, .29) * r,
				 socket + Vector3(.074 * s, 1.23, -.58) * r,
				 socket + Vector3(.14 * s, .68, -1.07) * r],
				[.04 * r, .134 * r, .116 * r, .024 * r], trim.lerp(back, .42), 5
			)
		if pattern in [MASK, LINES, MIRROR, SADDLE]:
			tube(
				_head,
				[
					Vector3(.48 * x, .003, -.326),
					socket + Vector3(r * .81 * s, -.025, 0),
					Vector3(.98 * x, .03, -.073),
					Vector3(.871 * x, .034, .054)
				],
				[.009, .039, .047, .013],
				trim
			)
		# Traces follow the arched contour of the individual back.
		for row in 2:
			var path: Array = []
			var widths: Array = []
			for j in 9:
				var k := j / 8.
				var z: float = k * .536 - .18
				var taper := 1. - .38 * smoothstep(.05, .447, z)
				var f: float = (
					(.34 if row == 0 else .80)
					+ (.058 * sin(j * 1.55 + row) if pattern == MARBLE else 0.)
				)
				var pt := Vector3(f * x * taper, h * sqrt(1. - f * f) * taper, z)
				path.append(pt)
				widths.append((.024 if row == 0 else .031) * (.57 + .43 * sin(k * PI)))
				if pattern in [MARBLE, SPECKLE, MASK] and (j + row) % 3 != 0:
					var b := .018 + .014 * sin(j * 3.72 + row)
					ell(_torso, pt, Vector3(b, .016, b * 1.21), trim, Vector3.ZERO, 6, 4)
			if pattern == LINES or (row == 1 and pattern in [MIRROR, MASK, SADDLE]):
				tube(_torso, path, widths, trim if pattern == LINES else tips, 7)
		if pattern == CHEVRON:
			for j in 2:
				tube(
					_torso,
					[
						Vector3(0, h * .992, .099 + j * .16),
						Vector3(.46 * x, h * .899, .016 + j * .16),
						Vector3(.927 * x, .071, -.035 + j * .16)
					],
					[.023, .036, .022],
					trim
				)
		if pattern == SADDLE:
			ell(_torso, Vector3(.34 * x, h * .88, .092), Vector3(.062, .034, .183), trim)
		for hind in [false, true]:
			var thigh := part(self, Vector3.ZERO)
			var shank := part(self, Vector3.ZERO)
			var pad := part(self, Vector3.ZERO)
			_upper.append(thigh)
			_lower.append(shank)
			_feet.append(pad)
			limb(thigh, .087 if hind else .046, back if hind else side)
			limb(shank, .065 if hind else .038, back)
			if hind and pattern not in [MIRROR, PLAIN, LINES]:
				for b in 3:
					ell(
						shank,
						Vector3(0, 0, .21 + b * .254),
						Vector3(.072, .071, .045),
						trim,
						Vector3.ZERO,
						7,
						4
					)
			var fan := 5 if hind else 4
			var prev := Vector3.ZERO
			for j in fan:
				var angle: float = (j - (fan - 1.) * .5) * .29
				var point := (
					Vector3(sin(angle), 0, -cos(angle))
					* (.324 if hind else .163)
					* (.96 - absf(angle) * .38)
				)
				tube(
					pad,
					[Vector3.ZERO, point * .54 + Vector3.UP * .021, point],
					[.016, .014, .008],
					side if _water else tips,
					6
				)
				if _climb:
					ell(pad, point, Vector3(.023, .013, .026), tips, Vector3.ZERO, 7, 4)
				if (_water and (hind or index == 0)) and j:
					tri(pad, Vector3.ZERO, prev * .77, point * .77, side)
				if _water and hind and j < 3:
					tube(pad, [point * .82, point * 1.07], [.012, .001], INK, 5)
				prev = point


func animate(t: float, phase: float, m: float, alert: float, _flight: float):
	var swim_amt := 1. if _water else _depth
	var leap := maxf(0., jump_phase)
	var arc := sin(PI * leap)
	var stretch := smoothstep(0., .3, leap) * (1. - smoothstep(.51, .955, leap))
	var step := m * (1. - swim_amt) if jump_phase < 0. else 0.
	var kick := m * swim_amt * (.5 + .5 * sin(phase - .32))
	var breath := sin(t * _rate)
	var call := (
		0. if _water else pow(maxf(0., sin(t * 2.6 + traits.y)), 4.) * (1. - alert) * (1. - m)
	)
	_torso.position.y = _h * (1.18 + .24 * alert - .109 * compression + .042 * breath) + arc * .058
	_torso.rotation = Vector3(
		.079 + .125 * alert + arc * (.47 - .87 * leap) - .08 * swim_amt,
		-.091 * step * sin(phase),
		.058 * step * cos(phase)
	)
	_head.rotation = Vector3(
		-.053 + breath * .035 - .112 * appetite,
		.121 * sin(1.99 * t + traits.x) * (1. - m),
		.06 * breath
	)
	_call.scale = Vector3(
		.88 + .192 * call,
		(.59 if _water else .83) + .074 * breath + _timbre * call,
		.91 + .184 * call
	)
	for i in 4:
		var s: float = SIDES[i / 2]
		var rear := i % 2 == 1
		var f := phase + (PI if (i in [1, 2]) else 0.)
		var lift := step * maxf(0., sin(f))
		var root := _torso.transform * Vector3(_w * s * .64, -.025, .311 if rear else -.126)
		var toe := Vector3(
			s * (.356 if rear else .274),
			(.042 if rear else .025) + lift * .136,
			(.423 if rear else -.258) + cos(f) * step * .142
		)
		var elbow := Vector3(
			s * (.369 if rear else .282),
			.128 + lift * .067,
			(.056 if rear else -.092) + cos(f) * step * .078
		)
		if rear:
			# Extend knee and ankle behind the body, then collect both for touchdown.
			var reach := maxf(stretch, kick)
			elbow = elbow.lerp(Vector3(.27 * s, .146, .598), reach)
			toe = toe.lerp(Vector3(.234 * s, .135, .994), reach)
			toe.y += arc * .067
			_feet[i].rotation = Vector3(-.104 * lift, .08 * s + reach * PI * s, 0)
		else:
			toe.z += .233 * swim_amt - .123 * arc
			toe.y += .102 * swim_amt + .043 * arc
			elbow.y += .085 * swim_amt
			_feet[i].rotation = Vector3(-.15 * lift, -.39 * s, 0)
		joint(_upper[i], root, elbow)
		joint(_lower[i], elbow, toe)
		_feet[i].position = toe
