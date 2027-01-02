extends "res://fauna/river_new_skin.gd"
## Squamates and chelonians share a low sprawling gait, with different
## toes, shell sections, tails and feeding reach.
enum { OWEN, LEAF, SKINK, MONITOR, HINGE, SOFT }
# Overall length, trunk half width, trunk half height, rump, chest, colour.
const SPEC := {
	"trioceros_oweni": [.31, .069, .129, .013, -.269, "749747", "b2c46b", "31705b"],
	"rhampholeon_boulengeri": [.071, .124, .155, .302, -.23, "98704c", "c39658", "553a39"],
	"trachylepis_striata": [.211, .064, .057, .012, -.279, "654137", "bf9465", "383039"],
	"varanus_niloticus": [1.53, .065, .067, .011, -.279, "393e46", "ecc362", "232238"],
	"kinixys_erosa": [.39, .314, .198, .391, -.32, "67413a", "c58b4a", "362432"],
	"trionyx_triunguis": [.92, .291, .092, .372, -.242, "717458", "cac68a", "354d46"]
}
var _kind: int
var _turtle: bool
var _climber: bool
var _legs: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _forearms: Array[MeshInstance3D] = []
var _turns: Array[MeshInstance3D] = []
var _orbs: Array[MeshInstance3D] = []
var _neck: MeshInstance3D
var _snout: MeshInstance3D
var _w: float
var _h: float
var _front: float
var _rear: float
var _chest: float


func build(id: String):
	_kind = SPEC.keys().find(id)
	_turtle = _kind >= HINGE
	_climber = _kind in [OWEN, LEAF]
	var spec: Array = SPEC[id]
	measure(spec[0])
	_w = spec[1]
	_h = spec[2]
	_rear = spec[3]
	_front = spec[4]
	var base := Color(spec[5])
	var light := Color(spec[6])
	var dark := Color(spec[7])
	var back := base.lerp(light, .245 if juvenile else .042)
	_chest = _h * (1.27 if _turtle else 1.53)
	var a := _front
	var z := _rear
	var m: float = (z + a) * .5
	var b := _w
	var h := _h
	_torso = part(self, Vector3.UP * _chest)
	if _turtle:
		hide_strip(
			_torso,
			[
				Vector4(a, 0, b * .33, h * .3),
				Vector4(a + .04, .0, b * .66, h * .61),
				Vector4(m, 0, b, h),
				Vector4(z - .071, 0, b * .77, h * .71),
				Vector4(z, -.013, b * .15, h * .18)
			],
			light,
			dark,
			base,
			18
		)
		_shell(m, (z - a) * .52, back, light, dark)
	else:
		hide_strip(
			_torso,
			[
				Vector4(a, 0, b * .53, h * .51),
				Vector4(lerpf(a, m, .44), 0, b * .821, h * .883),
				Vector4(m, .0, b, h),
				Vector4(lerpf(m, z, .72), -.003, b * .781, h * .744),
				Vector4(z, -.01, b * .45, h * .463)
			],
			light,
			base,
			back
		)
		for s: float in _draft_sides():
			for i in 10:
				var f := .048 + .10 * i
				var q := 1. - .39 * pow((f - .5) * 2., 2)
				var at := Vector3(b * s * q, 0, lerpf(a, z, f))
				match _kind:
					SKINK:
						for j in [-1, 1]:
							ell(
								_torso,
								at + Vector3(-.004 * s, j * .029 * q, 0),
								Vector3(.008, .007, .025),
								BONE,
								Vector3.ZERO,
								8,
								4
							)
							ell(
								_torso,
								at + Vector3(-.006 * s, j * .014 * q, 0),
								Vector3(.01, .007, .025),
								dark,
								Vector3.ZERO,
								8,
								4
							)
					MONITOR:
						for j in 4:
							var rad := j * .406
							var spot := Vector3(at.x * cos(rad), sin(rad) * q * h, at.z)
							ell(
								_torso,
								spot,
								Vector3.ONE * (.009 if (i + j) % 3 else .004),
								light,
								Vector3.ZERO,
								7,
								4
							)
					_:
						var band := []
						for j in range(-3, 5):
							var p := at
							p.x *= cos(j * .239) * .985
							p.y = h * q * sin(j * .239)
							p.z += .006 * j
							band.append(p)
						tube(
							_torso,
							band,
							[.002, .009, .012, .012, .011, .01, .007, .002],
							dark if i % 2 else light,
							6
						)
						ell(
							_torso,
							at + Vector3(.002 * s, .021 * sin(i), 0),
							Vector3(.008, .008, .022),
							BONE if _kind == OWEN else base,
							Vector3.ZERO,
							6,
							4
						)
						tri(
							_torso,
							Vector3(0, h * q - .026, at.z - .026),
							Vector3(0, h * q + .009, at.z),
							Vector3(0, h * q - .023, at.z + .018),
							dark
						)
	_neck = part(_torso, Vector3(0, 0, a + .04))
	var wide := .078 if _turtle else .047
	var end := Vector3(0, .029 if _climber else -.009, -.423 - a)
	if _kind == LEAF:
		end.z += .06
	tube(_neck, [Vector3.ZERO, end * .53, end], [wide, wide * .87, wide * .71], back, 11)
	_head = part(_neck, end)
	var width: float = [.068, .104, .054, .046, .071, .067][_kind]
	var r := width
	hide_strip(
		_head,
		[
			Vector4(-.106, -.011, r * .31, .31 * r),
			Vector4(-.084, -.006, .67 * r, .55 * r),
			Vector4(-.039, .004, r, .91 * r),
			Vector4(.008, 0, r, .87 * r),
			Vector4(.043, -.006, .64 * r, .51 * r)
		],
		light,
		base,
		back
	)
	if _climber:
		tube(
			_head,
			[Vector3(0, .017, .003), Vector3(0, r * .9, .024), Vector3(0, r * 1.38, .058)],
			[r * .91, r * .67, r * .12],
			back
		)
		if _kind == LEAF:
			tube(_head, [Vector3(0, .004, -.081), Vector3(0, .024, -.126)], [.028, .001], light)
	for s: float in SIDES:
		tube(
			_head,
			[
				Vector3(0, -.021, -.106),
				Vector3(r * .71 * s, -.016, -.082),
				Vector3(r * s, -.011, -.02),
				Vector3(.948 * r * s, -.009, .01)
			],
			[.003, .004, .004, .002],
			INK
		)
		if _climber:
			var globe := part(_head, Vector3(s * r * .74, r * .421, -.041))
			_orbs.append(globe)
			ell(globe, Vector3.ZERO, Vector3.ONE * r * .531, dark)
			ell(globe, Vector3(s * r * .133, 0, 0), Vector3.ONE * r * .48, light)
			# Painted scale rays move with each independent turret.
			for i in 12:
				var angle := TAU * i / 12.
				var axis := Vector3(0, cos(angle), sin(angle)) * r
				var root := Vector3(.556 * s, 0., 0.) * r + axis * .234
				var tip := Vector3(.337 * s, 0., 0.) * r + axis * .441
				tri(globe, root, root + axis.cross(Vector3.RIGHT) * .081, tip, dark if i % 3 else back)
			sculpt_eye(
				globe, Vector3(s * r * .573, 0, -.008), r * .209, Vector3(.97 * s, 0, -.24),
				base, Vector3(.951, .951, .0), Vector2(.64, .64), false
			)
		else:
			sculpt_eye(
				_head, Vector3(s * r * .85, r * .347, -.044), r * .264,
				Vector3(.82 * s, .263, -.48), HONEY, Vector3(1.07, .96, .07), Vector2(.611, .673)
			)
		fleck(
			_head, Vector3(s * r * .57, r * .255 - .006, -.085), Vector3(.65 * s, .55, -.51),
			Vector2(.087, .053) * r, INK
		)
		if _kind in [SKINK, MONITOR]:
			tube(
				_head,
				[Vector3(s * r, .012, -.024), Vector3(s * r * .86, 0, .022)],
				[.009, .006],
				dark
			)
		if _kind == OWEN:
			var length := .03 if juvenile else .122
			tube(
				_head,
				[
					Vector3(s * .036, .04, -.052),
					Vector3(s * .034, .051, -.057 - length * .59),
					Vector3(s * .026, .068, -.057 - length)
				],
				[.012, .008, .0005],
				BONE
			)
		for rear in [false, true]:
			_paw(s, rear, base, light, dark)
	if _kind == OWEN:
		tube(
			_head,
			[
				Vector3(0, .014, -.087),
				Vector3(0, .031, -.099 if juvenile else -.126),
				Vector3(0, .045, -.108 if juvenile else -.207)
			],
			[.013, .009, .001],
			BONE
		)
	if _kind == SOFT:
		tube(_head, [Vector3(0, 0, -.079), Vector3(0, -.014, -.134)], [.031, .016], base)
		for s: float in SIDES:
			ell(_head, Vector3(.008 * s, -.012, -.134), Vector3.ONE * .005, INK)
	_snout = part(_head, Vector3(0, -.02, -.101))
	if _turtle:
		ell(_snout, Vector3(0, -.014, .046), Vector3(.046, .021, .047), light)
	else:
		tube(_snout, [Vector3.ZERO, Vector3.FORWARD * .101], [.005, .003], Color("bc4856"))
		if _climber:
			ell(_snout, Vector3.FORWARD * .11, Vector3(.011, .011, .028), Color("db8c65"))
		else:
			for s: float in SIDES:
				tube(
					_snout,
					[Vector3.FORWARD * .101, Vector3(.018 * s, .002, -.14)],
					[.003, .0006],
					Color("dc6683"),
					5
				)
	var count: int = [13, 5, 8, 11, 2, 3][_kind]
	var step: float = [.051, .049, .065, .047, .044, .041][_kind]
	var parent := _torso
	for i in count:
		var p := part(parent, Vector3(0, -.006, z - .02) if i == 0 else Vector3.BACK * step)
		var rad := minf(.061, b * .567)
		var next := rad * (1. - .93 * (i + 1.) / count)
		tube(
			p,
			[Vector3.FORWARD * step * .192, Vector3.BACK * step * .5, Vector3.BACK * step * 1.195],
			[next + rad / count, next + rad / count * .61, next],
			back if i % 2 or _kind != MONITOR else light,
			9
		)
		_turns.append(p)
		parent = p


func _paw(s: float, hind: bool, base: Color, light: Color, ink: Color):
	var up := part(self, Vector3.ZERO)
	var lo := part(self, Vector3.ZERO)
	var paw := part(self, Vector3.ZERO)
	_legs.append(up)
	_forearms.append(lo)
	_feet.append(paw)
	if not _draft.has(paw):
		return
	var r := .063 if _turtle else .024 if _kind != LEAF else .039
	limb(up, r * 1.24 if hind else r, base)
	limb(lo, r * .86, base)
	for i in 3:
		ell(
			lo,
			Vector3(0, r * .7, .21 + i * .23),
			Vector3(r * .61, r * .29, .092),
			light,
			Vector3.ZERO,
			6,
			4
		)
	var reach := .108 if _turtle else .073
	ell(paw, Vector3.FORWARD * reach * .21, Vector3(r, .52 * r, r), base)
	for j in range(-2, 3):
		var z := reach * (1. - absf(j) * .11)
		var x := .38 * j * reach
		if _climber:
			x = reach * (.27 if j < 0 else -.44) + .009 * j
		var tip := Vector3(x, 0, -z)
		tube(
			paw,
			[Vector3.ZERO, tip * .64 + Vector3.UP * r * .19, tip],
			[.34 * r, .29 * r, .04 * r],
			light if abs(j) % 2 else ink,
			6
		)
		if _kind == SOFT and j > -2:
			tri(paw, Vector3.ZERO, tip, tip - Vector3.RIGHT * .044, base)


func _shell(mid: float, length_z: float, base: Color, light: Color, ink: Color):
	if not _draft.has(_torso):
		return
	# A ring of marginal scutes surrounds radial costals and the median keel.
	ell(
		_torso,
		Vector3(0, -.035, mid),
		Vector3(_w * 1.05, .052, length_z),
		base,
		Vector3.ZERO,
		20,
		7
	)
	for j in 4:
		var count := 5 + j * 4
		for i in count:
			var a := TAU * (i + .5 * (j % 2)) / count
			var b := TAU / count * .478
			var u := j * .242
			var v := u + .236
			var c := _shell_point(mid, length_z, (u + v) * .5, a)
			c.y += .017 if _kind == HINGE else .002
			var pts := [
				_shell_point(mid, length_z, u, a - b),
				_shell_point(mid, length_z, u, a + b),
				_shell_point(mid, length_z, v, a + b),
				_shell_point(mid, length_z, v, a),
				_shell_point(mid, length_z, v, a - b)
			]
			var shade := base.lerp(light, .16 + .163 * sin(i * 5. + j))
			for k in 5:
				var e: Vector3 = pts[k]
				var f: Vector3 = pts[(k + 1) % 5]
				if e != f:
					tri(_torso, c, e, f, shade)
					if _kind == HINGE:
						tube(_torso, [e, f], [.006, .005], ink, 5)
						tri(
							_torso,
							c + Vector3.UP * .001,
							c.lerp(e, .49),
							c.lerp(f, .49),
							shade.lightened(.13)
						)
			if _kind == SOFT:
				ell(
					_torso,
					c,
					Vector3(.014, .009, .016),
					ink if i % 3 else light,
					Vector3.ZERO,
					6,
					4
				)


func _shell_point(mid: float, z: float, f: float, a: float) -> Vector3:
	return Vector3(_w * f * cos(a), _h * sqrt(1. - f * f), mid + z * f * sin(a))


func animate(t: float, phase: float, m: float, alert: float, _f: float):
	var water := _depth
	var rock := sin(phase) * (1. - water) * m
	_torso.position.y = _chest + .003 * sin(t * 2.9) + .005 * m * sin(phase * 2.)
	_torso.position.z = rock * .022 if _climber else 0.
	_torso.rotation = Vector3(
		0., rock * .064, rock * .053 + .104 * alert if _kind == LEAF else rock * .058
	)
	_neck.rotation = Vector3(
		.31 * alert - .34 * appetite + .07 * sin(2. * t), .105 * sin(t * 1.61), 0
	)
	_head.rotation = Vector3(-_neck.rotation.x * .43, .14 * cos(t * 2.3), 0)
	if _turtle:
		_snout.rotation.x = .32 * appetite * (.5 + .5 * sin(t * 9.))
	else:
		var show := smoothstep(.75, .987, sin(t * 2.86))
		if _climber:
			show *= appetite
		_snout.scale.z = .01 + show * (2.1 if _climber else .98)
		_snout.visible = show > .05
	for i in _orbs.size():
		_orbs[i].rotation = Vector3(
			0., .53 * sin(t * (1.8 + i) + traits.x), .42 * cos(t * 2.1 + i * 2.)
		)
	for i in _turns.size():
		var f := float(i) / _turns.size()
		if _kind == OWEN:
			_turns[i].rotation.x = .46 if i == 0 else -.37 - .38 * f
		elif _kind == LEAF:
			_turns[i].rotation.x = -.27 - .07 * sin(t)
		else:
			_turns[i].rotation.y = (
				(.061 + .21 * m + .064 * water) * sin(phase - 6. * f + t * .69 * (1. - m))
			)
			_turns[i].rotation.x = .083 if i == 0 else -.016 if i < 5 else 0.
	for i in 4:
		var s: float = SIDES[i / 2]
		var hind := i % 2 == 1
		var f := phase + (PI if i in [1, 2] else 0.)
		var root := (
			_torso.transform
			* Vector3(_w * .55 * s, -_h * .23, _rear - .057 if hind else _front + .046)
		)
		var stride := .112 if _turtle else .083
		var fold := water * (.83 if _kind == MONITOR else .19)
		var x := _w + (.05 if _turtle else .061)
		var heel := Vector3(
			s * x * (1. - .37 * fold),
			(.039 if _turtle else .019) + m * maxf(0., sin(f)) * stride * .47,
			root.z + m * stride * cos(f) + .183 * fold
		)
		heel.y += water * _chest * .59
		var elbow := Vector3(
			s * x * (1. - .29 * fold),
			_chest * .62 + water * .038,
			root.z + (-.067 if hind else .072) + .041 * m * cos(f) + .082 * fold
		)
		joint(_legs[i], root, elbow)
		joint(_forearms[i], elbow, heel)
		_feet[i].position = heel
		_feet[i].rotation.y = -s * (.44 + fold * 2.7 + .21 * sin(f) * m)
