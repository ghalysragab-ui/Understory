extends RefCounted
## The outer basin is continuous. Terrain, water, plants, sound and habitat
## placement all consult the same plan, independent of chunk load order.
enum { GALLERY, PALM, COPPER, FIG, GRASS, MBAU, RIDGE }
const LIMIT := 1000.
const POOLS := [
	Vector2(-36, 54),
	Vector2(-274, -85),
	Vector2(345, 226),
	Vector2(184, -534),
	Vector2(-638, 447),
	Vector2(704, -716),
	Vector2(-717, -837),
	Vector2(737, 787),
	Vector2(245, 818)
]
const GAPS := [
	Vector2(39, -17),
	Vector2(-311, 185),
	Vector2(-420, -470),
	Vector2(277, -355),
	Vector2(679, -318),
	Vector2(-193, 731),
	Vector2(405, 681),
	Vector2(796, 398),
	Vector2(-761, -218)
]
const CELL := 64.
var paths: Array[PackedVector2Array] = []
var links := {}
var pools := {}
var gaps := {}


func _key(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


func _init():
	for sites in [POOLS, GAPS]:
		var db: Dictionary = pools if sites == POOLS else gaps
		for p: Vector2 in sites:
			var center := _key(p)
			for j in range(-1, 2):
				for i in range(-1, 2):
					db[center + Vector2i(i, j)] = p
	paths.append(
		PackedVector2Array(
			[
				Vector2(0, 36),
				Vector2(-8, 39),
				Vector2(-18, 41),
				Vector2(-26, 43),
				Vector2(-36, 41),
				Vector2(-50, 43),
				Vector2(-57, 54),
				Vector2(-52, 66),
				Vector2(-36, 70),
				Vector2(-22, 64),
				Vector2(-14, 56),
				Vector2(-8, 47),
				Vector2(-8, 39)
			]
		)
	)
	# Each fork connects to an existing walk. A long circuit between the
	# headwaters and southern floodplain has stops along both banks.
	_link(
		[
			[-170, -42],
			[-218, -54],
			[-249, -95],
			[-275, -99],
			[-338, -125],
			[-464, -104],
			[-638, -214],
			[-761, -218],
			[-850, -298],
			[-737, -486],
			[-820, -665],
			[-740, -840],
			[-511, -900],
			[-233, -841],
			[-48, -881],
			[45, -881],
			[226, -825],
			[435, -918],
			[566, -782],
			[686, -734],
			[817, -678],
			[882, -460],
			[802, -378],
			[679, -318],
			[576, -155],
			[666, 47],
			[813, 238],
			[796, 398],
			[873, 651],
			[753, 800],
			[531, 905],
			[258, 834],
			[41, 876],
			[-25, 876],
			[-193, 731],
			[-436, 855],
			[-697, 754],
			[-784, 568],
			[-662, 445],
			[-605, 324],
			[-749, 155],
			[-813, -35],
			[-761, -218]
		]
	)
	_link([[162, -74], [232, -110], [348, -130], [483, -263], [679, -318]])
	_link([[-59, -171], [-150, -280], [-325, -334], [-420, -470], [-564, -552], [-737, -486]])
	_link([[88, -161], [183, -254], [277, -355], [236, -480], [202, -526], [178, -683], [226, -825]])
	_link([[-154, 159], [-225, 215], [-311, 185], [-435, 261], [-605, 324]])
	_link([[147, 148], [220, 217], [324, 240], [458, 301], [658, 222], [813, 238]])
	_link([[108, 146], [155, 332], [302, 463], [405, 681], [258, 834]])
	_link([[-81, 177], [-163, 296], [-329, 444], [-403, 569], [-193, 731]])
	for path in paths:
		for i in range(1, path.size()):
			var a := path[i - 1]
			var b := path[i]
			var low := _key(a.min(b) - Vector2.ONE * 10.)
			var high := _key(a.max(b) + Vector2.ONE * 10.)
			for z in range(low.y, high.y + 1):
				for x in range(low.x, high.x + 1):
					var key := Vector2i(x, z)
					if not links.has(key):
						links[key] = PackedVector2Array()
					links[key].append(a)
					links[key].append(b)


func _link(points: Array):
	var line := PackedVector2Array()
	for pair in points:
		var b := Vector2(pair[0], pair[1])
		if line.size() > 0:
			var a := line[-1]
			var n := ceili(a.distance_to(b) / 19.)
			for i in range(1, n):
				var t := float(i) / n
				var p := a.lerp(b, t)
				var turn := 8. * sin(p.x * 0.046 + p.y * 0.035) + 4. * cos(p.x * 0.074 - p.y * 0.06)
				p += a.direction_to(b).orthogonal() * turn * sin(t * PI) * smoothstep(16., 40., absf(p.x))
				line.append(p)
		line.append(b)
	paths.append(line)


func trail(p: Vector2) -> float:
	var key := _key(p)
	if not links.has(key):
		return 10.
	var data: PackedVector2Array = links[key]
	var sq := 100.
	for i in range(0, data.size(), 2):
		sq = minf(
			sq, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, data[i], data[i + 1]))
		)
	return sqrt(sq)


func pool_radius(p: Vector2) -> float:
	var key := _key(p)
	if not pools.has(key):
		return INF
	var d: Vector2 = p - pools[key]
	var r := (d * Vector2(0.79, 1.)).length()
	return r + 0.78 * sin(0.51 * d.x + 0.27 * d.y) + 0.47 * cos(0.63 * d.y)


func clearing(p: Vector2) -> float:
	var key := _key(p)
	if not gaps.has(key):
		return INF
	var d: Vector2 = p - gaps[key]
	var size := 1. if gaps[key] == GAPS[0] else 0.46
	return (d * Vector2(0.93, 1.27)).length() * size + 1.8 * sin(p.x * 0.27 + p.y * 0.12)


func biome(p: Vector2, bank: float) -> int:
	var radius := pool_radius(p)
	if radius < 22.:
		return PALM
	if bank < 5.:
		return GALLERY
	if clearing(p) < 22.:
		return GRASS
	if p.length_squared() < 150. * 150.:
		if p.y < -20. and p.x < 0.:
			return COPPER
		if p.x > 26.:
			return RIDGE
		if p.y > 32.:
			return FIG
		return MBAU
	# Ridges and tongues of moist forest follow the long hills as they
	# cross the smaller, irregular changes in light and canopy height.
	var hills := sin(p.x * 0.013 + 0.54 * cos(p.y * 0.019)) + 0.77 * sin(p.y * 0.026 - p.x * 0.009)
	var warmth := cos(p.x * 0.022 + p.y * 0.014) + 0.31 * sin(p.y * 0.087 + p.x * 0.041)
	if hills > 1.08:
		return RIDGE
	if hills < -1.14:
		return PALM
	if warmth > 0.82:
		return COPPER
	if warmth < -0.78:
		return FIG
	return GRASS if hills > 0.56 else MBAU
