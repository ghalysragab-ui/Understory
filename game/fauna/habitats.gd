extends RefCounted
## Only the selected residents are runtime assets. The full, unmodified
## research catalogue stays outside the export. Values here are game tuning.
enum {
	SHREW, MOUSE, RAT, SQUIRREL, GUINEAFOWL, IBIS, PORCUPINE, HORNBILL, DUIKER, HOG,
	GRASS_MOUSE, WATER_RAT, TURACO, PEAFOWL, HERON, YELLOW_BACK, OWL, BUFFALO, BONGO, OKAPI,
	BLUE_DUIKER, CHEVROTAIN, SITATUNGA, GIANT_HOG, CIVET, GENET, MONGOOSE, GOLDEN_CAT, PANGOLIN, ELEPHANT,
	PLUMED, OLIVE_IBIS, CANE_RAT, CUSIMANSE, BLACK_FRONT, BAY, BLACK_CASQUE, LHOEST, CHIMP, LEOPARD
}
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
	"okapia_johnstoni",
	"philantomba_monticola",
	"hyemoschus_aquaticus",
	"tragelaphus_spekii",
	"hylochoerus_meinertzhageni",
	"civettictis_civetta",
	"genetta_servalina",
	"atilax_paludinosus",
	"caracal_aurata",
	"smutsia_gigantea",
	"loxodonta_cyclotis",
	"guttera_plumifera",
	"bostrychia_olivacea",
	"thryonomys_swinderianus",
	"crossarchus_alexandri",
	"cephalophus_nigrifrons",
	"cephalophus_dorsalis",
	"ceratogymna_atrata",
	"allochrocebus_lhoesti",
	"pan_troglodytes",
	"panthera_pardus"
]

# Probability per suitable home per day, independent of detection and flee behaviour.
const RATE := [
	0.92, 0.87, 0.81, 0.76, 0.71, 0.66, 0.61, 0.56, 0.51, 0.46,
	.44, .42, .40, .38, .36, .34, .32, .30, .28, .26,
	.24, .22, .20, .18, .16, .14, .12, .10, .08, .06,
	.43, .33, .41, .27, .25, .21, .23, .17, .09, .045
]
const PERIOD := [
	ANY, NIGHT, NIGHT, DAY, DAY, DAY, NIGHT, DAY, DAY, NIGHT,
	DAY, NIGHT, DAY, CREPUSCULAR, ANY, CREPUSCULAR, NIGHT, ANY, CREPUSCULAR, DAY,
	DAY, NIGHT, CREPUSCULAR, ANY, NIGHT, NIGHT, NIGHT, CREPUSCULAR, NIGHT, ANY,
	DAY, CREPUSCULAR, NIGHT, DAY, DAY, NIGHT, DAY, DAY, DAY, CREPUSCULAR
]
# Metres per second at a forage and a burst. Stride is the distance per limb cycle.
const PACE := [
	0.24, 0.31, 0.37, 0.42, 0.46, 0.34, 0.28, 0.49, 0.59, 0.53,
	.34, .26, .53, .44, .19, .63, .35, .67, .78, .72,
	.51, .44, .72, .71, .52, .49, .43, .62, .32, .93,
	.47, .29, .36, .45, .55, .48, .57, .66, .83, .74
]
const BURST := [
	2.45, 3.05, 4.35, 4.75, 5.50, 9.70, 3.25, 10.5, 10.6, 8.55,
	3.55, 3.15, 9.1, 5.35, 8.4, 10.1, 9.6, 9.4, 11.0, 10.4,
	9.8, 8.3, 10.3, 8.8, 6.7, 7.5, 6.5, 11.2, 2.05, 6.0,
	5.83, 9.24, 4.58, 5.95, 10.21, 9.92, 10.8, 8.16, 7.23, 13.8
]
const STRIDE := [
	0.153, 0.19, 0.344, 0.22, 0.39, 0.52, 0.43, 0.35, 0.89, 1.03,
	.21, .24, .36, .48, .46, 1.16, .42, 1.42, 1.65, 1.89,
	.64, .61, 1.41, 1.25, .72, .41, .43, .84, .56, 2.39,
	.42, .46, .39, .38, .85, .82, .36, .55, 1.08, 1.23
]
# Full-speed stride length as a multiple of walking stride.
const EXTENSION := [
	1.88, 1.83, 1.95, 2.42, 2.18, 2.47, 1.55, 3.9, 2.68, 2.26,
	1.93, 1.77, 3.65, 2.14, 3.2, 2.35, 3.41, 2.09, 2.18, 1.97,
	2.89, 2.73, 2.27, 2.05, 2.12, 2.93, 2.58, 3.11, 1.43, 1.60,
	2.2, 2.52, 2.16, 2.61, 2.76, 2.77, 4., 2.7, 2.4, 3.33
]
const ACCEL := [
	17.0, 19.5, 16.0, 22.0, 13.2, 15.3, 8.1, 16.1, 17.7, 12.1,
	21., 18., 15.4, 12.8, 13.5, 15.6, 14.5, 8.5, 13.2, 12.3,
	21., 19., 14., 10., 14.4, 21., 16.3, 20.6, 3.4, 3.1,
	14.1, 15.8, 13.9, 19.6, 18.4, 17.2, 16.4, 19.2, 11.7, 21.4
]
const TURN := [
	19.0, 18.5, 13.0, 20.0, 10.0, 7.0, 6.8, 8.0, 8.7, 5.2,
	17., 14.2, 8.6, 7.8, 6.3, 7.6, 6.2, 3.9, 5.1, 4.9,
	10.6, 9.7, 6.8, 4.8, 9.8, 12.9, 11.2, 9.4, 5.8, 2.8,
	10.8, 6.9, 12.1, 14.1, 8.9, 9.1, 7.4, 12.4, 7.65, 8.8
]
const ENDURANCE := [
	1.12, 1.32, 1.6, 1.4, 2.2, 2.8, 1.9, 3.2, 2.3, 2.1,
	1.31, 1.51, 2.55, 2.4, 2.65, 2.52, 3.1, 2.7, 2.85, 2.75,
	2., 1.92, 2.75, 2.42, 2.3, 1.86, 1.94, 2.21, 1.62, 4.2,
	2.13, 2.61, 1.76, 1.83, 2.47, 2.12, 3.15, 2.54, 2.87, 2.32
]
const RECOVER := [
	4.0, 5.5, 6.5, 3.8, 7.0, 9.0, 5.0, 8.5, 10.0, 7.5,
	5.7, 6.7, 8.2, 9.1, 10.5, 10.8, 11.4, 9.6, 12.3, 13.2,
	8.1, 9.8, 12.4, 8.7, 8.3, 7.2, 6.2, 11.8, 15.6, 13.9,
	7.3, 9.3, 6.1, 5.3, 10.2, 11.9, 8.9, 8.6, 12.1, 14.6
]
# Fraction of the burst needed before an individual trusts a hiding place,
# seconds spent scanning after a quiet spell, and cautious pace in m/s.
# Small mammals dive for nearby cover. Duikers put more ground behind them.
const ESCAPE := [
	0.43, 0.46, 0.55, 0.35, 0.61, 0.70, 0.48, 0.75, 0.78, 0.67,
	.50, .47, .77, .63, .78, .73, .84, .61, .81, .86,
	.62, .59, .76, .61, .55, .50, .52, .75, .32, .83,
	.58, .72, .49, .46, .79, .69, .82, .64, .65, .88
]
const RECHECK := [
	0.87, 1.24, 1.5, 1.16, 1.8, 2.3, 1.96, 2.5, 2.76, 2.33,
	1.01, 1.41, 2.04, 2.18, 2.51, 2.87, 3.1, 2.95, 3.2, 3.4,
	1.95, 2.12, 3.3, 2.65, 2.77, 1.58, 1.83, 3.16, 4.8, 4.2,
	1.72, 2.39, 1.63, 1.38, 2.83, 2.96, 2.58, 2.42, 3.21, 3.72
]
const RETURN_PACE := [
	0.19, 0.23, 0.28, 0.35, 0.37, 0.29, 0.21, 0.43, 0.41, 0.38,
	.25, .22, .36, .33, .17, .49, .32, .53, .62, .65,
	.45, .36, .66, .57, .34, .37, .33, .49, .21, .82,
	.38, .23, .27, .31, .42, .39, .48, .51, .61, .57
]
const WARN_RANGE := [
	0., 0., 0., 0., 7.4, 9.4, 0., 13.5, 6.1, 5.6,
	0., 0., 11., 8.1, 0., 0., 0., 13., 10.5, 0.,
	5.4, 0., 8.3, 9., 0., 0., 0., 0., 0., 15.,
	8.6, 7.5, 4.5, 6.2, 5.8, 0., 14., 11.5, 17., 0.
]
# Sight, step hearing and downwind scent reach, latency in seconds.
const SIGHT := [
	1.18, 1.95, 2.65, 4.50, 5.80, 6.2, 2.05, 8.1, 7.35, 4.30,
	2.75, 1.71, 8.65, 6.35, 7.78, 7.5, 10.8, 6.5, 8.9, 9.5,
	7.25, 5.6, 9.1, 5.1, 6.2, 7.9, 5.4, 11.2, 2.85, 8.1,
	6.4, 6.95, 2.85, 4.8, 7.85, 7.1, 9.3, 10.1, 11.8, 13.6
]
const HEAR := [
	3.1, 3.85, 4.6, 4.9, 5.7, 6.9, 4.05, 7.8, 8.6, 6.5,
	4.25, 3.9, 8.2, 6.73, 7.21, 9.5, 11.1, 7.45, 9.8, 10.8,
	8.8, 8.1, 10.3, 8.5, 8.3, 9.8, 7.4, 13.4, 5.7, 15.2,
	6.35, 7.35, 5.15, 6.15, 9.15, 9.45, 9.25, 10.1, 11.7, 14.5
]
const SCENT := [
	2.6, 2.9, 3.45, 0.0, 0.0, 0.0, 3.8, 0.0, 6.8, 6.2,
	2.52, 3.08, 0., 0., 0., 6.5, 0., 8.7, 8.3, 7.4,
	5.8, 6.25, 7.9, 9.8, 7.3, 6.7, 5.9, 8.2, 7.8, 14.5,
	0., 0., 4.35, 5.35, 7.05, 7.25, 0., 2.35, 3.9, 10.4
]
const DELAY := [
	0.09, 0.07, 0.14, 0.11, 0.24, 0.32, 0.38, 0.21, 0.27, 0.44,
	.12, .19, .18, .37, .52, .32, .48, .82, .36, .42,
	.15, .26, .38, .46, .36, .16, .23, .28, .69, .93,
	.22, .35, .21, .17, .29, .25, .31, .18, .43, .34
]
const HEIGHT := [
	0.03, 0.035, 0.10, 0.049, 0.29, 0.46, 0.19, 0.31, 0.54, 0.68,
	.03, .042, .32, .36, .42, .78, .42, 1.10, 1.26, 1.56,
	.34, .34, .97, 1.02, .37, .19, .21, .44, .40, 2.43,
	.38, .375, .18, .173, .49, .47, .49, .318, .94, .65
]
const WIDTH := [
	0.025, 0.023, 0.068, 0.036, 0.113, 0.13, 0.133, 0.109, 0.159, 0.249,
	.02, .024, .106, .151, .12, .23, .15, .42, .35, .32,
	.10, .12, .25, .36, .126, .07, .085, .14, .21, .75,
	.096, .079, .094, .075, .138, .148, .109, .093, .255, .189
]

# Bank specialists favour river margins.
const BANK := [WATER_RAT, HERON, OWL, CHEVROTAIN, SITATUNGA, MONGOOSE, OLIVE_IBIS, CANE_RAT, BLACK_FRONT]
const CANOPY := [HORNBILL, TURACO, OWL, BLACK_CASQUE]
const BIRDS := [GUINEAFOWL, IBIS, HORNBILL, TURACO, PEAFOWL, HERON, OWL, PLUMED, OLIVE_IBIS, BLACK_CASQUE]
const WADERS := [IBIS, HERON, OLIVE_IBIS]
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
