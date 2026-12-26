extends SceneTree
## Deterministic family simulation with no scene, terrain or player saves.
const Cycle := preload("res://fauna/family_cycle.gd")
const Life := Cycle.Life
const H := Cycle.H
const Profile := Cycle.Profile
const Trade := preload("res://trade.gd")
const SEED := 28520
var failures := 0


class Site:
	var kind: int
	var index := 11
	var family: Array[Life] = []
	var residents: Array = []

	func _init(species: int) -> void:
		kind = species
		for i in 2:
			var parent := Life.new(0xf0110000 + i, 1., 0.)
			parent.frame = 1.04 if i == 0 else 1.03
			parent.female = i == 0
			family.append(parent)


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error(label)


func _initialize() -> void:
	builds()
	growth()
	pairing()
	seasons()
	births()
	availability()
	save_nest()
	if not failures:
		print("PASS inheritance, individual growth, seasonal pairing, offspring and nest persistence")
	quit(1 if failures else 0)


func builds() -> void:
	var scales := {}
	for id in 512:
		var large := Life.inherit_scale(1.04, 1.04, id)
		var mixed := Life.inherit_scale(.96, 1.04, id)
		var small := Life.inherit_scale(.96, .96, id)
		check(large > mixed and mixed > small, "Both parental frames affect build")
		check(large <= 1.04 and small >= .96, "Offspring stay within species limits")
		check(mixed == Life.inherit_scale(.96, 1.04, id), "Build is stable for this individual")
		scales[mixed] = true
	check(scales.size() > 100, "Siblings should vary")
	print("Distinct sibling frames ", scales.size(), " / 512")


func weight(kind: int, member: Life) -> Dictionary:
	var frame := member.frame * member.scale_at(kind)
	var item := Trade.Value.describe({"kind": kind, "life": member, "natural_size": frame})
	check(Trade.Value.valid(item), "Invalid mass or size for " + H.IDS[kind])
	item.young = member.progress < 1.
	return item


func growth() -> void:
	var overlaps := 0
	for k in H.IDS.size():
		var small := Life.new(1147, 1., 0.)
		small.frame = Life.inherit_scale(.96, .96, small.individual)
		var adult := weight(k, small)
		var larger := Life.new(672, 0., 0.)
		larger.frame = Life.inherit_scale(1.04, 1.04, larger.individual)
		var last := 0.
		for step in 21:
			larger.advance(k, Life.DAYS[k] * (step / 20. if step < 20 else 1.001))
			var item := weight(k, larger)
			check(item.grams >= last, "Weight fell during growth " + H.IDS[k])
			if step == 19:
				if item.young and item.grams > adult.grams and item.natural_scale > adult.natural_scale:
					overlaps += 1
				if k == H.GORILLA:
					print("Gorilla grams, smaller adult ", adult.grams, ", larger at 95% ", item.grams)
			if step == 20:
				check(not item.young and item.grams > last, "Adult peak " + H.IDS[k])
			last = item.grams
		larger.advance(k, 400.)
		check(weight(k, larger).grams == last, "No growth beyond maturity " + H.IDS[k])
		var first := Trade.new()
		var second := Trade.new()
		var same := adult.duplicate(true)
		same.young = true
		first.award(adult, "encounter")
		second.award(same, "encounter")
		check(first.xp == second.xp, "Age cannot change the same weight award")
	check(overlaps == H.IDS.size(), "Every species permits near-adult overlap")
	print("Young/adult weight overlap ", overlaps, " / ", H.IDS.size())


func pairing() -> void:
	var site := Site.new(H.GORILLA)
	var spec := Profile.profile(H.GORILLA)
	spec.chance = 1.
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var cycle := Cycle.new()
	var dam := site.family[0]
	var sire := site.family[1]
	dam.progress = .99
	cycle._pair(site, 1., 3, rng, spec)
	check(cycle.due < 0., "Juveniles excluded")
	dam.progress = 1.
	sire.recovery = Vector2(0., 2.)
	cycle._pair(site, 1., 3, rng, spec)
	check(cycle.due < 0., "Recovering adult excluded")
	dam.father = sire.individual
	cycle._pair(site, 3., 3, rng, spec)
	check(cycle.due < 0. and Cycle.related(sire, dam), "No parent and child pairing")
	dam.father = 400
	sire.father = 400
	cycle._pair(site, 3., 3, rng, spec)
	check(cycle.due < 0. and Cycle.related(dam, sire), "No half-sibling pairing")
	sire.father = 500
	cycle._pair(site, 3., 3, rng, spec)
	check(cycle.mother == dam.individual and cycle.father == sire.individual, "Eligible local pair")
	var alone := Site.new(H.LEOPARD)
	alone.family.pop_back()
	var visitor := Cycle.new()
	spec = Profile.profile(alone.kind)
	spec.chance = 1.
	visitor._pair(alone, 3., 4, rng, spec)
	check(visitor.father >= 0 and alone.family.size() == 1, "Visiting father stays outside a solitary group")


func pairs(kind: int, month: int) -> int:
	var site := Site.new(kind)
	var count := 0
	for seed_id in 256:
		var cycle := Cycle.new()
		cycle.advance(site, 0., month, seed_id)
		cycle.advance(site, 1., month, seed_id)
		if cycle.due > 0. or site.family.size() > 2:
			count += 1
		site.family.resize(2)
	return count


func seasons() -> void:
	var wet := pairs(H.BONGO, 4)
	var dry := pairs(H.BONGO, 1)
	check(wet > dry and dry > 0, "Wet season increases pairing probability")
	check(pairs(H.OWL, 1) > pairs(H.OWL, 4), "Dry season preference")
	check(pairs(H.GORILLA, 1) == pairs(H.GORILLA, 4), "Year-round profile")
	print("Bongo pairings in 256 trials, wet month ", wet, ", dry month ", dry)


func births() -> void:
	var success := 0
	var largest := 0
	for k in H.IDS.size():
		var site := Site.new(k)
		var cycle := Cycle.new()
		var born: Array[Life] = []
		for day in 161:
			born = cycle.advance(site, day, 4, SEED)
			if not born.is_empty():
				break
		check(not born.is_empty(), "No offspring " + H.IDS[k])
		if born.is_empty():
			continue
		success += 1
		largest = maxi(largest, born.size())
		var identities := {}
		for member in site.family:
			check(not identities.has(member.individual), "Unique family identities")
			identities[member.individual] = true
		for m in born:
			check(m.mother == site.family[0].individual and m.father == site.family[1].individual,
				"Both parents recorded " + H.IDS[k])
			check(m.frame == Life.inherit_scale(1.04, 1.03, m.individual), "Inherited build")
		var max_family := 2 + Cycle.room(k, [site.family[0], site.family[1]])
		cycle.advance(site, 10000., 4, SEED)
		check(site.family.size() <= max_family and max_family <= Cycle.LIMIT, "Territory bounds")
		for m in born:
			check(m.progress == 1., "Offspring mature after a long absence")
	check(largest >= 2, "Litters occur")
	print("Species producing young ", success, ", largest first-day cohort ", largest)


func availability() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for k in [H.GUINEAFOWL, H.HOG]:
		var site := Site.new(k)
		var cycle := Cycle.new()
		var spec := Profile.profile(k)
		spec.chance = 1.
		cycle.advance(site, 0., 4, SEED)
		cycle._pair(site, 0., 4, rng, spec)
		site.family[0].lost = true
		var births_now := cycle.advance(site, cycle.due + .125, 4, SEED, 1)
		check(births_now.size() == (1 if spec.eggs else 0),
			"Laid eggs may hatch independently within the available room")
	var full := Site.new(H.GORILLA)
	for i in range(2, Cycle.LIMIT):
		var adult := Life.new(i, 1., 0.)
		adult.frame = 1.
		full.family.append(adult)
	var nest := Cycle.new()
	nest.advance(full, 0., 4, SEED)
	check(nest.advance(full, 10., 4, SEED).is_empty() and nest.due < 0., "No room for a new litter")
	var missing := full.family.back() as Life
	missing.lost = true
	var profile := Profile.profile(full.kind)
	profile.chance = 1.
	nest._pair(full, 10., 4, rng, profile)
	var arrivals := nest.advance(full, nest.due + .125, 4, SEED)
	check(arrivals.size() == 1 and missing not in full.family and full.family.size() == Cycle.LIMIT,
		"Vacant slot receives a new individual")
	if not arrivals.is_empty():
		check(arrivals[0].individual != missing.individual, "A loss cannot be undone by another birth")


func save_nest() -> void:
	var site := Site.new(H.GORILLA)
	var cycle := Cycle.new()
	for day in 160:
		cycle.advance(site, day, 4, SEED)
		if cycle.due >= 0.:
			break
	check(cycle.due > 0., "Pending birth before save")
	var due := cycle.due
	var state: PackedFloat64Array = bytes_to_var(var_to_bytes(cycle.snapshot(site.family)))
	check(Cycle.valid(state, 2) and not Cycle.valid(state, 3), "Nest shape and parent count")
	var bad := state.duplicate()
	bad[6] = 8.
	check(not Cycle.valid(bad, 2), "Reject implausible frame")
	var resumed := Cycle.new()
	var copy := Site.new(H.GORILLA)
	copy.family[0].frame = .96
	resumed.restore(state, copy.family)
	check(resumed.snapshot(copy.family) == state, "Same pending parents, sizes and timers")
	check(resumed.advance(copy, due - .01, 4, SEED).is_empty(), "No early birth")
	var born := cycle.advance(site, due + .125, 4, SEED)
	var after := resumed.advance(copy, due + .125, 4, SEED)
	check(born.size() == 1 and after.size() == 1, "Exactly one infant after Continue")
	if born.size() == 1 and after.size() == 1:
		check(born[0].individual == after[0].individual and born[0].frame == after[0].frame, "Birth replay")
		check(cycle.snapshot(site.family) == resumed.snapshot(copy.family), "Parentage survives the birth")
	check(resumed.advance(copy, due + .125, 4, SEED).is_empty(), "Holding time never repeats a birth")
	resumed.advance(copy, resumed.rest_until - .1, 4, SEED)
	check(resumed.due < 0. and copy.family.size() == 3, "Recovery interval prevents another litter")
	var loss := Site.new(H.GORILLA)
	resumed.restore(state, loss.family)
	loss.family[0].lost = true
	check(resumed.advance(loss, due + .125, 4, SEED).is_empty(), "Lost mother cancels pregnancy")
