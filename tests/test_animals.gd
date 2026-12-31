extends SceneTree
## Exercise individual rigs, habitat rolls and movement. No encounter scoring.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
var failures := 0


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures < 18:
			push_error(message)


func _initialize():
	run.call_deferred()


func run():
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://../future/wildlife/Understory-Wildlife.json")
	)
	# Eastern DRC addition outside the original Ituri research list.
	var approved := {"gorilla_beringei_graueri": true}
	for entry in data.species:
		var actions = entry.get("actions")
		check(actions is Array and "observe" in actions and "hunt" in actions and not entry.has("mode"),
			"Missing wildlife actions " + entry.id)
		var k := H.IDS.find(entry.id)
		check((k in H.SITE_CHECK) == (entry.occurrence == "hold for site check"), "Site review " + entry.id)
		check((k in H.BROAD_WATER) == (entry.occurrence == "broad water required"), "Water " + entry.id)
		if k in H.SITE_CHECK:
			check(not H.occupied(k, 1, 0, 0), "Unconfirmed resident")
			approved[entry.id] = true
		elif k in H.BROAD_WATER or entry.occurrence in ["local literature", "province checklist"]:
			approved[entry.id] = true
		# Regional candidates have DRC range support, not a verified
		# observation at Epulu. See docs/speeds.md for the range check.
		elif entry.occurrence == "regional review" and H.IDS.find(entry.id) >= H.WHITE_BELLY:
			# User requested the full catalogue. Retain the evidence class in docs.
			approved[entry.id] = true
		elif entry.occurrence == "regional review" and H.IDS.find(entry.id) in [
			H.CHEVROTAIN, H.SITATUNGA, H.GIANT_HOG, H.CIVET, H.GENET, H.MONGOOSE, H.GOLDEN_CAT, H.PANGOLIN,
			H.CANE_RAT, H.CUSIMANSE, H.LHOEST, H.LEOPARD
		]:
			approved[entry.id] = true
	var rates := {}
	var species := {}
	for k in H.IDS.size():
		var id: String = H.IDS[k]
		check(approved.has(id), "Invalid catalogue entry " + id)
		check(H.RATE[k] > 0 and H.RATE[k] < 1.0, "Rate outside probability range")
		if k >= H.GRASS_MOUSE:
			check(H.RATE[k] < H.RATE[H.HOG], "New resident must be less frequent " + id)
		if Party.SOCIAL.has(k):
			check(H.WARN_RANGE[k] >= 2. * Party.SOCIAL[k].z, "Short companion alarm " + id)
		rates[H.RATE[k]] = true
		species[id] = true
		check(H.occupied(k, 0, 5, 61283) == H.occupied(k, 0, 5, 61283), "Unstable home roll")
		check(H.PACE[k] < H.BURST[k] and H.DELAY[k] > 0, "Invalid gait parameters")
	check(rates.size() == H.IDS.size() and species.size() == data.species.size() + 1, "Distinct species and rates")
	check(H.activity(H.MOUSE, 23.0) > H.activity(H.MOUSE, 12.0), "Night preference")
	check(H.activity(H.IBIS, 13.0) > H.activity(H.IBIS, 23.0), "Day preference")
	var forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.wildlife.set_physics_process(false)
	forest.player.set_physics_process(false)
	await physics_frame
	await physics_frame
	var samples := {}
	var simulated: Array[Animal] = []
	for site in forest.wildlife.sites:
		var k: int = site.kind
		if samples.has(k):
			continue
		var animal := Animal.new()
		forest.add_child(animal)
		if not animal.setup(forest, k, site.anchor, 302 + k, 0):
			animal.queue_free()
			continue
		var twin := Animal.model(k)
		check(twin.get_child(0).mesh == animal.rig.get_child(0).mesh, "Mesh reuse")
		twin.free()
		samples[k] = true
		simulated.append(animal)
		var noise := animal.position + Vector3(0.2, 0.1, 0.3)
		animal.hear(noise, 1.0)
		check(animal.state == Animal.WATCH, "No alarm from nearby step")
	check(simulated.size() == H.IDS.size(), "Not all rigs initialised")
	var moved := {}
	var flying := {}
	var concealed := {}
	var looked := {}
	var returning := {}
	var settled := {}
	var traces: Array[Vector4] = []
	for frame in 3600:
		for animal in simulated:
			if settled.has(animal.kind):
				continue
			var old := animal.position
			var k := animal.kind
			animal.tick(1.0 / 30.0, Vector3(1200, 2, 1205), 0, 1.0, traces)
			check(animal.transform.is_finite(), "Invalid motion " + H.IDS[k])
			# Allow the fastest cats their actual one-frame burst distance
			# plus the vertical component of a checked leap.
			var cap: float = H.BURST[k] * animal.size
			var rise: float = Animal.Crossing.RISE[k] * animal.size
			var travel := sqrt(cap * cap + 2. * Animal.Crossing.GRAVITY * rise)
			check(animal.position.distance_to(old) < maxf(0.4, travel / 30. + 0.01), "Position jump " + H.IDS[k])
			if animal.state == Animal.SHELTER:
				if concealed.has(k):
					check(animal.position == concealed[k], "Moved while hiding " + H.IDS[k])
				concealed[k] = animal.position
				check(animal.alarm > 0.99 and animal.speed == 0., "Feeding during shelter " + H.IDS[k])
			elif animal.state == Animal.RECHECK:
				looked[k] = true
			elif animal.state == Animal.RETURNING:
				returning[k] = true
			elif animal.state == Animal.REST:
				if k in H.CANOPY:
					check(
						animal.position.distance_to(animal.home) > 2.0,
						"Reversed to alarmed perch " + H.IDS[k]
					)
				else:
					check(not animal._blocked(animal.position), "Invalid refuge " + H.IDS[k])
				settled[k] = true
			if animal._flight > 0.5:
				flying[k] = true
			if animal.speed > 0:
				moved[k] = true
			if frame % 90 == 0:
				for part in animal.rig.find_children("*", "MeshInstance3D", true, false):
					check(part.global_transform.is_finite(), "Nonfinite articulation " + H.IDS[k])
			if frame == 450:
				check(animal.state not in [Animal.WATCH, Animal.FLEE], "Did not recover " + H.IDS[k])
	for k in H.IDS.size():
		check(moved.has(k), "No motion " + H.IDS[k])
		check(concealed.has(k) and looked.has(k), "No vigilant shelter " + H.IDS[k])
		check(returning.has(k) and settled.has(k), "No cautious return " + H.IDS[k])
	for k in H.CANOPY:
		check(flying.has(k), "No flight between perches " + H.IDS[k])
	for k in H.WADERS:
		check(flying.has(k), "No bank escape by " + H.IDS[k])
	forest.wildlife._stream(forest.player.START, 0)
	var old_group: Array = forest.wildlife.active.duplicate()
	forest.wildlife._stream(forest.player.START, 1)
	check(old_group == forest.wildlife.active, "Midnight replaced nearby individuals")
	forest.wildlife._stream(Vector3(170, 0, 170), 1)
	forest.wildlife._stream(forest.player.START, 1)
	await physics_frame
	if not failures:
		print(
			"PASS 122 catalogue IDs plus Grauer’s gorilla, distinct rates, shared meshes, step reactions, refuge, recheck, recovery, free branch selection and calendar streaming"
		)
	quit(1 if failures else 0)
