extends "test_bloom.gd"
## Exercise the forest score path with a live actor of every species.
## Input, saves, river residents and collection are covered by test_bloom.
const H := Animal.H


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	session.equip(0)
	var encounter = session.encounter
	encounter.set_process(false)
	# Resolve each sample independently without accumulating bodies or saves.
	encounter.changed.disconnect(session._encounter_changed)
	encounter.falling.disconnect(session.haul.begin_fall)
	var completed := 0
	for kind in H.IDS.size():
		var a := stage(kind)
		if not a:
			check(false, "Could not stage " + H.NAMES[kind])
			continue
		world.wildlife.active.append(a)
		var row := Trade.Value.describe(a)
		var maximum := Trade.max_health(row.grams)
		var color: int = session.bloom.mark(row.id, 0)
		var score: int = SCORE[color]
		check(encounter.bloom_pulse(a, "other", score) == 0 and book.tracks.is_empty(), "Stale " + row.name)
		var loss: int = encounter.bloom_pulse(a, row.id, score)
		var trail: Dictionary = encounter.track_for(row.id)
		check(loss == mini(score, ceili(maximum)), "Displayed change " + row.name)
		if trail:
			var expected := maxf(0., maximum - score)
			check(is_equal_approx(trail.health * maximum, expected), "Remaining HP " + row.name)
			check(trail.ready == (expected == 0.) and a.dead == trail.ready, "Outcome " + row.name)
			check(book.sightings[kind].count == int(trail.ready), "Journal " + row.name)
			completed += 1
			encounter._release(trail)
		world.wildlife.active.erase(a)
		a.free()
	check(completed == H.IDS.size(), "Missing encounters")
	if not failures:
		print("PASS Bloom score, outcome and journal for %d forest species" % completed)
	quit(int(failures > 0))


func stage(kind: int) -> Animal:
	for i in 6:
		var a := Animal.new()
		a.staged = true
		world.wildlife.add_child(a)
		var z := 24. - 4. * i
		var spot: Vector3 = world.floor_point(-30.8 + 3. * i, .47)
		if kind in H.AQUATIC:
			spot = Vector3(world.river_x(z), 0., z)
		if a.setup(world, kind, spot, 911 + kind, 0):
			return a
		a.free()
	return null
