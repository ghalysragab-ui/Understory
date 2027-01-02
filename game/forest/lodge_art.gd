extends RefCounted
## Hand-built joinery, shingles and woven fabrics. The cabin is one static
## surface. The four movable pieces are built on demand and reuse the shader.
const WOOD := 1
const BRASS := 2
const CLOTH := 3
const GLASS := 4
const CANE := 5
const SHINGLE := 6
const INK := Color("19192e")
const CEDAR := Color("854939")
const RIM := Color("bd7143")
const OAK := Color("563044")
const GOLD := Color("e7a74c")
const EDGE := Color("ffda83")
const JADE := Color("1d6870")
const TEAL := Color("113c4c")
const RUBY := Color("a6332a")
const SIDES := [-1., 1.]
# The upgrade diagram numbers rows from top to bottom. Leave the bottom
# .76 m for the six framed photographs.
const SHELVES := [[1.], [1.78, .79], [2.19, 1.49, .79]]
const SCALES := [1., .93, .66]
const DIAMOND := Basis(Vector3.BACK, PI / 4.)
var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 74255
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish() -> ArrayMesh:
	_st.index()
	return _st.commit()


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, part := 0) -> void:
	_st.set_normal((b - a).cross(d - a).normalized())
	_st.set_color(color)
	_st.set_uv2(Vector2(part, 0))
	for j in [0, 2, 1, 0, 3, 2]:
		_st.set_uv([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN][j])
		_st.add_vertex([a, b, c, d][j])


func _box(p: Vector3, size: Vector3, color: Color, part := 0, basis := Basis.IDENTITY) -> void:
	var axes := [basis.x * size.x * .5, basis.y * size.y * .5, basis.z * size.z * .5]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var v: Vector3 = axes[(i + 2) % 3]
		var a: Vector3 = p + axes[i]
		var b: Vector3 = p - axes[i]
		_face(a - u - v, a + u - v, a + u + v, a - u + v, color, part)
		_face(b - u - v, b - u + v, b + u + v, b + u - v, color, part)


func _tube(a: Vector3, b: Vector3, r: float, end: float, color: Color, part := 0, n := 8) -> void:
	var frame := Quaternion(Vector3.UP, (b - a).normalized())
	var u := frame * Vector3.BACK
	for i in n:
		var v := frame * Vector3.BACK.rotated(Vector3.UP, TAU * (i + 1) / n)
		_face(a + u * r, a + v * r, b + v * end, b + u * end, color, part)
		u = v


func _lamp(base: Vector3, s: float) -> void:
	var up := Vector3.UP * s
	_tube(base - up * .017, base, .001, .17 * s, INK)
	_tube(base, base + up * .09, .17 * s, .125 * s, INK)
	_tube(base + up * .07, base + up * .10, .14 * s, .14 * s, GOLD, BRASS)
	_tube(base + up * .10, base + up * .42, .125 * s, .155 * s, EDGE, GLASS)
	for i in 6:
		var edge := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.) * s
		_tube(base + up * .10 + edge * .13, base + up * .42 + edge * .16, .012 * s, .012 * s, INK, 0, 4)
	_tube(base + up * .42, base + up * .45, .185 * s, .19 * s, GOLD, BRASS)
	_tube(base + up * .45, base + up * .56, .21 * s, .057 * s, INK)
	_tube(base + up * .56, base + up * .63, .065 * s, 0., GOLD, BRASS)


func cabin(tier := 1) -> void:
	_floor()
	_porch()
	_walls()
	_roof()
	if tier == 1:
		_gallery()
	else:
		_cases(tier)
		_portico(tier)
	# Hand-knotted central runner and ochre fringe.
	_box(Vector3(0, .008, .44), Vector3(2.13, .016, 3.52), RUBY, CLOTH)
	for side in SIDES:
		for i in 47:
			_box(Vector3((i - 23) * .045, .008, .44 + side * 1.79),
				Vector3(.026, .009, .075 + .025 * sin(i)), EDGE)
	for x in [-1.28, 1.28]:
		_tube(Vector3(x, 2.90, .22), Vector3(x, 3.64, .22), .016, .016, INK)
		_lamp(Vector3(x, 2.31, .22), 1.02)


func _floor() -> void:
	_box(Vector3(0, -.20, 0), Vector3(6.84, .28, 5.56), INK)
	for i in 22:
		var tint := CEDAR.lerp(OAK, _rng.randf_range(.26, .72))
		_box(Vector3(0, -.04, (i - 10.5) * .252), Vector3(6.84, .08, .245), tint, WOOD)
	for side in SIDES:
		for i in 4:
			var foot := Vector3((i - 1.5) * 2.14, 0, side * 2.61)
			_tube(foot - Vector3.UP * 1.73, foot, .16, .142, OAK, WOOD)
		_box(Vector3(side * 3.40, -.24, 0), Vector3(.09, .20, 5.6), CEDAR, WOOD)
		_box(Vector3(0, -.24, side * 2.78), Vector3(6.78, .20, .09), CEDAR, WOOD)


func _porch() -> void:
	# The jetty wraps behind the existing landing. Extend only boards
	# that clear its far edge, leaving the counter and trail untouched.
	for i in 14:
		var far := 6.60 if i >= 8 else 5.0
		var x := -2.15 + (i + .5) * .268
		var p := Vector3(x, -.06, (far + 2.775) * .5)
		_box(p, Vector3(.261, .12, far - 2.775), OAK.lerp(CEDAR, _rng.randf() * .45), WOOD)
		for z in [2.91, far - .13]:
			_tube(Vector3(x, 0, z), Vector3(x, .007, z), .021, .001, INK)
	for x in [-2.07, 1.52]:
		var far := 4.91 if x < 0 else 6.51
		var mid := (far + 2.68) * .5
		for y in [-.18, .51, .82]:
			_box(Vector3(x, y, mid), Vector3(.10, .084, far - 2.68), CEDAR if y > .7 else OAK, WOOD)
		_box(Vector3(x, .87, mid), Vector3(.12, .02, far - 2.68), RIM, WOOD)
		for z in [far, mid]:
			var post := Vector3(x, 0, z)
			_box(post - Vector3.UP * .12, Vector3(.16, 2.26, .16), OAK, WOOD)
			_box(post + Vector3.UP, Vector3(.18, .054, .18), GOLD, BRASS)
			_box(post + Vector3.UP * 1.06, Vector3(.212, .078, .212), INK)
	# A pair of brass-bound sconces frame the entry.
	for side in SIDES:
		var p := Vector3(side * 1.14, 1.80, 3.02)
		_box(p - Vector3.BACK * .13, Vector3(.36, .08, .58), CEDAR, WOOD)
		_lamp(p, 1.05)
		for x in [1.09, 3.27]:
			var post := Vector3(x * side, 0, 2.69)
			_box(post + Vector3.UP * 1.45, Vector3(.205, 2.9, .22), CEDAR, WOOD)
			for y in [.16, 2.33]:
				_box(post + Vector3.UP * y, Vector3(.24, .24, .25), INK)
				_box(post + Vector3.UP * (y + .045), Vector3(.25, .037, .26), GOLD, BRASS)
		for y in [.17, 1.03]:
			_box(Vector3(side * 2.17, y, 2.779), Vector3(2.15, .10, .078), OAK, WOOD)
			_box(Vector3(side * 2.17, y + .062, 2.779), Vector3(2.16, .026, .084), RIM, WOOD)
	_box(Vector3(0, 2.655, 2.73), Vector3(2.64, .59, .18), INK)
	_box(Vector3(0, 2.655, 2.821), Vector3(2.50, .47, .046), GOLD, BRASS)
	_box(Vector3(0, 2.655, 2.835), Vector3(2.43, .40, .046), TEAL)
	for x in [-1.105, 1.105]:
		_box(Vector3(x, 2.655, 2.86), Vector3(.078, .078, .01), GOLD, BRASS, DIAMOND)


func _walls() -> void:
	for i in 14:
		var y := (i + .5) * .207
		var tint := CEDAR.lerp(OAK, _rng.randf_range(.18, .68))
		_box(Vector3(0, y, -2.65), Vector3(6.6, .205, .15), tint, WOOD)
		for side in SIDES:
			if i < 5 or i >= 11:
				_box(Vector3(side * 2.17, y, 2.65), Vector3(2.20, .205, .15), tint, WOOD)
				_box(Vector3(side * 3.3, y, 0), Vector3(.15, .205, 5.44), tint, WOOD)
			else:
				_box(Vector3(side * 3.3, y, -2.12), Vector3(.15, .205, 1.19), tint, WOOD)
				_box(Vector3(side * 3.3, y, 2.49), Vector3(.15, .205, .46), tint, WOOD)
				for x in [1.36, 2.98]:
					_box(Vector3(x * side, y, 2.65), Vector3(.58, .205, .15), tint, WOOD)
	_box(Vector3(0, 2.58, 2.65), Vector3(2.16, .596, .153), OAK, WOOD)
	for side in SIDES:
		# Recessed hardwood window frames and green shutters.
		for y in [.158, 1.024, 2.316, 2.81]:
			_box(Vector3(side * 3.3, y, 0), Vector3(.29, .11, 5.46), RIM if y == 1.024 else OAK, WOOD)
			_box(Vector3(side * 2.17, y, 2.65), Vector3(2.2, .105, .26), CEDAR, WOOD)
		for z in [-2.61, -1.53, .36, 2.27, 2.61]:
			_box(Vector3(side * 3.3, 1.45, z), Vector3(.23, 2.9, .16), OAK, WOOD)
		for z in [-.58, 1.31]:
			_box(Vector3(side * 3.3, 1.66, z), Vector3(.095, 1.25, .058), CEDAR, WOOD)
		for y in [1.89, 2.125]:
			_box(Vector3(side * 3.3, y, .36), Vector3(.11, .043, 3.86), CEDAR, WOOD)
		for x in [1.51, 2.17, 2.83]:
			_box(Vector3(x * side, 1.65, 2.65), Vector3(.094, 1.25, .21), OAK, WOOD)
		for x in [1.40, 2.94]:
			_box(Vector3(x * side, 1.66, 2.76), Vector3(.47, 1.23, .09), TEAL)
			for i in 9:
				_box(Vector3(x * side, 1.13 + i * .13, 2.82), Vector3(.37, .102, .047),
					JADE, WOOD, Basis(Vector3.RIGHT, -.24))
		_box(Vector3(2.17 * side, 1.89, 2.65), Vector3(1.25, .053, .17), CEDAR, WOOD)


func _roof() -> void:
	for z in [-2.65, 2.65]:
		# Close the gable with lapped boards under the rafters.
		for i in 8:
			_box(Vector3(0, 2.98 + .18 * i, z), Vector3(6.64 - .80 * i, .181, .136),
				CEDAR.lerp(OAK, .42 + .18 * cos(i)), WOOD)
		_box(Vector3(0, 3.62, z), Vector3(.155, 1.5, .205), OAK, WOOD)
		for side in SIDES:
			_box(Vector3(side * 1.37, 3.34, z), Vector3(.15, 1.10, .21), OAK, WOOD,
				Basis(Vector3.BACK, side * .62))
		# Brass-edged diamond in the same colours as the trading cloth.
		for i in 4:
			var w := .74 - .2 * i
			_box(Vector3(0, 3.56, z), Vector3(w, w, .245 + .019 * i),
				[TEAL, GOLD, RUBY, EDGE][i], 0, DIAMOND)
	for z in [-2.64, .22, 2.64]:
		_box(Vector3(0, 2.952, z), Vector3(6.8, .164, .17), OAK, WOOD)
		for side in SIDES:
			_box(Vector3(side * 2.76, 2.58, z), Vector3(1.15, .139, .165), CEDAR, WOOD,
				Basis(Vector3.BACK, -.61 * side))
	for side in SIDES:
		var frame := Basis(Vector3.BACK, -side * atan(.45))
		var p := Vector3(1.90 * side, 3.575, 0)
		_box(p, Vector3(4.17, .14, 6.48), OAK, WOOD, frame)
		for i in 10:
			var tile := p + frame * Vector3((i - 4.5) * .414 * side, .081, 0)
			_box(tile, Vector3(.442, .071, 6.54), TEAL.lerp(JADE, _rng.randf() * .42), SHINGLE,
				Basis(Vector3.BACK, -side * .314))
		for z in [-3.24, -2.62, -1.35, .22, 1.53, 2.62, 3.24]:
			var beam: Vector3 = p + Vector3.BACK * z
			_box(beam - frame.y * .105, Vector3(4.25, .207, .126), CEDAR, WOOD, frame)
			if absf(z) > 3.:
				_box(beam + Vector3.BACK * signf(z) * .067, Vector3(4.23, .068, .016), RIM, WOOD, frame)
	_tube(Vector3(0, 4.43, -3.38), Vector3(0, 4.43, 3.38), .155, .155, CEDAR, WOOD, 10)
	for side in SIDES:
		_tube(Vector3(0, 4.43, side * 3.38), Vector3(0, 4.43, side * 3.41), .155, .001, RIM, WOOD, 10)
	_box(Vector3(0, 4.18, 0), Vector3(.158, .37, 6.60), OAK, WOOD)


func _gallery() -> void:
	_box(Vector3(0, .48, -2.05), Vector3(6.04, .89, .79), OAK, WOOD)
	for y in [.085, .824, .933]:
		_box(Vector3(0, y, -2.05), Vector3(6.17, .125, .89), CEDAR, WOOD)
		_box(Vector3(0, y, -1.598), Vector3(6.16, .019, .018), GOLD, BRASS)
	for i in 6:
		var x := i - 2.5
		# A lined niche catches the silhouette of each animal. The taller
		# middle cornice leaves the open gable visible above the collection.
		var h := 2.38 if absf(x) < 1. else 2.20
		_box(Vector3(x, 1.55, -2.53), Vector3(1., 1.64, .067), TEAL)
		_box(Vector3(x, h - .045, -2.23), Vector3(1.02, .127, .78), CEDAR, WOOD)
		_box(Vector3(x, h + .03, -2.22), Vector3(1.03, .031, .86), GOLD, BRASS)
		_box(Vector3(x, h + .088, -2.23), Vector3(1.03, .082, .86), OAK, WOOD)
		_box(Vector3(x, 1.0 - .01, -2.05), Vector3(.963, .02, .823), INK)
		_door(x)
		for side in SIDES:
			var col := Vector3(x + side * .452, 1.54, -2.48)
			_box(col, Vector3(.026, 1.13, .025), GOLD, BRASS)
		_box(Vector3(x, h - .127, -2.19), Vector3(.46, .019, .14), EDGE, GLASS)
	for i in 7:
		var x := i - 3
		var h := 2.40 if absf(x) <= 1. else 2.20
		_box(Vector3(x, h * .5, -2.44), Vector3(.082, h, .214), RIM, WOOD)
		_box(Vector3(x, .45, -1.6), Vector3(.078, .735, .06), RIM, WOOD)


func _door(x: float) -> void:
	_box(Vector3(x, .46, -1.643), Vector3(.904, .52, .07), CEDAR, WOOD)
	_box(Vector3(x, .46, -1.602), Vector3(.778, .38, .024), OAK, WOOD)
	for j in 3:
		var w := .237 - .077 * j
		_box(Vector3(x, .46, -1.58 + .018 * j), Vector3(w, w, .027),
			[TEAL, GOLD, RUBY][j], 0, DIAMOND)


# Gold-edged cedar shelves with a different velvet lining on each level.
# The raised back sits below the rafters and carries the atlas medal rail.
func _cases(tier: int) -> void:
	var rows: Array = SHELVES[tier - 1]
	var top := 2.77 if tier == 2 else 2.96
	var framing := CEDAR if tier == 2 else Color("633149")
	var lining := [Color("302550"), TEAL, Color("154945")]
	_box(Vector3(0, .40, -2.05), Vector3(6.04, .68, .79), OAK, WOOD)
	for y in [.085, .74]:
		_box(Vector3(0, y, -2.05), Vector3(6.17, .088, .89), framing, WOOD)
		_box(Vector3(0, y, -1.598), Vector3(6.16, .019, .018), GOLD, BRASS)
	for i in 6:
		_door(i - 2.5)
	for j in rows.size():
		var y: float = rows[j]
		var rise := .99 if tier == 2 else .70
		var velvet: Color = lining[rows.size() - 1 - j]
		if j < rows.size() - 1:
			_box(Vector3(0, y - .046, -2.05), Vector3(6.17, .07, .89), framing, WOOD)
			_box(Vector3(0, y - .04, -1.596), Vector3(6.16, .023, .018), GOLD, BRASS)
		for i in 6:
			var x := i - 2.5
			_box(Vector3(x, y - .006, -2.05), Vector3(.962, .012, .85), INK)
			_box(Vector3(x, y + rise * .49, -2.513), Vector3(1., rise, .063), velvet)
			# Fine fillets over the velvet, terminating in enamel rosettes.
			for side in SIDES:
				var foot := Vector3(x + side * .412, y, -2.47)
				_box(foot + Vector3.UP * rise * .4, Vector3(.014, rise * .68, .015), GOLD, BRASS)
				_box(foot + Vector3.UP * rise * .74, Vector3(.057, .057, .013), GOLD, BRASS, DIAMOND)
				_box(foot + Vector3.UP * rise * .74 + Vector3.BACK * .012, Vector3(.034, .034, .013), RUBY, 0, DIAMOND)
			_box(Vector3(x, y + rise - .09, -2.12), Vector3(.46, .016, .15), EDGE, GLASS)
	for i in 7:
		var x := i - 3.
		_box(Vector3(x, top / 2., -2.465), Vector3(.09, top, .196), RIM, WOOD)
		_box(Vector3(x, .422, -1.60), Vector3(.064, .61, .06), RIM, WOOD)
		# Turned pillars rise from the plinth to the cornice.
		var origin := Vector3(x, .78, -1.72)
		_tube(origin, Vector3(x, top, -1.72), .037, .035, framing, WOOD)
		for y in [.81, top - .14]:
			var p := Vector3(x, y, -1.72)
			_tube(p, p + Vector3.UP * .07, .05, .047, GOLD, BRASS)
			_tube(p + Vector3.UP * .034, p + Vector3.UP * .05, .052, .052, INK)
	_box(Vector3(0, top - .045, -2.05), Vector3(6.17, .085, .89), framing, WOOD)
	_box(Vector3(0, top - .09, -1.594), Vector3(6.17, .018, .015), GOLD, BRASS)
	_box(Vector3(0, top + .008, -2.05), Vector3(6.22, .032, .92), GOLD, BRASS)
	for side in SIDES:
		for i in 4:
			var p := Vector3((2.26 + .225 * i) * side, top - .037, -1.595)
			_box(p, Vector3(.045, .045, .016), EDGE, BRASS, DIAMOND)


# The tier is visible from the landing too. Brass fanlights frame the
# original nameboard. The final renovation adds woven valances and lamps.
func _portico(tier: int) -> void:
	for side in SIDES:
		for i in 3:
			var p := Vector3(side * (1.70 + .465 * i), 2.655, 2.758)
			var size := .31 if i == 1 else .22
			_box(p, Vector3(size, size, .055), GOLD, BRASS, DIAMOND)
			_box(p + Vector3.BACK * .035, Vector3(size * .8, size * .8, .014), TEAL, 0, DIAMOND)
			_box(p + Vector3.BACK * .05, Vector3(size * .4, size * .4, .014), EDGE, GLASS, DIAMOND)
		_box(Vector3(2.17 * side, 2.40, 2.8), Vector3(2.14, .047, .08), GOLD, BRASS)
		if tier < 3:
			continue
		var plinth := Vector3(side * 3.26, 1.80, 3.02)
		_box(plinth + Vector3(0, -.025, -.13), Vector3(.34, .08, .58), CEDAR, WOOD)
		_lamp(plinth, .87)
		var lintel := Vector3(side * 2.17, 2.33, 2.96)
		_box(lintel, Vector3(1.98, .068, .47), JADE, WOOD, Basis(Vector3.RIGHT, .20))
		_box(lintel + Vector3(0, -.13, .225), Vector3(2.02, .216, .024), RUBY, CLOTH)
		_box(lintel + Vector3(0, -.242, .225), Vector3(2.04, .024, .04), GOLD, BRASS)


func furniture(id: int) -> void:
	match id:
		1:
			_chair()
		2:
			_trunk()
		3:
			_palm()
		4:
			_table()


func _chair() -> void:
	var straw := Color("d3995c")
	for side in SIDES:
		for end in SIDES:
			var leg := Vector3(.344 * side, 0, .301 * end)
			_tube(leg, leg * .94 + Vector3.UP * .668, .046, .032, RIM, WOOD)
			_tube(leg + Vector3.UP * .06, leg + Vector3.UP * .108, .047, .047, GOLD, BRASS)
		var p := Vector3(.327 * side, .66, -.3)
		_tube(p, p + Vector3.BACK * .623, .054, .039, RIM, WOOD)
		_tube(p, p + Vector3(0, .48, -.125), .043, .037, RIM, WOOD)
		_tube(p + Vector3(0, .41, -.10), p + Vector3(0, .46, -.114), .043, .043, GOLD, BRASS)
	_box(Vector3(0, .812, -.345), Vector3(.614, .59, .045), straw, CANE, Basis(Vector3.RIGHT, -.258))
	_box(Vector3(0, 1.115, -.422), Vector3(.745, .08, .085), RIM, WOOD)
	_box(Vector3(0, .4, 0), Vector3(.732, .087, .644), RIM, WOOD)
	_box(Vector3(0, .474, .017), Vector3(.61, .11, .61), TEAL)
	_box(Vector3(0, .496, .017), Vector3(.628, .014, .628), GOLD, BRASS)
	_box(Vector3(.045, .672, -.202), Vector3(.467, .34, .123), RUBY, CLOTH, Basis(Vector3.RIGHT, -.215))


func _trunk() -> void:
	_box(Vector3(0, .264, 0), Vector3(.99, .484, .56), TEAL, WOOD)
	for i in 5:
		_box(Vector3(0, .068 + i * .098, .284), Vector3(.969, .089, .023), JADE, WOOD)
	for y in [.05, .35, .48]:
		_box(Vector3(0, y, 0), Vector3(1.02, .052, .61), OAK, WOOD)
		_box(Vector3(0, y + .024, 0), Vector3(1.025, .014, .618), GOLD, BRASS)
	for side in SIDES:
		for x in [.31, .49]:
			_box(Vector3(side * x, .275, 0), Vector3(.058, .523, .632), CEDAR, WOOD)
			for y in [.063, .336, .467]:
				_box(Vector3(side * x, y, .319), Vector3(.061, .062, .017), GOLD, BRASS)
	_box(Vector3(0, .355, .31), Vector3(.202, .14, .029), GOLD, BRASS)
	_box(Vector3(0, .355, .33), Vector3(.09, .163, .025), INK)
	_box(Vector3(0, .339, .357), Vector3(.06, .059, .045), GOLD, BRASS, DIAMOND)


func _palm() -> void:
	var p := Vector3.UP * .487
	_tube(Vector3.ZERO, p, .142, .257, RUBY, WOOD, 12)
	for h in [.30, .41, .49]:
		var radius: float = .155 + h * .233
		_tube(Vector3.UP * h, Vector3.UP * (h + .028), radius, radius, GOLD if h < .45 else TEAL, BRASS, 12)
	_tube(p, p + Vector3.UP * .01, .27, 0., INK, 0, 12)
	for i in 10:
		var axis := Vector3.BACK.rotated(Vector3.UP, i * 2.4)
		var base := p + axis * .075
		var start := base + axis * .062 + Vector3.UP * (.18 + .034 * i)
		_tube(base, start, .013, .009, Color("9db332"), 0, 5)
		var last := start
		var width := Vector3.ZERO
		var tint := Color("127073").lerp(Color("c3dc3e"), _rng.randf() * .83)
		for j in 6:
			var t := (j + 1.) / 6.
			var mid := start + axis * (.54 - .04 * i) * t + Vector3.UP * (.29 * sin(t * PI) + .069 * i * t)
			var w := axis.cross(Vector3.UP) * .145 * sin(PI * t)
			for side in SIDES:
				_face(last, mid, mid + w * side - Vector3.UP * w.length() * .46,
					last + width * side - Vector3.UP * width.length() * .46, tint.darkened(.13 + .11 * side))
			width = w
			last = mid


func _table() -> void:
	for side in SIDES:
		for end in SIDES:
			var p := Vector3(.305 * side, 0, .238 * end)
			_tube(p, p + Vector3.UP * .72, .039, .054, CEDAR, WOOD)
			_tube(p + Vector3.UP * .08, p + Vector3.UP * .116, .042, .042, GOLD, BRASS)
	_box(Vector3(0, .59, 0), Vector3(.618, .192, .468), TEAL, WOOD)
	_box(Vector3(0, .59, .247), Vector3(.502, .137, .039), JADE, WOOD)
	_box(Vector3(0, .59, .27), Vector3(.068, .068, .044), GOLD, BRASS, DIAMOND)
	_box(Vector3(0, .72, 0), Vector3(.79, .065, .61), CEDAR, WOOD)
	_box(Vector3(0, .746, 0), Vector3(.80, .017, .62), GOLD, BRASS)
	_box(Vector3(0, .773, 0), Vector3(.78, .039, .60), CEDAR, WOOD)
	_lamp(Vector3(-.148, .79, -.054), .90)
	for i in 3:
		var angle := Basis(Vector3.UP, .11 * i - .05)
		var p := Vector3(.164, .814 + i * .053, .016)
		_box(p, Vector3(.194, .042, .27), EDGE, 0, angle)
		_box(p + Vector3.UP * .023, Vector3(.21, .009, .285), [RUBY, TEAL, OAK][i], 0, angle)
