extends SceneTree
## Exercise identity, development, food learning and removal with the same
## calendar, party and wildlife objects as the running game.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Life := preload("res://fauna/life.gd")
const Party := preload("res://fauna/party.gd")
const F := preload("res://fauna/forage.gd")
const Wildlife := preload("res://fauna/wildlife.gd")
const Clock := preload("res://environment/forest_clock.gd")
const Flora := preload("res://forest/flora.gd")
const AT := Vector3(21., .4, 13.)
var failures := 0


class Clearing:
	extends Node3D
	var flora := Flora.new()
	var wildlife := Wildlife.new()
	var clock := Clock.new()
	var weather := {"rain": 0.}

	func _ready():
		add_child(flora)
		flora.finish()
		add_child(wildlife)
		wildlife.forest = self
		wildlife.set_physics_process(false)
		wildlife.add_child(wildlife.voices)
		wildlife.foraging = F.new()
		wildlife.add_child(wildlife.foraging)
		wildlife.foraging.setup(self)
		wildlife.population_seed = 721

	func height_at(_x: float, _z: float) -> float:
		return .4

	func path_distance(_x: float, _z: float) -> float:
		return 2.


var forest := Clearing.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 14:
			push_error(label)


func run():
	root.add_child(forest)
	await physics_frame
	await physics_frame
	var rng := RandomNumberGenerator.new()
	for k in H.IDS.size():
		var life := Life.new(321 + k, 0., 0.)
		var start := life.scale_at(k)
		life.advance(k, Life.DAYS[k] * .5)
		var mid := life.scale_at(k)
		life.advance(k, Life.DAYS[k] + .1)
		check(start < mid and mid < 1. and life.scale_at(k) == 1., "Development " + H.IDS[k])
		for i in 50:
			var social: bool = Party.SOCIAL.has(k)
			check((Party.count(k, rng) > 1) == social, "Inconsistent party draw")
	await troop()
	if failures == 0:
		print(
			"PASS growth curves for all species, sex, shared observations, blind spots, safety, mortality and identity across dates"
		)
	quit(1 if failures else 0)


func troop():
	var wild := forest.wildlife
	var site := Wildlife.Site.new()
	site.kind = H.CHIMP
	site.anchor = AT
	while not H.occupied(site.kind, site.index, 0, wild.population_seed):
		site.index += 1
	wild._settle(site, 0)
	check(site.residents.size() >= 3, "Chimp family placement")
	if site.residents.size() < 3:
		return
	var mother := site.residents[0]
	var companion := site.residents[1]
	var child: Animal = site.residents.back()
	check(mother.female and not companion.female and child.young, "Family structure")
	var id := child.life
	var markings := child._traits
	var sex := child.female
	var initial := child.size
	var clock := forest.clock
	clock.select_preset(2)
	clock.advance(5400.)
	child.grow()
	check(initial == child.size, "Grew on a lighting preset")
	mother.position = AT
	companion.position = AT + Vector3.RIGHT * 3.2
	child.position = AT + Vector3.BACK * 1.2
	companion.rotation.y = PI * .5
	child.rotation.y = 0.
	var wall := StaticBody3D.new()
	var geom := CollisionShape3D.new()
	var trunk := BoxShape3D.new()
	trunk.size = Vector3(.85, 3., .94)
	geom.shape = trunk
	wall.add_child(geom)
	wall.position = AT + Vector3(1.6, 1., 0.)
	forest.add_child(wall)
	await physics_frame
	await physics_frame
	var council := mother.party.council
	mother.mind.meal = F.NAMES[F.FIG]
	mother.feeding_started.emit()
	check(council.maps.has(child.life.individual), "Youngster didn't learn")
	check(not council.maps.has(companion.life.individual), "Learned through solid wood")
	var tree = council.maps[child.life.individual][0]
	check(tree.food == F.FIG and tree.ready > 90., "No recovery estimate")
	child._hunger = .8
	child.position = AT + Vector3.FORWARD * 4.1
	check(not council.decide(child), "Came back before fruit recovery")
	wild.foraging._process(115.)
	check(council.decide(child) and child.mind.goal == tree.at, "Forgot productive tree")
	council.remember(child, tree.at)
	check(not council.decide(child), "Returned to danger")
	check(child._avoidance(tree.at) > .6 and companion._avoidance(tree.at) < .1, "Threat knowledge leaked")
	wall.queue_free()
	clock.toggle_cycle()
	clock.advance(Clock.DAY_SECONDS * 1.5)
	child.grow()
	check(child.size > initial and child.young, "No natural growth")
	child.nav.blocked(child, child.position)
	check(is_equal_approx(child.nav._shape.radius, child.size * H.WIDTH[child.kind]), "Stale clearance")
	var predator := Animal.new()
	forest.add_child(predator)
	check(predator.setup(forest, H.LEOPARD, AT + Vector3.LEFT * 3., 1942, 0), "Predator setup")
	wild.active.append_array(site.residents)
	wild.active.append(predator)
	var dead_identity := mother.life
	check(wild.capture(predator, mother), "No removal")
	check(
		mother.dead and mother not in site.residents and mother not in wild.active,
		"Captured animal still active"
	)
	check(child.leader == companion and child.party.members[0] == companion, "No adult took over")
	wild._feeding_sites(12.)
	check(wild.remains.is_empty(), "Remains leaked")
	clock.advance(Clock.DAY_SECONDS * 11.)
	# Simulate rediscovery on a later occupied date.
	var later := clock.day
	while not H.occupied(site.kind, site.index, later, wild.population_seed):
		later += 1
	wild._settle(site, later)
	var grown := false
	for a in site.residents:
		check(a.life != dead_identity, "Dead animal returned")
		if a.life == id:
			grown = not a.young and not a.rig.juvenile and a.female == sex and a._traits == markings
			check(a.size > initial and a.maturity == 1., "Wrong mature size")
	check(grown, "Youngster reset, changed sex or lost its pattern")
