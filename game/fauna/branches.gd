extends RefCounted
## A branch is a continuous strip of wood. Each search starts at the animal's
## current position. No tree belongs to a particular species or home site.
const H := preload("res://fauna/habitats.gd")
const Diet := preload("res://fauna/diet.gd")
const Boughs := preload("res://forest/boughs.gd")
var recent: Array[Boughs.Stem] = []
var support: Boughs.Stem
var limb := -1
var previous_flex := 0.
var flex := 0.


class Option:
	var tree: Boughs.Stem
	var branch: int
	var end: Vector3
	var score: float


func _score(animal, end: Vector3, tree: Boughs.Stem, flee: bool) -> float:
	var origin: Vector3 = animal.position
	var heading := origin.direction_to(end)
	var kind: int = animal.kind
	var above := end.y - tree.pose.origin.y
	var span := origin.distance_to(end)
	var score: float = animal._rng.randf_range(-1., 1.)
	var food := Diet.canopy_food(animal.forest, kind, end, tree.kind)
	if not support:
		# A companion needs room to spread its wings on its own perch.
		# A nearby point on the guide's limb can otherwise win every draw.
		for other in animal.group:
			if end.distance_to(other.position) < maxf(1.12, 3. * H.WIDTH[kind]):
				return -INF
		# The population roll locates a stand, never a specific tree.
		return score + food * 2. - 0.5 * span - 0.6 * absf(above - 4.)
	if animal.party and animal.leader:
		# A pair can forage in different crowns within call range. A
		# follower closing a large gap favours the guide's next tree.
		var gap: float = end.distance_to(animal.leader._target)
		if gap < 3. * H.WIDTH[kind]:
			return -INF
		score -= (0.31 if flee else 0.89) * maxf(0., gap - animal.party.spacing * 1.36)
	if tree in recent:
		score -= 14.
	if flee:
		var threat: Vector3 = animal._threat
		var gain := end.distance_to(threat) - origin.distance_to(threat)
		var toward := heading.dot(origin.direction_to(threat))
		if kind != H.SQUIRREL and (gain < 0.45 or toward > 0.52):
			return -INF
		score += minf(gain, 18. + 5. * animal._pressure) - 3.2 * toward
		if kind == H.SQUIRREL:
			score += 2.5 * gain
			if tree != support:
				score += 1.7
		else:
			score += 0.48 * clampf(above - 3., 0., 6.) - 0.33 * absf(end.y - origin.y)
		if animal._occluded(end + Vector3.UP * H.HEIGHT[kind], threat + Vector3.UP * 0.23):
			score += 2.4
	else:
		var reach := 7. if kind == H.TURACO else (9. if kind == H.OWL else 13.)
		score += (3. + animal._hunger * 4.) * food
		if kind != H.SQUIRREL:
			score -= 0.20 * absf(span - reach)
			score -= 0.22 * absf(above - (7. if kind == H.TURACO else 4.))
		score += animal._habitat_bias(end, 18.) + 0.46 * heading.dot(animal._last_heading)
		score -= animal._avoidance(end) * 9.
	return score


func choose(animal, flee: bool) -> bool:
	var squirrel: bool = animal.kind == H.SQUIRREL
	var origin: Vector3 = animal.position
	var radius := 6. if squirrel and support else (21. if not support else 26.)
	var options: Array[Option] = []
	for tree: Boughs.Stem in animal.forest.boughs.nearby(origin, radius):
		if not squirrel and (tree == support or (not recent.is_empty() and tree == recent[-1])):
			continue
		# Sample a new point every time, even if a tree is visited again.
		var n := tree.segments.size()
		for branch in range(maxi(0, n - 2), n) if squirrel else range(n):
			var end := tree.sample(branch, animal._rng.randf_range(0.18, 0.94))
			var span := origin.distance_to(end)
			if support:
				if squirrel:
					if span < 0.32 or span > 2.28 or absf(end.y - origin.y) > 1.08:
						continue
				elif span < 3.4 or span > 25. or absf(end.y - origin.y) > 0.7 * span:
					continue
			if maxf(absf(end.x), absf(end.z)) > 1000.:
				continue
			var score := _score(animal, end, tree, flee)
			if not is_finite(score):
				continue
			var pick := Option.new()
			pick.tree = tree
			pick.branch = branch
			pick.end = end
			pick.score = score
			options.append(pick)
	options.sort_custom(func(a, b): return a.score > b.score)
	for pick in options:
		if not support and animal.staged and animal.group.is_empty() and "player" in animal.forest:
			# The first staged bird must be visible from the current view.
			# Keep trying the remaining real limbs before rejecting a tree.
			var eye: Vector3 = animal.forest.player.camera.global_position
			if animal._occluded(eye, pick.end + Vector3.UP * H.HEIGHT[animal.kind] * 0.78):
				continue
		if animal._blocked(pick.end) or _reserved(animal, pick.end):
			continue
		# Feet can run directly along a single limb. A change of
		# bough needs a clear leap or a checked flight between trees.
		var jump: bool = support != null and (support != pick.tree or limb != pick.branch)
		if jump and not animal._clear_flight(pick.end):
			continue
		if support and not jump and not _walkable(animal, pick.end):
			continue
		if support and support != pick.tree:
			recent.append(support)
			if recent.size() > 5:
				recent.pop_front()
		previous_flex = flex
		support = pick.tree
		flex = smoothstep(3.8, 16., (support.pose.affine_inverse() * pick.end).y)
		limb = pick.branch
		animal._target = pick.end
		animal._last_heading = origin.direction_to(pick.end)
		if jump:
			animal._departure = origin
			animal._arc = 0.001
		return true
	# A bird on a screened perch can edge along the real limb and launch
	# from a different point next time. Never substitute an unchecked arc.
	if not support:
		return false
	var best := 0.12
	var shift := origin
	for t in [0.09, 0.52, 0.91]:
		var end := support.sample(limb, t)
		var distance := origin.distance_to(end)
		if distance <= best or maxf(absf(end.x), absf(end.z)) > 1000.:
			continue
		if flee and end.distance_to(animal._threat) < origin.distance_to(animal._threat) - 0.05:
			continue
		if _walkable(animal, end):
			shift = end
			best = distance
	if shift == origin:
		return false
	animal._target = shift
	animal._last_heading = origin.direction_to(shift)
	return true


func _reserved(animal, point: Vector3) -> bool:
	for other in animal.group:
		if other != animal and is_instance_valid(other) and other._arc > 0.:
			if other._target.distance_squared_to(point) < 0.86:
				return true
	return false


func _walkable(animal, end: Vector3) -> bool:
	if animal._blocked(end, animal.position) or _reserved(animal, end):
		return false
	var path := PackedVector3Array([animal.position, end])
	return animal.nav.clears_wood(animal, path, 0.)
