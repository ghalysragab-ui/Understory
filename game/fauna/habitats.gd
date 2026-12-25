extends RefCounted
## Only the selected residents are runtime assets. The full, unmodified
## research catalogue stays outside the export. Values here are game tuning.
enum { SHREW, MOUSE, RAT, SQUIRREL, GUINEAFOWL, IBIS, PORCUPINE, HORNBILL, DUIKER, HOG, GRASS_MOUSE, WATER_RAT, TURACO, PEAFOWL, HERON, YELLOW_BACK, OWL, BUFFALO, BONGO, OKAPI }
enum { DAY, NIGHT, ANY, CREPUSCULAR }
const IDS := [
	"crocidura_olivieri",
	"praomys_jacksoni",
	"cricetomys_emini",
	"paraxerus_boehmi",
	"agelastes_niger",
	"bostrychia_hagedash",
	"atherurus_africanus",
	"bycanistes_subcylindricus",
	"cephalophus_callipygus",
	"potamochoerus_porcus",
	"lemniscomys_striatus",
	"colomys_goslingi",
	"corythaeola_cristata",
	"afropavo_congensis",
	"tigriornis_leucolopha",
	"cephalophus_silvicultor",
	"scotopelia_peli",
	"syncerus_caffer_nanus",
	"tragelaphus_eurycerus",
	"okapia_johnstoni"
]

# Probability per suitable home per day, independent of detection and flee behaviour.
const RATE := [
	0.92, 0.87, 0.81, 0.76, 0.71, 0.66, 0.61, 0.56, 0.51, 0.46,
	.44, .42, .40, .38, .36, .34, .32, .30, .28, .26
]
const PERIOD := [
	ANY, NIGHT, NIGHT, DAY, DAY, DAY, NIGHT, DAY, DAY, NIGHT,
	DAY, NIGHT, DAY, CREPUSCULAR, ANY, CREPUSCULAR, NIGHT, ANY, CREPUSCULAR, DAY
]
# Metres per second at a forage and a burst. Stride is the distance per limb cycle.
const PACE := [
	0.24, 0.31, 0.37, 0.42, 0.46, 0.34, 0.28, 0.49, 0.59, 0.53,
	.34, .26, .53, .44, .19, .63, .35, .67, .78, .72
]
const BURST := [
	1.78, 2.40, 2.82, 3.20, 3.66, 5.10, 1.65, 6.15, 5.70, 4.85,
	2.73, 2.19, 6.80, 3.78, 5.7, 6.26, 7.1, 5.20, 6.95, 6.48
]
const STRIDE := [
	0.153, 0.19, 0.344, 0.22, 0.39, 0.52, 0.43, 0.35, 0.89, 1.03,
	.21, .24, .36, .48, .46, 1.16, .42, 1.42, 1.65, 1.89
]
const ACCEL := [
	14.0, 16.2, 12.6, 19.0, 8.4, 9.6, 5.1, 11.4, 11.6, 7.8,
	18., 15., 9.4, 7.9, 9., 10.3, 8.5, 5.2, 8.1, 7.3
]
const TURN := [
	19.0, 18.5, 13.0, 20.0, 10.0, 7.0, 6.8, 8.0, 8.7, 5.2,
	17., 14.2, 8.6, 7.8, 6.3, 7.6, 6.2, 3.9, 5.1, 4.9
]
const ENDURANCE := [
	1.12, 1.32, 1.6, 1.4, 2.2, 2.8, 1.9, 3.2, 2.3, 2.1,
	1.31, 1.51, 2.55, 2.4, 2.65, 2.52, 3.1, 2.7, 2.85, 2.75
]
const RECOVER := [
	4.0, 5.5, 6.5, 3.8, 7.0, 9.0, 5.0, 8.5, 10.0, 7.5,
	5.7, 6.7, 8.2, 9.1, 10.5, 10.8, 11.4, 9.6, 12.3, 13.2
]
# Fraction of the burst needed before an individual trusts a hiding place,
# seconds spent scanning after a quiet spell, and cautious pace in m/s.
# Small mammals dive for nearby cover. Duikers put more ground behind them.
const ESCAPE := [
	0.43, 0.46, 0.55, 0.35, 0.61, 0.70, 0.48, 0.75, 0.78, 0.67,
	.50, .47, .77, .63, .78, .73, .84, .61, .81, .86
]
const RECHECK := [
	0.87, 1.24, 1.5, 1.16, 1.8, 2.3, 1.96, 2.5, 2.76, 2.33,
	1.01, 1.41, 2.04, 2.18, 2.51, 2.87, 3.1, 2.95, 3.2, 3.4
]
const RETURN_PACE := [
	0.19, 0.23, 0.28, 0.35, 0.37, 0.29, 0.21, 0.43, 0.41, 0.38,
	.25, .22, .36, .33, .17, .49, .32, .53, .62, .65
]
const WARN_RANGE := [
	0., 0., 0., 0., 7.4, 0., 0., 0., 0., 5.6,
	0., 0., 0., 0., 0., 0., 0., 0., 0., 0.
]
# Sight, step hearing and downwind scent reach, latency in seconds.
const SIGHT := [
	1.18, 1.95, 2.65, 4.50, 5.80, 6.2, 2.05, 8.1, 7.35, 4.30,
	2.75, 1.71, 8.65, 6.35, 7.78, 7.5, 10.8, 6.5, 8.9, 9.5
]
const HEAR := [
	3.1, 3.85, 4.6, 4.9, 5.7, 6.9, 4.05, 7.8, 8.6, 6.5,
	4.25, 3.9, 8.2, 6.73, 7.21, 9.5, 11.1, 7.45, 9.8, 10.8
]
const SCENT := [
	2.6, 2.9, 3.45, 0.0, 0.0, 0.0, 3.8, 0.0, 6.8, 6.2,
	2.52, 3.08, 0., 0., 0., 6.5, 0., 8.7, 8.3, 7.4
]
const DELAY := [
	0.09, 0.07, 0.14, 0.11, 0.24, 0.32, 0.38, 0.21, 0.27, 0.44,
	.12, .19, .18, .37, .52, .32, .48, .82, .36, .42
]
const HEIGHT := [
	0.03, 0.035, 0.10, 0.049, 0.29, 0.46, 0.19, 0.31, 0.54, 0.68,
	.03, .042, .32, .36, .42, .78, .42, 1.10, 1.26, 1.56
]
const WIDTH := [
	0.025, 0.023, 0.068, 0.036, 0.113, 0.13, 0.133, 0.109, 0.159, 0.249,
	.02, .024, .106, .151, .12, .23, .15, .42, .35, .32
]

# Twelve habitat anchors each, in the same order as IDS. Anchors belong to
# the landscape, never to the camera. The exact spot varies within its patch.
const HOMES := [
	# A shrew hunts among curled leaves beside roots.
	[
		[-2.4, 23],
		[-26, 10],
		[-31, -7],
		[22, 10],
		[-65, 24],
		[-58, -75],
		[62, 69],
		[-163, -36],
		[-112, -117],
		[141, -96],
		[156, 87],
		[-68, 173]
	],
	# Mice forage in the litter beneath buttresses.
	[
		[-6, 11],
		[-32, 1],
		[16, 26],
		[-38, 18],
		[-89, 4],
		[76, -64],
		[56, 82],
		[-118, -21],
		[-58, -171],
		[164, -53],
		[-25, 167],
		[-154, 115]
	],
	# Pouched rats use sheltered, fruit-strewn ground after dusk.
	[
		[-30, -15],
		[-13, 9],
		[21, 1],
		[-55, 16],
		[-76, -51],
		[30, 92],
		[-171, -75],
		[-80, -161],
		[107, -151],
		[161, -10],
		[99, 147],
		[-98, 171]
	],
	# Bush squirrel feeding branches, attached to real tree trunks.
	[
		[-3, 19],
		[-28, 9],
		[-18, -31],
		[22, 21],
		[-46, 15],
		[68, -63],
		[79, 56],
		[-171, -48],
		[32, -170],
		[148, -69],
		[59, 177],
		[-140, 160]
	],
	# Small groups scratching along shaded paths.
	[
		[-21, 12],
		[-24, -23],
		[21, -1],
		[-73, 31],
		[-88, -47],
		[90, 50],
		[-13, 56],
		[-140, -34],
		[-163, -112],
		[127, -146],
		[174, 63],
		[-166, 152]
	],
	# Ibis favour damp open ground and the exposed banks of fords.
	[
		[1, 17],
		[-1, -23],
		[14, 35],
		[-78, 32],
		[-90, 22],
		[17, -97],
		[-1, 87],
		[-158, -39],
		[-8, -163],
		[22, -167],
		[87, 153],
		[20, 165]
	],
	# Porcupines investigate fallen wood and damp clearings.
	[
		[-4, 13],
		[-15, -30],
		[18, -18],
		[-29, 16],
		[-64, -64],
		[42, 91],
		[-119, -21],
		[-179, -85],
		[-96, -162],
		[135, -131],
		[137, 148],
		[-114, 40]
	],
	# Hornbill crossing points at canopy breaks.
	[
		[0, 16],
		[-9, -33],
		[19, 19],
		[-65, 24],
		[30, -96],
		[84, 7],
		[-14, 56],
		[-135, -35],
		[-27, -158],
		[165, -44],
		[148, 146],
		[-139, 66]
	],
	# Peters' duiker browses along mixed-forest margins.
	[
		[-2.65, 25.3],
		[-32, -6],
		[23, -9],
		[-47, 15],
		[-101, -24],
		[51, -65],
		[60, 69],
		[-151, -128],
		[-54, -174],
		[111, -163],
		[172, 78],
		[-125, 155]
	],
	# Hog sounders root around swamp edges and shaded feeding grounds.
	[
		[-29, 6],
		[-5, -28],
		[21, 20],
		[-95, 22],
		[-41, -79],
		[40, -86],
		[16, 86],
		[-170, -42],
		[1, -164],
		[159, -55],
		[79, 160],
		[-154, 159]
	],
	# Striped grass mouse, seed-bearing grass at sunlit gaps.
	[[-14, -29], [19, -20], [27, 12], [-39, -74], [-58, -79], [85, 5], [90, 45], [-145, -35], [-103, -159], [48, -182], [138, 152], [-128, 147]],
	# Water rat, on the wet side of the sand line.
	[[-1, 14], [1, 25], [-1, -18], [1, -42], [-1, 56], [1, -76], [-1, 91], [1, -104], [-1, -130], [1, 141], [-1, 167], [1, -163]],
	# Turaco trees along fruiting canopy edges.
	[[-8, 9], [-27, -17], [20, 6], [-44, 17], [38, -87], [-72, 32], [-109, -20], [-145, -140], [76, -169], [168, -65], [54, 179], [-145, 151]],
	# Congo peafowl in deep shade and on sheltered slopes.
	[[-26, 8], [-31, -11], [23, -2], [-54, 11], [-93, 4], [52, -62], [80, 36], [-166, -65], [-108, -154], [-65, -175], [164, -36], [-177, 115]],
	# Tiger heron on quiet shallows.
	[[1, 17], [-1, 35], [1, -25], [-1, -37], [1, 71], [-1, 81], [1, -95], [-1, -118], [1, 123], [-1, 145], [1, 167], [-1, -178]],
	# Yellow-backed duiker near sheltered fruiting trees.
	[[-20, 10], [-26, -24], [24, 16], [-50, 17], [-78, -51], [44, 90], [42, -71], [-174, -98], [-87, -162], [142, -137], [146, 127], [-124, 131]],
	# Fishing owl lookouts, lower limbs above the channel.
	[[-1, 23], [1, -20], [-1, -49], [1, 44], [-1, 74], [1, -85], [-1, 96], [1, -116], [-1, -143], [1, 140], [-1, 172], [1, -169]],
	# Forest buffalo near stream banks, mineral licks and wallows.
	[[15, 30], [-4, -23], [-73, 30], [-96, 19], [18, 88], [21, -95], [-156, -32], [-165, -43], [-1, -168], [80, 149], [96, 158], [17, 172]],
	# Bongo along the edge of dense forage and mineral clearings.
	[[-33, 5], [19, -12], [-62, 19], [-102, -14], [54, -70], [84, 19], [-150, -36], [-169, -78], [-57, -163], [167, -53], [94, 144], [-110, 121]],
	# Okapi in broadleaf undergrowth and shaded forest interiors.
	[[-16, 7], [-27, -12], [26, 16], [-49, 13], [-84, -45], [36, -90], [74, 48], [-130, -29], [-52, -177], [140, -88], [155, 123], [-145, 55]]
]

# Bank specialists store side (-1 west, +1 east) and river station in HOMES.
const BANK := [WATER_RAT, HERON, OWL]
const CANOPY := [HORNBILL, TURACO, OWL]
const BIRDS := [GUINEAFOWL, IBIS, HORNBILL, TURACO, PEAFOWL, HERON, OWL]
const WADERS := [IBIS, HERON]
const SMALL := [MOUSE, SHREW, SQUIRREL, GRASS_MOUSE, WATER_RAT]


static func occupied(kind: int, site: int, day: int, population_seed: int) -> bool:
	var rolls := RandomNumberGenerator.new()
	rolls.seed = population_seed + day * 104729 + kind * 1543 + site * 101
	return rolls.randf() < RATE[kind]


static func activity(kind: int, hour: float) -> float:
	var sun := smoothstep(5.0, 6.5, hour) * (1.0 - smoothstep(18.0, 19.25, hour))
	match PERIOD[kind]:
		DAY:
			return sun
		CREPUSCULAR:
			var twilight := minf(absf(hour - 6.2), absf(hour - 18.3))
			return 0.16 + 0.84 * (1.0 - smoothstep(0.6, 3.5, twilight))
		NIGHT:
			return 1.0 - smoothstep(5.6, 7.1, hour) * (1.0 - smoothstep(17.3, 18.8, hour))
	return 1.0
