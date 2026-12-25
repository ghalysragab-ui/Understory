extends RefCounted
## Low-frequency choices between travel legs. Perception and immediate escape
## always preempt a routine. Nothing here assigns an animal a fixed destination.
const H := preload("res://fauna/habitats.gd")
const DRINKERS := [
	H.BUFFALO,
	H.BONGO,
	H.ELEPHANT,
	H.HOG,
	H.GIANT_HOG,
	H.OKAPI,
	H.BABOON,
	H.LEOPARD,
	H.GOLDEN_CAT,
	H.DUIKER,
	H.BAY,
	H.YELLOW_BACK,
	H.WHITE_BELLY
]
const BASKERS := [H.MONITOR, H.SKINK, H.WATER_SNAKE, H.GREEN_SNAKE, H.MAMBA, H.TORTOISE]
var thirst := .2
var warmth := .5
var rest_due := 0.
var pause := 0.
var backoff := 0.
var crowd := Vector3.ZERO
var wary_until := 0.
var glance := Vector3.INF
var last_report := -100.
var rest_search := -1.


func initialise(a):
	# Stable individual differences without consuming any population draws.
	thirst = .11 + .61 * float(a.life.individual % 97) / 97.
	warmth = .23 + .41 * float(a.life.individual % 71) / 71.


# When its active period ends, a ground animal gets a chance to settle
# under real leaves. A bed is local, optional and never worth losing family.
func find_rest(a) -> bool:
	if (
		a._age < rest_search or a.branches or a.swimmer or a._memory > 0.
		or a.mind.hunt.seen.is_finite() or a.mind.hunt.duration > 0.
		or H.activity(a.kind, a.forest.clock.hour) > .08
		or (a.party and (a.party.separated(a) or a.party.straggler().is_finite()))
	):
		return false
	rest_search = a._age + 54. * a.temper
	if not a.forest.flora:
		return false
	var height: float = H.HEIGHT[a.kind] * a.size * .72
	if a.forest.flora.cover_at(a.position, a.position.y + height) > .4:
		return false
	var spot: Vector3 = a.mind._cover(a)
	if not spot.is_finite() or a._blocked(spot):
		return false
	if a.party and a.leader and spot.distance_to(a.leader.position) > a.party.spacing * 1.6:
		return false
	a.mind._set_goal(a.mind.COVER, spot, clampf(2. * a.position.distance_to(spot) / H.PACE[a.kind], 6., 32.))
	return true


func _temperature(a) -> float:
	var sky = a.forest.weather
	return sky.temperature if "temperature" in sky else 24.


func progress(a, dt: float):
	if a.branches or a.swimmer:
		return
	var exertion := clampf(a.speed / H.BURST[a.kind], 0., 1.)
	pause = maxf(0., pause - dt)
	backoff = maxf(0., backoff - dt)
	rest_due = clampf(
		rest_due + (.047 * exertion - (.012 if a.state == a.REST else 0.)) * dt, 0., 1.
	)
	if a.kind in DRINKERS:
		var heat := smoothstep(24., 36., _temperature(a))
		thirst = minf(1., thirst + dt * (.003 + heat * .005 + .008 * exertion))
	if a.kind in BASKERS:
		var loss: float = (
			.015 * a.forest.weather.rain + .007 * (1. - smoothstep(18., 31., _temperature(a)))
		)
		warmth = clampf(warmth - dt * loss, 0., 1.)


# An alarm from another species merits a glance. It never gives this
# observer the location of a predator, or starts a cascade of fresh calls.
func witness(a, neighbour, distance2: float):
	if a.state != a.REST or a._age - last_report < 4. or distance2 > 32.:
		return
	if neighbour.state != a.FLEE or neighbour.speed < .45 * H.BURST[neighbour.kind]:
		return
	if not a.mind._attention(a, neighbour._ear()):
		return
	last_report = a._age
	wary_until = a._age + 1.85 * a.temper
	glance = neighbour.position
	a.mind.inspection = .65
	a.mind.turn = a._heading(glance - a.position)
	a._wait = maxf(a._wait, .75)
	a.mind.meal = ""
	a.mind.feeding_time = 0.


func bank(a) -> Vector3:
	if not a.forest.has_method("half_width") or not a.forest.has_method("river_x"):
		return Vector3.INF
	var world = a.forest
	var here: Vector3 = a.position
	var side := signf(here.x - world.river_x(here.z))
	if absf(here.x - world.river_x(here.z)) > world.half_width(here.z) + 12.:
		return Vector3.INF
	var best := -INF
	var goal := Vector3.INF
	for offset in [0., -1.7, 1.7, -3.5, 3.5]:
		var z: float = here.z + offset
		var x: float = world.river_x(z) + side * world.half_width(z)
		var lip: Vector3 = a._floor(Vector3(x, 0., z))
		if absf(lip.y) > .095:
			continue
		var feet: Vector3 = a._floor(lip + Vector3.RIGHT * side * maxf(.2, a._reach()))
		if not a._acceptable(feet) or a._avoidance(feet) > .18 or a._blocked(feet):
			continue
		var score := -here.distance_to(feet)
		if a.party:
			score += a.party.fit(a, feet) * 2.
		if score > best:
			best = score
			goal = feet
	return goal


func sun_patch(a) -> Vector3:
	if not a.forest.flora or a.forest.weather.rain > .16:
		return Vector3.INF
	var best := .5
	var goal := Vector3.INF
	for i in 6:
		var line := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4 + a._phase)
		var p: Vector3 = a._floor(a.position + line * (.52 + i * .34))
		if not a._acceptable(p) or p.y < .08 or a._avoidance(p) > .18:
			continue
		var score: float = 1. - a.forest.flora.cover_at(p, p.y + .16)
		if score <= best or a._occluded(p + Vector3.UP * .13, p + Vector3.UP * 6.):
			continue
		goal = p
		best = score
	return goal


func choose(a, food: Vector3) -> bool:
	var m = a.mind
	var rain: float = a.forest.weather.rain
	var heat := smoothstep(29., 36., _temperature(a))
	var utility: float = .23 + .83 * a._hunger if food.is_finite() else .26
	var motive: int = m.APPROACH if food.is_finite() else m.EXPLORE
	var spot := food
	if backoff <= 0. and pause <= 0. and a.kind in DRINKERS and thirst > .59:
		var drink := thirst * (.87 + heat * .38)
		if drink > utility:
			var edge := bank(a)
			if edge.is_finite():
				spot = edge
				motive = m.DRINK
				utility = drink
			else:
				backoff = 9.
	if pause <= 0. and a.kind in BASKERS and warmth < .42 and heat < .82:
		var sun := H.activity(a.kind, a.forest.clock.hour) * (1. - warmth)
		if sun > utility:
			var patch := sun_patch(a)
			if patch.is_finite():
				spot = patch
				motive = m.BASK
				utility = sun
	var safety := maxf(.94 * rest_due, .77 * heat)
	if a.kind not in H.BANK:
		safety = maxf(safety, 1.16 * rain)
	if not a.young and a.party:
		# Adult neighbours make a quiet feeding stop safer. An isolated
		# individual favours cover again until it catches up.
		safety *= .88 if not a.party.separated(a) else 1.15
	if safety > utility and pause <= 0. and a.forest.flora:
		var roof: Vector3 = m._cover(a)
		if roof.is_finite():
			spot = roof
			motive = m.COVER
	if motive == m.EXPLORE:
		return false
	var duration := clampf(2.3 * spot.distance_to(a.position) / H.PACE[a.kind], 6., 34.)
	m._set_goal(motive, spot, duration)
	return true


func settle(a, dt: float):
	var m = a.mind
	if a.state != a.REST or a.position.distance_squared_to(m.goal) > .21:
		return
	if m.purpose == m.DRINK:
		var river: float = a.forest.river_x(a.position.z)
		var edge: float = absf(a.position.x - river) - a.forest.half_width(a.position.z)
		if absf(edge) > a._reach() + .46:
			m.cancel()
			return
		a.rotation.y = rotate_toward(a.rotation.y, signf(a.position.x - river) * PI / 2., dt * 4.)
		thirst = maxf(0., thirst - .43 * dt)
		if thirst <= .04:
			pause = 12.
			m.cancel()
	elif m.purpose == m.BASK:
		if a.forest.weather.rain > .17 or warmth >= .86:
			pause = 8.
			m.cancel()
		else:
			warmth += .13 * dt
