extends RefCounted
## Local food opportunity for a candidate location. No RNG or population state.
## The diet and landscape proxies, including their limits, are in docs/diets.md.
const H := preload("res://fauna/habitats.gd")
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


# p lies on the ground, including the bed in the river. A dry sand lip is
# good for a water rat reaching in, but a heron can hunt deeper in the pool.
static func food_at(world, kind: int, p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	if kind == H.HERON or kind == H.WATER_RAT:
		var water := 1. - smoothstep(0.35, 1.75, absf(_bank(world, q)))
		if water <= 0.:
			return 0.
		var depth := 1. - smoothstep(0.01, 0.14, absf(p.y + 0.032))
		if kind == H.WATER_RAT:
			depth = 1. - smoothstep(0.003, 0.075, absf(p.y - 0.006))
		# Use broad reaches and the inside of a bend as slack-water proxies.
		var center: float = world.river_x(p.z)
		var bend: float = world.river_x(p.z + 3.) + world.river_x(p.z - 3.) - 2. * center
		var inside := smoothstep(-0.5, 0.5, signf(p.x - center) * bend)
		var quiet := 0.6 * inside + 0.4 * smoothstep(4.5, 6., world.half_width(p.z))
		return water * depth * (0.68 + 0.32 * quiet)
	if p.y < 0.:
		match kind:
			H.BUFFALO, H.SITATUNGA:
				if p.y < -0.16:
					return 0.
			H.IBIS, H.MONGOOSE:
				if p.y < -0.04:
					return 0.
			_:
				return 0.

	var growth := Vector4.ZERO
	if "flora" in world and world.flora != null:
		growth = world.flora.forage_at(p)
	var low := growth.x
	var browse := growth.y
	var grass := growth.z
	var roots := growth.w
	# A wet patch alone cannot substitute for plants for the large browsers.
	if kind == H.OKAPI:
		return 0.90 * browse + 0.10 * low
	if kind == H.BONGO:
		return 0.77 * maxf(low, 0.85 * browse) + 0.15 * minf(low, browse) + 0.08 * grass

	var damp := maxf(_wetness(world, q), 1. - smoothstep(0.06, 0.76, p.y))
	if kind == H.GIANT_HOG:
		return 0.52 * grass + 0.27 * low + 0.21 * browse
	if kind == H.SITATUNGA:
		var sedge := maxf(grass, low)
		return (0.79 * sedge + 0.21 * browse) * (0.57 + 0.43 * damp)
	if kind == H.IBIS or kind == H.GRASS_MOUSE or kind == H.BUFFALO:
		var gap: bool = world.has_method("gap") and world.gap(p.x, p.z)
		if not gap and world.has_method("pioneer_gap"):
			gap = world.pioneer_gap(p.x, p.z)
		var exposed := maxf(float(gap), smoothstep(5., 11., p.y))
		var edge := 1. - smoothstep(0.1, 2.1, absf(_bank(world, q)))
		var open := maxf(exposed, maxf(edge, grass)) * (1. - 0.71 * browse)
		match kind:
			H.BUFFALO:
				return 0.55 * grass + 0.26 * low + 0.19 * open * damp
			H.GRASS_MOUSE:
				return 0.48 * grass + 0.17 * open + 0.35 * low
			H.IBIS:
				return (0.16 + 0.64 * damp + 0.20 * low) * (0.45 + 0.55 * open)

	var litter := 0.
	if "litter" in world and world.litter != null:
		litter = world.litter.density_at(q)
	var grove: bool = world.has_method("grove") and world.grove(p.x, p.z)
	var shade := maxf(float(grove), maxf(browse, 0.66 * low))
	var humus := 0.61 * litter + 0.22 * shade + 0.17 * roots
	var invertebrates := 0.71 * maxf(humus, 0.52 * low) + 0.29 * damp
	match kind:
		H.SHREW:
			return invertebrates
		H.PANGOLIN:
			# Roots and decaying litter stand in for insect colonies.
			return 0.46 * roots + 0.38 * humus + 0.16 * invertebrates
		H.MONGOOSE:
			var shore := 1. - smoothstep(0.12, 1.55, absf(_bank(world, q)))
			return 0.55 * shore * damp + 0.45 * invertebrates
	# Use the same planted stems as the perching system. A gap alone is
	# insufficient evidence of a fruiting crown, especially on open rock.
	var pods := float(grove)
	var pioneer := 0.
	var figs := 0.
	var palm := 0.
	if "boughs" in world and world.boughs != null:
		for tree in world.boughs.nearby(p, 4.5):
			var d2 := p.distance_squared_to(tree.pose.origin)
			var fall := 1. - smoothstep(2.25, 20.25, d2)
			match tree.kind:
				Timber.MUSANGA:
					pioneer = maxf(pioneer, fall)
				Canopy.FIG:
					figs = maxf(figs, fall)
				Canopy.OIL:
					# The palm drops smaller, tighter bunches of fruit and nuts.
					palm = maxf(palm, 1. - smoothstep(0.81, 7.84, d2))
				Timber.MBAU, Timber.JULBERNARDIA, Timber.CYNOMETRA:
					pods = maxf(pods, fall)
	var crop := _crop(world, q)
	var seeds := 0.41 * litter + 0.24 * pods + 0.35 * maxf(grass, low)
	seeds = maxf(seeds, palm * (0.33 + 0.36 * crop))
	var fruit := (0.40 + 0.60 * crop) * (0.43 * litter + 0.57 * maxf(0.78 * shade, pioneer))
	fruit = maxf(fruit, maxf(figs, palm * 0.86) * (0.56 + 0.44 * crop))
	# Hunting opportunities use shelter and food that attract small prey.
	# The scores do not depend on which other residents have streamed in.
	var prey := 0.49 * seeds + 0.28 * fruit + 0.23 * invertebrates
	match kind:
		H.BLUE_DUIKER:
			return 0.70 * fruit + 0.22 * low + 0.08 * invertebrates
		H.CHEVROTAIN:
			return fruit * (0.75 + 0.25 * damp)
		H.CIVET:
			return 0.35 * fruit + 0.24 * invertebrates + 0.26 * prey + 0.15 * low
		H.GENET:
			return 0.51 * prey + 0.32 * shade + 0.17 * invertebrates
		H.GOLDEN_CAT:
			return 0.68 * prey + 0.32 * maxf(shade, grass)
		H.ELEPHANT:
			return 0.44 * browse + 0.22 * low + 0.18 * grass + 0.16 * fruit
		H.MOUSE:
			return prey
		H.RAT:
			return 0.36 * invertebrates + 0.33 * fruit + 0.18 * seeds + 0.13 * roots
		H.GUINEAFOWL:
			return 0.39 * litter + 0.32 * seeds + 0.29 * invertebrates
		H.PEAFOWL:
			return 0.48 * invertebrates + 0.24 * shade + 0.28 * fruit
		H.PORCUPINE:
			return 0.47 * roots + 0.31 * low + 0.22 * fruit
		H.HOG:
			return 0.24 * roots + 0.25 * fruit + 0.24 * damp + 0.27 * humus
		H.DUIKER:
			return 0.52 * fruit + 0.36 * low + 0.12 * seeds
		H.YELLOW_BACK:
			return 0.39 * fruit + 0.30 * low + 0.23 * browse + 0.08 * shade
	return 0.


static func canopy_food(world, kind: int, position: Vector3, tree_kind: int) -> float:
	var q := Vector2(position.x, position.z)
	if kind == H.OWL:
		# Low fishing lookouts, including overhanging branches. No fruit bonus.
		var distance := maxf(0., _bank(world, q))
		var low := 1. - smoothstep(3.35, 7.5, position.y)
		return (1. - smoothstep(0.35, 5.2, distance)) * (0.43 + 0.57 * low)
	var crop := _crop(world, q)
	var fruit := 0.48
	var seeds := 0.53
	match tree_kind:
		Timber.MUSANGA:
			fruit = 1.
			seeds = 0.29
		Canopy.FIG:
			fruit = 1.
			seeds = 0.43
		Canopy.OIL:
			fruit = 0.88
			seeds = 0.93
		Timber.MBAU, Timber.JULBERNARDIA, Timber.CYNOMETRA:
			fruit = 0.39
			seeds = 1. if tree_kind == Timber.MBAU else 0.88
		Timber.SAPLING:
			fruit = 0.26
			seeds = 0.21
	var ripe := fruit * (0.43 + 0.57 * crop)
	match kind:
		H.HORNBILL:
			return 0.87 * ripe + 0.13 * crop
		H.TURACO:
			return 0.72 * ripe + 0.28 * (1. if tree_kind == Timber.SAPLING else crop)
		H.SQUIRREL:
			return 0.43 * ripe + 0.57 * seeds * (0.55 + 0.45 * crop)
	return 0.
