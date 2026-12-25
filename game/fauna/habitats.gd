extends RefCounted
## Runtime profiles follow stable save and developer IDs. The unmodified
## research catalogue stays outside the export. Values here are game tuning.
enum {
	SHREW, MOUSE, RAT, SQUIRREL, GUINEAFOWL, IBIS, PORCUPINE, HORNBILL, DUIKER, HOG,
	GRASS_MOUSE, WATER_RAT, TURACO, PEAFOWL, HERON, YELLOW_BACK, OWL, BUFFALO, BONGO, OKAPI,
	BLUE_DUIKER, CHEVROTAIN, SITATUNGA, GIANT_HOG, CIVET, GENET, MONGOOSE, GOLDEN_CAT, PANGOLIN, ELEPHANT,
	PLUMED, OLIVE_IBIS, CANE_RAT, CUSIMANSE, BLACK_FRONT, BAY, BLACK_CASQUE, LHOEST, CHIMP, LEOPARD,
	WHITE_BELLY, GIANT_GENET, LINSANG, TREE_PANGOLIN, GUEREZA, COLOBUS, REDTAIL, BLUE_MONKEY,
	BRAZZA, OWL_FACE, BABOON, MANGABEY, POTTO, HAMMER_BAT, STRAW_BAT, FRUIT_BAT,
	EPAULETTE, GIANT_SQUIRREL, SUN_SQUIRREL, ANOMALURE, CONGO_SHREW, DENT, HILDEGARDE, LATONA,
	HERO, CHESTNUT, CONGO_MOUSE, ROPE, THICKET, DORMOUSE, BEADED, LITTLE,
	STELLA, DUDU, BRUSH, SWAMP, PYGMY, RUFOUS, MISONNE, VERSCHUREN,
	BLACK_RAT, TARGET, THIGH, TRUMPETER, CROWNED, PALM_VULTURE, FISH_EAGLE, SPOT_IBIS,
	GOLIATH, PURPLE, SADDLE, WOOLLY, DARTER, VIPER, WATER_SNAKE, GREEN_SNAKE,
	OWEN, BOULENGER, SKINK, MONITOR, PYTHON, MAMBA, TORTOISE, COBRA,
	SOFTSHELL, DWARF_CLAW, PETERS_CLAW, CONGO_CLAW, PUDDLE, BANANA, FOUR_LINE, SMOOTH,
	LANG, FLAT_HEAD, ROSS, CHRISTY, MILLSON, SQUEAKER, EPULU, TAIL_STRIPE,
	MAWAMBI, LONG_DORSAL, GORILLA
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
	"panthera_pardus",
	"cephalophus_leucogaster",
	"genetta_victoriae",
	"poiana_richardsonii",
	"phataginus_tricuspis",
	"colobus_guereza",
	"colobus_angolensis",
	"cercopithecus_ascanius",
	"cercopithecus_mitis",
	"cercopithecus_neglectus",
	"cercopithecus_hamlyni",
	"papio_anubis",
	"lophocebus_albigena",
	"perodicticus_edwardsi",
	"hypsignathus_monstrosus",
	"eidolon_helvum",
	"rousettus_aegyptiacus",
	"epomops_franqueti",
	"protoxerus_stangeri",
	"heliosciurus_rufobrachium",
	"anomalurus_derbianus",
	"crocidura_congobelgica",
	"crocidura_denti",
	"crocidura_hildegardeae",
	"crocidura_latona",
	"scutisorex_somereni",
	"dendromus_mystacalis",
	"deomys_ferrugineus",
	"funisciurus_anerythrus",
	"grammomys_kuru",
	"graphiurus_lorraineus",
	"hylomyscus_aeta",
	"hylomyscus_parvus",
	"hylomyscus_stella",
	"lophuromys_dudui",
	"lophuromys_luteogaster",
	"malacomys_longipes",
	"mus_minutoides",
	"oenomys_hypoxanthus",
	"praomys_misonnei",
	"praomys_verschureni",
	"rattus_rattus",
	"stochomys_longicaudatus",
	"bycanistes_albotibialis",
	"bycanistes_bucinator",
	"stephanoaetus_coronatus",
	"gypohierax_angolensis",
	"icthyophaga_vocifer",
	"bostrychia_rara",
	"ardea_goliath",
	"ardea_purpurea",
	"ephippiorhynchus_senegalensis",
	"ciconia_microscelis",
	"anhinga_rufa",
	"bitis_gabonica",
	"grayia_ornata",
	"philothamnus_angolensis",
	"trioceros_oweni",
	"rhampholeon_boulengeri",
	"trachylepis_striata",
	"varanus_niloticus",
	"python_sebae",
	"dendroaspis_jamesoni",
	"kinixys_erosa",
	"naja_melanoleuca",
	"trionyx_triunguis",
	"hymenochirus_boulengeri",
	"xenopus_petersii",
	"xenopus_epitropicalis",
	"phrynobatrachus_auritus",
	"afrixalus_equatorialis",
	"afrixalus_fulvovittatus",
	"afrixalus_laevis",
	"hyperolius_langi",
	"hyperolius_platyceps",
	"hyperolius_rossii",
	"leptopelis_christyi",
	"leptopelis_millsoni",
	"arthroleptis_variabilis",
	"labeobarbus_macroceps",
	"labeobarbus_caudovittatus",
	"labeobarbus_mawambiensis",
	"labeobarbus_longidorsalis",
	"gorilla_beringei_graueri"
]

const NAMES := [
	"African giant shrew",
	"Jackson’s mouse",
	"Giant pouched rat",
	"Böhm’s bush squirrel",
	"Black guineafowl",
	"Hadada ibis",
	"Brush-tailed porcupine",
	"Casqued hornbill",
	"Peters’ duiker",
	"Red river hog",
	"Striped grass mouse",
	"Gosling’s water rat",
	"Great blue turaco",
	"Congo peafowl",
	"Tiger heron",
	"Yellow-backed duiker",
	"Pel’s fishing owl",
	"Forest buffalo",
	"Bongo",
	"Okapi",
	"Blue duiker",
	"Water chevrotain",
	"Sitatunga",
	"Giant forest hog",
	"African civet",
	"Servaline genet",
	"Marsh mongoose",
	"African golden cat",
	"Giant pangolin",
	"Forest elephant",
	"Plumed guineafowl",
	"Olive ibis",
	"Greater cane rat",
	"Alexander’s cusimanse",
	"Black-fronted duiker",
	"Bay duiker",
	"Black-casqued hornbill",
	"L’Hoest’s monkey",
	"Chimpanzee",
	"Leopard",
	"White-bellied duiker",
	"Giant forest genet",
	"African linsang",
	"White-bellied pangolin",
	"Mantled guereza",
	"Angola colobus",
	"Red-tailed monkey",
	"Blue monkey",
	"De Brazza’s monkey",
	"Owl-faced monkey",
	"Olive baboon",
	"Grey-cheeked mangabey",
	"Central African potto",
	"Hammer-headed bat",
	"Straw-coloured fruit bat",
	"Egyptian fruit bat",
	"Franquet’s epauletted fruit bat",
	"Forest giant squirrel",
	"Red-legged sun squirrel",
	"Derby’s anomalure",
	"Congo white-toothed shrew",
	"Dent’s shrew",
	"Hildegarde’s shrew",
	"Latona shrew",
	"Hero shrew",
	"Chestnut climbing mouse",
	"Congo forest mouse",
	"Thomas’s rope squirrel",
	"Eastern rainforest thicket rat",
	"Lorrain dormouse",
	"Beaded wood mouse",
	"Little wood mouse",
	"Stella wood mouse",
	"Dudu’s brush-furred rat",
	"Yellow-bellied brush-furred rat",
	"Big-eared swamp rat",
	"African pygmy mouse",
	"Rufous-nosed rat",
	"Misonne’s soft-furred mouse",
	"Verschuren’s soft-furred mouse",
	"Black rat",
	"Target rat",
	"White-thighed hornbill",
	"Trumpeter hornbill",
	"Crowned eagle",
	"Palm-nut vulture",
	"African fish eagle",
	"Spot-breasted ibis",
	"Goliath heron",
	"Purple heron",
	"Saddle-billed stork",
	"African woolly-necked stork",
	"African darter",
	"Gaboon viper",
	"Ornate water snake",
	"Angola green snake",
	"Owen’s chameleon",
	"Boulenger’s pygmy chameleon",
	"Striped skink",
	"Nile monitor",
	"African rock python",
	"Jameson’s mamba",
	"Forest hinge-back tortoise",
	"Forest cobra",
	"African softshell turtle",
	"Boulenger’s dwarf clawed frog",
	"Peters’ clawed frog",
	"Congolese clawed frog",
	"Forest puddle frog",
	"Equatorial banana frog",
	"Four-lined banana frog",
	"Smooth banana frog",
	"Lang’s reed frog",
	"Flat-headed reed frog",
	"Ross’s reed frog",
	"Christy’s tree frog",
	"Millson’s tree frog",
	"Variable squeaker",
	"Large-headed Epulu barb",
	"Tail-striped barb",
	"Mawambi barb",
	"Long-dorsal barb",
	"Grauer’s gorilla"
]

# Nominal gameMassMg from the wildlife catalogue, in the same order as IDS.
# The separate adult bounds in the catalogue are in grams.
const MASS_MG := [
	65000, 32000, 950000, 70000, 700000, 1250000, 2900000, 1250000, 18000000, 65000000,
	32000, 65000, 970000, 1350000, 1000000, 62000000, 2140000, 290000000, 250000000, 250000000,
	5000000, 10000000, 72000000, 210000000, 13000000, 1055000, 3200000, 10650000, 32000000, 3000000000,
	1150000, 965000, 4800000, 1500000, 13900000, 18000000, 1250000, 4800000, 43000000, 42000000,
	16500000, 2100000, 600000, 1800000, 9800000, 8500000, 3500000, 5000000, 5500000, 6200000,
	18500000, 7200000, 900000, 350000, 280000, 130000, 110000, 650000, 370000, 850000,
	12000, 11000, 18000, 7000, 75000, 10000, 70000, 220000, 50000, 20000,
	25000, 11000, 20000, 48000, 36000, 90000, 6000, 95000, 36000, 35000,
	165000, 90000, 1120000, 780000, 4400000, 1500000, 2600000, 866000, 4400000, 1000000,
	6000000, 1400000, 1400000, 7500000, 350000, 95000, 110000, 7000, 20000, 6000000,
	35000000, 1400000, 2300000, 2200000, 18000000, 2000, 35000, 12000, 4000, 3000,
	4000, 3000, 3000, 4000, 4000, 12000, 18000, 5000, 420000, 550000,
	380000, 460000, 139000000
]
const ADULT_RANGE_G := {
	PORCUPINE: Vector2(1000, 4000),
	HOG: Vector2(46000, 130000),
	GORILLA: Vector2(90000, 180000),
	BLUE_DUIKER: Vector2(4000, 6000)
}

# Probability per suitable home per day, independent of detection and flee behaviour.
const RATE := [
	0.92, 0.87, 0.81, 0.76, 0.71, 0.66, 0.61, 0.56, 0.51, 0.46,
	.44, .42, .40, .38, .36, .34, .32, .30, .28, .26,
	.24, .22, .20, .18, .16, .14, .12, .10, .08, .06,
	.43, .33, .41, .27, .25, .21, .23, .17, .09, .045,
	0.155, 0.115, 0.085, 0.095, 0.285, 0.265, 0.375, 0.345, 0.165, 0.125,
	0.145, 0.295, 0.135, 0.205, 0.275, 0.235, 0.245, 0.305, 0.355, 0.185,
	0.395, 0.365, 0.335, 0.175, 0.215, 0.315, 0.325, 0.385, 0.255, 0.225,
	0.195, 0.253, 0.287, 0.343, 0.363, 0.293, 0.413, 0.383, 0.263, 0.183,
	0.243, 0.323, 0.223, 0.193, 0.065, 0.143, 0.105, 0.173, 0.083, 0.153,
	0.075, 0.133, 0.213, 0.123, 0.233, 0.203, 0.163, 0.273, 0.403, 0.113,
	0.055, 0.073, 0.103, 0.093, 0.087, 0.303, 0.333, 0.283, 0.433, 0.367,
	0.357, 0.337, 0.397, 0.317, 0.277, 0.247, 0.227, 0.373, 0.377, 0.417,
	0.387, 0.347, .081
]
const PERIOD := [
	ANY, NIGHT, NIGHT, DAY, DAY, DAY, NIGHT, DAY, DAY, NIGHT,
	DAY, NIGHT, DAY, CREPUSCULAR, ANY, CREPUSCULAR, NIGHT, ANY, CREPUSCULAR, DAY,
	DAY, NIGHT, CREPUSCULAR, ANY, NIGHT, NIGHT, NIGHT, CREPUSCULAR, NIGHT, ANY,
	DAY, CREPUSCULAR, NIGHT, DAY, DAY, NIGHT, DAY, DAY, DAY, CREPUSCULAR,
	NIGHT, NIGHT, NIGHT, NIGHT, DAY, DAY, DAY, DAY, DAY, DAY,
	DAY, DAY, NIGHT, NIGHT, CREPUSCULAR, NIGHT, NIGHT, DAY, DAY, NIGHT,
	NIGHT, NIGHT, NIGHT, NIGHT, ANY, NIGHT, NIGHT, DAY, NIGHT, NIGHT,
	NIGHT, NIGHT, NIGHT, DAY, NIGHT, NIGHT, NIGHT, ANY, NIGHT, NIGHT,
	NIGHT, NIGHT, DAY, DAY, DAY, DAY, DAY, CREPUSCULAR, DAY, CREPUSCULAR,
	DAY, DAY, DAY, NIGHT, NIGHT, DAY, DAY, DAY, DAY, DAY,
	CREPUSCULAR, DAY, CREPUSCULAR, ANY, DAY, NIGHT, NIGHT, NIGHT, CREPUSCULAR, NIGHT,
	NIGHT, NIGHT, NIGHT, NIGHT, NIGHT, NIGHT, NIGHT, ANY, DAY, ANY,
	DAY, CREPUSCULAR, DAY
]
# Metres per second at a forage and a burst. Stride is the distance per limb cycle.
const PACE := [
	0.24, 0.31, 0.37, 0.42, 0.46, 0.34, 0.28, 0.49, 0.59, 0.53,
	.34, .26, .53, .44, .19, .63, .35, .67, .78, .72,
	.51, .44, .72, .71, .52, .49, .43, .62, .32, .93,
	.47, .29, .36, .45, .55, .48, .57, .66, .83, .74,
	0.54, 0.5, 0.34, 0.19, 0.61, 0.63, 0.71, 0.67, 0.53, 0.58,
	0.79, 0.74, 0.18, 0.42, 0.41, 0.35, 0.32, 0.5, 0.41, 0.33,
	0.22, 0.21, 0.25, 0.19, 0.32, 0.23, 0.3, 0.39, 0.3, 0.26,
	0.27, 0.2, 0.23, 0.3, 0.28, 0.32, 0.21, 0.33, 0.28, 0.29,
	0.4, 0.31, 0.48, 0.44, 0.59, 0.46, 0.52, 0.32, 0.26, 0.28,
	0.43, 0.42, 0.36, 0.096, 0.24, 0.26, 0.061, 0.029, 0.18, 0.47,
	0.16, 0.48, 0.082, 0.32, 0.42, 0.085, 0.13, 0.12, 0.11, 0.089,
	0.094, 0.084, 0.1, 0.11, 0.098, 0.14, 0.16, 0.12, 0.34, 0.38,
	0.31, 0.36, .72
]
const BURST := [
	2.45, 3.05, 4.35, 4.75, 5.50, 9.70, 3.25, 10.5, 10.6, 8.55,
	3.55, 3.15, 9.1, 5.35, 8.4, 10.1, 9.6, 9.4, 11.0, 10.4,
	9.8, 8.3, 10.3, 8.8, 6.7, 7.5, 6.5, 11.2, 2.05, 6.0,
	5.83, 9.24, 4.58, 5.95, 10.21, 9.92, 10.8, 8.16, 7.23, 13.8,
	10.2, 7.8, 6.1, 1.25, 7.2, 7.6, 8.3, 7.7, 7.4, 7.1,
	10.3, 8.2, 1.52, 9.8, 11.2, 10.9, 9.2, 5.47, 5.15, 7.6,
	2.39, 2.31, 2.46, 2.16, 2.73, 2.56, 3.59, 4.56, 3.36, 3.53,
	3.31, 2.85, 3.11, 3.2, 3.05, 3.43, 2.63, 3.27, 3.36, 3.23,
	4.22, 3.81, 11.4, 10.9, 13.6, 10.8, 12.8, 9.43, 9.12, 9.7,
	10.6, 10.1, 9.8, 0.63, 1.74, 2.6, 0.45, 0.23, 3.8, 4.9,
	1.56, 4.21, 0.35, 2.93, 2.62, 0.81, 1.19, 1.06, 1.18, 0.96,
	1.04, 0.92, 1.09, 1.12, 1.01, 1.45, 1.73, 1.26, 2.52, 2.89,
	2.43, 2.71, 7.7
]
const STRIDE := [
	0.153, 0.19, 0.344, 0.22, 0.39, 0.52, 0.43, 0.35, 0.89, 1.03,
	.21, .24, .36, .48, .46, 1.16, .42, 1.42, 1.65, 1.89,
	.64, .61, 1.41, 1.25, .72, .41, .43, .84, .56, 2.39,
	.42, .46, .39, .38, .85, .82, .36, .55, 1.08, 1.23,
	0.87, 0.48, 0.33, 0.27, 0.61, 0.56, 0.47, 0.51, 0.49, 0.54,
	0.82, 0.51, 0.28, 0.21, 0.19, 0.17, 0.16, 0.31, 0.24, 0.36,
	0.136, 0.129, 0.131, 0.116, 0.183, 0.14, 0.21, 0.203, 0.2, 0.156,
	0.17, 0.142, 0.16, 0.21, 0.18, 0.226, 0.117, 0.222, 0.2, 0.195,
	0.265, 0.24, 0.41, 0.39, 0.47, 0.38, 0.44, 0.44, 0.83, 0.59,
	0.98, 0.76, 0.41, 0.68, 0.52, 0.49, 0.13, 0.043, 0.122, 0.61,
	1.75, 0.95, 0.18, 0.87, 0.64, 0.114, 0.16, 0.145, 0.24, 0.21,
	0.22, 0.2, 0.24, 0.25, 0.225, 0.3, 0.36, 0.26, 0.33, 0.37,
	0.32, 0.35, 1.34
]
# Full-speed stride length as a multiple of walking stride.
const EXTENSION := [
	1.88, 1.83, 1.95, 2.42, 2.18, 2.47, 1.55, 3.9, 2.68, 2.26,
	1.93, 1.77, 3.65, 2.14, 3.2, 2.35, 3.41, 2.09, 2.18, 1.97,
	2.89, 2.73, 2.27, 2.05, 2.12, 2.93, 2.58, 3.11, 1.43, 1.60,
	2.2, 2.52, 2.16, 2.61, 2.76, 2.77, 4., 2.7, 2.4, 3.33,
	2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26,
	2.26, 2.26, 2.26, 3.5, 3.5, 3.5, 3.5, 2.26, 2.26, 2.26,
	2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26,
	2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26, 2.26,
	2.26, 2.26, 3.5, 3.5, 3.5, 3.5, 3.5, 3.5, 3.5, 3.5,
	3.5, 3.5, 3.5, 1.11, 1.11, 1.11, 2.26, 2.26, 2.26, 2.26,
	1.11, 1.11, 2.26, 1.11, 2.26, 2.26, 2.26, 2.26, 1.11, 1.11,
	1.11, 1.11, 1.11, 1.11, 1.11, 1.11, 1.11, 1.11, 1.11, 1.11,
	1.11, 1.11, 2.15
]
const ACCEL := [
	17.0, 19.5, 16.0, 22.0, 13.2, 15.3, 8.1, 16.1, 17.7, 12.1,
	21., 18., 15.4, 12.8, 13.5, 15.6, 14.5, 8.5, 13.2, 12.3,
	21., 19., 14., 10., 14.4, 21., 16.3, 20.6, 3.4, 3.1,
	14.1, 15.8, 13.9, 19.6, 18.4, 17.2, 16.4, 19.2, 11.7, 21.4,
	21.0, 16.03, 12.465, 6.25, 14.915, 15.665, 16.955, 15.85, 15.21, 14.63,
	21.0, 16.835, 7.6, 19.82, 21.0, 21.0, 18.54, 11.17, 10.485, 15.51,
	11.95, 11.55, 12.3, 10.8, 13.65, 12.8, 17.95, 9.265, 16.8, 17.65,
	16.55, 14.25, 15.55, 16.0, 15.25, 17.15, 13.15, 16.35, 16.8, 16.15,
	8.605, 19.05, 21.0, 21.0, 21.0, 21.0, 21.0, 19.28, 19.105, 19.88,
	21.0, 20.72, 20.055, 3.15, 8.7, 13.0, 2.25, 1.2, 19.0, 10.345,
	7.8, 8.58, 1.75, 14.65, 13.1, 4.05, 5.95, 5.3, 5.9, 4.8,
	5.2, 4.6, 5.45, 5.6, 5.05, 7.25, 8.65, 6.3, 12.6, 14.45,
	12.15, 13.55, 9.8
]
const TURN := [
	19.0, 18.5, 13.0, 20.0, 10.0, 7.0, 6.8, 8.0, 8.7, 5.2,
	17., 14.2, 8.6, 7.8, 6.3, 7.6, 6.2, 3.9, 5.1, 4.9,
	10.6, 9.7, 6.8, 4.8, 9.8, 12.9, 11.2, 9.4, 5.8, 2.8,
	10.8, 6.9, 12.1, 14.1, 8.9, 9.1, 7.4, 12.4, 7.65, 8.8,
	10.096, 13.312, 14.332, 9.0, 10.852, 11.368, 12.448, 11.44, 11.812, 11.608,
	9.292, 11.74, 9.0, 13.288, 13.804, 13.996, 14.38, 14.488, 14.776, 14.476,
	15.616, 15.688, 15.664, 15.712, 15.388, 15.688, 15.352, 15.052, 15.46, 15.592,
	15.556, 15.64, 15.604, 15.46, 15.496, 15.196, 15.736, 15.328, 15.484, 15.472,
	15.028, 15.304, 10.432, 11.32, 8.56, 10.36, 9.16, 10.84, 4.0, 6.64,
	4.0, 5.92, 8.92, 9.0, 9.0, 15.592, 9.0, 9.0, 15.556, 13.084,
	9.0, 15.172, 9.0, 15.124, 13.456, 9.0, 9.0, 9.0, 9.0, 9.0,
	9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 14.896, 14.992,
	15.172, 14.956, 6.1
]
const ENDURANCE := [
	1.12, 1.32, 1.6, 1.4, 2.2, 2.8, 1.9, 3.2, 2.3, 2.1,
	1.31, 1.51, 2.55, 2.4, 2.65, 2.52, 3.1, 2.7, 2.85, 2.75,
	2., 1.92, 2.75, 2.42, 2.3, 1.86, 1.94, 2.21, 1.62, 4.2,
	2.13, 2.61, 1.76, 1.83, 2.47, 2.12, 3.15, 2.54, 2.87, 2.32,
	2.678, 2.342, 2.104, 1.425, 2.258, 2.314, 2.412, 2.328, 2.286, 2.244,
	2.692, 2.398, 1.4628, 2.622, 2.818, 2.776, 2.538, 2.0158, 1.971, 2.314,
	1.5846, 1.5734, 1.5944, 1.5524, 1.6322, 1.6084, 1.7526, 1.8884, 1.7204, 1.7442,
	1.7134, 1.649, 1.6854, 1.698, 1.677, 1.7302, 1.6182, 1.7078, 1.7204, 1.7022,
	1.8408, 1.7834, 2.846, 2.776, 3.154, 2.762, 3.042, 2.5702, 2.5268, 2.608,
	2.734, 2.664, 2.622, 1.3382, 1.4936, 1.614, 1.313, 1.2822, 1.782, 1.936,
	1.4684, 1.8394, 1.299, 1.6602, 1.6168, 1.3634, 1.4166, 1.3984, 1.4152, 1.3844,
	1.3956, 1.3788, 1.4026, 1.4068, 1.3914, 1.453, 1.4922, 1.4264, 1.6028, 1.6546,
	1.5902, 1.6294, 3.32
]
const RECOVER := [
	4.0, 5.5, 6.5, 3.8, 7.0, 9.0, 5.0, 8.5, 10.0, 7.5,
	5.7, 6.7, 8.2, 9.1, 10.5, 10.8, 11.4, 9.6, 12.3, 13.2,
	8.1, 9.8, 12.4, 8.7, 8.3, 7.2, 6.2, 11.8, 15.6, 13.9,
	7.3, 9.3, 6.1, 5.3, 10.2, 11.9, 8.9, 8.6, 12.1, 14.6,
	9.61, 8.29, 7.355, 4.6875, 7.96, 8.18, 8.565, 8.235, 8.07, 7.905,
	9.665, 8.51, 4.836, 9.39, 10.16, 9.995, 9.06, 7.0085, 6.8325, 8.18,
	5.3145, 5.2705, 5.353, 5.188, 5.5015, 5.408, 5.9745, 6.508, 5.848, 5.9415,
	5.8205, 5.5675, 5.7105, 5.76, 5.6775, 5.8865, 5.4465, 5.7985, 5.848, 5.7765,
	6.321, 6.0955, 10.27, 9.995, 11.48, 9.94, 11.04, 9.1865, 9.016, 9.335,
	9.83, 9.555, 9.39, 4.3465, 4.957, 5.43, 4.2475, 4.1265, 6.09, 6.695,
	4.858, 6.3155, 4.1925, 5.6115, 5.441, 4.4455, 4.6545, 4.583, 4.649, 4.528,
	4.572, 4.506, 4.5995, 4.616, 4.5555, 4.7975, 4.9515, 4.693, 5.386, 5.5895,
	5.3365, 5.4905, 14.3
]
# Fraction of the burst needed before an individual trusts a hiding place,
# seconds spent scanning after a quiet spell, and cautious pace in m/s.
# Small mammals dive for nearby cover. Duikers put more ground behind them.
const ESCAPE := [
	0.43, 0.46, 0.55, 0.35, 0.61, 0.70, 0.48, 0.75, 0.78, 0.67,
	.50, .47, .77, .63, .78, .73, .84, .61, .81, .86,
	.62, .59, .76, .61, .55, .50, .52, .75, .32, .83,
	.58, .72, .49, .46, .79, .69, .82, .64, .65, .88,
	0.7264, 0.6496, 0.5952, 0.44, 0.6304, 0.6432, 0.6656, 0.6464, 0.6368, 0.6272,
	0.7296, 0.6624, 0.4486, 0.7136, 0.7584, 0.7488, 0.6944, 0.575, 0.5648, 0.6432,
	0.4765, 0.4739, 0.4787, 0.4691, 0.4874, 0.4819, 0.5149, 0.5459, 0.5075, 0.513,
	0.5059, 0.4912, 0.4995, 0.5024, 0.4976, 0.5098, 0.4842, 0.5046, 0.5075, 0.5034,
	0.535, 0.5219, 0.7648, 0.7488, 0.8352, 0.7456, 0.8096, 0.7018, 0.6918, 0.7104,
	0.7392, 0.7232, 0.7136, 0.4202, 0.4557, 0.4832, 0.4144, 0.4074, 0.5216, 0.5568,
	0.4499, 0.5347, 0.4112, 0.4938, 0.4838, 0.4259, 0.4381, 0.4339, 0.4378, 0.4307,
	0.4333, 0.4294, 0.4349, 0.4358, 0.4323, 0.4464, 0.4554, 0.4403, 0.4806, 0.4925,
	0.4778, 0.4867, .72
]
const RECHECK := [
	0.87, 1.24, 1.5, 1.16, 1.8, 2.3, 1.96, 2.5, 2.76, 2.33,
	1.01, 1.41, 2.04, 2.18, 2.51, 2.87, 3.1, 2.95, 3.2, 3.4,
	1.95, 2.12, 3.3, 2.65, 2.77, 1.58, 1.83, 3.16, 4.8, 4.2,
	1.72, 2.39, 1.63, 1.38, 2.83, 2.96, 2.58, 2.42, 3.21, 3.72,
	2.0263, 1.9602, 1.3448, 1.3492, 2.3007, 2.2901, 2.268, 2.2887, 2.281, 2.4302,
	2.4778, 2.2825, 1.3563, 1.8157, 1.8051, 1.8012, 1.7933, 1.3416, 1.3356, 1.3418,
	1.1371, 1.1357, 1.1362, 1.1352, 1.1418, 1.1357, 1.1426, 1.33, 1.3216, 1.3189,
	1.3196, 1.3179, 1.3186, 1.1403, 1.1396, 1.1458, 1.1347, 1.1431, 1.1398, 1.1401,
	1.1492, 1.1435, 2.8894, 2.8711, 2.9278, 2.8909, 2.9155, 2.446, 2.6629, 2.5323,
	2.69, 2.5471, 2.4854, 1.4814, 1.4668, 1.4639, 1.3366, 1.3331, 1.3341, 1.3849,
	1.5036, 1.4725, 1.3696, 1.4735, 1.3628, 1.3132, 1.3164, 1.3149, 1.125, 1.1247,
	1.1247, 1.1245, 1.125, 1.1247, 1.125, 1.1272, 1.1282, 1.1255, 1.4492, 1.4472,
	1.4435, 1.4479, 3.65
]
const RETURN_PACE := [
	0.19, 0.23, 0.28, 0.35, 0.37, 0.29, 0.21, 0.43, 0.41, 0.38,
	.25, .22, .36, .33, .17, .49, .32, .53, .62, .65,
	.45, .36, .66, .57, .34, .37, .33, .49, .21, .82,
	.38, .23, .27, .31, .42, .39, .48, .51, .61, .57,
	0.4266, 0.395, 0.2686, 0.1501, 0.4819, 0.4977, 0.5609, 0.5293, 0.4187, 0.4582,
	0.6241, 0.5846, 0.1422, 0.3318, 0.3239, 0.2765, 0.2528, 0.395, 0.3239, 0.2607,
	0.1738, 0.1659, 0.1975, 0.1501, 0.2528, 0.1817, 0.237, 0.3081, 0.237, 0.2054,
	0.2133, 0.158, 0.1817, 0.237, 0.2212, 0.2528, 0.1659, 0.2607, 0.2212, 0.2291,
	0.316, 0.2449, 0.3792, 0.3476, 0.4661, 0.3634, 0.4108, 0.2528, 0.2054, 0.2212,
	0.3397, 0.3318, 0.2844, 0.0758, 0.1896, 0.2054, 0.0482, 0.0229, 0.1422, 0.3713,
	0.1264, 0.3792, 0.0648, 0.2528, 0.3318, 0.0672, 0.1027, 0.0948, 0.0869, 0.0703,
	0.0743, 0.0664, 0.079, 0.0869, 0.0774, 0.1106, 0.1264, 0.0948, 0.2686, 0.3002,
	0.2449, 0.2844, .57
]
const WARN_RANGE := [
	0., 0., 0., 0., 7.4, 9.4, 0., 13.5, 6.1, 5.6,
	0., 0., 11., 8.1, 0., 0., 0., 13., 10.5, 0.,
	5.4, 0., 8.3, 9., 0., 0., 0., 0., 0., 15.,
	8.6, 7.5, 4.5, 6.2, 5.8, 0., 14., 11.5, 17., 0.,
	0.0, 0.0, 0.0, 0.0, 13.621, 13.5187, 13.3045, 13.5044, 13.4306, 14.8711,
	15.3304, 13.4449, 0.0, 8.9379, 8.91, 8.91, 8.91, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 19.3043, 19.1282, 0.0, 0.0, 0.0, 15.0234, 0.0, 0.0,
	17.3796, 15.9992, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 5.399, 5.3799,
	5.3442, 5.3871, 18.
]
# Sight, step hearing and downwind scent reach, latency in seconds.
const SIGHT := [
	1.18, 1.95, 2.65, 4.50, 5.80, 6.2, 2.05, 8.1, 7.35, 4.30,
	2.75, 1.71, 8.65, 6.35, 7.78, 7.5, 10.8, 6.5, 8.9, 9.5,
	7.25, 5.6, 9.1, 5.1, 6.2, 7.9, 5.4, 11.2, 2.85, 8.1,
	6.4, 6.95, 2.85, 4.8, 7.85, 7.1, 9.3, 10.1, 11.8, 13.6,
	7.8364, 7.3808, 3.1363, 3.1669, 9.7293, 9.6562, 9.5032, 9.646, 9.5933, 10.6222,
	10.9503, 9.6035, 3.2162, 6.3842, 6.3111, 6.2839, 6.2295, 3.1142, 3.0734, 3.1159,
	1.7044, 1.6942, 1.6976, 1.6908, 1.7367, 1.6942, 1.7418, 3.0343, 2.9765, 2.9578,
	2.9629, 2.951, 2.9561, 1.7265, 1.7214, 1.7639, 1.6874, 1.7452, 1.7231, 1.7248,
	1.7877, 1.7486, 13.7888, 13.663, 14.054, 13.799, 13.969, 10.731, 12.227, 11.326,
	12.414, 11.428, 11.003, 4.0785, 3.9782, 3.9578, 3.0802, 3.0561, 3.0629, 3.4131,
	4.2315, 4.0173, 3.3077, 4.0241, 3.2604, 2.9187, 2.9408, 2.9306, 1.6204, 1.6187,
	1.6187, 1.617, 1.6204, 1.6187, 1.6204, 1.6357, 1.6425, 1.6238, 3.8564, 3.8428,
	3.8173, 3.8479, 12.4
]
const HEAR := [
	3.1, 3.85, 4.6, 4.9, 5.7, 6.9, 4.05, 7.8, 8.6, 6.5,
	4.25, 3.9, 8.2, 6.73, 7.21, 9.5, 11.1, 7.45, 9.8, 10.8,
	8.8, 8.1, 10.3, 8.5, 8.3, 9.8, 7.4, 13.4, 5.7, 15.2,
	6.35, 7.35, 5.15, 6.15, 9.15, 9.45, 9.25, 10.1, 11.7, 14.5,
	8.8209, 8.4337, 4.8259, 4.8519, 10.4299, 10.3678, 10.2377, 10.3591, 10.3143, 11.1889,
	11.4678, 10.323, 4.8938, 7.5866, 7.5244, 7.5013, 7.4551, 4.8071, 4.7724, 4.8085,
	3.6087, 3.6001, 3.603, 3.5972, 3.6362, 3.6001, 3.6405, 4.7392, 4.69, 4.6741,
	4.6785, 4.6684, 4.6727, 3.6275, 3.6232, 3.6593, 3.5943, 3.6434, 3.6246, 3.6261,
	3.6795, 3.6463, 13.8805, 13.7736, 14.1059, 13.8891, 14.0336, 11.2813, 12.553, 11.7871,
	12.7119, 11.8738, 11.5125, 3.9667, 3.8815, 3.8641, 4.7782, 4.7577, 4.7635, 5.0611,
	4.0968, 3.9147, 4.9715, 3.9205, 4.9313, 4.6409, 4.6597, 4.651, 1.8773, 1.8759,
	1.8759, 1.8744, 1.8773, 1.8759, 1.8773, 1.8903, 1.8961, 1.8802, 3.7779, 3.7664,
	3.7447, 3.7707, 11.3
]
const SCENT := [
	2.6, 2.9, 3.45, 0.0, 0.0, 0.0, 3.8, 0.0, 6.8, 6.2,
	2.52, 3.08, 0., 0., 0., 6.5, 0., 8.7, 8.3, 7.4,
	5.8, 6.25, 7.9, 9.8, 7.3, 6.7, 5.9, 8.2, 7.8, 14.5,
	0., 0., 4.35, 5.35, 7.05, 7.25, 0., 2.35, 3.9, 10.4,
	4.76, 3.42, 2.995, 3.085, 4.445, 4.23, 3.78, 4.2, 4.045, 4.13,
	5.095, 4.075, 3.23, 0.0, 0.0, 0.0, 0.0, 2.93, 2.81, 2.935,
	2.46, 2.43, 2.44, 2.42, 2.555, 2.43, 2.57, 2.695, 2.525, 2.47,
	2.485, 2.45, 2.465, 2.525, 2.51, 2.635, 2.41, 2.58, 2.515, 2.52,
	2.705, 2.59, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 4.6, 4.6, 4.6, 2.83, 2.465, 2.485, 3.515,
	4.6, 4.6, 3.205, 4.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 4.4
]
const DELAY := [
	0.09, 0.07, 0.14, 0.11, 0.24, 0.32, 0.38, 0.21, 0.27, 0.44,
	.12, .19, .18, .37, .52, .32, .48, .82, .36, .42,
	.15, .26, .38, .46, .36, .16, .23, .28, .69, .93,
	.22, .35, .21, .17, .29, .25, .31, .18, .43, .34,
	0.3515, 0.2014, 0.1538, 0.1639, 0.3162, 0.2922, 0.2418, 0.2888, 0.2714, 0.281,
	0.389, 0.2748, 0.1802, 0.2026, 0.1785, 0.1695, 0.1516, 0.1466, 0.1331, 0.1471,
	0.0939, 0.0906, 0.0917, 0.0894, 0.1046, 0.0906, 0.1062, 0.1202, 0.1012, 0.095,
	0.0967, 0.0928, 0.0945, 0.1012, 0.0995, 0.1135, 0.0883, 0.1074, 0.1001, 0.1006,
	0.1214, 0.1085, 0.3358, 0.2944, 0.4232, 0.3392, 0.3952, 0.3168, 0.536, 0.5128,
	0.536, 0.536, 0.4064, 0.1348, 0.1018, 0.095, 0.1354, 0.0945, 0.0967, 0.2121,
	0.1852, 0.1146, 0.1774, 0.1169, 0.1947, 0.0822, 0.0894, 0.0861, 0.0827, 0.0822,
	0.0822, 0.0816, 0.0827, 0.0822, 0.0827, 0.0878, 0.09, 0.0838, 0.1275, 0.123,
	0.1146, 0.1247, .48
]
const HEIGHT := [
	0.03, 0.035, 0.10, 0.049, 0.29, 0.46, 0.19, 0.31, 0.54, 0.68,
	.03, .042, .32, .36, .42, .78, .42, 1.10, 1.26, 1.56,
	.34, .34, .97, 1.02, .37, .19, .21, .44, .40, 2.43,
	.38, .375, .18, .173, .49, .47, .49, .318, .94, .65,
	0.492, 0.224, 0.139, 0.157, 0.429, 0.386, 0.296, 0.38, 0.349, 0.366,
	0.559, 0.355, 0.186, 0.226, 0.183, 0.167, 0.135, 0.126, 0.102, 0.127,
	0.032, 0.026, 0.028, 0.024, 0.051, 0.026, 0.054, 0.079, 0.045, 0.034,
	0.037, 0.03, 0.033, 0.045, 0.042, 0.067, 0.022, 0.056, 0.043, 0.044,
	0.081, 0.058, 0.464, 0.39, 0.62, 0.47, 0.57, 0.43, 1.31, 0.78,
	1.42, 0.84, 0.59, 0.105, 0.046, 0.034, 0.106, 0.033, 0.037, 0.243,
	0.195, 0.069, 0.181, 0.073, 0.212, 0.011, 0.024, 0.018, 0.012, 0.011,
	0.011, 0.01, 0.012, 0.011, 0.012, 0.021, 0.025, 0.014, 0.092, 0.084,
	0.069, 0.087, 1.095
]
const WIDTH := [
	0.025, 0.023, 0.068, 0.036, 0.113, 0.13, 0.133, 0.109, 0.159, 0.249,
	.02, .024, .106, .151, .12, .23, .15, .42, .35, .32,
	.10, .12, .25, .36, .126, .07, .085, .14, .21, .75,
	.096, .079, .094, .075, .138, .148, .109, .093, .255, .189,
	0.135, 0.086, 0.053, 0.072, 0.103, 0.093, 0.071, 0.09, 0.082, 0.086,
	0.13, 0.087, 0.064, 0.044, 0.039, 0.033, 0.028, 0.046, 0.037, 0.062,
	0.014, 0.011, 0.012, 0.01, 0.025, 0.01, 0.02, 0.029, 0.018, 0.015,
	0.015, 0.011, 0.013, 0.02, 0.018, 0.026, 0.009, 0.023, 0.017, 0.017,
	0.033, 0.024, 0.09, 0.077, 0.14, 0.113, 0.124, 0.084, 0.173, 0.096,
	0.158, 0.104, 0.091, 0.064, 0.022, 0.014, 0.027, 0.014, 0.017, 0.109,
	0.106, 0.032, 0.129, 0.036, 0.25, 0.007, 0.019, 0.014, 0.009, 0.007,
	0.008, 0.007, 0.008, 0.009, 0.008, 0.014, 0.018, 0.01, 0.033, 0.033,
	0.027, 0.031, .348
]

# Bank specialists favour river margins.
const BANK := [
	WATER_RAT, HERON, OWL, CHEVROTAIN, SITATUNGA, MONGOOSE, OLIVE_IBIS, CANE_RAT,
	BLACK_FRONT, BRAZZA, SWAMP, PALM_VULTURE, FISH_EAGLE, WATER_SNAKE, MONITOR, PYTHON,
	SPOT_IBIS, GOLIATH, PURPLE, SADDLE, WOOLLY, DARTER, SOFTSHELL, DWARF_CLAW,
	PETERS_CLAW, CONGO_CLAW, EPULU, TAIL_STRIPE, MAWAMBI, LONG_DORSAL, PUDDLE, BANANA,
	FOUR_LINE, SMOOTH, LANG, FLAT_HEAD, ROSS, CHRISTY, MILLSON
]
const CANOPY := [
	HORNBILL, TURACO, OWL, BLACK_CASQUE, HAMMER_BAT, STRAW_BAT, FRUIT_BAT, EPAULETTE,
	THIGH, TRUMPETER, CROWNED, PALM_VULTURE, FISH_EAGLE
]
const BIRDS := [
	GUINEAFOWL, IBIS, HORNBILL, TURACO, PEAFOWL, HERON, OWL, PLUMED,
	OLIVE_IBIS, BLACK_CASQUE, THIGH, TRUMPETER, CROWNED, PALM_VULTURE, FISH_EAGLE, SPOT_IBIS,
	GOLIATH, PURPLE, SADDLE, WOOLLY, DARTER
]
const WADERS := [
	IBIS, HERON, OLIVE_IBIS, SPOT_IBIS, GOLIATH, PURPLE, SADDLE, WOOLLY,
	DARTER
]
const SMALL := [
	MOUSE, SHREW, SQUIRREL, GRASS_MOUSE, WATER_RAT, CONGO_SHREW, DENT, HILDEGARDE,
	LATONA, HERO, CHESTNUT, CONGO_MOUSE, DUDU, BRUSH, SWAMP, PYGMY,
	RUFOUS, MISONNE, VERSCHUREN, BLACK_RAT, TARGET, PUDDLE, BANANA, FOUR_LINE,
	SMOOTH, LANG, FLAT_HEAD, ROSS, CHRISTY, MILLSON, SQUEAKER
]
const PRIMATES := [
	GUEREZA, COLOBUS, REDTAIL, BLUE_MONKEY, BRAZZA, OWL_FACE, BABOON, MANGABEY
]
const BATS := [
	HAMMER_BAT, STRAW_BAT, FRUIT_BAT, EPAULETTE
]
const FISH := [
	EPULU, TAIL_STRIPE, MAWAMBI, LONG_DORSAL
]
const AQUATIC := [
	SOFTSHELL, DWARF_CLAW, PETERS_CLAW, CONGO_CLAW, EPULU, TAIL_STRIPE, MAWAMBI, LONG_DORSAL
]
const FROGS := [
	DWARF_CLAW, PETERS_CLAW, CONGO_CLAW, PUDDLE, BANANA, FOUR_LINE, SMOOTH, LANG,
	FLAT_HEAD, ROSS, CHRISTY, MILLSON, SQUEAKER
]
const SNAKES := [
	VIPER, WATER_SNAKE, GREEN_SNAKE, PYTHON, MAMBA, COBRA
]
const REPTILES := [
	VIPER, WATER_SNAKE, GREEN_SNAKE, OWEN, BOULENGER, SKINK, MONITOR, PYTHON,
	MAMBA, TORTOISE, COBRA, SOFTSHELL
]
const EDGE := [
	BABOON, STRAW_BAT, CHESTNUT, DUDU, PYGMY, RUFOUS, BLACK_RAT, GREEN_SNAKE,
	SKINK
]
const CLIMBERS := [
	SQUIRREL, LINSANG, TREE_PANGOLIN, GUEREZA, COLOBUS, REDTAIL, BLUE_MONKEY, BRAZZA,
	MANGABEY, POTTO, GIANT_SQUIRREL, SUN_SQUIRREL, ANOMALURE, ROPE, THICKET, DORMOUSE,
	BEADED, LITTLE, STELLA, OWEN
]


# Preview-only residents are available for explicit placement. Their local
# occurrence still needs a site check. Seven others require broad water.
const SITE_CHECK := [BABOON, FRUIT_BAT, BOULENGER, SKINK, SOFTSHELL, PETERS_CLAW]
const BROAD_WATER := [FISH_EAGLE, GOLIATH, PURPLE, SADDLE, WOOLLY, DARTER, MONITOR]


# Art direction in the forest. Keep the measured base rigs and species
# profiles intact, including the smaller animals that already read well.
const PRESENTATION := {
	CHIMP: 1.65, GORILLA: 1.69, BABOON: 1.38, GUEREZA: 1.32, COLOBUS: 1.30,
	BLUE_MONKEY: 1.25, BRAZZA: 1.25, OWL_FACE: 1.25, MANGABEY: 1.28,
	LHOEST: 1.23, REDTAIL: 1.20,
	LEOPARD: 1.22, GOLDEN_CAT: 1.15, HOG: 1.18, GIANT_HOG: 1.12, YELLOW_BACK: 1.14,
}


static func presentation_scale(kind: int) -> float:
	return PRESENTATION.get(kind, 1.)


static func occupied(kind: int, site: int, day: int, population_seed: int) -> bool:
	if kind in SITE_CHECK:
		return false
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
