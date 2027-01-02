extends "res://fauna/carnivores.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")
## Genetta victoriae and Poiana richardsonii use different head, flank,
## foot and tail profiles on the same supple seven-link balancing skeleton.
var _linsang := false


func build(id: String):
	_linsang = id == "poiana_richardsonii"
	super.build(GENET)
	var m: Vector3 = Sizes.DIM[id]
	scale = Vector3(m.y / 70., m.x / 191., m.z / 486.)
	var k := Habitats.IDS.find(id)
	if k >= 0:
		_distance = Habitats.STRIDE[k] / scale.z


func _genet():
	var base := Color("dab47e") if _linsang else Color("af7246")
	_barrel(
		base,
		[
			Vector4(-.159, .108, .174, .029),
			Vector4(-.124, .096, .189, .053),
			Vector4(-.073, .088, .192, .061),
			Vector4(.007, .096 if _linsang else .077, .181, .059),
			Vector4(.081, .098, .199, .064),
			Vector4(.146, .091, .205, .069),
			Vector4(.188, .109, .19, .052),
			Vector4(.212, .139, .17, .023)
		]
	)
	for side: float in _draft_sides():
		var spots := 11 if _linsang else 7
		for row in 3 if _linsang else 4:
			for j in spots:
				var z := -.125 + .294 * j / (spots - 1) + .008 * sin(3.85 * j + side * row)
				var a := .43 + row * .471 + .133 * cos(j * 2.81 + side + row * .45)
				var w := (.009 if _linsang else .018) * (.98 + .244 * sin(j * 1.12 + row * 1.8))
				_spot(z, a, side, w, .148 if _linsang else .19, INK, .57 * sin(j * 3.77 + row))
				if not _linsang and row < 2:
					_spot(z + .006, a + .098, side, w * .86, .146, INK, -.33)
		for j in 16:
			var z := -.136 + .021 * j
			if _linsang and j > 6 and j % 3 == 2:
				continue
			_stripe(
				side,
				Vector2(z, 0),
				Vector2(z, .156),
				Vector2(z + .022, 0),
				Vector2(z + .022, .156),
				INK
			)
	_skull(
		Vector3(0, .141, -.109), Vector3(0, .024, -.083), .047, .04 if _linsang else .047, .07, base
	)
	for s: float in [-1., 1.]:
		if _linsang:
			_round_ear(s, .04, .021)
		else:
			_leaf_ear(s, .047, Vector3(.035, .039, .009), .026)
		for i in 2:
			var h := .003 + i * .039
			tube(
				_neck,
				[
					Vector3(.04 * s, h, -.004),
					Vector3(.043 * s, h, -.036),
					Vector3(.032 * s, h, -.072)
				],
				[.005, .008, .002],
				INK
			)
	_brush(
		Vector3(0, .155, .186),
		.529 if _linsang else .483,
		.02 if _linsang else .036,
		12 if _linsang else 7
	)
	_paws(.13, .04, -.109, .144, .012, .018 if _linsang else .024)


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_face.scale *= Vector3(1.13, 1.06, .906)
		_tail.scale.z *= .845
		for pin in _ears:
			pin.scale *= 1.114
	_material.set_shader_parameter("pattern_shift", .0012)
	return Sizes.coat(self, id, Appearance.Coat.TABBY, .816)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	super.animate(time * (1.136 if _linsang else .932), phase, motion, alert, flight)
	_face.rotation.x += .096 * alert - .113 * _feed
	for i in _plume.size():
		_plume[i].rotation.y += .051 * sin(time * 1.13 - i * .32)
		_plume[i].rotation.x -= (.209 if i == 0 else -.01) * _tuck
