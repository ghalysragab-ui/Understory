extends RefCounted
## Reachable mouthfuls, tracked separately from places worth investigating.
## The diet and landscape proxies, including their limits, are in docs/diets.md.
const H := preload("res://fauna/habitats.gd")
const F := preload("res://fauna/forage.gd")
const Timber := preload("res://forest/trees.gd")
const Canopy := preload("res://forest/river_trees.gd")


# Ripening is patchy beneath a crown. Adjacent branches and the ground below
# share a crop, with slow turnover from the same calendar as the rest of the walk.
static func _crop(world, q: Vector2) -> float:
	var day := 0
	if "clock" in world and world.clock != null and "day" in world.clock:
		day = world.clock.day
	return (
		0.5
		+ 0.25 * sin(0.71 * q.x + 0.97 * q.y + day * 0.31)
		+ 0.25 * cos(1.18 * q.x - 0.81 * q.y - day * 0.47)
	)


static func _bank(world, q: Vector2) -> float:
	if not world.has_method("river_x") or not world.has_method("half_width"):
		return INF
	return absf(q.x - world.river_x(q.y)) - world.half_width(q.y)


static func _wetness(world, q: Vector2) -> float:
	if "weather" not in world or world.weather == null:
		return 0.
	if world.weather is Dictionary:
		return clampf(world.weather.get("rain", 0.), 0., 1.)
	return world.weather.wetness_at(q)


# Each value ranks one source within an animal's diet. An absent key means
# the animal cannot eat it. Tracks attract a search but never a feeding pose.
const FOODS := {
	H.SHREW: {F.ANTS: 1., F.TERMITE: .9},
	H.MOUSE: {F.POD: 1., F.GRASS: .67, F.ANTS: .55, F.PALM: .75, F.FIG: .68},
	H.RAT: {F.FIG: .84, F.MUSANGA: .91, F.PALM: .94, F.POD: 1., F.FUNGI: .77, F.ANTS: .62, F.ROOT: .6},
	H.GUINEAFOWL: {F.POD: 1., F.ANTS: .88, F.TERMITE: .71, F.GRASS: .52, F.FIG: .58},
	H.IBIS: {F.ANTS: .93, F.TERMITE: .69, F.AQUATIC: 1.},
	H.PORCUPINE: {F.ROOT: 1., F.FUNGI: .85, F.PALM: .77, F.POD: .61, F.MUSANGA: .52, F.FIG: .61},
	H.DUIKER: {F.FIG: 1., F.PALM: .86, F.MUSANGA: .91, F.BERRY: .84, F.SHOOT: .63, F.POD: .52},
	H.HOG: {F.ROOT: 1., F.PALM: .9, F.FUNGI: .79, F.ANTS: .87, F.FIG: .66, F.MUSANGA: .72, F.POD: .61},
	H.GRASS_MOUSE: {F.GRASS: 1., F.SHOOT: .47, F.POD: .66},
	H.WATER_RAT: {F.AQUATIC: 1.},
	H.PEAFOWL: {F.ANTS: .95, F.TERMITE: .71, F.MUSANGA: .92, F.FIG: 1., F.BERRY: .82, F.POD: .51},
	H.HERON: {F.FISH: 1.},
	H.YELLOW_BACK: {F.FIG: 1., F.MUSANGA: .89, F.PALM: .84, F.BROWSE: .76, F.SHOOT: .69, F.FUNGI: .58},
	H.BUFFALO: {F.GRASS: 1., F.SHOOT: .59},
	H.BONGO: {F.SHOOT: 1., F.BROWSE: .87, F.GRASS: .44, F.PALM: .56, F.FIG: .62},
	H.OKAPI: {F.BROWSE: 1., F.SHOOT: .45},
	H.BLUE_DUIKER: {F.FIG: 1., F.MUSANGA: .97, F.PALM: .88, F.BERRY: .79, F.SHOOT: .55, F.FUNGI: .62},
	H.CHEVROTAIN: {F.FIG: 1., F.PALM: .91, F.MUSANGA: .85, F.BERRY: .7, F.SHOOT: .44},
	H.SITATUNGA: {F.GRASS: 1., F.SHOOT: .89, F.BROWSE: .48},
	H.GIANT_HOG: {F.GRASS: 1., F.SHOOT: .86, F.BROWSE: .57, F.ROOT: .48},
	H.CIVET: {F.PALM: 1., F.FIG: .94, F.MUSANGA: .92, F.BERRY: .77, F.ANTS: .8, F.TRACK: .74},
	H.GENET: {F.TRACK: 1., F.ANTS: .69},
	H.MONGOOSE: {F.AQUATIC: 1., F.ANTS: .71, F.TRACK: .68},
	H.GOLDEN_CAT: {F.CACHE: 1., F.TRACK: .91, F.HOOF: .64},
	H.PANGOLIN: {F.TERMITE: 1., F.ANTS: .92},
	H.ELEPHANT: {F.BROWSE: .94, F.SHOOT: .63, F.GRASS: .67, F.FIG: 1., F.MUSANGA: .9, F.PALM: .78},
	H.PLUMED: {F.ANTS: .96, F.TERMITE: .97, F.POD: .86, F.GRASS: .49, F.FIG: .68, F.BERRY: .64},
	H.OLIVE_IBIS: {F.AQUATIC: 1., F.ANTS: .87, F.TERMITE: .59},
	H.CANE_RAT: {F.GRASS: 1., F.SHOOT: .59, F.ROOT: .68, F.POD: .52},
	H.CUSIMANSE: {F.ANTS: 1., F.TERMITE: .95, F.TRACK: .7, F.FIG: .58, F.BERRY: .59},
	H.BLACK_FRONT: {F.SHOOT: 1., F.BROWSE: .71, F.FIG: .79, F.PALM: .82, F.MUSANGA: .69},
	H.BAY: {F.SHOOT: .84, F.BROWSE: .69, F.FIG: 1., F.MUSANGA: .97, F.BERRY: .81, F.PALM: .88},
	H.LHOEST: {F.FIG: 1., F.MUSANGA: .93, F.BERRY: .84, F.POD: .83, F.SHOOT: .47, F.PALM: .79},
	H.GORILLA: {F.SHOOT: 1., F.BROWSE: .94, F.FIG: .86, F.MUSANGA: .76, F.ANTS: .28},
	H.CHIMP:
	{F.FIG: 1., F.PALM: .95, F.MUSANGA: .94, F.BERRY: .88, F.SHOOT: .66, F.BROWSE: .61, F.TERMITE: .5},
	H.LEOPARD: {F.CACHE: 1., F.HOOF: .96, F.TRACK: .57},
	H.WHITE_BELLY: {F.FIG: 1.0, F.BROWSE: 0.86, F.SHOOT: 0.72},
	H.GIANT_GENET: {F.TRACK: 1.0, F.ANTS: 0.86},
	H.OWL_FACE: {F.FIG: 1.0, F.SHOOT: 0.86, F.BERRY: 0.72, F.ANTS: 0.58},
	H.BABOON: {F.POD: 1.0, F.ROOT: 0.86, F.GRASS: 0.72, F.FIG: 0.58, F.ANTS: 0.45},
	H.CONGO_SHREW: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.DENT: {F.TERMITE: 1.0, F.ANTS: 0.86},
	H.HILDEGARDE: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.LATONA: {F.TERMITE: 1.0, F.ANTS: 0.86},
	H.HERO: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.CHESTNUT: {F.ANTS: 1.0, F.GRASS: 0.86, F.POD: 0.72},
	H.CONGO_MOUSE: {F.ANTS: 1.0, F.POD: 0.86, F.FIG: 0.72},
	H.DUDU: {F.ANTS: 1.0, F.GRASS: 0.86, F.POD: 0.72},
	H.BRUSH: {F.ANTS: 1.0, F.TERMITE: 0.86, F.FIG: 0.72},
	H.SWAMP: {F.AQUATIC: 1.0, F.GRASS: 0.86, F.ANTS: 0.72},
	H.PYGMY: {F.GRASS: 1.0, F.POD: 0.86},
	H.RUFOUS: {F.GRASS: 1.0, F.SHOOT: 0.86, F.POD: 0.72},
	H.MISONNE: {F.FIG: 1.0, F.MUSANGA: 0.86, F.POD: 0.72},
	H.VERSCHUREN: {F.ANTS: 1.0, F.FIG: 0.86, F.POD: 0.72},
	H.BLACK_RAT: {F.POD: 1.0, F.ROOT: 0.86, F.FIG: 0.72, F.PALM: 0.58, F.ANTS: 0.45},
	H.TARGET: {F.FIG: 1.0, F.POD: 0.86, F.BERRY: 0.72},
	H.SPOT_IBIS: {F.AQUATIC: 1.0, F.ANTS: 0.86, F.TERMITE: 0.72},
	H.GOLIATH: {F.FISH: 1.0},
	H.PURPLE: {F.FISH: 1.0, F.AQUATIC: 0.86},
	H.SADDLE: {F.FISH: 1.0, F.AQUATIC: 0.86},
	H.WOOLLY: {F.AQUATIC: 1.0, F.ANTS: 0.86},
	H.DARTER: {F.FISH: 1.0},
	H.VIPER: {F.TRACK: 1.0},
	H.WATER_SNAKE: {F.AQUATIC: 1.0, F.FISH: 0.86},
	H.GREEN_SNAKE: {F.TRACK: 1.0},
	H.BOULENGER: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.SKINK: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.MONITOR: {F.FISH: 1.0, F.AQUATIC: 0.86, F.TRACK: 0.72},
	H.PYTHON: {F.TRACK: 1.0},
	H.MAMBA: {F.TRACK: 1.0},
	H.TORTOISE: {F.FUNGI: 1.0, F.FIG: 0.86, F.SHOOT: 0.72, F.ANTS: 0.58},
	H.COBRA: {F.TRACK: 1.0, F.AQUATIC: 0.86},
	H.SOFTSHELL: {F.FISH: 1.0},
	H.DWARF_CLAW: {F.AQUATIC: 1.0},
	H.PETERS_CLAW: {F.AQUATIC: 1.0},
	H.CONGO_CLAW: {F.AQUATIC: 1.0},
	H.PUDDLE: {F.ANTS: 1.0, F.AQUATIC: 0.86},
	H.BANANA: {F.ANTS: 1.0},
	H.FOUR_LINE: {F.ANTS: 1.0},
	H.SMOOTH: {F.ANTS: 1.0},
	H.LANG: {F.ANTS: 1.0},
	H.FLAT_HEAD: {F.ANTS: 1.0},
	H.ROSS: {F.ANTS: 1.0},
	H.CHRISTY: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.MILLSON: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.SQUEAKER: {F.ANTS: 1.0, F.TERMITE: 0.86},
	H.EPULU: {F.AQUATIC: 1.0},
	H.TAIL_STRIPE: {F.AQUATIC: 1.0},
	H.MAWAMBI: {F.AQUATIC: 1.0},
	H.LONG_DORSAL: {F.AQUATIC: 1.0}
}


static func _index(world) -> F:
	if "wildlife" in world and world.wildlife and "foraging" in world.wildlife:
		return world.wildlife.foraging
	return null


static func _wet_edge(kind: int) -> bool:
	return kind in [H.CANE_RAT, H.BLACK_FRONT, H.SITATUNGA, H.CHEVROTAIN, H.OLIVE_IBIS, H.IBIS, H.MONGOOSE]


static func _worth(world, kind: int, patch: F.Patch, base: float) -> float:
	if patch.food in [F.FIG, F.PALM, F.MUSANGA, F.BERRY]:
		base *= .74 + .26 * _crop(world, Vector2(patch.at.x, patch.at.z))
	if _wet_edge(kind):
		var moisture := maxf(
			_wetness(world, Vector2(patch.at.x, patch.at.z)), 1. - smoothstep(.1, .92, patch.at.y)
		)
		base *= .68 + .32 * moisture
	return base


static func _water(world, kind: int, p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var delta := absf(_bank(world, q))
	var width := 1. - smoothstep(.35, 1.75, delta)
	if width == 0.:
		return 0.
	# Water rats probe from a nearly dry lip. The heron's bill can
	# reach into the shallow pool. Ibises and mongoose work the mud.
	if kind == H.WATER_RAT:
		return width * (1. - smoothstep(.003, .075, absf(p.y - .006)))
	if kind != H.HERON:
		return width * (1. - smoothstep(.04, .42, absf(p.y - .06)))
	var depth := 1. - smoothstep(.01, .14, absf(p.y + .032))
	var bend: float = world.river_x(p.z + 3.) + world.river_x(p.z - 3.) - 2. * world.river_x(p.z)
	var inside := smoothstep(-.5, .5, signf(p.x - world.river_x(p.z)) * bend)
	return width * depth * (.68 + .19 * inside + .13 * smoothstep(4.5, 6., world.half_width(p.z)))


# x is the score at the muzzle. A negative y denotes a search clue only.
static func _sample(world, kind: int, p: Vector3) -> Vector2:
	var result := Vector2(0., -1.)
	if not FOODS.has(kind):
		return result
	if kind in H.AQUATIC:
		return result # Swimmers sample at their depth, never at the bottom.
	if p.y < 0. and not (kind >= H.WHITE_BELLY and kind in H.BANK and p.y >= -.19):
		match kind:
			H.HERON, H.WATER_RAT:
				pass
			H.SITATUNGA, H.BUFFALO:
				if p.y < -.16:
					return result
			H.OLIVE_IBIS, H.IBIS, H.MONGOOSE:
				if p.y < -.04:
					return result
			_:
				return result
	var store := _index(world)
	var diet: Dictionary = FOODS[kind]
	if diet.has(F.FISH) or diet.has(F.AQUATIC):
		if not store or store.available(F.water_key(p)):
			var value := _water(world, kind, p)
			if value > 0.:
				result = Vector2(value, F.FISH if diet.has(F.FISH) else F.AQUATIC)
		if kind in [H.WATER_RAT, H.HERON]:
			return result
	if store:
		for patch in store.nearby(p, 1.45):
			if not diet.has(patch.food):
				continue
			var d := patch.at.distance_squared_to(p) / patch.reach2
			if d >= 1. or not store.available(patch.at):
				continue
			var weight := _worth(world, kind, patch, diet[patch.food]) * (1. - smoothstep(.14, 1., d))
			if patch.food in [F.TRACK, F.HOOF]:
				if result.x < .2 * weight:
					result = Vector2(.2 * weight, -1.)
			elif result.x < weight:
				result = Vector2(weight, patch.food)
	if (
		result.x < .2
		and (
			kind
			in [
				H.SHREW,
				H.RAT,
				H.GUINEAFOWL,
				H.PLUMED,
				H.PEAFOWL,
				H.IBIS,
				H.OLIVE_IBIS,
				H.HOG,
				H.MOUSE,
				H.CUSIMANSE
			]
		)
	):
		# Wet litter is worth investigating but cannot trigger a bite.
		var q := Vector2(p.x, p.z)
		var litter: float = world.litter.density_at(q) if "litter" in world and world.litter else 0.
		result.x = maxf(result.x, .11 * litter + .08 * _wetness(world, q))
	return result


static func food_at(world, kind: int, p: Vector3) -> float:
	return _sample(world, kind, p).x


static func food_name(world, kind: int, p: Vector3) -> String:
	var result := _sample(world, kind, p)
	return F.NAMES[int(result.y)] if result.y >= 0. and result.x > .28 else ""


static func canopy_food(world, kind: int, position: Vector3, tree_kind: int) -> float:
	var q := Vector2(position.x, position.z)
	if kind in [H.OWL, H.FISH_EAGLE]:
		var distance := maxf(0., _bank(world, q))
		var low := 1. - smoothstep(3.35, 7.5, position.y)
		return (1. - smoothstep(.35, 5.2, distance)) * (.43 + .57 * low)
	var crop := _crop(world, q)
	if kind in [H.GUEREZA, H.COLOBUS, H.THICKET, H.ANOMALURE]:
		return (.82 if tree_kind in [Timber.SAPLING, Canopy.FLUSH] else .45) + .16 * crop
	if kind in [H.OWEN, H.TREE_PANGOLIN, H.DORMOUSE, H.LINSANG]:
		# The same patch of bark yields more arthropods in wet weather.
		return .22 + .56 * crop + .2 * _wetness(world, q)
	if kind == H.CROWNED:
		# A potential meal in the crown. This is a diet proxy like owl fishing.
		return .74 * smoothstep(.28, .95, crop) * smoothstep(2., 6., position.y)
	if kind == H.PALM_VULTURE:
		return .76 + .23 * crop if tree_kind == Canopy.OIL else 0.
	if kind in [H.SQUIRREL, H.GIANT_SQUIRREL, H.ROPE, H.SUN_SQUIRREL, H.MANGABEY]:
		if tree_kind in [Timber.MBAU, Timber.JULBERNARDIA, Timber.CYNOMETRA]:
			return .64 + .36 * crop
	if kind in [H.TURACO, H.BLUE_MONKEY] and tree_kind in [Timber.SAPLING, Canopy.FLUSH]:
		return .47 + .18 * crop
	if kind not in H.CLIMBERS and kind not in H.CANOPY:
		return 0.
	var ripe := .56 + .44 * crop
	match tree_kind:
		Canopy.FIG:
			return ripe
		Canopy.OIL:
			return ripe * (1. if kind in [H.BLACK_CASQUE, H.SQUIRREL] else .8)
		Timber.MUSANGA:
			return ripe * (.84 if kind == H.BLACK_CASQUE else .97)
	return 0.


static func canopy_name(world, kind: int, p: Vector3, tree_kind: int) -> String:
	if canopy_food(world, kind, p, tree_kind) <= .28:
		return ""
	if kind in [H.OWL, H.FISH_EAGLE]:
		return "fish"
	if kind in [H.GUEREZA, H.COLOBUS, H.THICKET, H.ANOMALURE]:
		return "young leaves" if tree_kind in [Timber.SAPLING, Canopy.FLUSH] else "canopy leaves"
	if kind in [H.OWEN, H.TREE_PANGOLIN, H.DORMOUSE, H.LINSANG]:
		return "ants along bark" if kind == H.TREE_PANGOLIN else "canopy insects"
	if kind == H.CROWNED:
		return "small arboreal prey"
	match tree_kind:
		Canopy.FIG:
			return "ripe fig"
		Canopy.OIL:
			return "oil palm fruit"
		Timber.MUSANGA:
			return "Musanga fruit"
		Timber.SAPLING, Canopy.FLUSH:
			return "young leaves"
	return "tree seeds"


# Keep only a small, sorted set of alternatives. A single clump of
# grass should not fill the list with nearly identical approach paths.
static func _offer(list: Array[Vector4], p: Vector3, value: float):
	if value <= 0. or (list.size() == 8 and value <= list.back().w):
		return
	var rank := 0
	for i in list.size():
		var v := list[i]
		if p.distance_squared_to(Vector3(v.x, v.y, v.z)) < .25:
			if value <= v.w:
				return
			list.remove_at(i)
			break
		if v.w > value:
			rank += 1
	list.insert(rank, Vector4(p.x, p.y, p.z, value))
	if list.size() > 8:
		list.pop_back()


static func targets(world, kind: int, position: Vector3, radius: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	var ranked: Array[Vector4] = []
	if radius <= 0.:
		return result
	if kind in H.CANOPY or kind in H.CLIMBERS:
		if "boughs" in world and world.boughs:
			for tree in world.boughs.nearby(position, radius + 5.):
				for i in tree.segments.size():
					var p: Vector3 = tree.sample(i, .66)
					var d := p.distance_to(position) / radius
					if d <= 1.:
						_offer(ranked, p, canopy_food(world, kind, p, tree.kind) * (1. - .45 * d))
	elif FOODS.has(kind):
		var store := _index(world)
		var diet: Dictionary = FOODS[kind]
		if store:
			for patch in store.nearby(position, radius):
				if not diet.has(patch.food) or not store.available(patch.at):
					continue
				if patch.at.y < -.02 and kind not in [H.SITATUNGA, H.BUFFALO]:
					continue
				var d := position.distance_to(patch.at) / radius
				var strength: float = diet[patch.food] * (1. - .65 * d)
				if ranked.size() == 8 and strength <= ranked.back().w:
					continue
				_offer(ranked, patch.at, _worth(world, kind, patch, strength))
		if diet.has(F.FISH) or diet.has(F.AQUATIC):
			_bank_targets(world, kind, position, radius, store, ranked)
	for entry in ranked:
		result.append(Vector3(entry.x, entry.y, entry.z))
	return result


static func _bank_targets(world, kind: int, p: Vector3, radius: float, store: F, ranked: Array[Vector4]):
	if not world.has_method("river_x") or not world.has_method("half_width"):
		return
	if absf(_bank(world, Vector2(p.x, p.z))) > 1.6 * radius + 1.:
		return
	var level: float = -.032 if kind == H.HERON else (.006 if kind == H.WATER_RAT else .079)
	for i in 9:
		var z := p.z + radius * .225 * (i - 4)
		var middle: float = world.river_x(z)
		var side := signf(p.x - middle)
		var x: float = middle + side * world.half_width(z)
		if absf(x - p.x) > radius + .6:
			continue
		var a := -.52
		var b := .64
		var at := Vector3.ZERO
		for j in 7:
			var shift := (a + b) * .5
			at = F.ground(world, Vector3(x + side * shift, level, z))
			if at.y < level:
				a = shift
			else:
				b = shift
		if store and not store.available(F.water_key(at)):
			continue
		var d := at.distance_to(p) / radius
		var value := _water(world, kind, at)
		if d <= 1. and value > .37:
			_offer(ranked, at, value * (1. - .44 * d))


# Relative interest at the same distance. Restrict oversized prey to
# immature individuals, and leave canopy and fish feeding to their own systems.
const PREY := {
	H.GIANT_GENET: {H.MOUSE: .96, H.GRASS_MOUSE: 1., H.RAT: .82, H.SKINK: .68},
	H.VIPER: {H.MOUSE: 1., H.GRASS_MOUSE: 1., H.RAT: .75, H.SHREW: .54},
	H.MAMBA: {H.MOUSE: 1., H.GRASS_MOUSE: .84, H.SKINK: .86},
	H.GREEN_SNAKE: {H.SKINK: 1., H.BOULENGER: .68, H.SQUEAKER: .74},
	H.COBRA: {H.MOUSE: 1., H.SWAMP: .85, H.WATER_RAT: .87, H.SKINK: .72},
	H.WATER_SNAKE: {H.PUDDLE: 1., H.LANG: .8, H.ROSS: .72},
	H.PYTHON: {H.RAT: .78, H.CANE_RAT: 1., H.GUINEAFOWL: .85, H.BLUE_DUIKER: .58},
	H.MONITOR: {H.WATER_RAT: .87, H.SKINK: .76, H.PUDDLE: 1., H.MOUSE: .54},
	H.LEOPARD:
	{
		H.WHITE_BELLY: .97,
		H.DUIKER: 1.,
		H.BAY: 1.,
		H.BLACK_FRONT: .96,
		H.CHEVROTAIN: .88,
		H.BLUE_DUIKER: .76,
		H.LHOEST: .58,
		H.CANE_RAT: .48,
		H.PEAFOWL: .26,
		H.GUINEAFOWL: .23,
		H.PLUMED: .23
	},
	H.GOLDEN_CAT:
	{
		H.RAT: 1.,
		H.CANE_RAT: .96,
		H.BLUE_DUIKER: .76,
		H.GUINEAFOWL: .68,
		H.PLUMED: .68,
		H.PEAFOWL: .58,
		H.MOUSE: .32,
		H.GRASS_MOUSE: .32,
		H.WATER_RAT: .28
	},
	H.GENET: {H.MOUSE: 1., H.GRASS_MOUSE: .93, H.WATER_RAT: .65, H.SHREW: .48},
	H.CIVET: {H.RAT: .84, H.MOUSE: .77, H.GRASS_MOUSE: .77, H.WATER_RAT: .52, H.SHREW: .42},
	H.MONGOOSE: {H.WATER_RAT: .92, H.MOUSE: .5, H.GRASS_MOUSE: .5, H.SHREW: .3}
}
const YOUNG_PREY := {
	H.LEOPARD: {H.YELLOW_BACK: .7, H.HOG: .66, H.SITATUNGA: .62},
	H.GOLDEN_CAT: {H.DUIKER: .53, H.BLACK_FRONT: .54, H.BAY: .5},
	H.GENET: {H.RAT: .58},
	H.CHIMP: {H.LHOEST: .62, H.BLUE_DUIKER: .48}
}


static func preference(kind: int, candidate: int, young := false) -> float:
	if candidate in H.FISH and kind in [H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER]:
		return .82 if candidate == H.TAIL_STRIPE else .91
	if young and kind in YOUNG_PREY and candidate in YOUNG_PREY[kind]:
		return YOUNG_PREY[kind][candidate]
	if kind in PREY:
		if candidate in PREY[kind]:
			return PREY[kind][candidate]
		if candidate >= H.WHITE_BELLY and candidate in H.SMALL:
			if candidate in H.FROGS:
				return .74 if kind in [H.COBRA, H.MONITOR, H.MONGOOSE, H.GREEN_SNAKE] else 0.
			if kind in [H.VIPER, H.GIANT_GENET, H.GENET, H.MAMBA, H.COBRA, H.GOLDEN_CAT, H.CIVET]:
				return .72
	return 0.


static func prey(kind: int, candidate: int, young := false) -> bool:
	return preference(kind, candidate, young) > 0.


static func small_young(a) -> bool:
	# A nearly grown calf presents much the same challenge as an adult.
	return a.young and a.maturity < .5
