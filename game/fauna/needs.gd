extends RefCounted
## Low-frequency choices between travel legs. Perception and immediate escape
## always preempt a routine. Nothing here assigns an animal a fixed destination.
const H := preload("res://fauna/habitats.gd")
const Watering := preload("res://fauna/watering.gd")
const DRINKERS := [
	H.BUFFALO,
	H.BONGO,
	H.ELEPHANT,
	H.HOG,
	H.GIANT_HOG,
	H.OKAPI,
	H.SITATUNGA,
	H.CHEVROTAIN,
	H.BLACK_FRONT,
	H.BABOON,
	H.LEOPARD,
	H.GOLDEN_CAT,
	H.CIVET,
	H.DUIKER,
	H.BAY,
	H.YELLOW_BACK,
	H.WHITE_BELLY
]
const BASKERS := [H.MONITOR, H.SKINK, H.WATER_SNAKE, H.GREEN_SNAKE, H.MAMBA, H.TORTOISE]
var thirst := .2
var lip := Vector3.INF
var dip := 0.
var lift := 0.
var _sip := 0.
var _check_risk := 0.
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
		var dry: float = 1. - .61 * a.forest.weather.rain
		thirst = minf(1., thirst + dt * (dry * (.003 + heat * .005) + .008 * exertion))
		if a.mind.purpose != a.Mind.DRINK or a.awareness.pausing(a):
			dip = move_toward(dip, 0., dt * 5.)
			lift = move_toward(lift, 0., dt * 3.)
			_sip = 0.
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
	var search := Watering.new()
	var result := search.find(a)
	lip = search.lip
	return result


func _drink_value(a, heat: float, rain: float) -> float:
	if a._memory > 0. or a.state == a.RETURNING:
		return 0.
	var need := thirst
	var company := false
	if a.party:
		# A guide can bring a thirsty group to water. Companions choose
		# their own stretch of bank once the guide is almost there.
		if a.leader:
			company = a.leader.mind.purpose == a.Mind.DRINK
			if not company and need < .89:
				return 0.
			if company and a.leader.position.distance_to(a.leader.mind.goal) > a.party.spacing * 2.:
				return 0.
		else:
			for member in a.party.members:
				need = maxf(need, member.mind.needs.thirst * .84)
	var peak := Watering.preference(a)
	var threshold := .86 - peak * .34 + .12 * rain
	if company:
		threshold = .28
	if need < threshold:
		return 0.
	var weight := .81 + .36 * peak + .29 * heat - .19 * rain
	if a.kind == H.LEOPARD:
		weight *= .82
	return need * weight + (.6 if company else 0.)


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
	if backoff <= 0. and pause <= 0. and a.kind in DRINKERS:
		var drink := _drink_value(a, heat, rain)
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
	if motive == m.DRINK:
		duration = clampf(2.4 * spot.distance_to(a.position) / H.PACE[a.kind] + 10., 12., 156.)
		_sip = 0.
	m._set_goal(motive, spot, duration)
	return true


func settle(a, dt: float):
	var m = a.mind
	if a.state != a.REST or a.position.distance_squared_to(m.goal) > .21:
		return
	if m.purpose == m.DRINK:
		if not lip.is_finite() or lip.distance_to(a.position) > a._reach() + .56:
			m.cancel()
			return
		if a._age >= _check_risk:
			_check_risk = a._age + .38
			if Watering.risk(a, lip) >= .58:
				backoff = 24.
				a._notice(lip, true)
				return
		var facing: float = a._heading(lip - a.position)
		a.rotation.y = rotate_toward(a.rotation.y, facing, dt * 3.3)
		var lookout: bool = a.party and a.party.lookout(a)
		if lookout or absf(angle_difference(a.rotation.y, facing)) > .23 or a._age < wary_until:
			dip = move_toward(dip, 0., dt * 3.)
			lift = move_toward(lift, 0., dt * 3.)
			return
		var period := 3.2 if a.kind == H.ELEPHANT else 1.83
		_sip += dt / (period * clampf(a.temper, .82, 1.18))
		var cycle := fposmod(_sip, 1.)
		var down := smoothstep(.04,.26,cycle) * (1.-smoothstep(.66,.92,cycle))
		dip = move_toward(dip, down, dt * 3.6)
		if a.kind == H.ELEPHANT:
			lift = smoothstep(.63,.88,cycle) * (1.-smoothstep(.91,1.,cycle))
		if dip > .82:
			thirst = maxf(0., thirst - .43 * dt)
		if thirst < .045 and dip < .11:
			pause = 14.
			a._wait = 1. + a.temper
			m.cancel()
	elif m.purpose == m.BASK:
		if a.forest.weather.rain > .17 or warmth >= .86:
			pause = 8.
			m.cancel()
		else:
			warmth += .13 * dt
