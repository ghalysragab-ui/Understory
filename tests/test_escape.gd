extends SceneTree
## Staged encounters on an open bank, in shallow water and in flight.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const AnimalSite := preload("res://fauna/wildlife.gd").Site
const FAR := Vector3(500, 5, 500)
const DT := 1. / 30.
var shore := preload("test_decisions.gd").Shore.new()
var traces: Array[Vector4] = []
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 8:
			push_error(message)


func resident(kind: int, at: Vector3, seed_id := 6801) -> Animal:
	var a := Animal.new()
	shore.add_child(a)
	check(a.setup(shore, kind, at, seed_id, 0), "Resident " + H.IDS[kind])
	return a


func run() -> void:
	root.add_child(shore)
	await physics_frame
	await physics_frame
	ground()
	companions()
	water()
	flight()
	recovery()
	if not failures:
		print("PASS Wildlife flinch, extended flight, repeated alarms, group, water and calendar recovery across Continue")
	quit(1 if failures else 0)


func ground() -> void:
	var a := resident(H.DUIKER, Vector3(125, .4, 100))
	var at := a.position
	var observer := at + Vector3.FORWARD * 5.
	a.react_to_encounter(observer, 10.)
	check(a.state == Animal.WATCH and a._threat == observer, "Immediate alarm")
	a.tick(.09, FAR, 0., 1., traces)
	check(a.rig.rotation.length() > .05 and a.position == at, "Brief flinch stays in place")
	var peak := 0.
	var sway := 0.
	for i in 130:
		a.tick(DT, FAR, 0., 1., traces)
		peak = maxf(peak, a.speed)
		if i > 30:
			sway = maxf(sway, absf(a.rig.rotation.z))
	check(a.state == Animal.FLEE and a._feeding == 0., "Keeps moving when out of sight")
	check(a.position.distance_to(observer) > 20. and peak > 6., "Sustained retreat")
	check(sway > .015 and sway < .06, "Subtle motion tied to running")
	var first := a._wait
	var before := a.position
	a.react_to_encounter(observer, 14.)
	a.react_to_encounter(observer, 4.)
	check(a.position == before and a._wait > first + 2., "Extend without teleport or shortening")
	check(a.save_alarm().run >= 14., "Extended flight survives a snapshot")
	a.end_encounter()
	a.end_encounter()
	check(a.rig.rotation.is_zero_approx() and a.state == Animal.FLEE, "Clear pose, keep alarm")
	a._rest()
	a.react_to_encounter(FAR, 5.)
	check(a.state == Animal.WATCH, "Fresh encounter can flush a shelter")
	a.resume_after(30.)
	check(a.rig.rotation.is_zero_approx() and a._encounter_left == 0., "No stale pose after sleep")
	a.free()


func companions() -> void:
	var a := resident(H.GUINEAFOWL, Vector3(20, .4, -60))
	var b := resident(H.GUINEAFOWL, Vector3(21, .4, -60), 6802)
	a.group = [a, b]
	b.group = a.group
	a.react_to_encounter(a.position + Vector3.FORWARD * 4., 6.)
	check(b.state == Animal.REST and b._warning_in > 0., "Delayed warning")
	for i in 30:
		a.tick(DT, FAR, 0., 1., traces)
		b.tick(DT, FAR, 0., 1., traces)
	check(b.state in [Animal.WATCH, Animal.FLEE], "Nearby flock reacts")
	check(b._encounter_left == 0., "Companions retain their own behaviour")
	a.free()
	b.free()


func water() -> void:
	var fish := resident(H.EPULU, Vector3.ZERO)
	fish.recover_for(7.)
	check(fish._limp == 0., "No ground gait applied to a swimmer")
	fish.react_to_encounter(fish.position + Vector3.UP, 4.)
	for i in 130:
		fish.tick(DT, FAR, 0., 1., traces)
		check(fish._acceptable(fish.position), "Fish stays submerged")
	check(fish.home.distance_to(fish.position) > .5, "Swims away")
	check(fish.rig.rotation.is_zero_approx(), "Pose clears on its own")
	fish.free()


func flight() -> void:
	var bird := resident(H.IBIS, Vector3(8, .4, 20))
	bird.react_to_encounter(bird.position + Vector3.LEFT, 6.)
	var destination := Vector3.INF
	for i in 220:
		bird.tick(DT, FAR, 0., 1., traces)
		if bird._arc > .15 and not destination.is_finite():
			destination = bird._target
			bird.react_to_encounter(bird.position + Vector3.RIGHT, 9.)
			check(bird._target == destination, "Repeat reaction respects current flight")
		if destination.is_finite() and bird._arc == 0.:
			break
	check(destination.is_finite() and bird.position.is_equal_approx(destination), "Safe landing")
	bird.free()


func recovery() -> void:
	var wood := preload("test_life.gd").Clearing.new()
	root.add_child(wood)
	var wild := wood.wildlife
	var site := AnimalSite.new()
	site.kind = H.DUIKER
	site.anchor = Vector3(21., .4, 13.)
	while not H.occupied(site.kind, site.index, 0, wild.population_seed):
		site.index += 1
	wild._settle(site, 0)
	wild._awake.append(site)
	var a := site.residents[0]
	a.recover_for(12.)
	var full := a.life.limp_at(0.)
	check(full == 1., "Starts with a shorter step")
	wood.clock.select_preset(1)
	wood.clock.advance(5400.)
	check(a.life.limp_at(wood.clock.elapsed_days) == full, "Light presets do not age a resident")
	a.state = Animal.FLEE
	a._budget = 80.
	a._wait = 10.
	a._target = a.position + Vector3.FORWARD * 80.
	a.rotation.y = 0.
	var top: float = H.BURST[a.kind] * a.natural_size
	a.speed = top
	var peak_dip := 0.
	for i in 20:
		a.tick(DT, FAR, 0., 1., traces)
		peak_dip = maxf(peak_dip, absf(a.rig.rotation.z))
	check(peak_dip > .02 and a.speed < top, "Ground gait and speed change together")
	wood.clock.toggle_cycle()
	wood.clock.advance(6. * wood.clock.DAY_SECONDS)
	a.tick(DT, FAR, 0., 1., traces)
	check(is_equal_approx(a._limp, .5), "Gradual improvement over calendar days")
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(wild.save_state()))
	check(wild.valid_state(snapshot) and snapshot.recoveries.size() == 1, "Saved recovery")
	var next := preload("test_life.gd").Clearing.new()
	root.add_child(next)
	next.clock.elapsed_days = wood.clock.elapsed_days
	next.wildlife.restore_state(snapshot)
	next.wildlife._resume_nearby()
	var b := next.wildlife._awake[0].residents[0]
	check(b.life.individual == a.life.individual and b._limp == a._limp, "Continue keeps gait")
	next.clock.elapsed_days = 12.
	b.tick(DT, FAR, 0., 1., traces)
	check(b._limp == 0. and b.rig.rotation.is_zero_approx(), "Full recovery")
	check(next.wildlife.save_state().recoveries.is_empty(), "Expired intervals omitted")
	snapshot.recoveries[snapshot.recoveries.keys()[0]] = Vector2(5., 1.)
	check(not wild.valid_state(snapshot), "Reject negative duration")
	snapshot.erase("recoveries")
	check(wild.valid_state(snapshot), "Legacy wildlife saves still valid")
	wood.free()
	next.free()
