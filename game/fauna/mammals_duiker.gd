extends "res://fauna/russet_duikers.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")


## White-bellied duiker. A rising ivory flank border continues onto the throat.
func build(id: String):
	super.build(id)
	scale = Vector3(.97, 1., .994)
	if _draft.is_empty():
		return
	for s: float in [-1., 1.]:
		for i in 19:
			var z := -.216 + .025 * i
			var hem := 1.941 + .192 * cos(9.14 * z) + .058 * sin(i * 1.76)
			var next := 1.941 + .192 * cos(9.14 * (z + .025)) + .058 * sin((i + 1) * 1.76)
			for j in 6:
				var a := lerpf(hem, PI, j / 6.)
				var b := lerpf(hem, PI, (j + 1) / 6.)
				var c := lerpf(next, PI, j / 6.)
				var d := lerpf(next, PI, (j + 1) / 6.)
				_stripe(
					s,
					Vector2(z, a),
					Vector2(z, b),
					Vector2(z + .025, c),
					Vector2(z + .025, d),
					Color("ffd18a") if j == 0 else PEARL
				)
			_stripe(
				s,
				Vector2(z, 0),
				Vector2(z, .112),
				Vector2(z + .025, 0),
				Vector2(z + .025, .112),
				COCOA
			)
		tube(
			_neck,
			[
				Vector3(.045 * s, -.055, .023),
				Vector3(.057 * s, -.079, -.049),
				Vector3(.046 * s, .005, -.142),
				Vector3(.031 * s, .082, -.184)
			],
			[.026, .046, .031, .014],
			PEARL
		)
		tube(
			_face,
			[
				Vector3(.072 * s, .025, -.012),
				Vector3(.066 * s, .041, -.049),
				Vector3(.042 * s, -.01, -.103)
			],
			[.006, .01, .002],
			PALE
		)
	ell(_tail, Vector3(0, -.134, .064), Vector3(.015, .028, .012), PEARL)


func _brow(s: float):
	for i in 10:
		var p := Vector3(.004 * s * i, .065, -.041)
		tri(
			_face,
			p,
			p + Vector3(.012 * s, 0, .015),
			p + Vector3(.007 * s, .049 + .009 * sin(i * 3.76), .063),
			COCOA if i % 2 else CHESTNUT
		)
	tube(
		_face,
		[
			Vector3(.014 * s, .063, .015),
			Vector3(.017 * s, .05, -.06),
			Vector3(.008 * s, -.038, -.128)
		],
		[.022, .015, .004],
		COCOA
	)


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_face.scale *= Vector3(1.11, 1.08, .9)
		_tail.scale.z *= .79
		for pin in _ears:
			pin.scale *= 1.086
	return Sizes.coat(self, id, Appearance.Coat.RUSSET)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	super.animate(time * .943, phase, motion, alert, flight)
	_tail.rotation.x -= alert * .42
	_face.rotation.z += (.055 + .037 * traits.y) * sin(time * 2.7) * (1. - motion)
