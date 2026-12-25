extends RefCounted
## Only the ten selected residents are runtime assets. The full, unmodified
## research catalogue stays outside the export. Values here are game tuning.
enum { SHREW, MOUSE, RAT, SQUIRREL, GUINEAFOWL, IBIS, PORCUPINE, HORNBILL, DUIKER, HOG }
enum { DAY, NIGHT, ANY }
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
	"potamochoerus_porcus"
]

# Probability per suitable home per day, independent of detection and flee behaviour.
const RATE := [0.92, 0.87, 0.81, 0.76, 0.71, 0.66, 0.61, 0.56, 0.51, 0.46]
const PERIOD := [ANY, NIGHT, NIGHT, DAY, DAY, DAY, NIGHT, DAY, DAY, NIGHT]
# Metres per second at a forage and a burst. Stride is the distance per limb cycle.
const PACE := [0.24, 0.31, 0.37, 0.42, 0.46, 0.34, 0.28, 0.49, 0.59, 0.53]
const BURST := [1.78, 2.40, 2.82, 3.20, 3.66, 5.10, 1.65, 6.15, 5.70, 4.85]
const STRIDE := [0.153, 0.19, 0.344, 0.22, 0.39, 0.52, 0.43, 0.35, 0.89, 1.03]
const ACCEL := [14.0, 16.2, 12.6, 19.0, 8.4, 9.6, 5.1, 11.4, 11.6, 7.8]
const TURN := [19.0, 18.5, 13.0, 20.0, 10.0, 7.0, 6.8, 8.0, 8.7, 5.2]
const ENDURANCE := [1.12, 1.32, 1.6, 1.4, 2.2, 2.8, 1.9, 3.2, 2.3, 2.1]
const RECOVER := [4.0, 5.5, 6.5, 3.8, 7.0, 9.0, 5.0, 8.5, 10.0, 7.5]
# Fraction of the burst needed before an individual trusts a hiding place,
# seconds spent scanning after a quiet spell, and cautious pace in m/s.
# Small mammals dive for nearby cover. Duikers put more ground behind them.
const ESCAPE := [0.43, 0.46, 0.55, 0.35, 0.61, 0.70, 0.48, 0.75, 0.78, 0.67]
const RECHECK := [0.87, 1.24, 1.5, 1.16, 1.8, 2.3, 1.96, 2.5, 2.76, 2.33]
const RETURN_PACE := [0.19, 0.23, 0.28, 0.35, 0.37, 0.29, 0.21, 0.43, 0.41, 0.38]
const WARN_RANGE := [0., 0., 0., 0., 7.4, 0., 0., 0., 0., 5.6]
# Sight, step hearing and downwind scent reach, latency in seconds.
const SIGHT := [1.18, 1.95, 2.65, 4.50, 5.80, 6.2, 2.05, 8.1, 7.35, 4.30]
const HEAR := [3.1, 3.85, 4.6, 4.9, 5.7, 6.9, 4.05, 7.8, 8.6, 6.5]
const SCENT := [2.6, 2.9, 3.45, 0.0, 0.0, 0.0, 3.8, 0.0, 6.8, 6.2]
const DELAY := [0.09, 0.07, 0.14, 0.11, 0.24, 0.32, 0.38, 0.21, 0.27, 0.44]
const HEIGHT := [0.03, 0.035, 0.10, 0.049, 0.29, 0.46, 0.19, 0.31, 0.54, 0.68]
const WIDTH := [0.025, 0.023, 0.068, 0.036, 0.113, 0.13, 0.133, 0.109, 0.159, 0.249]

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
	]
]


static func occupied(kind: int, site: int, day: int, population_seed: int) -> bool:
	var rolls := RandomNumberGenerator.new()
	rolls.seed = population_seed + day * 104729 + kind * 1543 + site * 101
	return rolls.randf() < RATE[kind]


static func activity(kind: int, hour: float) -> float:
	var sun := smoothstep(5.0, 6.5, hour) * (1.0 - smoothstep(18.0, 19.25, hour))
	match PERIOD[kind]:
		DAY:
			return sun
		NIGHT:
			return 1.0 - smoothstep(5.6, 7.1, hour) * (1.0 - smoothstep(17.3, 18.8, hour))
	return 1.0
