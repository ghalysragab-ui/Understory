extends "res://forest/lodge_art.gd"
## One indexed surface per prop. The crate rests on its base at the centre
## of the barrow bed. The trail post faces +Z and the sign reads both ways.
enum { MARKER, CACHE, DELIVERY }
const MINT := Color("73f1ca")
const TURQUOISE := Color("23c7bf")
const CANVAS := Color("d09858")
const LASH := Color("894132")
const MAST := Vector3(-.26, 0, -.21)


static func crate() -> MeshInstance3D:
	return _model(DELIVERY, {})


static func post(level: int, meshes := {}) -> MeshInstance3D:
	return _model(CACHE if level > 0 else MARKER, meshes)


static func _model(kind: int, meshes: Dictionary) -> MeshInstance3D:
	if not meshes.has(kind):
		var art := new()
		var material := ShaderMaterial.new()
		material.shader = preload("res://forest/trading_desk.gdshader")
		if kind == DELIVERY:
			art._delivery()
			material.shader = preload("res://forest/wheelbarrow.gdshader")
		else:
			art._marker()
			if kind == CACHE:
				art._shelter()
		material.set_shader_parameter("ink", preload("res://forest/ink.png"))
		var surface := art.finish()
		surface.surface_set_material(0, material)
		meshes[kind] = surface
	var piece := MeshInstance3D.new()
	piece.mesh = meshes[kind]
	return piece


# A double-sided inlay of paired, ridged leaflets. Repeat the same mark
# on the front of each packing case so the destination is recognisable.
func _fern(at: Vector3, scale: float, side := 1.) -> void:
	_box(at, Vector3(.013, .243, .008) * scale, EDGE, BRASS)
	for s in SIDES:
		for i in 3:
			var base := at + Vector3(.004 * s, -.092 + i * .064, 0) * scale
			var length := Vector3(s * (.093 - i * .019), .089, 0) * scale
			var tip := base + length
			var outward := Vector3.BACK * scale * side
			var centre := base + length * .51
			var ridge := centre + outward * .008
			var wing := Vector3(-s * .02, .022 - .005 * i, 0.) * scale
			var a := base if s == side else tip
			var b := tip if s == side else base
			_face(centre - wing - outward * .003, b, ridge, a, TURQUOISE)
			_face(centre + wing - outward * .003, a, ridge, b, MINT)
	_box(at + Vector3.UP * .133 * scale, Vector3(.034, .034, .007) * scale, EDGE, BRASS, DIAMOND)


func _marker() -> void:
	var top := MAST + Vector3.UP * 1.46
	_box(MAST + Vector3.UP * .70, Vector3(.127, 1.52, .123), CEDAR, WOOD)
	_box(top, Vector3(.161, .092, .152), INK)
	_box(top + Vector3.UP * .027, Vector3(.165, .024, .158), GOLD, BRASS)
	_tube(top + Vector3.UP * .04, top + Vector3.UP * .104, .075, .001, RIM, WOOD, 6)
	for y in [.147, .755]:
		var collar: Vector3 = MAST + Vector3.UP * y
		_box(collar, Vector3(.143, .136, .138), TEAL)
		for s in SIDES:
			_box(collar + Vector3.UP * s * .056, Vector3(.15, .017, .146), GOLD, BRASS)
			_box(collar + Vector3.BACK * s * .071, Vector3(.051, .051, .013), TURQUOISE, 0, DIAMOND)
	# A pair of streamers knotted just below the seal.
	_streamer(MAST + Vector3(.072, .756, .006), TURQUOISE, 1.)
	_streamer(MAST + Vector3(.072, .756, .022), JADE, .68)
	_box(MAST + Vector3(.087, .754, .013), Vector3(.055, .063, .076), GOLD, BRASS, DIAMOND)
	var beam := Vector3(-.036, 1.38, -.21)
	_box(beam, Vector3(1.073, .086, .102), RIM, WOOD)
	for s in SIDES:
		_box(beam + Vector3.RIGHT * .493 * s, Vector3(.036, .101, .112), GOLD, BRASS)
	_box(Vector3(-.045, 1.163, -.211), Vector3(.089, .588, .086), CEDAR, WOOD,
		Basis(Vector3.BACK, -.83))
	# Turned brass corner nails around the enamel field.
	var plate := MAST + Vector3.UP * 1.174
	for i in 4:
		var size: float = [.39, .368, .337, .307][i]
		_box(plate, Vector3(size, size, .143 + .012 * i), [INK, GOLD, JADE, TEAL][i],
			BRASS if i == 1 else 0, DIAMOND)
	for s in SIDES:
		var front: Vector3 = plate + Vector3.BACK * s * .095
		_fern(front, 1., s)
		for i in 4:
			var p: Vector3 = front + Vector3.UP.rotated(Vector3.BACK, PI * .5 * i) * .182
			_box(p, Vector3(.029, .029, .018), GOLD, BRASS, DIAMOND)
	# Bring the lantern forward of the stay on its own pinned crossbar.
	_box(Vector3(.262, 1.398, -.113), Vector3(.067, .079, .346), CEDAR, WOOD)
	var ring := Vector3(.262, 1.36, .007)
	_tube(ring, ring - Vector3.UP * .094, .015, .01, GOLD, BRASS)
	_lamp(ring - Vector3.UP * .433, .56)
	for s in SIDES:
		_tube(ring - Vector3.UP * .052, ring + Vector3(s * .084, -.175, 0), .007, .007, INK, 0, 5)


func _streamer(start: Vector3, dye: Color, length: float) -> void:
	var a := start
	var b := start + Vector3(.022, 0, .013)
	for i in 5:
		var v := (i + 1) / 5.
		var x := .173 * v - .036 * sin(PI * v) + .082 * (1. - length)
		var c := start + Vector3(x, -.337 * length * v, .04 * sin(2. * PI * v))
		var d := c + Vector3(.045, .037 if i == 4 else .012, .013 * cos(i))
		_face(a, c, d, b, GOLD if i == 3 else dye)
		a = c
		b = d


func _delivery() -> void:
	_case(Vector3(0, 0, .129))
	_pack(Vector3(0, 0, -.237), Vector3(.562, .302, .268), CANVAS)
	_roll(Vector3(0, .395, -.237))
	_pack(Vector3(-.122, .276, .145), Vector3(.344, .215, .303), JADE)
	# A small oilcloth packet tucked under crossed bands.
	var packet := Vector3(.178, .327, .111)
	_box(packet, Vector3(.203, .109, .239), RUBY)
	_box(packet, Vector3(.192, .091, .263), RUBY.darkened(.22))
	_box(packet, Vector3(.026, .121, .271), GOLD, BRASS)
	_box(packet, Vector3(.216, .119, .024), CANVAS)
	_tube(packet + Vector3.UP * .059, packet + Vector3.UP * .074, .038, .031, TEAL)
	_tube(packet + Vector3.UP * .074, packet + Vector3.UP * .076, .031, .001, MINT)


# Slatted walls, two iron straps over the lid and a brass corner on
# each rail. The case stays closed even when seen from beneath the tray.
func _case(base: Vector3) -> void:
	_box(base + Vector3.UP * .133, Vector3(.579, .255, .416), INK)
	for i in 3:
		_box(base + Vector3.UP * (.064 + .067 * i), Vector3(.582, .063, .423),
			[CEDAR, RIM, CEDAR][i], WOOD)
	for y in [.018, .244]:
		_box(base + Vector3.UP * y, Vector3(.624, .036, .46), CEDAR, WOOD)
		_box(base + Vector3.UP * (y + .004), Vector3(.628, .012, .465), GOLD, BRASS)
	for i in 5:
		_box(base + Vector3((i - 2) * .119, .263, 0), Vector3(.115, .014, .423),
			RIM.lerp(CEDAR, .5 + .28 * sin(i)), WOOD)
	for s in SIDES:
		var strap := base + Vector3(s * .203, .139, 0)
		_box(strap, Vector3(.043, .274, .472), INK)
		for end in SIDES:
			var at := base + Vector3(.288 * s, .132, .198 * end)
			_box(at, Vector3(.052, .251, .051), RIM, WOOD)
			for y in [.039, .219]:
				var tab: Vector3 = at + Vector3.UP * (y - .132)
				_box(tab, Vector3(.063, .052, .079), GOLD, BRASS)
				_box(tab + Vector3.BACK * end * .039, Vector3(.021, .021, .008), INK, 0, DIAMOND)
			var pin := strap + Vector3(0., .065, .237 * end)
			_box(pin, Vector3(.059, .057, .012), GOLD, BRASS)
			_box(pin + Vector3.BACK * .008 * end, Vector3(.03, .018, .009), INK)
	var seal := base + Vector3(0, .131, .217)
	_box(seal, Vector3(.144, .144, .022), GOLD, BRASS, DIAMOND)
	_box(seal, Vector3(.125, .125, .028), TEAL, 0, DIAMOND)
	_fern(seal + Vector3.BACK * .017, .464)


# A softly stuffed octagonal cross-section narrows at the seams.
func _pack(p: Vector3, size: Vector3, dye: Color) -> void:
	const RING := [
		Vector2(-.38, .50), Vector2(.38, .50), Vector2(.50, .34), Vector2(.50, -.34),
		Vector2(.38, -.50), Vector2(-.38, -.50), Vector2(-.50, -.34), Vector2(-.50, .34)
	]
	var previous := PackedVector3Array()
	for band in [Vector2(0., .82), Vector2(.17, 1.), Vector2(.685, .97), Vector2(.84, 1.), Vector2(1., .82)]:
		var ring := PackedVector3Array()
		for v in RING:
			ring.append(p + size * Vector3(v.x * band.y, band.x, v.y * band.y))
		if not previous.is_empty():
			var tint := dye if band.x < .8 else dye.lightened(.101)
			for i in 8:
				_face(previous[i - 1], previous[i], ring[i], ring[i - 1], tint)
		if band.x in [0., 1.]:
			_face(ring[0], ring[1], ring[4], ring[5], dye)
			_face(ring[1], ring[2], ring[3], ring[4], dye)
			_face(ring[5], ring[6], ring[7], ring[0], dye)
		previous = ring
	# Folded flap and leather fastenings on the side facing the bearer.
	_box(p + size * Vector3(0, .66, .488), size * Vector3(.766, .317, .061), dye.lightened(.07))
	_box(p + size * Vector3(0, .493, .514), size * Vector3(.766, .037, .029), OAK)
	_box(p + size * Vector3(0, .664, .525), Vector3.ONE * size.y * .109, GOLD, BRASS, DIAMOND)
	for s in SIDES:
		var strap := p + size * Vector3(s * .257, 0, 0)
		_belt(strap, size)
		var clasp := strap + size * Vector3(0, .55, .533)
		_box(clasp, size * Vector3(.154, .199, .039), EDGE, BRASS)
		_box(clasp + size * Vector3(0., 0., .021), size * Vector3(.088, .109, .028), OAK)


# Follow the canvas over the shoulders, flap and rounded bottom seam.
func _belt(at: Vector3, size: Vector3) -> void:
	const PATH := [Vector2(.0, -.416), Vector2(.167, -.512), Vector2(.842, -.512),
		Vector2(1.009, -.416), Vector2(1.009, .416), Vector2(.817, .531),
		Vector2(.477, .541), Vector2(.17, .512), Vector2(.0, .416)]
	var side := Vector3.RIGHT * size.x * .053
	var a := at + size * Vector3(0, PATH[0].x, PATH[0].y)
	for i in range(1, PATH.size()):
		var b := at + size * Vector3(0, PATH[i].x, PATH[i].y)
		_face(a - side, b - side, b + side, a + side, LASH)
		a = b


func _roll(at: Vector3) -> void:
	_tube(at + Vector3.LEFT * .291, at + Vector3.RIGHT * .291, .096, .096, JADE, 0, 12)
	for side in SIDES:
		var along: Vector3 = Vector3.RIGHT * side
		var end: Vector3 = at + along * .291
		_tube(end, end + along * .018, .096, .081, TURQUOISE, 0, 12)
		_tube(end + along * .018, end + along * .021, .081, .001, TEAL, 0, 12)
		_tube(end + along * .02, end + along * .025, .061, .043, JADE, 0, 12)
		_tube(end + along * .025, end + along * .028, .043, .001, MINT, 0, 12)
		_tube(at + along * .119, at + along * .17, .102, .102, LASH, 0, 12)
		_tube(at + along * .137, at + along * .151, .103, .103, GOLD, BRASS, 12)


func _shelter() -> void:
	# Raise the cargo off the damp ground on a four-legged pallet.
	_box(Vector3(0, .175, .071), Vector3(1.14, .077, .556), CEDAR, WOOD)
	_box(Vector3(0, .177, .071), Vector3(1.15, .014, .562), GOLD, BRASS)
	for s in SIDES:
		for end in SIDES:
			var leg := Vector3(.505 * s, .056, .071 + .224 * end)
			_box(leg, Vector3(.093, .276, .093), OAK, WOOD)
			_box(leg, Vector3(.104, .041, .104), JADE)
	var crate_base := Vector3(-.2, .213, .09)
	_case(crate_base)
	_pack(crate_base + Vector3.UP * .276, Vector3(.48, .252, .335), CANVAS)
	_pack(Vector3(.337, .213, .074), Vector3(.382, .304, .424), RUBY)
	_pack(Vector3(.337, .519, .074), Vector3(.308, .169, .33), JADE)
	# The roof rises above the marker. Overlap broad folded palm blades
	# over a double pitch and leave their cut ends uneven along the eaves.
	_box(Vector3(.466, .68, -.22), Vector3(.096, 1.51, .096), CEDAR, WOOD)
	for s in SIDES:
		var fascia := Vector3(0, 1.446, .268 * s)
		_box(fascia, Vector3(1.181, .072, .073), CEDAR, WOOD)
		_box(fascia + Vector3.BACK * s * .039, Vector3(1.16, .015, .011), GOLD, BRASS)
		_box(Vector3(.46 * s, 1.435, 0), Vector3(.069, .082, .638), OAK, WOOD)
		var rake := Basis(Vector3.BACK, -s * .38)
		_box(Vector3(.306 * s, 1.571, 0), Vector3(.682, .033, .72), TEAL, 0, rake)
		# A pair of gold-braced gables beneath the eaves.
		for end in SIDES:
			_box(Vector3(.261 * s, 1.558, .318 * end), Vector3(.572, .046, .064), RIM, WOOD, rake)
			_box(Vector3(.437 * s, 1.49, .318 * end), Vector3(.051, .067, .073), GOLD, BRASS, rake)
		for i in 6:
			_palms(s, i)
		var ridge := Vector3(0, 1.737, .37 * s)
		_tube(ridge, ridge + Vector3.BACK * s * .024, .058, .037, GOLD, BRASS)
		_tube(ridge + Vector3.BACK * s * .024, ridge + Vector3.BACK * s * .028, .037, .001, TURQUOISE)
		_box(Vector3(0, 1.554, .32 * s), Vector3(.042, .227, .056), CEDAR, WOOD)
		_box(Vector3(0, 1.546, .323 * s), Vector3(.082, .082, .059), GOLD, BRASS, DIAMOND)
		_box(Vector3(0, 1.546, .323 * s), Vector3(.057, .057, .068), JADE, 0, DIAMOND)
	_tube(Vector3(0, 1.737, -.37), Vector3(0, 1.737, .37), .051, .051, OAK, WOOD)


func _palms(side: float, i: int) -> void:
	var p: Vector3 = Vector3(0, 1.724, (i - 2.5) * .117)
	var color := JADE.lerp(Color("84b839"), .33 + .28 * sin(.9 * i + side))
	var edge := Vector3.BACK * .091
	var length := .632 + .041 * cos(i * 3.77 + side)
	for j in 4:
		var u := (j + 1.) * .25
		var q := Vector3(length * side * u, 1.724 - .31 * u + .045 * sin(PI * u), p.z)
		var taper := 1. - .52 * smoothstep(.74, 1., u)
		var tip := Vector3.BACK * .091 * taper
		for s in SIDES:
			var a: Vector3 = p + edge * s + Vector3.DOWN * .026
			var b: Vector3 = q + tip * s + Vector3.DOWN * .026
			var dye := color.darkened(.12 + s * .084)
			if s == side:
				_face(p, a, b, q, dye)
			else:
				_face(p, q, b, a, dye)
		_tube(p, q, .006, .0045, Color("9bc452"), 0, 4)
		edge = tip
		p = q
