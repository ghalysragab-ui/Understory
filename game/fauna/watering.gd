extends RefCounted
## Candidate shorelines for a single decision. No permanent waterhole points.
## The animal still walks there a leg at a time through its usual navigation.
const H := preload("res://fauna/habitats.gd")
const Country := preload("res://forest/country.gd")
const Basin := preload("res://forest/basin.gd")
const DISTANCE := {
	H.ELEPHANT: 80.,
	H.BUFFALO: 76.,
	H.HOG: 64.,
	H.GIANT_HOG: 67.,
	H.BABOON: 55.,
	H.BONGO: 65.,
	H.LEOPARD: 58.,
	H.OKAPI: 60.
}
var lip := Vector3.INF
var feet := Vector3.INF
var _best := -INF
var _limit: float
var _setback: float


# Loose peaks, not appointments. Each visitor runs on the existing forest
# clock. A thirsty animal can visit outside its usual hours.
static func preference(a) -> float:
	var hour := fposmod(a.forest.clock.hour + sin(float(a.life.individual % 113)) * .93, 24.)
	match a.kind:
		H.ELEPHANT:
			if Vector2(a.position.x, a.position.z).distance_to(Basin.BAI) < 91.:
				return _peak(hour, 22., 6.)
			return _peak(hour, 16., 6.6)
		H.BUFFALO:
			return maxf(_peak(hour, 8., 4.1), _peak(hour, 16., 4.3))
		H.BABOON:
			return _peak(hour, 12., 6.4)
		H.BONGO:
			return maxf(_peak(hour, 6., 3.4), _peak(hour, 18., 3.6))
		H.HOG, H.GIANT_HOG:
			return _peak(hour, 21., 7.)
		H.LEOPARD, H.CIVET, H.GOLDEN_CAT:
			return _peak(hour, 0., 7.)
	return clampf(H.activity(a.kind, hour), 0., 1.)


static func _peak(hour: float, center: float, width: float) -> float:
	var offset := absf(hour - center)
	return 1. - smoothstep(width * .28, width, minf(offset, 24. - offset))


static func risk(a, point: Vector3) -> float:
	var river = a.forest.get("river_life")
	return river.risk_at(point) if river and river.has_method("risk_at") else 0.


func find(a) -> Vector3:
	var world = a.forest
	var here: Vector3 = a.position
	_limit = DISTANCE.get(a.kind, 45.)
	# High-shouldered browsers stand closer to the wet lip.
	_setback = maxf(.16, a._reach() * (.29 if a.kind in [H.OKAPI, H.YELLOW_BACK] else .55))
	var spacing: float = a.party.spacing if a.party else 1.86
	if world.has_method("half_width") and world.has_method("river_x"):
		var side := signf(here.x - world.river_x(here.z))
		if absf(here.x - world.river_x(here.z)) <= world.half_width(here.z) + _limit + 8.:
			for offset: float in [0., -1., 1., -2., 2., -4., 4.]:
				var z := here.z + spacing * offset
				var x: float = world.river_x(z) + side * world.half_width(z)
				_edge(a, Vector3(x, 0, z), Vector3.RIGHT * side)
	if world.has_method("marsh_distance"):
		var p := Vector2(here.x, here.z)
		for center: Vector2 in [Basin.MARSH, Basin.BAI, Basin.FEN]:
			if p.distance_squared_to(center) < (_limit + 17.) ** 2:
				_pool(a, p, center)
		for center: Vector2 in Country.POOLS:
			var extent := 52. if center == Country.LILY or center == Country.ISLANDS else 15.
			if p.distance_squared_to(center) < (_limit + extent) ** 2:
				_pool(a, p, center)
	return feet


func _pool(a, here: Vector2, center: Vector2):
	# Follow spokes through the actual triangulated surface. This also
	# works at elongated flood pools and shallow, muddy bais.
	var outward := center.direction_to(here)
	if outward.is_zero_approx():
		outward = Vector2.RIGHT
	var extent := 59. if center in [Country.LILY, Country.ISLANDS] else 17.
	var origin := Vector3(center.x, 0., center.y)
	if a._floor(origin).y >= 0.:
		return
	for angle: float in [0., -.24, .24, -.55, .55]:
		var dir := outward.rotated(angle)
		var land := Vector3(dir.x, 0., dir.y)
		var low := 0.
		var high := extent
		if a._floor(origin + land * high).y <= 0.:
			continue
		for j in 9:
			var mid := (low + high) * .5
			if a._floor(origin + land * mid).y > 0.:
				high = mid
			else:
				low = mid
		_edge(a, origin + land * low, land)


func _edge(a, shore: Vector3, outward: Vector3):
	var here: Vector3 = a.position
	var distance := here.distance_to(shore)
	if distance > _limit or -distance + 2. < _best:
		return
	var drink: Vector3 = a._floor(shore - outward * .14)
	var stand: Vector3 = a._floor(shore + outward * _setback)
	if drink.y > -.001 or drink.y < -.16 or stand.y < -.015:
		return
	if not a._acceptable(stand) or a._avoidance(stand) > .18 or a._blocked(stand):
		return
	var risk_here := risk(a, drink)
	if risk_here > .49:
		return
	var score := -distance - 16. * risk_here
	if a.party:
		score += 2. * a.party.fit(a, stand)
		for m in a.party.members:
			if m != a and m.mind.purpose == m.Mind.DRINK:
				score -= (
					5.
					* (1. - smoothstep(.31, .92, stand.distance_to(m.mind.goal) / a.party.spacing))
				)
	if score > _best:
		_best = score
		feet = stand
		lip = drink


# Contact landmarks in each articulated face's own coordinates. A collar
# and a skull make a two-link chain. Their lengths stay fixed while the
# target lies on the water plane, independent of the bank slope.
const MUZZLE := {
	H.BUFFALO: Vector3(0, -.401, -.326),
	H.BONGO: Vector3(0, -.284, -.4),
	H.OKAPI: Vector3(0, -.313, -.393),
	H.YELLOW_BACK: Vector3(0, -.182, -.23),
	H.DUIKER: Vector3(0, -.123, -.154),
	H.BAY: Vector3(0, -.115, -.171),
	H.BLACK_FRONT: Vector3(0, -.153, -.192),
	H.SITATUNGA: Vector3(0, -.174, -.282),
	H.CHEVROTAIN: Vector3(0, -.094, -.162),
	H.WHITE_BELLY: Vector3(0, -.153, -.192),
	H.BABOON: Vector3(0, -.077, -.161),
	H.HOG: Vector3(0, -.164, -.27),
	H.GIANT_HOG: Vector3(0, -.258, -.442),
	H.CIVET: Vector3(0, -.064, -.137),
	H.GOLDEN_CAT: Vector3(0, -.078, -.129),
	H.LEOPARD: Vector3(0, -.092, -.202)
}


static func pose(a):
	var face: Node3D = a.mind._head
	if not face or not MUZZLE.has(a.kind):
		return
	var dip: float = a.rig.drinking
	var neck := face.get_parent_node_3d()
	var body := neck.get_parent_node_3d()
	var offset: Vector3 = MUZZLE[a.kind]
	var toward: Vector3 = -a.global_basis.z
	toward.y = 0.
	var water: Vector3 = a.global_position + toward.normalized() * a._reach() * .96
	water.y = .004 * sin(a._age * 8.)
	var goal := body.to_local(water) - neck.position
	var upper := face.position.length()
	var lower := offset.length()
	var length := upper + lower
	if goal.length() > length:
		# When stretched out, prefer a slightly closer spot on the surface.
		var near := neck.global_position
		near.y = water.y
		var b := body.to_local(near) - neck.position
		var line := b.direction_to(goal)
		var parallel := b.dot(line)
		var remaining := length * length - b.length_squared() + parallel * parallel
		goal = b + line * (sqrt(maxf(0., remaining)) - parallel)
	var bend := acos(
		clampf(
			(goal.length_squared() - upper * upper - lower * lower) / (2. * upper * lower), -.55, 1.
		)
	)
	var aim := atan2(goal.y, -goal.z)
	var first := atan2(face.position.y, -face.position.z)
	var second := atan2(offset.y, -offset.z)
	var pitch := aim + atan2(lower * sin(bend), upper + lower * cos(bend))
	neck.rotation.x = lerp_angle(neck.rotation.x, pitch - first, dip)
	neck.rotation.y *= 1. - dip
	face.rotation.y *= 1. - dip
	face.rotation.x = lerp_angle(face.rotation.x, first - second - bend, dip)
