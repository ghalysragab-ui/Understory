extends "test_life.gd"
## A real party in a controlled patch. Save in mid-gestation and compare
## the child with a second uninterrupted simulation, including appearance.

func run():
	root.add_child(forest)
	var wild := forest.wildlife
	var site := Wildlife.Site.new()
	site.kind = H.GORILLA
	site.anchor = AT
	while not H.occupied(site.kind, site.index, 0, wild.population_seed):
		site.index += 1
	wild._settle(site, 0)
	wild._awake.append(site)
	var key := Vector2i(H.GORILLA, site.index)
	var start := site.residents.size()
	check(start >= 3, "No founding troop")
	if failures:
		quit(1)
		return
	for step in 1200:
		forest.clock.elapsed_days += .125
		wild._update_family(site, forest.clock.elapsed_days)
		if site.nest.due > 0.:
			break
	check(site.nest.due > 0., "Mature adults did not pair")
	var mother := site.nest.mother
	var father := site.nest.father
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(wild.save_state()))
	check(Wildlife.valid_state(snapshot), "Pregnancy saves")
	var damaged := snapshot.duplicate(true)
	damaged.nests[key][3] = 5.
	check(not Wildlife.valid_state(damaged), "Reject corrupt scale")
	var backup := Clearing.new()
	root.add_child(backup)
	backup.clock.elapsed_days = forest.clock.elapsed_days
	backup.wildlife.restore_state(snapshot)
	backup.wildlife._resume_nearby()
	var second: Wildlife.Site = backup.wildlife._known[key]
	check(second.nest.due == site.nest.due and second.nest.mother == mother, "Same pregnancy on Continue")
	forest.clock.elapsed_days = site.nest.due + .16
	backup.clock.elapsed_days = forest.clock.elapsed_days
	for world in [forest, backup]:
		var resident: Wildlife.Site = world.wildlife._known[key]
		world.wildlife._update_family(resident, world.clock.elapsed_days)
		check(resident.residents.size() == start + 1, "Live birth on both paths")
		var child: Animal = resident.residents.back()
		check(child.young and child.life.mother == mother and child.life.father == father, "Real offspring")
		check(child.party == resident.residents[0].party and child.leader == resident.residents[0], "Child joined troop")
		check(child.party.members.count(child) == 1 and world.wildlife._homes[child] == resident, "Registered once")
		var state: Dictionary = world.wildlife.save_state()
		check(Wildlife.valid_state(state), "Family remains saveable")
		check(not world.wildlife._update_family(resident, world.clock.elapsed_days), "No repeat in held time")
	var one: Animal = site.residents.back()
	var two: Animal = second.residents.back()
	check(one.life.individual == two.life.individual and one._traits == two._traits and one.size == two.size, "Consistent sibling roll")
	print("Birth day ", forest.clock.elapsed_days, " troop ", start, " to ", site.residents.size(), " scale ", one.life.frame)
	backup.free()
	if not failures:
		print("PASS wild birth, family membership, pregnancy saves, appearance and no repeats")
	quit(1 if failures else 0)
