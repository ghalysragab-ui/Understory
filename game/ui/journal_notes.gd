extends RefCounted
## Read the same group sizes, times, habitat tags and preferred foods used
## by the residents. Local occurrence is unconfirmed for six preview species.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
const F := Diet.F
const Party := preload("res://fauna/party.gd")
const PERIOD := ["Daylight", "Night", "Day & night", "Dawn & dusk"]


static func scientific(kind: int) -> String:
	var words: String = H.IDS[kind].replace("_", " ")
	return words.left(1).to_upper() + words.substr(1)


static func habitat(kind: int) -> String:
	if kind in H.BROAD_WATER:
		return "Wide river channels"
	if kind in H.AQUATIC:
		return "In the river" if kind in H.FISH else "Shallow water"
	if kind in H.BANK:
		return "Riverbanks and wet forest"
	if kind in H.EDGE:
		return "Forest edge and clearings"
	if kind in H.CANOPY or kind in H.CLIMBERS:
		return "Forest canopy"
	if kind in H.WADERS or kind in H.FROGS:
		return "Damp forest and stream edges"
	if kind in [H.BUFFALO, H.GIANT_HOG, H.GRASS_MOUSE]:
		return "Grassy clearings"
	return "Forest floor"


static func group(kind: int) -> String:
	if not Party.SOCIAL.has(kind):
		return "Solitary"
	var count: Vector3 = Party.SOCIAL[kind]
	if count.y == 2.:
		return "Travels in pairs"
	return "%s of %d–%d" % [Party.label(kind), int(count.x), int(count.y)]


static func diet(kind: int) -> String:
	if kind in Diet.PREY:
		var target: Dictionary = Diet.PREY[kind]
		var top: int = target.find_key(target.values().max())
		return H.NAMES[top]
	if kind in Diet.FOODS:
		var foods: Dictionary = Diet.FOODS[kind]
		var sorted := foods.keys()
		sorted.sort_custom(func(a, b): return foods[a] > foods[b])
		var names: PackedStringArray = []
		for food in sorted:
			# Evidence of an animal is not itself food.
			if food not in [F.TRACK, F.HOOF, F.CACHE]:
				names.append(F.NAMES[food])
			if names.size() == 2:
				break
		return ", ".join(names)
	# Branch-foraging species use tree-specific weights in canopy_food().
	match kind:
		H.OWL, H.FISH_EAGLE:
			return "fish"
		H.GUEREZA, H.COLOBUS, H.THICKET, H.ANOMALURE:
			return "young canopy leaves"
		H.OWEN, H.DORMOUSE, H.LINSANG:
			return "canopy insects"
		H.TREE_PANGOLIN:
			return "ants along bark"
		H.CROWNED:
			return "small arboreal prey"
		H.PALM_VULTURE:
			return "oil palm fruit"
		H.SQUIRREL, H.GIANT_SQUIRREL, H.ROPE, H.SUN_SQUIRREL, H.MANGABEY:
			return "tree seeds, ripe figs"
	return "ripe figs, palm fruit"


static func note(kind: int) -> String:
	if kind in H.SITE_CHECK:
		return "Preview only. Local occurrence is still unconfirmed."
	match kind:
		H.GORILLA:
			return "A silverback leads the family to shoots and fruit. Give them space."
		H.CHIMP:
			return "Troop members share alerts and regroup around the young."
		H.ELEPHANT, H.HOG, H.GIANT_HOG, H.BUFFALO:
			return "Adults move between a threat and the youngest herd members."
		H.TREE_PANGOLIN, H.OWEN, H.DORMOUSE, H.LINSANG:
			return "Wet bark brings out more insects for this agile climber."
		H.OWL, H.FISH_EAGLE:
			return "Low perches along the water offer the best fishing."
		H.PALM_VULTURE:
			return "Feeds among the fruiting crowns of oil palms."
		H.GUEREZA, H.COLOBUS, H.THICKET, H.ANOMALURE:
			return "Fresh leaf growth draws it to saplings and new crowns."
	if kind in H.FISH:
		return "Swims in a shoal and keeps close to its companions."
	if kind in H.CANOPY:
		return "Moves between branches to follow the changing food supply."
	if kind in H.CLIMBERS:
		return "Climbs from trunk to branch to find food and shelter."
	if kind in H.WADERS:
		return "Searches for food along the water’s edge."
	if kind in H.SNAKES:
		return "Follows ground contours and slips back into cover."
	if kind in H.FROGS:
		return "Moves in short bounds between patches of damp cover."
	if kind in H.BIRDS:
		return "Leaves the ground quickly when startled."
	if kind in Diet.PREY:
		return "When hungry, it stalks prey and may abandon a long chase."
	if kind in Party.FAMILY:
		return "Youngsters follow an adult as the group changes feeding sites."
	if kind in H.SMALL:
		return "A short dash carries it back into the shelter of the litter."
	return "Pauses to check its surroundings before returning to feed."
