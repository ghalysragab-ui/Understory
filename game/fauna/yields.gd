extends RefCounted
## Stable collectible IDs for the inventory and the trophy shelf. The share
## is a fraction of the individual's quote. Completing a set earns a premium.
const H := preload("res://fauna/habitats.gd")
enum {
	MEAT, PELT, FUR, TOOTH, FEATHER, SCALES, SKIN, QUILL,
	CLAW, SHELL, HORN, PLUME, FIN, BRISTLE, CASQUE, PATTERN
}
const NAMES := [
	"Meat", "Pelt", "Fur", "Tooth", "Feather", "Scales", "Skin", "Quill",
	"Claw", "Shell", "Horn", "Plume", "Fin", "Bristle", "Casque", "Pattern"
]
# Free, field kit, shears and pliers, respectively.
const TOOLS := [0, 1, 2, 3, 0, 1, 1, 2, 3, 1, 3, 2, 2, 2, 3, 1]
const SHARE := [
	.43, .44, .40, .34, .38, .44, .41, .34,
	.35, .45, .37, .36, .33, .35, .38, .33
]


static func types(kind: int) -> Array[int]:
	match kind:
		H.LEOPARD, H.GOLDEN_CAT, H.CIVET, H.GENET, H.GIANT_GENET, H.LINSANG:
			return [MEAT, PELT, TOOTH, CLAW]
		H.MONGOOSE, H.CUSIMANSE, H.POTTO, H.CANE_RAT, H.RAT, H.CHEVROTAIN:
			return [MEAT, PELT, TOOTH]
		H.PANGOLIN, H.TREE_PANGOLIN:
			return [MEAT, SCALES, CLAW]
		H.PORCUPINE:
			return [MEAT, QUILL, TOOTH]
		H.ELEPHANT:
			return [MEAT, SKIN, BRISTLE]
		H.HOG, H.GIANT_HOG:
			return [MEAT, SKIN, BRISTLE, TOOTH]
		H.DUIKER, H.YELLOW_BACK, H.BUFFALO, H.SITATUNGA, H.BLUE_DUIKER, H.BLACK_FRONT, H.BAY, H.WHITE_BELLY:
			return [MEAT, SKIN, HORN]
		H.BONGO:
			return [MEAT, PELT, HORN, PATTERN]
		H.OKAPI, H.GUEREZA, H.COLOBUS, H.REDTAIL, H.LHOEST, H.SQUIRREL, H.ROPE, H.GRASS_MOUSE, H.TARGET:
			return [MEAT, FUR, PATTERN]
		H.GIANT_SQUIRREL, H.SUN_SQUIRREL, H.ANOMALURE:
			return [MEAT, FUR, CLAW]
		H.HORNBILL, H.BLACK_CASQUE, H.THIGH, H.TRUMPETER:
			return [MEAT, FEATHER, CASQUE]
		H.FISH_EAGLE, H.CROWNED, H.OWL, H.PALM_VULTURE:
			return [MEAT, FEATHER, CLAW]
		H.PLUMED, H.TURACO, H.PEAFOWL:
			return [MEAT, FEATHER, PLUME, PATTERN]
		H.TORTOISE, H.SOFTSHELL:
			return [MEAT, SHELL, CLAW]
		H.DWARF_CLAW, H.PETERS_CLAW, H.CONGO_CLAW:
			return [MEAT, SKIN, CLAW]
	if kind in H.BIRDS:
		return [MEAT, FEATHER, QUILL]
	if kind in H.FISH:
		return [MEAT, SCALES, FIN]
	if kind in H.SNAKES:
		return [MEAT, SCALES, TOOTH]
	if kind in H.FROGS:
		return [MEAT, SKIN, PATTERN]
	if kind in H.REPTILES:
		return [MEAT, SCALES, CLAW]
	if (
		kind in H.SMALL or kind in H.PRIMATES or kind in H.BATS
		or kind in [H.CHIMP, H.THICKET, H.DORMOUSE, H.BEADED, H.LITTLE, H.STELLA]
	):
		return [MEAT, FUR, TOOTH]
	return []
