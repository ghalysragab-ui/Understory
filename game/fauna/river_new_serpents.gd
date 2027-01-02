extends "res://fauna/river_new_skin.gd"
## A travelling wave of tangent angles preserves centreline length, from
## the underside of the skull to the tapering tip. Pigment rides the joints.
enum { VIPER, WATER, GREEN, PYTHON, MAMBA, COBRA }
# Total length m, midsection radius and skull half-width, last two as fractions.
const SPEC := {
	"bitis_gabonica": [1.31, .041, .052, "986b53", "f1cf92", "392439"],
	"grayia_ornata": [.94, .018, .021, "26455a", "e4c683", "1c2237"],
	"philothamnus_angolensis": [.79, .0113, .019, "65af55", "c8dc70", "286445"],
	"python_sebae": [3.56, .025, .024, "986d4b", "d4ad7c", "423041"],
	"dendroaspis_jamesoni": [1.96, .0135, .016, "4a9954", "c6d467", "16394a"],
	"naja_melanoleuca": [1.83, .0165, .02, "24304b", "f9d78d", "131326"]
}
const COUNT := 24
const STEP := .933 / COUNT
var _kind: int
var _segments: Array[MeshInstance3D] = []
var _tongue: MeshInstance3D
var _frills: Array[MeshInstance3D] = []
var _radius: float
var _bend := PackedVector3Array()


func build(id: String):
	_kind = SPEC.keys().find(id)
	var table: Array = SPEC[id]
	measure(table[0])
	_radius = table[1]
	var cheek: float = table[2]
	var skin := Color(table[3])
	var gold := Color(table[4])
	var ink := Color(table[5])
	if juvenile:
		skin = skin.lerp(gold, .17)
	_bend.resize(COUNT + 1)
	for i in COUNT:
		var p := part(self, Vector3.ZERO)
		_segments.append(p)
		if _kind == COBRA and i < 4:
			var hood := part(p, Vector3.ZERO)
			_frills.append(hood)
			var size := .024 if i in [0, 3] else .036
			ell(hood, Vector3(0, 0, STEP * .5), Vector3(size, .009, STEP * .841), skin)
			ell(
				hood,
				Vector3(0, -.006, STEP * .5),
				Vector3(size * .94, .0047, STEP * .78),
				gold if i != 2 else ink
			)
		if not _draft.has(p):
			continue
		var r := _girth(float(i) / COUNT)
		var w := _girth((i + 1.) / COUNT)
		var pad := minf(r * .61, STEP * .37)
		var bright := skin
		if _kind == WATER and (i % 4 in [1, 2]):
			bright = skin.lerp(ink, .73)
		if _kind == MAMBA and i > 17:
			bright = skin.lerp(ink, (i - 17.) / 6.)
		hide_strip(
			p,
			[
				Vector4(-pad, .0, r * .81, r * .713),
				Vector4(.0, 0., r, r * .84),
				Vector4(STEP * .5, 0., (r + w) * .512, (r + w) * .433),
				Vector4(STEP, 0., w, w * .84),
				Vector4(STEP + pad, 0., w * .82, w * .7)
			],
			gold if _kind != COBRA or i < 6 else ink,
			bright,
			bright.lightened(.1),
			12
		)
		r = (r + w) * .5
		if i < COUNT - 2:
			for s: float in SIDES:
				var u := s * r
				if _kind == VIPER:
					tri(
						p,
						Vector3(.32 * u, r * .86, -.003),
						Vector3(u, r * .18, STEP * .48),
						Vector3(.32 * u, r * .86, STEP + .002),
						ink
					)
					tri(
						p,
						Vector3(u, -r * .17, .001),
						Vector3(.91 * u, r * .51, STEP * .41),
						Vector3(u, -r * .17, STEP * .88),
						gold
					)
					ell(
						p,
						Vector3(u * .81, r * .491, STEP * .49),
						Vector3(.191 * r, .13 * r, .005),
						ink,
						Vector3.ZERO,
						6,
						4
					)
				elif _kind == PYTHON:
					var at := Vector3(u * .92, r * .31, STEP * .32)
					ell(p, at, Vector3(r * .16, r * .36, .014), ink, Vector3(.45, 0, 0), 7, 4)
					ell(
						p,
						at + Vector3(u * .058, 0, .001),
						Vector3(r * .127, r * .24, .009),
						gold,
						Vector3(.45, 0, 0),
						6,
						4
					)
				elif _kind in [WATER, COBRA]:
					if i % 3 == 0 and (_kind == WATER or i < 6 or juvenile):
						tube(
							p,
							[
								Vector3(u * .92, -r * .36, .0),
								Vector3(u, r * .13, STEP * .19),
								Vector3(u * .37, r * .86, STEP * .73)
							],
							[.002, .003, .0005],
							gold,
							5
						)
				else:
					for j in 3:
						var z := STEP * j / 3.
						tri(
							p,
							Vector3(.96 * u, r * .34, z + .003),
							Vector3(1.018 * u, .0, z + .013),
							Vector3(1.02 * u, -.06 * r, z),
							ink if _kind == MAMBA else gold
						)
			if _kind == VIPER or _kind == PYTHON:
				var a := Vector3(.133 * r * sin(i), r * .83, STEP * .5)
				if _kind == VIPER:
					for side: float in SIDES:
						var edge := a + Vector3(side * .72 * r, -.19 * r, 0)
						var v := Vector3.BACK * STEP * .65
						tri(p, a - v, edge, a + v, ink)
						tri(
							p,
							a - v * .79,
							edge.lerp(a, .31) + Vector3.UP * .005,
							a + v * .79,
							gold if i % 2 else skin
						)
				else:
					ell(
						p,
						a,
						Vector3(.72 * r, .135 * r, STEP * .643),
						ink,
						Vector3(.0, .25 * sin(i * 4.), 0),
						8,
						4
					)
					if i % 3 != 0:
						ell(
							p,
							a + Vector3.UP * r * .051,
							Vector3(.48 * r, .103 * r, STEP * .509),
							gold if i % 2 else skin,
							Vector3(0, sin(i) * .14, 0),
							7,
							4
						)
	_torso = _segments[0]
	_head = part(self, Vector3.ZERO)
	var h := _radius * .853
	hide_strip(
		_head,
		[
			Vector4(-.066, .0, cheek * .36, h * .32),
			Vector4(-.058, 0, cheek * .639, h * .67),
			Vector4(-.042, .003, cheek * .77, h * .9),
			Vector4(-.015, .002, cheek, h),
			Vector4(.0, .0, cheek * .91, h * .76),
			Vector4(.013, 0, cheek * .57, h * .56)
		],
		gold,
		skin,
		skin
	)
	for s: float in SIDES:
		var x := cheek * s
		tube(
			_head,
			[
				Vector3(x * .624, .002, -.052),
				Vector3(x * .876, .003, -.029),
				Vector3(x * .957, .001, -.006)
			],
			[.001, .0034, .0012],
			ink
		)
		tube(
			_head,
			[
				Vector3(0, -h * .27, -.066),
				Vector3(.67 * x, -h * .31, -.055),
				Vector3(x * .929, -h * .27, -.02)
			],
			[.0006, .0014, .0008],
			ink
		)
		# Scales along the cream upper lip and a tapered stripe past the eye.
		for i in 5:
			var p := Vector3(x * (.74 + .052 * i), -.109 * h, -.043 + .006 * i)
			fleck(_head, p, Vector3(.95 * s, -.16, -.24), Vector2(.002, .0016), gold)
		tube(
			_head,
			[Vector3(.774 * x, .39 * h, -.04), Vector3(.88 * x, .369 * h, -.029),
			 Vector3(.983 * x, .327 * h, -.013)],
			[.0008, .0018, .0003], ink, 5
		)
		sculpt_eye(
			_head,
			Vector3(x * .738, h * .45, -.042),
			.006 if _kind in [VIPER, GREEN] else .0043,
			Vector3(.75 * s, .28, -.61), HONEY, Vector3(.98, .96, .06),
			Vector2(.21, .82) if _kind in [VIPER, PYTHON] else Vector2(.74, .74), false
		)
		ell(_head, Vector3(x * .43, .341 * h, -.063), Vector3.ONE * .00163, ink, Vector3.ZERO, 6, 4)
		if _kind == VIPER:
			tube(
				_head,
				[Vector3(.17 * x, h * .49, -.06), Vector3(.24 * x, h * .816, -.058)],
				[.0041, .0008],
				gold
			)
		if _kind in [VIPER, PYTHON]:
			tri(
				_head,
				Vector3(0, h, -.044),
				Vector3(x * .433, h * .95, -.016),
				Vector3(0, h * .85, -.001),
				ink
			)
	_tongue = part(_head, Vector3(0, -h * .28, -.065))
	tube(_tongue, [Vector3.ZERO, Vector3(0, -.002, -.034)], [.0015, .0008], Color("b63452"), 5)
	for s: float in SIDES:
		tube(
			_tongue,
			[Vector3(0, -.002, -.034), Vector3(.006 * s, .001, -.047)],
			[.00087, .00015],
			Color("ef7480"),
			5
		)


func _girth(t: float) -> float:
	return _radius * (.625 + .375 * smoothstep(.02, .26, t)) * (1. - .94 * smoothstep(.56, 1.01, t))


func animate(t: float, phase: float, m: float, alert: float, _flight: float):
	var wave := phase + sin(t * 1.38) * .082
	var hood := alert * (1. - m) if _kind == COBRA else 0.
	var rest: float = [1.58, .819, .644, 1.32, .66, .884][_kind]
	var amp := lerpf(rest, .674 - .16 * _depth, m)
	var turns: float = [1.69, 2.06, 1.54, 1.32, 1.73, 1.44][_kind]
	var raise_head := _radius * .71 * (1. + alert) + .115 * hood
	var start := Vector3.ZERO
	var center := Vector3.ZERO
	for i in COUNT + 1:
		var f := float(i) / COUNT
		var yaw := amp * sin(wave - TAU * turns * f + traits.z * .67)
		start.y = _girth(f) * .91 + raise_head * (1. - smoothstep(0., .22, f))
		_bend[i] = start
		center += start
		start += Vector3(sin(yaw), 0., cos(yaw)) * STEP
	center /= float(COUNT + 1)
	center.y = 0.
	for i in COUNT:
		joint(_segments[i], _bend[i] - center, _bend[i + 1] - center)
		_segments[i].scale.z /= STEP
	_head.position = _bend[0] - center
	_head.rotation = Vector3(
		.09 + .24 * alert + .051 * sin(t * 3.),
		_segments[0].rotation.y * .54 + .086 * sin(t * 3.),
		0
	)
	for fan in _frills:
		fan.scale.x = .39 + .61 * hood
	var flick := smoothstep(.68, .95, sin(t * 2.6 + traits.x))
	_tongue.visible = flick > .04
	_tongue.scale.z = .03 + flick * (.81 + .17 * sin(t * 58.))
	_tongue.rotation.x = .156 * sin(t * 43.)
