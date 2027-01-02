extends "res://forest/lodge_art.gd"
## The vehicle origin is directly under the driver's seat. The body, two
## rolling axles, steering wheel and gauge needle are five batched surfaces.
const RUBBER := Color("1c182e")
const STEEL := Color("51617b")
const LIGHT := Color("ffebaa")
const REEF := Color("22ada2")
const ENAMEL := Color("b43b26")
const IVORY := Color("f7dd97")
const LENS := Color("81d7cc")
const SEAT := Color("7e4036")
const HELM := Vector3(0., 1.205, -.455)
const TILT := -.58
const DIAL := Vector3(0., 1.112, -.684)
const BED := Vector3(0., .60, 1.18)
const BED_TRUCK := Vector3(0., .81, 1.39)


static func wheel_radius(truck: bool) -> float:
	return .376 if truck else .294


static func axle(truck: bool, front: bool) -> Vector3:
	return Vector3(0., wheel_radius(truck), (-1. if truck else -.762) if front else (1.27 if truck else 1.04))


# Axle pair in a single mesh. The tires run on separate raised treads.
func wheels(truck: bool) -> ArrayMesh:
	var r := wheel_radius(truck)
	var track := .77 if truck else .55
	for side in SIDES:
		var out: Vector3 = Vector3.RIGHT * side
		var hub := out * track
		var a := hub - out * r * .30
		var b := hub + out * r * .30
		_tube(a, b, r * .92, r * .92, RUBBER, 0, 24)
		_tube(a, a - out * .03, r * .92, .02, RUBBER, 0, 24)
		_tube(b, b + out * .022, r * .92, r * .63, RUBBER, 0, 24)
		_tube(b + out * .022, b + out * .031, r * .63, r * .58, GOLD, BRASS, 24)
		_tube(b + out * .031, b + out * .037, r * .58, .001, TEAL, 0, 24)
		_tube(b + out * .036, b + out * .051, r * .31, .001, GOLD, BRASS, 12)
		for i in 24:
			var frame := Basis(Vector3.RIGHT, i * TAU / 24.)
			_box(hub + frame.y * r * .94, Vector3(r * .645, r * .12, r * .177),
				Color("332b40"), 0, frame * Basis(Vector3.UP, .14 if i % 2 else -.14))
			if i % 4 == 0:
				_box(b + out * .036 + frame.y * r * .43, Vector3(.016, .043, .029), STEEL, BRASS, frame)
	return finish()


func steering() -> ArrayMesh:
	for i in 36:
		var a := Vector3.UP.rotated(Vector3.BACK, i * TAU / 36.)
		var b := Vector3.UP.rotated(Vector3.BACK, (i + 1) * TAU / 36.)
		var tint := GOLD if i in [0, 35, 11, 24] else (SEAT if i < 7 or i >= 29 else RUBBER)
		_tube(a * .222, b * .222, .021, .021, tint, BRASS if tint == GOLD else 0)
	for i in [-1, 0, 1]:
		var arm := Basis(Vector3.BACK, i * 1.67)
		_box(-arm.y * .126, Vector3(.039, .18, .028), TEAL, 0, arm)
		_box(-arm.y * .138 + Vector3.BACK * .015, Vector3(.014, .12, .004), GOLD, BRASS, arm)
	_tube(Vector3.FORWARD * .032, Vector3.BACK * .011, .078, .066, RUBBER, 0, 18)
	_tube(Vector3.BACK * .011, Vector3.BACK * .02, .066, .001, JADE, 0, 18)
	_box(Vector3.BACK * .023, Vector3(.046, .046, .008), GOLD, BRASS, DIAMOND)
	_box(Vector3.BACK * .028, Vector3(.022, .022, .004), EDGE, 0, DIAMOND)
	return finish()


func needle() -> ArrayMesh:
	_box(Vector3(0., .033, .002), Vector3(.005, .081, .006), Color("ff7445"))
	_box(Vector3(0., 0., .007), Vector3(.014, .014, .008), GOLD, BRASS, DIAMOND)
	return finish()


func _gauge(p: Vector3, r: float, angle: float, moving := false) -> void:
	var back := Vector3.BACK
	_tube(p - back * .043, p, r * 1.17, r * 1.10, GOLD, BRASS, 22)
	_tube(p, p + back * .003, r * 1.10, r, IVORY, 0, 22)
	_tube(p + back * .003, p + back * .005, r, .0001, INK, 0, 22)
	for i in 13:
		var spoke := Basis(back, (i - 6) * .395)
		_box(p + spoke.y * r * .83 + back * .008, Vector3(.003, r * (.25 if i % 3 == 0 else .12), .003),
			ENAMEL if i <= 2 else LENS, 0, spoke)
	if not moving:
		var hand := Basis(back, angle)
		_box(p + hand.y * r * .31 + back * .01, Vector3(.004, r * .82, .002), GOLD, BRASS, hand)


func _interior(width: float, body: Color, truck: bool) -> void:
	# High-back bench with leather bolsters and a patterned seat blanket.
	var w := width * 1.72
	_box(Vector3(0., .592, .008), Vector3(w, .286, .53), TEAL)
	_box(Vector3(0., .782, .006), Vector3(w, .115, .54), SEAT)
	_box(Vector3(0., 1.093, .294), Vector3(w, .75, .123), SEAT, 0, Basis(Vector3.RIGHT, .13))
	_box(Vector3(0., .85, -.04), Vector3(w * .61, .02, .43), RUBY, CLOTH)
	_box(Vector3(0., 1.152, .229), Vector3(w * .61, .535, .03), RUBY, CLOTH, Basis(Vector3.RIGHT, .13))
	for side in SIDES:
		_box(Vector3(side * w * .451, 1.106, .234), Vector3(.096, .626, .07), CEDAR, 0, Basis(Vector3.RIGHT, .13))
		_box(Vector3(side * w * .451, 1.106, .19), Vector3(.012, .626, .012), GOLD, BRASS, Basis(Vector3.RIGHT, .13))
	# Instrument binnacle, dials, lamps and toggle switches.
	_box(Vector3(0., .938, -.778), Vector3(width * 1.88, .41, .155), body)
	_box(Vector3(0., 1.076, -.783), Vector3(width * 1.78, .148, .156), CEDAR, WOOD)
	_box(Vector3(0., 1.163, -.798), Vector3(width * 1.85, .03, .206), RUBBER)
	_box(Vector3(0., 1.175, -.699), Vector3(width * 1.85, .012, .012), GOLD, BRASS)
	_gauge(DIAL, .095, 0., true)
	for s in SIDES:
		_gauge(DIAL + Vector3(s * .178, -.025, -.003), .053, s * 1.21)
		for j in 3:
			var at := Vector3(s * (.301 + .062 * j), 1.104, -.688)
			_box(at, Vector3(.052, .038, .047), TEAL)
			_box(at + Vector3.BACK * .025, Vector3(.032, .012, .006), [GOLD, LENS, ENAMEL][j])
			_tube(at + Vector3.DOWN * .056, at + Vector3(0., -.047, .047), .013, .018, STEEL, BRASS)
		var rail := Vector3(s * (width - .068), .45, -.15)
		_box(rail, Vector3(.125, .062, 1.11), STEEL)
		_tube(rail + Vector3(0., .415, .42), rail + Vector3(0., .415, -.34), .026, .026, GOLD, BRASS)
		_tube(rail + Vector3(0., .415, -.34), rail + Vector3(0., 0., -.46), .026, .026, TEAL)
		if truck:
			_box(rail + Vector3(0., .289, -.08), Vector3(.068, .481, .983), body)
			_box(rail + Vector3(0., .533, -.08), Vector3(.081, .065, .986), TEAL)
			_box(rail + Vector3(.042 * s, .372, -.08), Vector3(.018, .081, .996), GOLD)
			_box(rail + Vector3(.046 * s, .295, -.08), Vector3(.023, .235, .235), TEAL, 0, Basis(Vector3.RIGHT, PI / 4.))
			_box(rail + Vector3(.065 * s, .295, -.08), Vector3(.023, .155, .155), GOLD, BRASS, Basis(Vector3.RIGHT, PI / 4.))
	_tube(Vector3(0., .837, -.752), HELM, .048, .036, RUBBER)


func _front(w: float, nose: float, paint: Color, truck: bool) -> void:
	var front := Vector3(0., .79, -nose)
	var depth := nose - .72
	_box(front + Vector3.BACK * depth * .5, Vector3(w * 1.94, .52, depth), paint)
	_box(front + Vector3(0., .246, depth * .5), Vector3(w * 1.47, .076, depth), paint.lightened(.13))
	_box(front + Vector3(0., -.026, -.021), Vector3(w * .98, .279, .073), INK)
	for i in range(-4, 5):
		_box(front + Vector3(i * .094 * w, -.026, -.06), Vector3(.024, .223, .042), GOLD if truck else REEF, BRASS)
	_box(front + Vector3(0., -.268, -.089), Vector3(w * 2.08, .164, .118), TEAL)
	_box(front + Vector3(0., -.209, -.133), Vector3(w * 2.1, .029, .08), GOLD, BRASS)
	for s in SIDES:
		var lamp := front + Vector3(.73 * s * w, .018, -.085)
		_tube(lamp + Vector3.BACK * .089, lamp, .147, .127, TEAL, 0, 16)
		_tube(lamp, lamp + Vector3.FORWARD * .019, .127, .097, GOLD, BRASS, 16)
		_tube(lamp + Vector3.FORWARD * .019, lamp + Vector3.FORWARD * .038, .097, .001, LIGHT, 0, 16)
		_box(lamp + Vector3(0., -.177, .061), Vector3(.158, .044, .059), GOLD)
		_box(front + Vector3(.495 * s * w, .29, depth * .5), Vector3(.055, .012, depth), IVORY)
		if truck:
			_tube(front + Vector3(.31 * s, -.217, -.194), front + Vector3(.31 * s, .184, -.194), .033, .033, STEEL)
			_box(front + Vector3(s * .792, .033, depth * .5), Vector3(.333, .072, depth + .062), TEAL)
	if truck:
		for h in [-.109, .173]:
			_tube(front + Vector3(-.411, h, -.194), front + Vector3(.411, h, -.194), .033, .033, STEEL)


func _canopy(w: float, paint: Color, truck: bool) -> void:
	for s in SIDES:
		var base := Vector3(w * .865 * s, 1.046, -.853)
		var corner := Vector3(w * .84 * s, 2.102, -.724)
		_tube(base, corner, .042, .035, TEAL)
		_tube(base.lerp(corner, .14), base.lerp(corner, .17), .048, .048, GOLD, BRASS)
		_tube(base.lerp(corner, .59), base.lerp(corner, .64), .047, .047, GOLD, BRASS)
		_tube(Vector3(w * .84 * s, .42, .375), Vector3(w * .84 * s, 2.112, .392), .042, .035, TEAL)
		var mirror := base + Vector3(.166 * s, .47, .071)
		_tube(base.lerp(corner, .43), mirror, .023, .023, TEAL)
		_box(mirror, Vector3(.187, .248, .06), TEAL)
		_box(mirror + Vector3.BACK * .03, Vector3(.144, .198, .009), LENS, BRASS)
		_box(mirror + Vector3(0., -.145, 0.), Vector3(.156, .034, .042), GOLD, BRASS)
	var roof := Vector3(0., 2.132, -.224)
	_box(roof, Vector3(w * 2.09, .107, 1.637), IVORY)
	_box(roof - Vector3.UP * .058, Vector3(w * 2.12, .036, 1.65), paint)
	_box(roof - Vector3.UP * .082, Vector3(w * 2.075, .019, 1.62), GOLD, BRASS)
	for i in 3:
		_box(roof + Vector3(0., .065, i * .426 - .426), Vector3(w * 1.899, .024, .088), GOLD)
	if truck:
		for s in SIDES:
			_tube(roof + Vector3(s * .656, .13, -.667), roof + Vector3(s * .656, .13, .638), .032, .032, TEAL)
			for j in SIDES:
				_box(roof + Vector3(s * .656, .091, j * .615), Vector3(.112, .104, .156), TEAL)
		for i in range(-2, 3):
			var lamp := roof + Vector3(i * .294, .141, -.725)
			_box(lamp, Vector3(.243, .165, .125), TEAL)
			_box(lamp + Vector3.FORWARD * .07, Vector3(.183, .106, .022), LIGHT)


func _bed(w: float, paint: Color, truck: bool) -> void:
	var deck := BED_TRUCK if truck else BED
	var depth := 1.75 if truck else 1.42
	_box(deck - Vector3.UP * .054, Vector3(w * 2., .108, depth), paint)
	for i in 11:
		_box(deck + Vector3((i - 5) * w * .175, .009, 0.), Vector3(w * .17, .018, depth), RIM.lerp(CEDAR, .4 + .3 * sin(i)), WOOD)
	for s in SIDES:
		for z in [-.46, 0., .46]:
			_box(deck + Vector3(w * .936 * s, .21, depth * z), Vector3(.056, .468, .056), TEAL)
		for h in [.132, .318]:
			_box(deck + Vector3(w * .927 * s, h, 0.), Vector3(.054, .136, depth), paint)
		_box(deck + Vector3(w * .933 * s, .435, 0.), Vector3(.074, .043, depth), GOLD, BRASS)
		_box(deck + Vector3(w * .72 * s, -.069, depth * .5), Vector3(.205, .095, .029), RUBY)
	_box(deck + Vector3(0., .18, depth * .485), Vector3(w * 1.831, .36, .062), paint)
	_box(deck + Vector3(0., .368, depth * .485), Vector3(w * 1.89, .026, .068), GOLD, BRASS)
	_box(deck + Vector3(0., .18, depth * .515), Vector3(.498, .242, .016), RUBY, CLOTH)


func chassis(truck: bool) -> ArrayMesh:
	var w := .872 if truck else .639
	var body := ENAMEL if truck else JADE
	var nose := 1.528 if truck else 1.127
	var length := 3.69 if truck else 2.91
	_box(Vector3(0., .417, .34), Vector3(w * 1.67, .185, length), RUBBER)
	for end in [true, false]:
		var center := axle(truck, end)
		_tube(center - Vector3.RIGHT * w, center + Vector3.RIGHT * w, .068, .068, STEEL)
	_front(w, nose, body, truck)
	_interior(w, body, truck)
	_canopy(w, body, truck)
	_bed(w, body, truck)
	return finish()


# The existing load poses rest on narrow supports. Bolt a saddle onto the
# broad deck whenever it carries a load, leaving the empty bed and crate clear.
func saddle() -> ArrayMesh:
	for side in SIDES:
		var x: float = .407 * side
		for z in [-.502, .397]:
			_box(Vector3(x, .223, z), Vector3(.094, .442, .088), TEAL)
			_box(Vector3(x, .088, z), Vector3(.11, .066, .098), GOLD, BRASS)
			_box(Vector3(x, .325, z), Vector3(.108, .029, .091), GOLD, BRASS)
		_box(Vector3(x, .411, -.056), Vector3(.104, .082, 1.21), CEDAR, WOOD)
		_box(Vector3(x, .448, -.056), Vector3(.11, .016, 1.21), OAK)
		for i in 4:
			_box(Vector3(x, .409, -.529 + .312 * i), Vector3(.116, .094, .056), GOLD, BRASS)
		_box(Vector3(0., .292, .439 * side - .056), Vector3(.779, .07, .068), RIM, WOOD)
	return finish()
