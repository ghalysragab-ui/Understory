extends "test_hunting.gd"
## Real controller and clearance on the existing hunting fixture. Place a
## screen on one side of the clearing and leave the other side open.


func run():
	var leaf := START + Vector3.FORWARD.rotated(Vector3.UP, .68) * 1.8
	wood.flora.plant(Flora.GINGER, leaf, 1., 0.)
	root.add_child(wood)
	await physics_frame
	await physics_frame
	screened()
	detection(leaf)
	mobile_hunters()
	crossing()
	partners()
	coiled()
	fishers()
	out_of_range()
	if not failures:
		print("PASS screened stalking, lateral pursuit, stale evidence, chimp roles, single strikes and abandoned sprints")
	quit(1 if failures else 0)


func screened():
	for kind in [H.LEOPARD, H.GOLDEN_CAT]:
		var cat := resident(kind, START)
		var prey := resident(H.BLUE_DUIKER, START + Vector3.FORWARD * 5.)
		cat.mind.observe(cat)
		check(cat.mind.hunt.quarry == prey and not cat.mind.hunt.rushing, "No stalking")
		cat._depart(false)
		check(cat.mind.goal.x < START.x - 1., "Ignored screen")
		check(cat._target.x < START.x and cat._target.z < START.z, "Did not walk into cover")
		check(cat.mind.hunt.seen == prey.position, "Confused approach with sighting")
		prey.position += Vector3.LEFT * 21.
		cat._age += .95
		cat.mind.plan(cat)
		check(cat.mind.goal == START + Vector3.FORWARD * 5., "Kept flanking a stale sighting")
		clear()


func detection(leaf: Vector3):
	var cat := resident(H.LEOPARD, leaf)
	var deer := resident(H.BAY, leaf + Vector3.FORWARD * 5.1)
	deer.rotation.y = PI
	cat.mind.observe(cat)
	check(cat.mind.purpose == cat.Mind.STALK and not cat.mind.hunt.rushing, "No approach")
	check(deer.mind._attention(deer, cat._ear()), "Outside the observer's field of view")
	deer.mind.observe(deer)
	check(deer.state == deer.REST, "Screen did not conceal slow stalker")
	cat.mind.hunt.rushing = true
	deer._age += 1.
	deer.mind.observe(deer)
	check(deer.state == deer.WATCH, "Rush did not break cover")
	cat.mind.hunt.rushing = false
	var nearby := resident(H.BAY, leaf + Vector3.FORWARD * 1.65)
	nearby.mind.observe(nearby)
	check(nearby.state == nearby.WATCH, "Close stalker hidden by one plant")
	clear()


func mobile_hunters():
	var pairs := {
		H.GIANT_GENET: H.MOUSE, H.MAMBA: H.SKINK, H.GREEN_SNAKE: H.SKINK,
		H.WATER_SNAKE: H.PUDDLE, H.COBRA: H.MOUSE, H.MONITOR: H.SKINK,
		H.GENET: H.MOUSE, H.CIVET: H.MOUSE, H.MONGOOSE: H.MOUSE,
		H.LEOPARD: H.BAY, H.GOLDEN_CAT: H.RAT,
	}
	for kind in pairs:
		var a := resident(kind, START)
		var hunt := a.mind.hunt
		var reach: float = hunt.PROFILE[kind].y * .78
		var prey := resident(pairs[kind], START + Vector3.FORWARD * reach)
		a._hunger = .09
		a.mind.observe(a)
		check(not hunt.rushing, "Full hunter rushed " + H.IDS[kind])
		a._hunger = .99
		a._age += 1.
		a.mind.observe(a)
		check(hunt.quarry == prey and hunt.rushing, "No chase " + H.IDS[kind])
		prey.position.x += .1
		a._age += .16
		a.mind.observe(a)
		check(a.mind.goal.x > prey.position.x, "No lead " + H.IDS[kind])
		check(a.mind.goal.distance_to(prey.position) <= .48 * reach, "Overreach " + H.IDS[kind])
		a._notice(START + Vector3.BACK)
		check(not hunt.rushing and hunt.quarry == null, "Uninterruptible " + H.IDS[kind])
		clear()


func crossing():
	var cat := resident(H.LEOPARD, START)
	var prey := resident(H.BAY, START + Vector3.FORWARD * 2.8)
	var hunt := cat.mind.hunt
	cat.mind.observe(cat)
	check(cat.mind.goal == prey.position, "Predicted from a single sighting")
	prey.position.x += .45
	cat._age += .15
	cat.mind.observe(cat)
	var last := prey.position
	cat._depart(false)
	var lead := cat.mind.goal.x - last.x
	check(lead > .15 and cat._target.x > last.x, "Did not lead a crossing duiker")
	prey.position.x -= .45
	cat._age += .15
	cat.mind.observe(cat)
	var reversed := cat.mind.goal.x - prey.position.x
	check(reversed < 0. and absf(reversed) < lead * .4, "Committed fully to a sudden reversal")
	last = hunt.seen
	var intercept := hunt.destination(cat)
	prey.position += Vector3.RIGHT * 20.
	cat.mind.plan(cat)
	check(cat.mind.goal == intercept and hunt.seen == last, "Followed an unseen turn")
	cat._age += .72
	cat.mind.update(cat, .72)
	check(not hunt.rushing and hunt.rest > 0. and hunt.quarry == null, "Lost sight without stopping")
	check(cat.mind.inspection > 0. and cat.state == cat.REST, "No search at last heading")
	clear()


func partners():
	var leader := resident(H.CHIMP, START + Vector3.LEFT * .9)
	var helper := resident(H.CHIMP, START + Vector3.RIGHT * .9)
	Party.new().start([leader, helper])
	var prey := resident(H.LHOEST, START + Vector3.FORWARD * 2.8, true)
	# Recruitment is covered by test_hunting. Here both adults have accepted.
	for a in [leader, helper]:
		a.mind.hunt.sight(a, prey, true)
		a._age += .15
	prey.position.x += .2
	for a in [leader, helper]:
		a.mind.hunt.sight(a, prey)
	var direct := leader.mind.goal.distance_to(prey.position)
	var flank := helper.mind.goal.distance_to(prey.position)
	check(direct > .1 and flank > 1.35 * direct, "Companion did not cut across the trail")
	clear()


func coiled():
	for kind in [H.VIPER, H.PYTHON]:
		var snake := resident(kind, START)
		var rat := resident(H.RAT, START + Vector3.FORWARD * .31)
		snake.mind.observe(snake)
		check(snake.mind.hunt.rushing and snake.mind.inspection > 0., "No committed strike")
		rat.position.z -= 1.9
		for i in 9:
			snake.tick(1. / 30., FAR, 0., 1., traces)
		check(snake.mind.hunt.rest > 0. and snake.position == START, "Pursued after a missed strike")
		rat.position.z += 1.9
		for i in 10:
			snake.tick(1. / 30., FAR, 0., 1., traces)
		check(not rat.dead and not snake.mind.hunt.rushing, "Second bite during recovery")
		clear()


func fishers():
	var shore := preload("test_decisions.gd").Shore.new()
	root.add_child(shore)
	var bank := Vector3(4., 0., 2.)
	for kind in [H.GOLIATH, H.PURPLE, H.SADDLE, H.DARTER]:
		var bird := Animal.new()
		var fish := Animal.new()
		shore.add_child(bird)
		shore.add_child(fish)
		check(bird.setup(shore, kind, bank, 2234, 0), "Wader placement")
		check(fish.setup(shore, H.EPULU, Vector3(3., -.24, 2.), 1741, 0), "Barb placement")
		bird.position = bank
		bird._hunger = .93
		bird.rotation.y = PI * .5
		fish.position = Vector3(3.75, -.065, 2.)
		shore.wildlife.active.append_array([bird, fish])
		bird.mind.observe(bird)
		check(bird.mind.hunt.rushing, "No bill strike for " + H.IDS[kind])
		fish.position = Vector3(1.9, -.35, 2.)
		for i in 9:
			bird.tick(1. / 30., FAR, 0., 1., traces)
		check(bird.mind.hunt.rest > 0. and bird.position == bank, "Bird followed a diving fish")
		check(not fish.dead, "Captured submerged fish out of reach")
		shore.wildlife.active.clear()
		bird.free()
		fish.free()
	shore.free()


func out_of_range():
	var cat := resident(H.GOLDEN_CAT, START)
	var rat := resident(H.RAT, START + Vector3.FORWARD * 2.)
	cat.mind.observe(cat)
	var hunt := cat.mind.hunt
	# Use the last two sightings in an exhausted sprint.
	for i in 20:
		cat._age += minf(.14, hunt.deadline - .22 - cat._age)
		hunt.sight(cat, rat)
		if cat._age >= hunt.deadline - .22:
			break
	cat._age += .16
	rat.position.z -= .35
	hunt.sight(cat, rat)
	check(hunt.rest > 0. and not rat.dead and not hunt.rushing, "Spent an impossible sprint")
	clear()
