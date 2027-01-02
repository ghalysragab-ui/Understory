extends SceneTree
## Both populations use the same measured-mass curve and the same HUD.
const Trade := preload("res://trade.gd")
const Life := preload("res://fauna/life.gd")
const Family := preload("res://fauna/river_families.gd")
const H := Life.H
const River := Trade.River
const Value := Trade.Value
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error(label)


func _initialize() -> void:
	check(Trade.max_health(3000000., H.ELEPHANT) == 810., "3,000 kg elephant was 270 HP")
	check(Trade.max_health(3000000., H.BUFFALO) == 270., "Other species retain their own balance")
	for i in Trade.GRAMS.size():
		var expected: float = Trade.HEALTH[i] * (1.20 if Trade.GRAMS[i] > 95000. else 1.10)
		check(is_equal_approx(Trade.max_health(Trade.GRAMS[i]), expected), "Size-class curve point %d" % i)
	for k in Value.IDS.size():
		var small := grow(k, .96)
		var large := grow(k, 1.04)
		check(large > small, "Inherited adult build should influence HP for " + Value.NAMES[k])
	ape_save()
	tiny_save()
	if not failures:
		print("PASS %d forest and %d river species at five ages, two builds, adult plateau and small-fish save" % [H.IDS.size(), River.IDS.size()])
	quit(1 if failures else 0)


func grow(kind: int, frame: float) -> float:
	var forest := kind < River.BASE
	var name: String = Value.NAMES[kind]
	var life := Life.new(1734, 0., 0.)
	var family: Family
	var days: float
	if forest:
		life.frame = Life.inherit_scale(frame, frame, life.individual)
		days = Life.DAYS[kind]
	else:
		var species := kind - River.BASE
		var dam: Family = Family.founder(species, 7, true)
		var sire: Family = Family.founder(species, 8, false)
		dam.adult_scale = frame
		sire.adult_scale = frame
		family = Family.brood(dam, sire, 3, 0., 0.)
		days = Family.GROW[species]
	var identity := ""
	var grams := 0.
	var hp := 0.
	var samples := PackedStringArray()
	for stage in 6:
		# Sample maturity, then verify that both mass and health stay put.
		var now := days * (stage * .25 if stage < 4 else 1.001 + .1 * (stage - 4))
		var row: Dictionary
		if forest:
			life.advance(kind, now)
			row = Value.describe({"kind": kind, "life": life, "natural_size": life.frame * life.scale_at(kind)})
		else:
			family.advance(now)
			row = Value.river_record(family)
		check(row.kind == kind and Value.valid(row), "Invalid resident " + name)
		if stage == 0:
			identity = row.id
		check(row.id == identity, "Identity changed during growth for " + name)
		var maximum := Trade.max_health(row.grams, row.kind)
		var factor := 3. if kind == H.ELEPHANT else 1.
		if kind in [H.CHIMP, H.GORILLA]:
			factor = 1.5
		check(maximum == factor * Trade.max_health(row.grams), "Species bonus for " + name)
		if stage < 5:
			check(row.grams > grams and maximum > hp, "Flat mass or HP for %s at stage %d" % [name, stage])
			if stage % 2 == 0:
				samples.append("%s (%.2f HP)" % [Trade.weight(row.grams), maximum])
		else:
			check(row.grams == grams and maximum == hp, "Growth beyond adulthood for " + name)
		grams = row.grams
		hp = maximum
	if frame > 1. and kind in [H.MOUSE, H.CHIMP, H.GORILLA, H.ELEPHANT, River.BASE]:
		print(name, " young → halfway → adult   ", " → ".join(samples))
	return hp


# Existing field records store a fraction. A rebalance should neither
# reset the encounter nor apply the species multiplier twice on Continue.
func ape_save() -> void:
	var book := Trade.new()
	var gear: Array[StringName] = [&"trail_map"]
	book.start(gear)
	for kind in [H.CHIMP, H.GORILLA]:
		var life := Life.new(1740 + kind, 0., 0.)
		life.frame = 1.
		life.advance(kind, Life.DAYS[kind])
		var item := Value.describe({"kind": kind, "life": life, "natural_size": life.frame})
		item.merge({"quality": 2, "young": false, "taken": []}, true)
		book.tracks.append({"item": item, "health": .75, "progress": .25, "wear": 0.,
			"ready": false, "at": Vector3.ZERO, "points": PackedVector3Array(), "left": 5., "loss_rate": .01})
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(gear)))
	check(book.valid(snapshot), "Ape health save")
	var copy := Trade.new()
	copy.restore(snapshot, [])
	check(copy.tracks.size() == 2, "Continue missing ape entries")
	for trail in copy.tracks:
		var row: Dictionary = trail.item
		var remaining: float = trail.health * Trade.max_health(row.grams, row.kind)
		check(is_equal_approx(remaining, .75 * 1.5 * Trade.max_health(row.grams)), "Continue ape HP")


func tiny_save() -> void:
	var book := Trade.new()
	var gear: Array[StringName] = []
	gear.resize(12)
	gear[0] = &"trail_map"
	book.start(gear)
	var fish: Family = Family.founder(Family.TETRA, 55, false)
	var row := Value.river_record(fish)
	var maximum := Trade.max_health(row.grams, row.kind)
	check(maximum < 6. and "." in Trade.health_label(maximum, maximum), "Fractional HP visible")
	book.river_seen[River.IDS[fish.kind]] = {"young": false, "day": 1, "z": 0.}
	book.river_hp[fish.key()] = {"health": .8, "progress": .2, "maximum": maximum,
		"left": 3., "loss_rate": .01, "day": .1}
	var saved := book.snapshot(gear)
	check(book.valid(saved), "New small-fish record must be loadable")
	var restored := Trade.new()
	for old_max in [6., 6.6]:
		saved.river_hp[fish.key()].maximum = old_max
		check(book.valid(saved), "Pre-update small-fish record must be loadable")
		restored.restore(saved, [])
		check(is_equal_approx(restored.river_loss(fish.key(), .1, maximum), .2 * maximum), "Retain old fraction at lower cap")
		check(is_equal_approx(restored.river_loss(fish.key(), .1, 8.), .2 * old_max), "Keep absolute loss during growth")
	restored.river_hp[fish.key()] = [3., .1]
	check(is_equal_approx(restored.river_loss(fish.key(), .1, maximum), .5 * maximum), "Legacy array record")
	saved.river_hp[fish.key()].maximum = 0.
	check(not book.valid(saved), "Zero HP cap should be rejected")
