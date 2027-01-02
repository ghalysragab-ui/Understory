extends "res://forest/safari_art.gd"
## The reserve uses a four-place runabout with a woven canopy and an
## amber lantern. Reuse the expedition's axles, front and dashboard.
const LEAF := Color("45613d")
const FOREST := Color("193b38")
const CANVAS := Color("d8bf77")
const STRIPE := Color("ffb433")


func build() -> ArrayMesh:
	var w := .704
	_box(Vector3(0., .42, .21), Vector3(1.24, .20, 2.78), RUBBER)
	_front(w, 1.206, LEAF, false)
	_interior(w, LEAF, false)
	# Second bench, handrail, broad rear step and the back of the canopy.
	_box(Vector3(0., .594, .96), Vector3(1.23, .285, .52), FOREST)
	_box(Vector3(0., .784, .96), Vector3(1.23, .116, .54), SEAT)
	_box(Vector3(0., 1.11, 1.25), Vector3(1.23, .75, .12), SEAT, 0, Basis(Vector3.RIGHT, .13))
	_box(Vector3(0., .938, 1.38), Vector3(1.347, .869, .12), LEAF)
	_box(Vector3(0., .961, 1.45), Vector3(1.347, .08, .02), STRIPE)
	_box(Vector3(0., .45, 1.511), Vector3(1.434, .11, .255), FOREST)
	_box(Vector3(0., .47, 1.645), Vector3(1.436, .032, .013), EDGE, BRASS)
	_tube(Vector3(-.576, 1.28, .451), Vector3(.576, 1.28, .451), .027, .027, GOLD, BRASS)
	# Rear-mounted spare with stitched cover.
	var spare := Vector3(0., .965, 1.439)
	_tube(spare, spare + .18 * Vector3.BACK, .329, .329, RUBBER, 0, 20)
	_tube(spare + .18 * Vector3.BACK, spare + .20 * Vector3.BACK, .329, .29, CANVAS, 0, 20)
	_tube(spare + .20 * Vector3.BACK, spare + .22 * Vector3.BACK, .291, .001, FOREST, 0, 20)
	_badge(spare + .226 * Vector3.BACK, Basis.IDENTITY)
	_canopy(w, LEAF, false)
	_box(Vector3(0., 2.132, 1.018), Vector3(1.47, .107, .87), IVORY)
	_box(Vector3(0., 2.074, 1.018), Vector3(1.49, .036, .87), LEAF)
	_box(Vector3(0., 2.05, 1.018), Vector3(1.46, .019, .87), GOLD, BRASS)
	for s in SIDES:
		var side: float = s * .686
		_tube(Vector3(.59*s, 1., 1.32), Vector3(.59*s, 2.09, 1.32), .037, .037, FOREST)
		_box(Vector3(side, .48, .32), Vector3(.118, .09, 2.04), STEEL)
		_box(Vector3(side, .895, .357), Vector3(.074, .723, 2.111), LEAF)
		_box(Vector3(side, 1.26, .357), Vector3(.099, .057, 2.132), FOREST)
		_box(Vector3(side + s*.041, .957, .357), Vector3(.011, .088, 2.111), STRIPE)
		_box(Vector3(side + s*.042, 1.037, .357), Vector3(.012, .02, 2.111), IVORY)
		_badge(Vector3(.739*s, .963, -.134), Basis(Vector3.UP, s * PI/2.))
		_box(Vector3(.542*s, .78, 1.45), Vector3(.163, .168, .043), RUBY)
		_box(Vector3(.542*s, .838, 1.48), Vector3(.137, .04, .017), STRIPE)
		for z in [-.76, 1.04]:
			_box(Vector3(side, .661, z), Vector3(.149, .079, .708), FOREST)
		for i in 3:
			_box(Vector3(.738*s, .978, .839 + i*.128), Vector3(.012, .184, .061),
				IVORY, 0, Basis(Vector3.RIGHT, -.45))
	_box(Vector3(0., 2.205, -.45), Vector3(.722, .053, .151), FOREST)
	_box(Vector3(0., 2.258, -.45), Vector3(.645, .072, .123), STRIPE)
	_box(Vector3(.0, 2.26, -.45), Vector3(.23, .079, .13), INK)
	_box(Vector3(.0, 1.018, -.519), Vector3(.033, .17, .061), FOREST)
	return finish()


func _badge(at: Vector3, frame: Basis) -> void:
	_box(at, Vector3(.336, .336, .021), IVORY, 0, frame * DIAMOND)
	_box(at + frame.z*.015, Vector3(.292, .292, .022), FOREST, 0, frame * DIAMOND)
	for sign_at in SIDES:
		_box(at + frame * Vector3(sign_at * .046, .016, .032), Vector3(.069, .137, .018),
			Color("92ce72"), 0, frame * Basis(Vector3.BACK, -.65*sign_at))
	_box(at + frame * Vector3(.0, -.051, .032), Vector3(.025, .107, .019), EDGE, 0, frame)


func lamps() -> ArrayMesh:
	for s in SIDES:
		var tip := Vector3(.73 * s * .704, .808, -1.33)
		_tube(tip, tip + Vector3.FORWARD*.025, .096, .001, LIGHT, 0, 16)
		_box(Vector3(s * .218, 2.26, -.45), Vector3(.208, .069, .135), STRIPE)
	return finish()
