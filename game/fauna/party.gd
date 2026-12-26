extends RefCounted
## A local travelling party. Members still choose their own footing and food.
## One route record per party, no dedicated nodes or global follower updates.
const Council := preload("res://fauna/council.gd")
var council: Council
const H := preload("res://fauna/habitats.gd")
# Minimum, maximum and preferred separation in metres. Social species
# always arrive with companions. Solitary adults never roll a party.
const SOCIAL := {
	H.BONGO: Vector3(3, 5, 2.3),
	H.BUFFALO: Vector3(3, 5, 2.55),
	H.ELEPHANT: Vector3(3, 4, 4.15),
	H.HOG: Vector3(3, 5, 1.55),
	H.GIANT_HOG: Vector3(3, 4, 2.15),
	H.BLUE_DUIKER: Vector3(2, 2, 1.35),
	H.GUINEAFOWL: Vector3(3, 6, 0.92),
	H.PLUMED: Vector3(3, 6, 0.9),
	H.PEAFOWL: Vector3(2, 3, 1.3),
	H.IBIS: Vector3(2, 3, 1.7),
	H.OLIVE_IBIS: Vector3(2, 2, 1.5),
	H.HORNBILL: Vector3(2, 2, 5.),
	H.BLACK_CASQUE: Vector3(2, 2, 5.),
	H.TURACO: Vector3(2, 3, 4.3),
	H.LHOEST: Vector3(3, 5, 1.65),
	H.CHIMP: Vector3(3, 5, 2.30),
	H.GORILLA: Vector3(3, 5, 2.65),
	H.CUSIMANSE: Vector3(3, 5, 0.91),
	H.CANE_RAT: Vector3(2, 3, 1.05),
	H.GUEREZA: Vector3(3, 6, 3.9),
	H.COLOBUS: Vector3(3, 6, 3.9),
	H.REDTAIL: Vector3(3, 6, 3.9),
	H.BLUE_MONKEY: Vector3(3, 6, 3.9),
	H.BRAZZA: Vector3(3, 6, 3.9),
	H.OWL_FACE: Vector3(3, 6, 2.1),
	H.BABOON: Vector3(3, 6, 2.1),
	H.MANGABEY: Vector3(3, 6, 3.9),
	H.HAMMER_BAT: Vector3(2, 4, 3.3),
	H.STRAW_BAT: Vector3(2, 4, 3.3),
	H.FRUIT_BAT: Vector3(2, 4, 3.3),
	H.EPAULETTE: Vector3(2, 4, 3.3),
	H.THIGH: Vector3(2, 2, 4.6),
	H.TRUMPETER: Vector3(2, 2, 4.6),
	H.SPOT_IBIS: Vector3(2, 2, 2.7),
	H.SADDLE: Vector3(2, 2, 2.7),
	H.WOOLLY: Vector3(2, 2, 2.7),
	H.EPULU: Vector3(4, 7, 0.58),
	H.TAIL_STRIPE: Vector3(4, 7, 0.58),
	H.MAWAMBI: Vector3(4, 7, 0.58),
	H.LONG_DORSAL: Vector3(4, 7, 0.58)
}
const FAMILY := [
	H.ELEPHANT,
	H.BONGO,
	H.BUFFALO,
	H.HOG,
	H.GIANT_HOG,
	H.CHIMP,
	H.GORILLA,
	H.LHOEST,
	H.CUSIMANSE,
	H.GUINEAFOWL,
	H.PLUMED,
	H.PEAFOWL,
	H.CANE_RAT,
	H.GUEREZA, H.COLOBUS, H.REDTAIL, H.BLUE_MONKEY,
	H.BRAZZA, H.OWL_FACE, H.BABOON, H.MANGABEY
]
var spacing: float
var trail := PackedVector3Array()
var members: Array
var heading := Vector3.FORWARD
var _next_check := -1.
var _lost_at := Vector3.INF
var _last_sighting := -100.
var _escort: Node3D
var _escort_goal := Vector3.INF
var _look_again := -1.


static func count(kind: int, rng: RandomNumberGenerator, _requested := false) -> int:
	if not SOCIAL.has(kind):
		return 1
	var spec: Vector3 = SOCIAL[kind]
	return rng.randi_range(int(spec.x), int(spec.y))


static func label(kind: int) -> String:
	if not SOCIAL.has(kind):
		return ""
	if SOCIAL[kind].y <= 2:
		return "Pair"
	if kind in H.BIRDS:
		return "Flock"
	if kind in H.FISH:
		return "Shoal"
	if kind in H.BATS:
		return "Colony"
	if kind in H.PRIMATES or kind in [H.CHIMP, H.LHOEST, H.GORILLA]:
		return "Troop"
	if kind in [H.CUSIMANSE, H.CANE_RAT]:
		return "Group"
	return "Herd"


func start(animals: Array, knowledge: Council = null):
	members = animals
	var guide = members[0]
	spacing = SOCIAL[guide.kind].z if SOCIAL.has(guide.kind) else maxf(.62, 4. * H.WIDTH[guide.kind])
	if guide.kind == H.CHIMP:
		council = knowledge if knowledge else Council.new()
	if SOCIAL.has(guide.kind) and members.size() >= 2 and guide.life and members[1].life and not guide.life.assigned:
		# Families have an adult female to accompany the young.
		# Elephant family groups keep daughters and mothers together.
		if guide.kind == H.GORILLA:
			guide.life.female = false
			guide.female = false
			for companion in members:
				if companion != guide and not companion.young:
					companion.female = true
					companion.life.female = true
		elif members[-1].young or guide.kind == H.ELEPHANT:
			guide.life.female = true
			guide.female = true
		if not members[1].young:
			members[1].female = true if guide.kind == H.ELEPHANT else not guide.female
			members[1].life.female = members[1].female
	heading = -guide.basis.z
	trail.append(guide.position)
	for i in members.size():
		var a = members[i]
		if a.life:
			a.life.assigned = true
		if a.kind == H.GORILLA and a.rig:
			a.rig.silverback(not a.female)
		a.party = self
		a.group = members
		a.rank_in_party = i
		if council:
			a.feeding_started.connect(council.feeding.bind(a))
		a.leader = guide if i > 0 else null
		# Stagger departures. A family still looks up and moves together.
		if i > 0 and a.state == a.REST and guide.state == guide.REST:
			a._wait = guide._wait + i * 0.22 + a._rng.randf_range(0.04, 0.73)


# Add newborns without replacing the adults' leader, route or social memory.
func join_child(a) -> void:
	a.party = self
	a.group = members
	a.rank_in_party = members.size() - 1
	a.leader = members[0]
	if council:
		a.feeding_started.connect(council.feeding.bind(a))
	_next_check = -1.


# Removal can occur during a group warning. Preserve each survivor's
# state and timers, and transfer the lead before the next decision.
func lose(victim):
	members.erase(victim)
	# A new guide has its own clock and must establish contact again.
	if victim.rank_in_party == 0 or victim.young or victim == _escort:
		_next_check = -1.
		_look_again = -1.
		_lost_at = Vector3.INF
		_escort = null
	victim.leader = null
	victim.party = null
	victim.group = []
	if members.is_empty():
		return
	if victim.rank_in_party == 0:
		trail.clear()
		trail.append(members[0].position)
	for i in members.size():
		var a = members[i]
		a.rank_in_party = i
		a.leader = members[0] if i > 0 else null
		if members.size() == 1:
			a.party = null


# Remember the bend around a buttress rather than cutting a straight
# line through the trunk. Sample by distance, independent of frame rate.
func record(at: Vector3):
	if members[0]._age >= _next_check:
		_check_family()
	var step := at - trail[-1]
	if step.length_squared() < pow(maxf(0.38, 0.4 * spacing), 2):
		return
	heading = Vector3(step.x, 0, step.z).normalized()
	trail.append(at)
	if trail.size() > 22:
		trail.remove_at(0)


# One youngster can be present at the tail of a party. When it drops
# behind, the guide checks back and one free adult can double back. Use a
# sampled sighting and a short search, so cover can break visual contact.
func _check_family():
	var guide = members[0]
	_next_check = guide._age + .56
	var child = members[-1]
	if not child.young or guide.swimmer:
		_escort = null
		_lost_at = Vector3.INF
		return
	var radius := spacing * lerpf(1.48, 2.18, child.maturity)
	if child.branches:
		radius *= 1.48
	var d: float = guide.position.distance_squared_to(child.position)
	if d <= radius * radius:
		_escort = null
		_lost_at = Vector3.INF
		return
	var clear: bool = (
		d <= H.WARN_RANGE[guide.kind] * H.WARN_RANGE[guide.kind]
		and not guide._occluded(guide._ear(), child._ear())
	)
	if clear:
		_lost_at = child.position
		_last_sighting = guide._age
	elif guide._age - _last_sighting > 3.6:
		_lost_at = Vector3.INF
	if (
		clear and guide._age >= _look_again and guide.state == guide.REST
		and guide.mind.inspection <= 0. and guide.mind.hunt.duration <= 0.
		and guide.mind.purpose in [guide.Mind.EXPLORE, guide.Mind.FOLLOW, guide.Mind.REJOIN]
	):
		guide.mind.turn = guide._heading(_lost_at - guide.position)
		guide.mind.inspection = .67
		guide._wait = .84
		_look_again = guide._age + 5.
	# A helper steers toward a point beside the youngster, leaving its
	# route to the guide open. Birds and climbers have their own perches.
	if guide.branches or guide.kind not in FAMILY or child.state in [child.FLEE, child.WATCH]:
		_escort = null
		return
	var best := INF
	var helper: Node3D
	var destination := Vector3.INF
	for i in range(1, members.size() - 1):
		var m = members[i]
		if (
			m.young or m.state not in [m.FORAGE, m.REST] or m._memory > 0.
			or m.mind.hunt.duration > 0. or m.mind.hunt.seen.is_finite()
			or m.mind.purpose in [m.Mind.DRINK, m.Mind.COVER] or m._feeding > .14
		):
			continue
		var gap: float = m.position.distance_to(child.position)
		if gap > H.WARN_RANGE[m.kind] or gap > spacing * 3.9:
			continue
		var score: float = gap * (.67 if m == _escort else 1.)
		if score >= best or m._occluded(m._ear(), child._ear()):
			continue
		if gap < spacing * 1.05:
			# A companion is already within reach.
			_escort = null
			return
		var side: Vector3 = child.position.direction_to(guide.position).cross(Vector3.UP)
		if side.dot(m.position - child.position) < 0.:
			side = -side
		for sign_x in [1., -1.]:
			var aim: Vector3 = m._floor(child.position + side * spacing * .87 * sign_x)
			if not m._acceptable(aim) or m._avoidance(aim) > .18 or m._blocked(aim):
				continue
			best = score
			helper = m
			destination = aim
			break
	_escort = helper
	_escort_goal = destination


func lookout(a) -> bool:
	if members.size() < 3 or a.branches:
		return false
	# At a feeding stop one adult at a time checks the edge of the party.
	var adults := 0
	for m in members:
		if not m.young:
			adults += 1
	if a.young or adults < 1:
		return false
	var phase: float = members[0]._age / 4.4
	return floori(phase) % adults == a.rank_in_party and fmod(phase, 1.) < 0.57


func scans_toward(a) -> Vector3:
	var out: Vector3 = a.position - members[0].position
	if out.length_squared() < 0.2:
		out = heading
	return out.rotated(Vector3.UP, 0.82 * sin(a._age * 1.81))


func separated(a) -> bool:
	if not a.leader:
		return false
	if a == _escort and members[-1].young:
		return true
	var limit := spacing * (lerpf(1.33, 1.95, a.maturity) if a.young else 2.18)
	if a.branches:
		limit *= 1.48
	return a.position.distance_squared_to(a.leader.position) > limit * limit


func straggler() -> Vector3:
	if _next_check < 0.:
		_check_family()
	if _lost_at.is_finite() and members[-1].young:
		return _lost_at
	var at: Vector3 = members[0].position
	var far := spacing * 2.75
	var point := Vector3.INF
	for i in range(1, members.size()):
		var m = members[i]
		if m.young or m == _escort:
			continue
		var d := at.distance_to(m.position)
		if d > far:
			far = d
			point = m.position
	return point


func rally(a) -> Vector3:
	var guide = members[0]
	if a == _escort and members[-1].young:
		return _escort_goal
	var close := spacing * (lerpf(.62 if council else .72, 1., a.maturity) if a.young else 1.)
	var gap: float = a.position.distance_to(guide.position)
	if gap > 2.2 * spacing and trail.size() > 2:
		var nearest := INF
		var next := -1
		for i in range(trail.size() - 1, -1, -1):
			if a._avoidance(trail[i]) > 0.48:
				continue
			var d: float = a.position.distance_squared_to(trail[i])
			if d < nearest:
				next = i + 1
				nearest = d
		if (
			next >= 0 and next < trail.size() - 1 and nearest < gap * gap * 0.70
			and a._avoidance(trail[next]) < .48
		):
			return trail[next]
	var rank: int = a.rank_in_party
	var aim: Vector3 = guide.position
	if guide.speed > 0.:
		aim = aim.move_toward(guide._target, 0.8 * spacing)
	# Compare the two shoulders. A follower can keep its current side,
	# switch away from a remembered scare, or yield space to a companion.
	var angle := (1. if rank % 2 else -1.) * (1.55 + rank * .23)
	var best := -INF
	var destination := aim
	for side in [angle, -angle]:
		var option := aim + heading.rotated(Vector3.UP, side) * close
		var risk: float = a._avoidance(option)
		var score: float = fit(a, option) - 3.2 * risk
		# Both shoulders can be inside the same broad danger zone. Avoid
		# stepping directly onto the point of the most recent sighting.
		if risk > 0. and not a._hazards.is_empty():
			var h: Vector4 = a._hazards[-1]
			var proximity := option.distance_to(Vector3(h.x, h.y, h.z)) / spacing
			score -= 2. * risk * (1. - smoothstep(.14, 1., proximity))
		score -= .36 * a.position.distance_to(option) / spacing
		if score > best:
			destination = option
			best = score
	return destination


func fit(a, at: Vector3) -> float:
	var value := 0.
	for m in members:
		if m == a:
			continue
		var d := at.distance_to(m.position) / spacing
		# Reserve an approach to each plant so two muzzles don't fight
		# over one spot. A nearby feeding companion advertises a patch.
		value -= 1.5 * (1. - smoothstep(0.32, 0.96, d))
		if m._feeding > 0.25:
			value += 0.54 * (1. - smoothstep(1.15, 3.4, d))
		if m.speed > 0.:
			value -= 0.74 * (1. - smoothstep(0.3, 0.98, at.distance_to(m._target) / spacing))
	if a == _escort and members[-1].young:
		return value
	if a.leader:
		var gap := at.distance_to(a.leader.position) / spacing
		value -= maxf(0., gap - (1.03 if a.young else 1.65)) * 1.47
		value += 0.47 * heading.dot(a.position.direction_to(at))
	return value


# Animals compare only escape legs that already passed the terrain probes.
# An adult near a youngster favours the exposed flank. A calf or piglet can
# slip to the sheltered side, but neither turns back just to form a group.
func escape_fit(a, at: Vector3, travel: float) -> float:
	var guide = members[0]
	var weight := 0.
	if a != guide and guide.state in [a.FLEE, a.SHELTER]:
		var range_m: float = H.WARN_RANGE[a.kind]
		if a.position.distance_squared_to(guide.position) < range_m * range_m:
			var aim: Vector3 = guide.position
			if guide.state == a.FLEE:
				aim = aim.move_toward(guide._target, travel)
			var gap := spacing * (lerpf(.7, .97, a.maturity) if a.young else 1.)
			weight -= minf(travel * .55, .63 * absf(at.distance_to(aim) - gap))
			if a.young:
				var behind: Vector3 = a._threat.direction_to(aim)
				weight += .38 * minf(travel, gap) * behind.dot(aim.direction_to(at))
	if a.young or a.kind not in [H.BUFFALO, H.ELEPHANT, H.HOG, H.GIANT_HOG, H.CHIMP, H.GORILLA]:
		return weight
	var child = members[-1]
	if not child.young or a.position.distance_squared_to(child.position) > 5.76 * spacing * spacing:
		return weight
	if at.distance_squared_to(a._threat) <= a.position.distance_squared_to(a._threat):
		return weight
	var center: Vector3 = child.position
	if child.state == a.FLEE:
		center = center.move_toward(child._target, travel)
	var midway := center.move_toward(a._threat, spacing * .74)
	var room := 1. - smoothstep(.45, 2., at.distance_to(midway) / spacing)
	return weight + .54 * minf(travel, spacing) * room
