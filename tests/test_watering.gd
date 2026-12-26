extends SceneTree
## Use the rendered basin's own shoreline and tick a family through arrival.
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const H := preload("res://fauna/habitats.gd")
const Water := preload("res://fauna/watering.gd")
const River := preload("res://fauna/river_life.gd")
const FAR := Vector3(500., 5., 500.)
var traces: Array[Vector4]
var failures := 0
var forest


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		push_error(message)
		failures += 1


func staged(kind: int, at: Vector3, index := 0) -> Animal:
	var a := Animal.new()
	forest.add_child(a)
	at = forest.surface_point(at)
	check(a.setup(forest, kind, at, 1713 + index, 0), "Could not place " + H.IDS[kind])
	a.position = at
	a.home = at
	a._target = at
	a._hunger = .08
	a.mind.needs.thirst = .97
	a._wait = .05
	return a


func run():
	seed(61283)
	forest = load("res://walk.tscn").instantiate()
	forest.wildlife.population_seed = 61283
	root.add_child(forest)
	forest.player.set_physics_process(false)
	forest.wildlife.set_physics_process(false)
	forest.river_life.set_physics_process(false)
	forest.weather.select_preset(5)
	forest.weather._process(8.)
	await physics_frame
	forest.clock.select_preset(1)
	forest.clock.advance(3.)
	herd()
	pond()
	profiles()
	if not failures:
		print(
			"PASS river visits, pool detection, drink poses, lookouts, rhythm, risk and species preferences"
		)
	quit(1 if failures else 0)


func herd():
	var members: Array[Animal]
	for i in 3:
		var z := 10. + (i - 1.) * 2.52
		members.append(
			staged(H.BUFFALO, Vector3(forest.river_x(z) + forest.half_width(z) + 2.3, 0., z), i)
		)
	Party.new().start(members)
	var visitors := {}
	var bouts := 0
	var watching := false
	var touched := false
	for j in 552:
		var at_water := 0
		var high := 0
		for a in members:
			var before := a.mind.needs.dip
			a.tick(.033, FAR, 0., 1., traces)
			if a.mind.needs.dip > .96:
				visitors[a.rank_in_party] = true
				if before <= .96:
					bouts += 1
					for hoof in a.rig._hooves:
						var distance := INF
						for point: Vector3 in hoof.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
							var world: Vector3 = hoof.to_global(point)
							distance = minf(distance, world.y - forest.surface_point(world).y)
						check(
							distance > -.05 and distance < .021,
							"Suspended or buried hoof: %s" % distance
						)
				at_water += 1
				var nose: Vector3 = a.mind._head.to_global(Water.MUZZLE[a.kind])
				if absf(nose.y) < .09 and forest.surface_point(nose).y <= 0.:
					touched = true
			elif a.party.lookout(a) and a.mind.needs.dip < .18:
				high += 1
		watching = watching or (at_water > 0 and high > 0)
	print(
		"Buffalo visitors ",
		visitors.size(),
		" bouts ",
		bouts,
		" sentinel ",
		watching,
		" contact ",
		touched
	)
	check(
		visitors.size() >= 2 and bouts >= 4, "The herd did not lower their heads in distinct sips"
	)
	check(watching, "No adult kept watch at the bank")
	check(touched, "The muzzle never reached water level")
	for a in members:
		a.free()


func pond():
	var a := staged(H.HOG, Vector3(-36., 0., 70.))
	var stand := a.mind.needs.bank(a)
	check(stand.is_finite() and stand.x < -14., "Missed the nearer pond")
	check(a.mind.needs.lip.y < 0. and stand.y >= -.015, "Need a safe stance beside water")
	a.free()


func profiles():
	for kind: int in [
		H.BONGO, H.HOG, H.GIANT_HOG, H.ELEPHANT, H.BABOON, H.CIVET, H.LEOPARD, H.BUFFALO
	]:
		var actor := staged(kind, Vector3(18., 0., 23.))
		var morning := kind in [H.BONGO, H.BUFFALO]
		var noon := kind in [H.ELEPHANT, H.BABOON]
		forest.clock.hour = 7. if morning else (14. if noon else 22.)
		var high := Water.preference(actor)
		forest.clock.hour = 1. if morning or noon else 12.
		check(high > Water.preference(actor), "No daily preference " + H.IDS[kind])
		if kind == H.BUFFALO:
			var feet := actor.mind.needs.bank(actor)
			check(feet.is_finite(), "Could not select a drinking place")
			var threat := River.Resident.new()
			forest.add_child(threat)
			threat.hippo = true
			threat.position = actor.mind.needs.lip
			forest.river_life.active.append(threat)
			actor.position = feet
			actor.mind._set_goal(actor.Mind.DRINK, feet, 10.)
			actor.mind.needs.settle(actor, .1)
			check(actor.mind.purpose != actor.Mind.DRINK, "Danger ignored while drinking")
			forest.river_life.active.erase(threat)
			threat.rig.free()
			threat.free()
		actor.free()
