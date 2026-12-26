extends RefCounted
## One small breeding territory per site. Ticks use elapsed forest days,
## never the lighting presets. The animals remain the owners of their genes.
const H := preload("res://fauna/habitats.gd")
const Life := preload("res://fauna/life.gd")
const Profile := preload("res://fauna/breeding.gd")
const Party := preload("res://fauna/party.gd")
const STEPS := 8
const LIMIT := 7
var tick := -1
var mother := -1
var father := -1
var sire_frame := 1.
var due := -1.
var rest_until := 0.


static func related(a: Life, b: Life) -> bool:
	if a.individual == b.individual or a.individual in [b.mother, b.father] or b.individual in [a.mother, a.father]:
		return true
	return ((a.mother >= 0 and a.mother in [b.mother, b.father])
		or (a.father >= 0 and a.father in [b.mother, b.father]))


static func room(kind: int, family: Array) -> int:
	var capacity := 4
	if Party.SOCIAL.has(kind):
		capacity = mini(LIMIT, int(Party.SOCIAL[kind].y) + 2)
	for m: Life in family:
		if not m.lost:
			capacity -= 1
	return maxi(0, capacity)


func _pair(site, now: float, month: int, rng: RandomNumberGenerator, spec: Dictionary) -> void:
	var females: Array[Life] = []
	var males: Array[Life] = []
	for m: Life in site.family:
		if m.lost or m.progress < 1. or m.frame <= 0. or m.recovery.y > now:
			continue
		var disturbed := false
		for a in site.residents:
			if a.life == m and (a.tracked or a.state == a.FLEE):
				disturbed = true
				break
		if disturbed:
			continue
		if m.female:
			females.append(m)
		else:
			males.append(m)
	if females.is_empty():
		return
	var wet := month in [3, 4, 5, 8, 9, 10, 11]
	var daily: float = spec.chance
	if spec.season != Profile.ANY and wet != (spec.season == Profile.WET):
		daily *= .32
	if rng.randf() >= 1. - pow(1. - daily, 1. / STEPS):
		return
	var dam := females[rng.randi_range(0, females.size() - 1)]
	var partners := males.filter(func(m): return not related(dam, m))
	if not partners.is_empty():
		var sire: Life = partners[rng.randi_range(0, partners.size() - 1)]
		father = sire.individual
		sire_frame = sire.frame
	elif not Party.SOCIAL.has(site.kind) or site.kind == H.ELEPHANT:
		# A visiting male passes through the range. He is never added to
		# a solitary female's group or the matriarchal elephant herd.
		father = rng.randi()
		sire_frame = Life.build_scale(rng.randf())
	else:
		return
	mother = dam.individual
	due = now + spec.gestation


func _birth(site, spec: Dictionary, rng: RandomNumberGenerator, capacity: int) -> Array[Life]:
	var babies: Array[Life] = []
	var parent_present := false
	var used := {father: true}
	for m: Life in site.family:
		used[m.individual] = true
		if m.individual == mother and not m.lost:
			parent_present = true
	if parent_present or spec.eggs:
		var dam: Life
		for m: Life in site.family:
			if m.individual == mother:
				dam = m
				break
		if dam:
			var count := mini(capacity, rng.randi_range(spec.min_young, spec.max_young))
			for j in count:
				var id := rng.randi()
				while used.has(id):
					id = rng.randi()
				used[id] = true
				var child := Life.new(id, 0., due)
				child.mother = mother
				child.father = father
				child.frame = Life.inherit_scale(dam.frame, sire_frame, id)
				child.assigned = true
				babies.append(child)
				# A new identity can occupy a vacant place, never revive the
				# original occupant. Keep children at the end of the group.
				if site.family.size() >= LIMIT:
					for k in site.family.size():
						if site.family[k].lost:
							site.family.remove_at(k)
							break
				site.family.append(child)
	rest_until = due + spec.rest
	mother = -1
	father = -1
	due = -1.
	return babies


func advance(site, days: float, month: int, seed_id: int, available := LIMIT) -> Array[Life]:
	var born: Array[Life] = []
	var target := floori(days * STEPS)
	if tick < 0:
		tick = target
	if target <= tick:
		return born
	var spec := Profile.profile(site.kind)
	var rng := RandomNumberGenerator.new()
	# Bound catch-up work after a long absence. Existing pregnancies still
	# use their original due dates and the young catch up from actual birth.
	tick = maxi(tick, target - 32 * STEPS)
	while tick < target:
		tick += 1
		var now := float(tick) / STEPS
		for m: Life in site.family:
			if not m.lost and m.progress < 1.:
				m.advance(site.kind, now)
		if now < rest_until:
			continue
		var capacity := mini(room(site.kind, site.family), available - born.size())
		if capacity <= 0 and due < 0.:
			tick = target
			break
		rng.seed = hash(Vector4i(seed_id, site.kind, site.index, tick))
		if due < 0.:
			_pair(site, now, month, rng, spec)
		elif now >= due:
			born.append_array(_birth(site, spec, rng, maxi(0, capacity)))
	for m: Life in site.family:
		if not m.lost and m.progress < 1.:
			m.advance(site.kind, days)
	return born


# Optional per-site addition to the older four-value member rows.
func snapshot(family: Array) -> PackedFloat64Array:
	var data := PackedFloat64Array([tick, mother, father, sire_frame, due, rest_until])
	for m: Life in family:
		data.append_array(PackedFloat64Array([m.frame, m.mother, m.father]))
	return data


static func valid(data, count: int) -> bool:
	if not data is PackedFloat64Array or data.size() != 6 + count * 3:
		return false
	for n in data:
		if not is_finite(n):
			return false
	if data[0] < -1. or data[0] > 1.e9 or data[0] != floor(data[0]) or data[4] < -1. or data[5] < 0.:
		return false
	if data[3] < .95999 or data[3] > 1.04001:
		return false
	for i in range(0, data.size(), 3):
		if i == 3:
			continue
		if i >= 6 and data[i] != 0. and (data[i] < .95999 or data[i] > 1.04001):
			return false
		for j in [i + 1, i + 2]:
			if data[j] < -1. or data[j] > 0xffffffff or data[j] != floor(data[j]):
				return false
	return true


func restore(data: PackedFloat64Array, family: Array) -> void:
	tick = int(data[0])
	mother = int(data[1])
	father = int(data[2])
	sire_frame = data[3]
	due = data[4]
	rest_until = data[5]
	for i in family.size():
		var m: Life = family[i]
		m.frame = data[6 + i * 3]
		m.mother = int(data[7 + i * 3])
		m.father = int(data[8 + i * 3])
