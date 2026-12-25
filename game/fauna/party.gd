extends RefCounted
## A local travelling party. Members still choose their own footing and food.
## One route record per party, no dedicated nodes or global follower updates.
const H := preload("res://fauna/habitats.gd")
# Min / max companions including the leader, spacing in metres, chance
# of meeting a group rather than one solitary individual at this site.
const SOCIAL := {
	H.BONGO: Vector4(3, 5, 2.3, 1.),
	H.BUFFALO: Vector4(3, 5, 2.55, 1.),
	H.ELEPHANT: Vector4(2, 4, 4.15, 1.),
	H.SITATUNGA: Vector4(2, 3, 2.1, 0.78),
	H.HOG: Vector4(3, 5, 1.55, 1.),
	H.GIANT_HOG: Vector4(3, 4, 2.15, 1.),
	H.BLUE_DUIKER: Vector4(2, 2, 1.35, 0.78),
	H.BLACK_FRONT: Vector4(2, 2, 1.6, 0.37),
	H.DUIKER: Vector4(2, 2, 1.54, 0.28),
	H.GUINEAFOWL: Vector4(3, 6, 0.92, 1.),
	H.PLUMED: Vector4(3, 6, 0.9, 1.),
	H.PEAFOWL: Vector4(2, 3, 1.3, 0.83),
	H.IBIS: Vector4(2, 3, 1.7, 0.71),
	H.OLIVE_IBIS: Vector4(2, 2, 1.5, 0.66),
	H.HORNBILL: Vector4(2, 2, 5., 0.68),
	H.BLACK_CASQUE: Vector4(2, 2, 5., 0.82),
	H.TURACO: Vector4(2, 3, 4.3, 0.86),
	H.LHOEST: Vector4(3, 5, 1.65, 1.),
	H.CHIMP: Vector4(2, 4, 2.35, 1.),
	H.CUSIMANSE: Vector4(3, 5, 0.91, 1.),
	H.CANE_RAT: Vector4(2, 3, 1.05, 0.51)
}
const FAMILY := [H.ELEPHANT, H.BONGO, H.BUFFALO, H.SITATUNGA, H.HOG, H.GIANT_HOG, H.CHIMP, H.LHOEST]
var spacing: float
var trail := PackedVector3Array()
var members: Array
var heading := Vector3.FORWARD


static func count(kind: int, rng: RandomNumberGenerator, requested := false) -> int:
	if not SOCIAL.has(kind):
		return 1
	var spec: Vector4 = SOCIAL[kind]
	if not requested and rng.randf() > spec.w:
		return 1
	return rng.randi_range(int(spec.x), int(spec.y))


static func label(kind: int) -> String:
	if not SOCIAL.has(kind):
		return ""
	if SOCIAL[kind].y <= 2:
		return "Pair"
	if kind in H.BIRDS:
		return "Flock"
	if kind in [H.CHIMP, H.LHOEST]:
		return "Troop"
	if kind in [H.CUSIMANSE, H.CANE_RAT]:
		return "Group"
	return "Herd"


func start(animals: Array):
	members = animals
	var guide = members[0]
	spacing = SOCIAL[guide.kind].z
	heading = -guide.basis.z
	trail.append(guide.position)
	for i in members.size():
		var a = members[i]
		a.party = self
		a.group = members
		a.rank_in_party = i
		a.leader = guide if i > 0 else null
		# Stagger departures. A family still looks up and moves together.
		if i > 0:
			a._wait = guide._wait + i * 0.22 + a._rng.randf_range(0.04, 0.73)


# Remember the bend around a buttress rather than cutting a straight
# line through the trunk. Sample by distance, independent of frame rate.
func record(at: Vector3):
	var step := at - trail[-1]
	if step.length_squared() < pow(maxf(0.38, 0.4 * spacing), 2):
		return
	heading = Vector3(step.x, 0, step.z).normalized()
	trail.append(at)
	if trail.size() > 22:
		trail.remove_at(0)


func lookout(a) -> bool:
	if members.size() < 3 or a.branches:
		return false
	# At a feeding stop one adult at a time checks the edge of the party.
	var adults := members.size() - int(members[-1].young)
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
	var limit := spacing * (1.46 if a.young else 2.18)
	if a.branches:
		limit *= 1.48
	return a.position.distance_squared_to(a.leader.position) > limit * limit


func straggler() -> Vector3:
	var at: Vector3 = members[0].position
	var far := spacing * 2.75
	var point := Vector3.INF
	for i in range(1, members.size()):
		var m = members[i]
		var d := at.distance_to(m.position)
		if d > far:
			far = d
			point = m.position
	return point


func rally(a) -> Vector3:
	var guide = members[0]
	var close := spacing * (0.83 if a.young else 1.)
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
		if next >= 0 and next < trail.size() - 1 and nearest < gap * gap * 0.70:
			return trail[next]
	var rank: int = a.rank_in_party
	var aim: Vector3 = guide.position
	if guide.speed > 0.:
		aim = aim.move_toward(guide._target, 0.8 * spacing)
	# Offset at the shoulder when moving, spread into the patch when feeding.
	var offset := heading.rotated(Vector3.UP, (1. if rank % 2 else -1.) * (1.55 + rank * 0.32))
	return aim + offset * close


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
	if a.leader:
		var gap := at.distance_to(a.leader.position) / spacing
		value -= maxf(0., gap - (1.03 if a.young else 1.65)) * 1.47
		value += 0.47 * heading.dot(a.position.direction_to(at))
	return value
