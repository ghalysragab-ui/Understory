extends "res://fauna/river_new_skin.gd"
## Labeobarbus. Forked fin webs radiate from the last caudal joint.
# Total length, body depth fraction, head fraction, scale, shoulder, fins.
const SPEC := {
	"labeobarbus_macroceps": [.298, .302, .31, "639688", "dbbf78", "bf6447"],
	"labeobarbus_caudovittatus": [.347, .241, .218, "548491", "c9dbd0", "e99558"],
	"labeobarbus_mawambiensis": [.298, .231, .223, "468281", "cebd83", "bb5541"],
	"labeobarbus_longidorsalis": [.321, .269, .234, "717547", "c1ad66", "df8d4b"],
}
var _stalk: MeshInstance3D
var _jaw: MeshInstance3D
var _pectorals: Array[MeshInstance3D] = []
var _gills: Array[MeshInstance3D] = []
var _grazer := false
var _beat := 0.


func build(id: String):
	var spec: Array = SPEC[id]
	measure(spec[0])
	_beat = 4.1 + SPEC.keys().find(id) * .47
	_grazer = id == "labeobarbus_longidorsalis"
	var stripe := id == "labeobarbus_caudovittatus"
	var top := Color(spec[3])
	var side := Color(spec[4])
	var fin := Color(spec[5])
	if juvenile:
		fin = fin.lerp(side, .49)
	var h: float = spec[1] * .5
	var w := .102 if h > .135 else .091
	var seam: float = spec[2] - .5
	_torso = part(self, Vector3.ZERO)
	hide_strip(
		_torso,
		[
			Vector4(seam - .04, 0, w * .73, h * .66),
			Vector4(seam, .003, w * .91, h * .86),
			Vector4(-.137, 0, w, h),
			Vector4(-.014, .006, .88 * w, .95 * h),
			Vector4(.112, .012, .63 * w, h * .72),
			Vector4(.167, .012, w * .42, h * .57)
		],
		BONE,
		side,
		top,
		22
	)
	# Interrupted rows of scales, laid on the actual taper of the flanks.
	for s: float in _draft_sides():
		for row in range(-2, 4):
			var f := row * .172
			for i in 13:
				var z := seam + .02 + i * .031 + .015 * (row % 2)
				if z > .132:
					break
				var k := smoothstep(-.151, .223, z)
				var x := w * (.995 - .60 * k) * sqrt(1. - f * f)
				var y := .011 * k + h * (1. - .42 * k) * f
				var c := side.lerp(top, .24 + .25 * f + .12 * cos(i + row))
				if row == 0:
					c = INK.lerp(top, .36)
				var at := Vector3(x * s, y, z)
				tri(
					_torso,
					at + Vector3(-.003 * s, .014, -.011),
					at + Vector3(.002 * s, .002, .012),
					at + Vector3(-.003 * s, -.012, -.008),
					c
				)
				if (i + row) % 3 == 0:
					ell(_torso, at, Vector3(.003, .003, .011), BONE, Vector3(0, .1 * s, 0), 5, 3)
	_head = part(_torso, Vector3(0, 0, seam + .013))
	var n: float = spec[2]
	var lip: float = -.36 * h if _grazer else -.19 * h
	hide_strip(
		_head,
		[
			Vector4(-n, lip, w * .33, h * .096),
			Vector4(-n * .91, lip, w * .51, h * .29),
			Vector4(-n * .48, .004, w * .89, h * .72),
			Vector4(-n * .14, .001, w * .986, h * .9),
			Vector4(.017, 0, w * .867, h * .71)
		],
		BONE,
		side,
		top,
		18
	)
	_jaw = part(_head, Vector3(0, lip, -n * .59))
	ell(_jaw, Vector3(0, -.023, -n * .19), Vector3(.044, .018, n * .236), side)
	ell(_jaw, Vector3(0, -.016, -n * .417), Vector3(.037, .009, .011), Color("d68168"))
	for s: float in SIDES:
		var g := part(_head, Vector3(w * .842 * s, 0, -n * .38))
		_gills.append(g)
		ell(g, Vector3(.006 * s, .002, .04), Vector3(.015, h * .73, n * .223), top.lerp(INK, .39))
		ell(g, Vector3(.009 * s, .009, .032), Vector3(.018, h * .68, n * .217), top.lerp(side, .58))
		tube(
			g,
			[
				Vector3(.018 * s, h * .54, .023),
				Vector3(.028 * s, .012, .052),
				Vector3(.022 * s, -h * .39, .034)
			],
			[.002, .004, .001],
			side.lightened(.344),
			5
		)
		# Paired nasal openings and the reflective lower edge of the gill cover.
		fleck(
			_head, Vector3(w * .535 * s, h * .034, -n * .838), Vector3(s * .65, .61, -.29),
			Vector2(.01, .005), DARK
		)
		for i in 4:
			var a := .236 * i
			var spot := Vector3(s * (.022 - a * a * .014), -.064 * a, .027 - a * .06)
			fleck(g, spot, Vector3(s, -.24 * a, -.2), Vector2(.007, .0046), BONE, -.53 * s)
		sculpt_eye(
			_head, Vector3(w * .82 * s, h * .193, -n * .626), .031,
			Vector3(.94 * s, .09, -.327), HONEY, Vector3(.97, .97, 0), Vector2(.66, .66), false
		)
		tube(
			_jaw,
			[
				Vector3(.028 * s, -.005, -n * .41),
				Vector3(.046 * s, -.031, -n * .32),
				Vector3(.055 * s, -.047, -n * .18)
			],
			[.005, .003, .0007],
			side.darkened(.47),
			5
		)
		var shoulder := part(_torso, Vector3(w * .87 * s, -h * .37, seam + .033))
		_pectorals.append(shoulder)
		_web(
			shoulder,
			Vector3.ZERO,
			Vector3(s * .046, -.022, .131),
			Vector3(s * .031, -.071, .088),
			fin
		)
		_web(
			_torso,
			Vector3(.026 * s, -h * .78, -.043),
			Vector3(.055 * s, -h * 1.26, .023),
			Vector3(.033 * s, -h * .91, .085),
			fin
		)
	_web(
		_torso,
		Vector3(0, -h * .67, .112),
		Vector3(0, -h * 1.01, .194),
		Vector3(0, -h * .54, .198),
		fin
	)
	var root := Vector3(0, h * .89, -.143 if _grazer else -.063)
	_web(
		_torso,
		root,
		Vector3(0, h * 1.8, -.089 if _grazer else -.008),
		Vector3(0, h * .75, .166 if _grazer else .106),
		top.darkened(.28),
		Vector3(0, h * .8, .117 if _grazer else .067)
	)
	_stalk = part(_torso, Vector3(0, .012, .121))
	hide_strip(
		_stalk,
		[
			Vector4(0., 0., .037, h * .61),
			Vector4(.07, 0, .036, h * .508),
			Vector4(.19, -.008, .016, h * .344),
			Vector4(.222, -.01, .018, h * .41)
		],
		side,
		side,
		top
	)
	_tail = part(_stalk, Vector3(0, -.008, .193))
	for s: float in SIDES:
		_web(
			_tail,
			Vector3(0, .02 * s, 0),
			Vector3(0, s * .145, .185),
			Vector3(0, 0, .089),
			fin,
			Vector3(0, 0, .012)
		)
		if stripe:
			ell(
				_stalk,
				Vector3(s * .024, -.003, .153),
				Vector3(.007, .027, .068),
				INK,
				Vector3(0, -s * .123, 0)
			)
			tri(
				_tail,
				Vector3(s * .004, 0, 0),
				Vector3(s * .004, .087 * s, .123),
				Vector3(s * .004, .018 * s, .044),
				INK
			)


func _web(p: MeshInstance3D, start: Vector3, a: Vector3, b: Vector3, c: Color, heel := Vector3.INF):
	if not _draft.has(p):
		return
	if not heel.is_finite():
		heel = start
	for i in 7:
		var f := i / 7.
		var g := (i + 1) / 7.
		var u := start.lerp(heel, f)
		var v := start.lerp(heel, g)
		var x := a.lerp(b, f).lerp(u, .107 * sin(PI * f))
		var y := a.lerp(b, g).lerp(v, .107 * sin(PI * g))
		tri(p, u, x, y, c.darkened(.037 * i))
		if start != heel:
			tri(p, u, y, v, c)
		tube(p, [u, x], [.0032, .0013], c.lightened(.32), 4)


func animate(t: float, phase: float, motion: float, alert: float, _flight: float):
	var a := phase + sin(t * _beat) * .31 * (1. - motion)
	var wave := .18 + .43 * motion
	_torso.rotation = Vector3(
		-.06 * alert - (.31 if _grazer else .137) * appetite,
		.24 * wave * sin(a),
		.053 * sin(a - .7)
	)
	_head.rotation.y = -.29 * wave * sin(a)
	_stalk.rotation.y = wave * sin(a - 1.17)
	_tail.rotation.y = wave * 1.16 * sin(a - 2.1)
	var breath := sin(t * (_beat + 3. * motion))
	_jaw.rotation.x = -.12 - .084 * breath - .14 * appetite
	for i in 2:
		var s := i * 2. - 1.
		_gills[i].rotation.y = s * (.04 + .065 * breath)
		_pectorals[i].rotation.y = s * (.35 + .31 * sin(t * _beat + s * .41)) * (1. - .64 * motion)
