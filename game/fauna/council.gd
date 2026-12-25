extends RefCounted
## A chimpanzee can remember a productive patch, watch another individual
## feeding and learn which foods to seek. Only witnesses get that memory.
const H := preload("res://fauna/habitats.gd")
const F := preload("res://fauna/forage.gd")
const VALUE := {
	F.FIG: 1., F.MUSANGA: .97, F.PALM: .96, F.BERRY: .89, F.TERMITE: .68, F.SHOOT: .48, F.BROWSE: .39
}


class FeedingSite:
	var at: Vector3
	var food: int
	var ready: float
	var visits := 1


var maps: Dictionary = {}
var warnings: Dictionary = {}


func _now(a) -> float:
	if "wildlife" in a.forest and a.forest.wildlife and a.forest.wildlife.foraging:
		return a.forest.wildlife.foraging._elapsed
	return a._age


func remember(a, where: Vector3):
	warnings[a.life.individual] = Vector4(where.x, where.y, where.z, _now(a))


func risk(a, p: Vector3) -> float:
	if not warnings.has(a.life.individual):
		return 0.
	var note: Vector4 = warnings[a.life.individual]
	var elapsed := _now(a) - note.w
	var distance := p.distance_to(Vector3(note.x, note.y, note.z))
	return (1. - smoothstep(2., 8., distance)) * (1. - smoothstep(36., 96., elapsed))


func _record(observer, p: Vector3, food: int):
	var key: int = observer.life.individual
	if not maps.has(key):
		maps[key] = []
	var learned: Array = maps[key]
	var entry := FeedingSite.new()
	for old: FeedingSite in learned:
		if old.at.distance_squared_to(p) < .64 and old.food == food:
			entry = old
			learned.erase(old)
			entry.visits += 1
			break
	entry.at = p
	entry.food = food
	entry.ready = _now(observer) + F.COOLDOWN[food]
	learned.push_front(entry)
	if learned.size() > 7:
		learned.pop_back()


func feeding(a):
	var food := F.NAMES.find(a.mind.meal)
	if not VALUE.has(food):
		return
	var p: Vector3 = a._muzzle(a.position, -a.basis.z)
	_record(a, p, food)
	for other in a.group:
		if other == a or other.dead or other.state not in [a.REST, a.FORAGE]:
			continue
		var d: float = other.position.distance_to(a.position)
		if d > 8. or other._occluded(other._ear(), a._ear()):
			continue
		if d > 2. and (-other.basis.z).dot(other.position.direction_to(a.position)) < -.26:
			continue
		_record(other, p, food)
		# A youngster watches a successful adult before trying a similar
		# food. Adults nearby start searching around the same crown.
		if other.state == a.REST and other._feeding < .06 and other.mind.inspection <= 0.:
			other.mind.turn = other._heading(a.position - other.position)
			other.mind.inspection = 1.2 if other.young else .56
			other._wait = minf(other._wait, other.mind.inspection + .5)


func _reserved(a, p: Vector3) -> bool:
	for m in a.group:
		if m == a:
			continue
		if m.mind.purpose == m.Mind.APPROACH and m.mind.goal.distance_squared_to(p) < .58:
			return true
		if m._feeding > .14 and m._muzzle(m.position, -m.basis.z).distance_squared_to(p) < .65:
			return true
	return false


func decide(a) -> bool:
	if a._hunger < .22 or not "wildlife" in a.forest:
		return false
	var store: F = a.forest.wildlife.foraging
	if not store:
		return false
	var now := _now(a)
	var learned: Array = maps.get(a.life.individual, [])
	var best := .18
	var place := Vector3.INF
	# A new crop is only an expectation until the animal is close.
	# It can return to a tree outside its sight without magically knowing
	# if another animal has already taken the fresh fruit.
	for entry: FeedingSite in learned:
		var d: float = a.position.distance_to(entry.at)
		if now < entry.ready or d < 3. or d > 30. or a._avoidance(entry.at) > .2:
			continue
		if a.leader and a.leader.position.distance_to(entry.at) > 5.:
			continue
		var score: float = VALUE[entry.food] + minf(.34, .11 * entry.visits) - .023 * d
		if score > best and not _reserved(a, entry.at):
			place = entry.at
			best = score
	var radius := 6. if a.young else 12.
	var tested := 0
	for patch: F.Patch in store.nearby(a.position, radius):
		if not VALUE.has(patch.food) or not store.available(patch.at):
			continue
		var p := patch.at
		var d: float = a.position.distance_to(p)
		if d < a._reach() * .8 or (a.leader and a.leader.position.distance_to(p) > 5.1):
			continue
		if a.mind._recent(a, p) or a._avoidance(p) > .28:
			continue
		var score: float = VALUE[patch.food] - .041 * d + .16 * a.party.fit(a, p)
		if a.young and not learned.is_empty() and patch.food == learned[0].food:
			score += .45
		if score <= best or _reserved(a, p):
			continue
		if d > 1.7 and (-a.basis.z).dot(a.position.direction_to(p)) < -.42:
			continue
		tested += 1
		if tested > 10:
			break
		if a._occluded(a._ear(), p + Vector3.UP * .13):
			continue
		place = p
		best = score
	if not place.is_finite():
		return false
	for entry: FeedingSite in learned:
		if place == entry.at and now >= entry.ready:
			entry.ready = now + 32.
	a.mind._set_goal(
		a.Mind.APPROACH, place, clampf(a.position.distance_to(place) * 2.2 / H.PACE[a.kind], 6., 48.)
	)
	return true
