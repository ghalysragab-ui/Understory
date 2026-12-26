extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_trade_fauna.gd
const V := preload("res://fauna/valuation.gd")
const Wild := preload("res://fauna/wildlife.gd")
const H := preload("res://fauna/habitats.gd")
const Life := preload("res://fauna/life.gd")
const Animal := preload("res://fauna/animal.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		if failures < 12:
			push_error(label)
		failures += 1


func values() -> void:
	var counts := [0, 0, 0, 0]
	for i in 100000:
		counts[V.Appearance.morph(i)] += 1
	for i in 4:
		check(absi(counts[i] - [74000, 19000, 6000, 1000][i]) < 500, "Rarity distribution")
	print("Morph counts from 100,000 individuals ", counts)
	var a := Animal.new()
	var raw: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://../future/wildlife/Understory-Wildlife.json")
	)
	var catalog := {"gorilla_beringei_graueri": 139000000}
	for entry in raw.species:
		catalog[entry.id] = entry.gameMassMg
	for k in H.IDS.size():
		check(H.MASS_MG[k] == catalog[H.IDS[k]], "Incorrect nominal mass " + H.IDS[k])
		a.kind = k
		a._presentation = H.presentation_scale(k)
		a.life = Life.new(123 + k, .1, 0.)
		a.size = a._presentation * a.life.scale_at(k)
		var young := V.describe(a)
		check(V.valid(young), "Invalid juvenile quote " + H.IDS[k])
		a.life.progress = 1.
		a.size = a._presentation
		var adult := V.describe(a)
		check(V.valid(adult), "Invalid adult quote " + H.IDS[k])
		check(young.grams < adult.grams and young.price < adult.price, "No growth benefit")
		check(young.variant == adult.variant and young.id == adult.id, "Growth changed identity")
		var previous := 0
		for tier in 4:
			var quote := V.price(k, adult.grams, tier)
			check(quote > previous, "No rarity bonus")
			previous = quote
		a.size *= 1.04
		check(V.describe(a).grams > adult.grams, "Body build ignored")
		adult.price += 1
		check(not V.valid(adult), "Accepted edited quote")
	a.free()


func run() -> void:
	values()
	var forest = load("res://walk.tscn").instantiate()
	var wild: Wild = forest.wildlife
	wild.population_seed = 61283
	root.add_child(forest)
	var landing: Dictionary = bytes_to_var(var_to_bytes(wild.save_state()))
	check(landing.nearby.is_empty() and Wild.valid_state(landing), "First frame save")
	print("First frame ", landing.families.size(), " sites, valid ", Wild.valid_state(landing))
	# Reconstruct a previous release with no gorilla anchor rows.
	var legacy := landing.duplicate(true)
	for key in landing.families:
		if key.x == H.GORILLA:
			legacy.families.erase(key)
	check(legacy.families.size() < landing.families.size(), "Gorilla homes missing")
	wild.population_seed = 0
	wild.restore_state(legacy)
	check(wild.save_state().families == landing.families, "Migration lost or moved seeded homes")
	wild.restore_state(landing)
	check(wild.sites.size() == landing.families.size(), "Duplicate homes after loading again")
	wild.set_physics_process(false)
	forest.clock.cycling = false
	await physics_frame
	await physics_frame
	var pos: Vector3 = forest.player.position
	wild._stream(pos, 0)
	var seen := {}
	var previous := {}
	var hunger := {}
	var missing := ""
	for a in wild.active.duplicate():
		var record := V.describe(a)
		var frame: float = record.natural_scale / a.life.scale_at(a.kind)
		check(absf(frame - 1.) <= .04001, "Size stays close to growth curve")
		check(V.valid(record), "Initial valuation")
		var tier := V.Appearance.morph(a.life.individual)
		check(a.rig._material.get_shader_parameter("morph") == V.Appearance.TINT[tier], "Wrong tint")
		if a.branches:
			continue
		if missing.is_empty() and not a.party and wild.active.size() > 1:
			var other = wild.active[0] if wild.active[0] != a else wild.active[1]
			check(wild.capture(other, a), "Removal")
			missing = record.id
			continue
		a._hunger = .137
		a._notice(a.position + Vector3.FORWARD * 2.)
		seen[record.id] = record
		previous[record.id] = a.position
		hunger[record.id] = a._hunger
	check(not seen.is_empty() and not missing.is_empty(), "Landing test subjects")
	var before := wild.save_state()
	var bytes := var_to_bytes(before)
	var restored: Dictionary = bytes_to_var(bytes)
	print("Wildlife save ", bytes.size(), " bytes, compressed ",
			bytes.compress(FileAccess.COMPRESSION_DEFLATE).size(), " bytes")
	check(Wild.valid_state(before), "Invalid in-memory state")
	check(Wild.valid_state(restored), "Invalid decoded state")
	if failures:
		quit(1)
		return
	var copy := Wild.new()
	forest.add_child(copy)
	copy.set_physics_process(false)
	copy.setup(forest)
	copy.restore_state(restored)
	var tracked_id: String = seen.keys().front()
	copy.resume_trails([{"item": seen[tracked_id], "ready": false}])
	check(copy.population_seed == wild.population_seed and copy.sites.size() == wild.sites.size(),
			"Wrong layout")
	copy._stream(pos, 0)
	var found := 0
	for a in copy.active:
		var record := V.describe(a)
		check(a.tracked == (record.id == tracked_id), "Only the active trail is pinned")
		check(record.id != missing, "Lost resident returned")
		if not seen.has(record.id):
			continue
		check(record == seen[record.id], "Changed valuation after load")
		check(a.position.distance_to(previous[record.id]) < .01, "Changed location")
		check(is_equal_approx(a._hunger, hunger[record.id]) and a._memory > 0., "Forgot alarm or hunger")
		found += 1
	check(found == seen.size(), "Missing residents %d / %d" % [found, seen.size()])
	# Save again outside the core. On return, the procedural cell must
	# reuse its existing families rather than creating a second population.
	var remote := Vector3(686., 1.25, -734.)
	forest.stream_ground(remote)
	await physics_frame
	copy._stream(remote, 0)
	var pinned := copy.active.filter(func(a): return a.tracked)
	check(pinned.size() == 1 and V.describe(pinned[0]).id == tracked_id, "Continued resident survives distance streaming")
	for a in pinned:
		a.tracked = false
	copy._stream(remote, 0)
	check(not copy.active.any(func(a): return V.describe(a).id == tracked_id), "Recovered animal streams normally")
	var far := copy.save_state()
	check(not far.nearby.is_empty() and Wild.valid_state(far), "Remote save")
	var visitor := Wild.new()
	forest.add_child(visitor)
	visitor.set_physics_process(false)
	visitor.setup(forest)
	visitor.restore_state(bytes_to_var(var_to_bytes(far)))
	visitor._stream(remote, 0)
	var keys := {}
	for site in visitor.sites:
		var site_key := Vector2i(site.kind, site.index)
		check(not keys.has(site_key), "Duplicated restored site")
		keys[site_key] = true
	check(visitor._known.size() == copy._known.size(), "Lost remote families")
	var key: Vector2i = restored.families.keys()[0]
	restored.families[key] = PackedFloat64Array([NAN, 0., 0.])
	check(not Wild.valid_state(restored), "Accepted malformed position")
	if not failures:
		print("PASS all 123 mass profiles, morph premiums, identity, age, placement and memory after load")
	quit(1 if failures else 0)
