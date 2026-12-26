extends RefCounted
## Compressed forest days. Young counts are mobile recruits per successful
## birth or hatch. See docs/breeding-profiles.md for assumptions.
const H := preload("res://fauna/habitats.gd")
const Life := preload("res://fauna/life.gd")
enum { ANY, WET, DRY }


static func _family(kind: int, delay: float, care: float, low: int, high: int, season: int, chance: float) -> Dictionary:
	var eggs := kind in H.BIRDS or kind in H.FISH or kind in H.FROGS
	if kind in H.REPTILES:
		eggs = kind not in [H.VIPER, H.SKINK]
	return {"gestation": delay, "rest": snappedf(care * Life.DAYS[kind], .01),
		"min_young": low, "max_young": high, "season": season, "eggs": eggs, "chance": chance}


static func profile(kind: int) -> Dictionary:
	# Delay, rest as a fraction of growth time, young range, seasonal bias,
	# then the daily probability for an eligible pair.
	match kind:
		# Apes and other primates
		H.GORILLA:
			return _family(kind, 1.85, .85, 1, 1, ANY, .09)
		H.CHIMP:
			return _family(kind, 1.7, .9, 1, 1, ANY, .10)
		H.BABOON, H.MANGABEY:
			return _family(kind, 1.25, .78, 1, 1, ANY, .18)
		H.GUEREZA, H.COLOBUS:
			return _family(kind, 1.15, .67, 1, 1, ANY, .22)
		H.LHOEST, H.REDTAIL, H.BLUE_MONKEY, H.BRAZZA, H.OWL_FACE:
			return _family(kind, 1.1, .8, 1, 1, ANY, .19)
		H.POTTO:
			return _family(kind, 1.3, .85, 1, 1, ANY, .2)

		# Large browsers, grazers and pigs
		H.ELEPHANT:
			return _family(kind, 4.5, .85, 1, 1, ANY, .075)
		H.OKAPI:
			return _family(kind, 2.95, .52, 1, 1, ANY, .16)
		H.BUFFALO, H.BONGO:
			return _family(kind, 2., .48, 1, 1, WET, .22)
		H.SITATUNGA:
			return _family(kind, 1.65, .45, 1, 1, ANY, .23)
		H.BLUE_DUIKER, H.CHEVROTAIN:
			return _family(kind, 1.25, .38, 1, 1, ANY, .32)
		H.DUIKER, H.YELLOW_BACK, H.BLACK_FRONT, H.BAY, H.WHITE_BELLY:
			return _family(kind, 1.55, .38, 1, 1, ANY, .28)
		H.HOG:
			return _family(kind, .85, .46, 1, 3, WET, .32)
		H.GIANT_HOG:
			return _family(kind, 1.05, .52, 1, 3, WET, .28)

		# Carnivores and pangolins
		H.LEOPARD:
			return _family(kind, .8, .84, 1, 2, ANY, .15)
		H.GOLDEN_CAT:
			return _family(kind, .7, .7, 1, 2, ANY, .19)
		H.CIVET, H.GENET, H.GIANT_GENET, H.LINSANG, H.MONGOOSE:
			return _family(kind, .55, .56, 1, 2, ANY, .29)
		H.CUSIMANSE:
			return _family(kind, .48, .5, 1, 3, WET, .35)
		H.PANGOLIN, H.TREE_PANGOLIN:
			return _family(kind, 1.1, .85, 1, 1, ANY, .17)

		# Bats, shrews, squirrels and other rodents
		H.HAMMER_BAT, H.FRUIT_BAT:
			return _family(kind, .88, .62, 1, 1, WET, .27)
		H.STRAW_BAT, H.EPAULETTE:
			return _family(kind, 1.1, .75, 1, 1, WET, .23)
		H.SHREW, H.CONGO_SHREW, H.DENT, H.HILDEGARDE, H.LATONA:
			return _family(kind, .19, .44, 1, 3, WET, .51)
		H.HERO:
			return _family(kind, .24, .55, 1, 2, WET, .4)
		H.PORCUPINE:
			return _family(kind, .8, .55, 1, 2, ANY, .26)
		H.CANE_RAT:
			return _family(kind, .9, .42, 2, 3, WET, .34)
		H.RAT, H.GIANT_SQUIRREL, H.ANOMALURE:
			return _family(kind, .36, .6, 1, 2, ANY, .33)
		H.SQUIRREL, H.SUN_SQUIRREL, H.ROPE:
			return _family(kind, .32, .5, 1, 2, WET, .38)
		H.PYGMY, H.BLACK_RAT:
			return _family(kind, .16, .32, 2, 3, ANY, .58)
		H.WATER_RAT, H.CONGO_MOUSE, H.DUDU, H.BRUSH:
			return _family(kind, .25, .47, 1, 2, WET, .41)
		H.GRASS_MOUSE, H.CHESTNUT, H.DORMOUSE, H.BEADED, H.LITTLE, H.STELLA:
			return _family(kind, .2, .37, 2, 3, WET, .54)
		H.MOUSE, H.THICKET, H.SWAMP, H.RUFOUS, H.MISONNE, H.VERSCHUREN, H.TARGET:
			return _family(kind, .25, .42, 1, 3, WET, .49)

		# Ground birds, canopy nesters, raptors and waders
		H.GUINEAFOWL, H.PLUMED:
			return _family(kind, .3, .45, 2, 3, WET, .39)
		H.PEAFOWL, H.TURACO:
			return _family(kind, .38, .6, 1, 2, WET, .28)
		H.HORNBILL, H.BLACK_CASQUE, H.THIGH, H.TRUMPETER:
			return _family(kind, .68, .68, 1, 2, WET, .2)
		H.CROWNED:
			return _family(kind, .86, 1., 1, 1, ANY, .12)
		H.OWL, H.PALM_VULTURE, H.FISH_EAGLE:
			return _family(kind, .72, .78, 1, 1, DRY, .18)
		H.IBIS, H.OLIVE_IBIS, H.SPOT_IBIS, H.HERON, H.PURPLE, H.DARTER:
			return _family(kind, .35, .4, 1, 3, WET, .32)
		H.GOLIATH, H.SADDLE, H.WOOLLY:
			return _family(kind, .55, .48, 1, 2, DRY, .25)

		# Reptiles, frogs and river barbs
		H.VIPER:
			return _family(kind, 1.3, 1.1, 1, 3, WET, .14)
		H.SKINK, H.WATER_SNAKE, H.GREEN_SNAKE:
			return _family(kind, .42, .56, 1, 3, WET, .33)
		H.OWEN, H.BOULENGER:
			return _family(kind, .95, .65, 1, 2, WET, .24)
		H.MONITOR, H.PYTHON:
			return _family(kind, .89, .68, 1, 3, DRY, .19)
		H.MAMBA, H.COBRA:
			return _family(kind, .58, .8, 1, 3, WET, .22)
		H.TORTOISE, H.SOFTSHELL:
			return _family(kind, .98, .27, 1, 2, DRY, .17)
		H.DWARF_CLAW, H.PETERS_CLAW, H.CONGO_CLAW, H.PUDDLE:
			return _family(kind, .13, .42, 2, 3, WET, .48)
		H.BANANA, H.FOUR_LINE, H.SMOOTH, H.LANG, H.FLAT_HEAD, H.ROSS:
			return _family(kind, .16, .48, 1, 3, WET, .44)
		H.CHRISTY, H.MILLSON, H.SQUEAKER:
			return _family(kind, .23, .68, 1, 2, WET, .35)
		H.EPULU, H.TAIL_STRIPE, H.MAWAMBI, H.LONG_DORSAL:
			return _family(kind, .12, .54, 2, 3, WET, .42)
	push_error("No breeding profile for species %s" % kind)
	return {}
