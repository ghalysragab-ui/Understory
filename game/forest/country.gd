extends RefCounted
## The outer basin is continuous. Terrain, water, plants, sound and habitat
## placement all consult the same plan, independent of chunk load order.
enum { GALLERY, PALM, COPPER, FIG, GRASS, MBAU, RIDGE }
const LIMIT := 6000.
# Named points denote reachable footing, including the two shallow crossings.
const LANDMARKS := {
	"Crown Rock": Vector2(-2130, -2220),
	"Amber Gorge": Vector2(-1470, -1420),
	"Lily Reach": Vector2(-2320, 180),
	"Pioneer Fall": Vector2(-1670, 1640),
	"Palm Islands": Vector2(-2270, 2400),
	"Canopy Gate": Vector2(1820, 2110),
	"Orchid Shelf": Vector2(2320, 1020),
	"Elephant Glade": Vector2(1780, -570),
	"Mbau Cathedral": Vector2(1620, -1670),
	"Granite Steps": Vector2(2420, -2470),
	"North Ford": Vector2(10, -2380),
	"South Ford": Vector2(10, 2460),
	"Reed Pool": Vector2(-33, 355),
	"Fig Pool": Vector2(-73, -1640),
	"Sunbird Pool": Vector2(-47, 3670),
	"Mist Pool": Vector2(-32, -5320),
}
const FIRST_BEND := 12
const POOLS := [
	Vector2(-36, 54),
	Vector2(-274, -85),
	Vector2(345, 226),
	Vector2(184, -534),
	Vector2(-638, 447),
	Vector2(704, -716),
	Vector2(-717, -837),
	Vector2(737, 787),
	Vector2(245, 818),
	Vector2(-2320, 156),
	Vector2(-2270, 2375),
	Vector2(-1382, 471),
	Vector2(-954, 1174),
	Vector2(-1520, -48),
	Vector2(-1820, -1656),
	Vector2(-731, -1266),
	Vector2(-2760, 1939),
	Vector2(2664, -1095),
	Vector2(1338, -748),
	Vector2(1630, 217),
	Vector2(760, 1382),
	Vector2(1516, 1478),
	Vector2(2271, 627),
	Vector2(-721, 2137),
	Vector2(-2008, 543),
	Vector2(475, -1860),
	Vector2(1395, -2190),
	Vector2(-1775, -2470),
	Vector2(1529, 2430),
	Vector2(-1440, 2180),
	Vector2(2400, -1795),
	Vector2(755, -2062),
	Vector2(2030, 776),
	Vector2(-2300, -1340),
	Vector2(682, 2010),
	Vector2(-4960, -5683),
	Vector2(-5546, -2993),
	Vector2(-4855, -504),
	Vector2(-4963, 2006),
	Vector2(-5612, 5249),
	Vector2(-3855, -4095),
	Vector2(-3575, -1713),
	Vector2(-3724, 1088),
	Vector2(-3982, 3949),
	Vector2(-2984, -5367),
	Vector2(-2353, 3234),
	Vector2(-1166, -4888),
	Vector2(-1804, 3235),
	Vector2(988, -5027),
	Vector2(627, 3816),
	Vector2(1927, -5015),
	Vector2(2036, 3534),
	Vector2(3904, -5321),
	Vector2(3526, -2641),
	Vector2(3644, -142),
	Vector2(3455, 2360),
	Vector2(3925, 4996),
	Vector2(5165, -3782),
	Vector2(4920, -1026),
	Vector2(5041, 803),
	Vector2(4889, 3552)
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
	Vector2(-761, -218),
	Vector2(1780, -570),
	Vector2(-1670, 1640),
	Vector2(2706, 1620),
	Vector2(-2622, 2566),
	Vector2(-420, 1590),
	Vector2(2040, -1474),
	Vector2(1954, -176),
	Vector2(446, 1301),
	Vector2(-2332, -922),
	Vector2(-1274, -566),
	Vector2(-1850, -2510),
	Vector2(-575, -1800),
	Vector2(2670, -2688),
	Vector2(2320, 2220),
	Vector2(-2309, 1723),
	Vector2(-1140, 2300),
	Vector2(-1202, 250),
	Vector2(577, -1789),
	Vector2(-5636, -4389),
	Vector2(-4806, -1843),
	Vector2(-5329, 1369),
	Vector2(-5167, 3830),
	Vector2(-4043, -5062),
	Vector2(-3934, -3049),
	Vector2(-3580, -107),
	Vector2(-3961, 2718),
	Vector2(-3740, 4441),
	Vector2(-2470, -4190),
	Vector2(-2952, 4701),
	Vector2(-1293, -3680),
	Vector2(-1789, 5188),
	Vector2(634, -3753),
	Vector2(643, 4791),
	Vector2(2129, -4353),
	Vector2(2575, 4741),
	Vector2(3804, -4031),
	Vector2(3250, -1677),
	Vector2(3954, 1399),
	Vector2(3274, 3918),
	Vector2(4848, -5071),
	Vector2(5246, -2755),
	Vector2(4853, -385),
	Vector2(4880, 2320),
	Vector2(4433, 4850)
]
# Named outer clearings and pools. Keep these separate from LANDMARKS,
# whose order defines the district IDs used by the terrain generator.
const REGIONS := {
	"Fern Glade": GAPS[27],
	"High Pool": POOLS[44],
	"Orchid Glade": GAPS[42],
	"Heron Pool": POOLS[57],
	"Sunbird Clearing": GAPS[50],
	"Palm Hollow": GAPS[51],
	"Southern Pool": POOLS[56],
	"Moon Glade": GAPS[41],
	"Raffia Vale": GAPS[39],
	"Butterfly Glade": GAPS[30],
	"Westwater": POOLS[37],
	"Sundrop Glade": GAPS[32],
}
const CELL := 64.
const LILY := Vector2(-2320, 156)
const ISLANDS := Vector2(-2270, 2375)
const NAMED_RADIUS := 94.
enum { CROWN, GORGE, REACH, FALL, ISLES, GATE, ORCHID, GLADE, CATHEDRAL, STEPS, NORTH, SOUTH }
var centres := LANDMARKS.values()
var _district := {}
var _ridge := FastNoiseLite.new()
var _swale := FastNoiseLite.new()
var paths: Array[PackedVector2Array] = []
var links := {}
var pools := {}
var gaps := {}


func _key(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


func _init():
	_ridge.seed = 8107
	_ridge.frequency = .0024
	_ridge.fractal_octaves = 3
	_swale.seed = 9137
	_swale.frequency = .0073
	_swale.fractal_octaves = 2
	for i in centres.size():
		var loc := _key(centres[i])
		for z in range(-2, 3):
			for x in range(-2, 3):
				_district[loc + Vector2i(x, z)] = i
	for sites in [POOLS, GAPS]:
		var db: Dictionary = pools if sites == POOLS else gaps
		for p: Vector2 in sites:
			var center := _key(p)
			var span := 3 if p in [LILY, ISLANDS] else 1
			for j in range(-span, span + 1):
				for i in range(-span, span + 1):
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
	_high_trails()
	_floodplain_trails()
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
				if maxf(absf(a.x), absf(a.y)) < 1000. or n > 3:
					p += (
						a.direction_to(b).orthogonal()
						* turn
						* sin(t * PI)
						* smoothstep(16., 40., absf(p.x))
					)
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
	if pools[key] == LILY:
		d.y += 3.8 * sin(d.x * .085)
		d *= Vector2(.34, .46)
	elif pools[key] == ISLANDS:
		d.x += 6. * sin(d.y * .074)
		d *= Vector2(.27, .45)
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
	if maxf(absf(p.x), absf(p.y)) > 1000.:
		match district(p):
			CROWN, STEPS:
				return RIDGE
			GORGE:
				return COPPER
			GATE, ORCHID:
				return FIG
			FALL, GLADE:
				return GRASS
			ISLES, REACH:
				return PALM
			CATHEDRAL:
				return MBAU
		var band := _ridge.get_noise_2d(p.x, p.y)
		if band > .39:
			return RIDGE
		if band < -.37:
			return PALM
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


# Each of these routes is tied to a real node on the preceding circuit.
# The 12 m straight sections either side of an arch protect the sightline.
# Connect both old banks to the six new crossings. Follow dry ground
# except for the short straight section at each shallow ford.
func _floodplain_trails():
	_link([[-81,177], [-48,250], [-33,330], [-33,355], [-33,372], [-131,459], [-193,731]])
	_link([[-511,-900], [-187,-1164], [-73,-1620], [-73,-1640], [-73,-1660], [-194,-2090], [-72,-2380]])
	_link([[-72,-2380], [-422,-2880], [-126,-3260], [-357,-3890], [-106,-4210],
		[-391,-4532], [-105,-5051], [-32,-5300], [-32,-5320], [-32,-5340], [-92,-5710]])
	_link([[-656,2710], [-126,3080], [-223,3312], [-47,3650], [-47,3670], [-47,3690],
		[-229,4094], [-102,4620], [-492,5287], [-131,5650]])
	for crossing in [[-126,-3260], [-106,-4210], [-92,-5710], [-126,3080], [-102,4620], [-131,5650]]:
		var z: int = crossing[1]
		_link([crossing, [-62,z], [10,z], [71,z], [170,z]])
	_link([[579,-2226], [241,-2780], [170,-3260], [341,-3731], [170,-4210], [553,-5016], [170,-5710]])
	_link([[698,2439], [170,3080], [302,3538], [166,4014], [170,4620], [316,5111], [170,5650]])
	# Two long circuits around the outer interfluves.
	for side in [-1, 1]:
		_link([[170 if side > 0 else -92,-5710], [1600*side,-5300], [3920*side,-5540],
			[5410*side,-4920], [4880*side,-2670], [5780*side,950], [5200*side,3620],
			[4760*side,5420], [3300*side,4770], [1380*side,5380], [170 if side > 0 else -131,5650]])
	_link([[2763,150], [3580,450], [4400,-250], [5780,950]])
	_link([[-2260,211], [-3355,740], [-4110,361], [-5780,950]])


func _high_trails():
	_link(
		[
			[-2130, -2220],
			[-2130, -2244],
			[-1850, -2510],
			[-1390, -2650],
			[-844, -2417],
			[-446, -2637],
			[-72, -2380],
			[-18, -2380],
			[10, -2380],
			[54, -2380],
			[579, -2226],
			[1182, -2481],
			[1854, -2300],
			[2420, -2440],
			[2420, -2470],
			[2420, -2504],
			[2670, -2688],
			[2744, -2035],
			[2492, -1574],
			[2673, -1126],
			[2480, -440],
			[2763, 150],
			[2320, 980],
			[2320, 1020],
			[2320, 1050],
			[2706, 1620],
			[2483, 2266],
			[2711, 2670],
			[2015, 2561],
			[1304, 2757],
			[698, 2439],
			[318, 2575],
			[54, 2460],
			[10, 2460],
			[-20, 2460],
			[-92, 2460],
			[-656, 2710],
			[-1355, 2504],
			[-1870, 2775],
			[-2240, 2416],
			[-2270, 2400],
			[-2300, 2416],
			[-2622, 2566],
			[-2750, 1910],
			[-2410, 1290],
			[-2684, 807],
			[-2380, 220],
			[-2320, 180],
			[-2260, 211],
			[-2549, -396],
			[-2332, -922],
			[-2732, -1536],
			[-2610, -2077],
			[-2320, -1968],
			[-2130, -2191],
			[-2130, -2220]
		]
	)
	_link(
		[
			[-740, -840],
			[-1032, -1003],
			[-1330, -1180],
			[-1470, -1390],
			[-1470, -1420],
			[-1470, -1450],
			[-1846, -1670],
			[-2130, -2191]
		]
	)
	_link([[-761, -218], [-1170, -364], [-1535, -26], [-1890, -123], [-2260, 211]])
	_link(
		[
			[-697, 754],
			[-960, 1188],
			[-1340, 1351],
			[-1670, 1610],
			[-1670, 1640],
			[-1670, 1670],
			[-1860, 1980],
			[-2052, 2134],
			[-2240, 2416]
		]
	)
	_link([[753, 800], [1104, 1274], [1530, 1452], [1820, 2080], [1820, 2110], [1820, 2140], [2015, 2561]])
	_link([[796, 398], [1290, 650], [1858, 530], [2320, 980]])
	_link([[882, -460], [1323, -723], [1780, -540], [1780, -570], [1780, -608], [2030, -755], [2480, -440]])
	_link(
		[
			[686, -734],
			[975, -1082],
			[1318, -1236],
			[1620, -1638],
			[1620, -1670],
			[1620, -1700],
			[1917, -2051],
			[2420, -2440]
		]
	)
	_link(
		[
			[-2750, 1910],
			[-2309, 1723],
			[-1670, 1670],
			[-1230, 946],
			[-1395, 481],
			[-1535, -26],
			[-1274, -566],
			[-1633, -1035],
			[-1470, -1390]
		]
	)
	_link([[2673, -1126], [2040, -1474], [1620, -1638], [1410, -1105], [1780, -608]])
	_link(
		[
			[1780, -540],
			[1935, -150],
			[1653, 209],
			[1858, 530],
			[1602, 952],
			[1530, 1452],
			[2128, 1550],
			[2483, 2266]
		]
	)
	_link([[-436, 855], [-756, 1320], [-638, 1810], [-864, 2218], [-656, 2710]])
	_link([[531, 905], [746, 1365], [585, 1622], [880, 1917], [698, 2439]])
	_link([[-511, -900], [-711, -1277], [-575, -1800], [-844, -2417]])
	_link([[435, -918], [751, -1352], [577, -1789], [745, -1927], [579, -2226]])


func district(p: Vector2) -> int:
	var id: int = _district.get(_key(p), -1)
	if id >= 0 and p.distance_squared_to(centres[id]) < NAMED_RADIUS * NAMED_RADIUS:
		return id
	return -1


# Long, weathered interfluves. Humid low ground and open stony spurs
# follow the same noise fields as the communities growing over them.
func uplands(p: Vector2, bank: float, wave: float) -> float:
	var band := _ridge.get_noise_2d(p.x, p.y)
	var hollows := _swale.get_noise_2d(p.x, p.y)
	var high := smoothstep(-.61, .68, band + .19 * hollows)
	var y := maxf(.18, 1.45 + 17. * high + 1.3 * hollows + .83 * wave)
	var key := _key(p)
	if _district.has(key):
		var id: int = _district[key]
		var d: Vector2 = p - centres[id]
		var r := d.length()
		var t := 1. - smoothstep(25., 92., r)
		match id:
			CROWN, STEPS:
				var layer := 1. - smoothstep(9., 52., (d * Vector2(.89, 1.12)).length())
				y = lerpf(y, 6. + layer * 16. + .36 * wave, t)
				if id == STEPS:
					y += t * (1.75 - .95 * sin(.31 * d.y + .053 * d.x))
			GORGE:
				var channel := absf(d.x - 2.5 * sin(d.y * .091) * smoothstep(7., 24., absf(d.y)))
				var wall := smoothstep(3., 12., channel) * (1. - smoothstep(13., 37., channel))
				wall *= 1. - smoothstep(15., 34., absf(d.y))
				y = lerpf(y, 2.7 + .32 * wave + wall * (10.2 + 1.7 * sin(d.y * .32)), t)
			ORCHID:
				var rim := smoothstep(1., 10., absf(d.x))
				y = lerpf(y, 4. + .29 * wave + rim * (3.7 + .87 * sin(d.y * .24)), t)
			GATE, CATHEDRAL, FALL:
				y = lerpf(y, 3.4 + .27 * wave + 1.22 * cos(.096 * d.y), t)
			GLADE:
				var creek := absf(d.y + 8. + 1.87 * sin(d.x * .26))
				y = lerpf(y, .12 + .11 * wave - .39 * (1. - smoothstep(.24, 3., creek)), t)
	var radius := pool_radius(p)
	if radius < 57.:
		var bed := -.81 + .99 * smoothstep(4., 12., radius) + .086 * wave
		if pools[key] == ISLANDS:
			var delta := p - ISLANDS
			for island in [Vector2(-10, 4), Vector2(13, -3), Vector2(-24, -9)]:
				bed += 1.65 * (1. - smoothstep(1.6, 6.3, delta.distance_to(island)))
		# Preserve intricate banks while smoothing out the climb away
		# from the water. The outer apron follows an unbroken ellipse.
		var apron := radius
		if pools[key] not in [ISLANDS, LILY]:
			apron = ((p - pools[key]) * Vector2(.79, 1.)).length()
		y = lerpf(bed, y, smoothstep(14., 55., apron))
	if bank < 68.:
		var ford := minf(absf(p.y + 2380.), absf(p.y - 2460.))
		var depth := lerpf(.145, .93, smoothstep(1.7, 7., ford))
		var shelf := maxf(-depth, bank * .32) + .033 * wave
		var ridge := smoothstep(3., 68., bank)
		y = lerpf(minf(shelf, 1.08 + .41 * wave), y, ridge)
	return y
