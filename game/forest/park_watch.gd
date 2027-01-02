extends Node3D
## The expedition owns patrols. A photo walk, menu or title scene can
## still load the surrounding forest without creating a second clock.
const Patrols := preload("res://forest/ranger_patrols.gd")
const Ring := preload("res://forest/ranger_ring.gd")
const Rides := preload("res://forest/patrol_rides.gd")
const Fleet := preload("res://forest/ranger_fleet.gd")
const Pulse := preload("res://forest/park_pulses.gd")
const Trade := preload("res://trade.gd")
const TICK := 1. / 6.
const POINTS := 15
const CHECK := .125
const COUNTER_COST := .16
const COUNTER_DELAY := .5

var patrols := Patrols.new()
var fleet := Fleet.new()
var rides := Rides.new()
var theft_chase := false
var chase_car := -1
var pulses: Array[Pulse] = []
var last_known := Vector3.ZERO
var remembered := -1
var awaiting_bribe := false
var counter_delay := 0.
var _session
var _check := 0.
var _lost := 0.
var _cooldown := [0., 0., 0., 0.]
var _contacts := {}
var _rng := RandomNumberGenerator.new()
var _noise_delay := 0.
var _watching := -1
var _look := 0.
var _pending := false
var _live := false


func setup(session) -> void:
	_session = session
	add_child(patrols)
	add_child(fleet)
	fleet.setup(session.haul)
	rides.setup(session.haul)
	session.haul.patrol_moved.connect(_align_ride)
	for i in Patrols.CREW:
		var pulse := Pulse.new()
		add_child(pulse)
		pulses.append(pulse)


func begin(data: Dictionary) -> void:
	var seed_id: int = _session.ledger.collectors.key
	_rng.seed = seed_id
	patrols.configure(_session.world, seed_id)
	if not data.is_empty():
		patrols.restore(data.units)
		if not data.units.has("day"):
			patrols.day = _session.world.clock.day
		if data.has("rides"):
			rides.restore(data.rides, data.units.groups)
		theft_chase = data.get("theft_chase", false)
		chase_car = data.get("chase_car", rides.active if theft_chase else -1)
		last_known = data.spot
		remembered = data.memory
		awaiting_bribe = data.get("awaiting_bribe", false)
		counter_delay = data.get("counter_delay", 0.)
		_lost = data.lost
		_cooldown = data.cooldowns.duplicate()
		_rng.state = data.state
	_live = true
	advance(0., false)


func snapshot() -> Dictionary:
	return {"units": patrols.snapshot(), "spot": last_known, "memory": remembered,
		"awaiting_bribe": awaiting_bribe, "counter_delay": counter_delay,
		"rides": rides.snapshot(), "theft_chase": theft_chase, "chase_car": chase_car,
		"lost": _lost, "cooldowns": _cooldown.duplicate(), "state": _rng.state}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("units") is Dictionary or data.units.is_empty() or not Patrols.valid(data.units):
		return false
	if data.has("rides") and not Rides.valid(data.rides):
		return false
	if not data.get("theft_chase", false) is bool:
		return false
	if not data.get("spot") is Vector3 or not data.spot.is_finite() or data.spot.length() > 9000.:
		return false
	if not data.get("memory") is int or data.memory < -1 or data.memory >= Patrols.COUNT:
		return false
	var delay = data.get("counter_delay", 0.)
	if not delay is float or not is_finite(delay) or delay < 0. or delay > COUNTER_DELAY:
		return false
	if not data.get("awaiting_bribe", false) is bool:
		return false
	if data.get("theft_chase", false) and (data.memory < 0 or data.get("awaiting_bribe", false)):
		return false
	var chased = data.get("chase_car", -1)
	if not chased is int:
		return false
	if chased != -1:
		var cars: Dictionary = data.get("rides", {}).get("cars", {})
		if not data.get("theft_chase", false) or not cars.has(chased) or cars[chased].get("secured", false):
			return false
	if data.get("awaiting_bribe", false):
		if data.get("rides", {}).get("active", -1) >= 0 or data.memory < 0 or data.units.groups[data.memory].mode != Patrols.PURSUING:
			return false
	for i in data.units.groups.size():
		if data.units.groups[i].mode == Patrols.PURSUING and data.memory != i:
			return false
	if not data.get("lost") is float or not is_finite(data.lost) or data.lost < 0. or not data.get("state") is int:
		return false
	if not data.get("cooldowns") is Array or data.cooldowns.size() != Patrols.CREW:
		return false
	for t in data.cooldowns:
		if not t is float or not is_finite(t) or t < 0. or t > 5.:
			return false
	return true


func _align_ride(at: Vector3, frame: Basis) -> void:
	var car := fleet.visual(rides.active)
	if car:
		car.global_transform = Transform3D(frame, at)


func ride_prompt() -> String:
	if not _live or not _session._on_foot():
		return ""
	var car := rides.closest(patrols)
	if car.is_empty():
		return ""
	return "Z   Take patrol car" if car.group < Patrols.COUNT else "Z   Drive patrol car"


func toggle_ride() -> bool:
	if not _live or not _session._on_foot() or not rides.toggle(patrols, fleet):
		return false
	if rides.active >= 0 and patrols.pursuing >= 0:
		theft_chase = true
		chase_car = rides.active
	advance(0., false)
	_session.panel._refresh = 0.
	return true


func subject(energy: float, animal) -> Dictionary:
	var book: Trade = _session.ledger
	if not _live or not book.equipped or not _session._on_foot() or _session.camera.raised or _session.haul.busy() or _session._using_supply:
		return {}
	var camera: Camera3D = _session.world.player.camera
	var reach := float(book.stats(book.equipped)[0]) * lerpf(.33, 1., energy)
	var limit := INF
	if animal:
		limit = camera.global_position.distance_to(_session.encounter._centre(animal))
	return Ring.find(self, camera, reach, limit)


func resolve(energy: float, animal) -> bool:
	var person := subject(energy, animal)
	if person.is_empty():
		return false
	var e = _session.encounter
	var book: Trade = _session.ledger
	var color := Ring.color(person.token)
	e.focus = person.framing
	var points: float = e.zone_score(e.event_points(energy, book.stats(book.equipped)[2], e.focus), color)
	var group: int = person.group
	patrols.apply_points(group, person.member, points, color)
	var state := patrols.condition(group, person.member)
	if not person.mounted and state.hp > 0.:
		person.art.recoil_from_counter()
	if state.hp == 0.:
		if patrols.vacant(group):
			_clear_defeated(group)
			e.feedback.emit("Crew defeated   ·   Patrol car available")
		else:
			e.feedback.emit("Ranger defeated")
	else:
		e.feedback.emit("Ranger %d   ·   %s" % [group * Patrols.CREW + person.member + 1, Trade.health_label(state.hp, state.MAX_HP)])
	_session.panel._refresh = 0.
	return true


func _clear_defeated(group: int) -> void:
	if remembered == group:
		_stop_fx()
		remembered = -1
		theft_chase = false
		chase_car = -1
		_lost = 0.
	_pending = true


func _night() -> bool:
	var hour: float = _session.world.clock.hour
	return hour >= 19. or hour < 6.


func _recover(id: int) -> bool:
	if not rides.reclaim(id):
		return false
	var group := rides.owner(id)
	if group >= 0:
		patrols.finish_recovery(group)
	if chase_car == id:
		chase_car = -1
	_pending = true
	_session.panel._refresh = 0.
	return true


func reclaim_after_defeat() -> bool:
	var id := rides.active if rides.active >= 0 else chase_car
	if rides.active >= 0:
		_session.haul.park_patrol()
	return _recover(id)


func advance(dt: float, walking: bool) -> void:
	if not _live or (awaiting_bribe and dt > 0.):
		return
	var world = _session.world
	var pos: Vector3 = world.player.position
	var night := _night()
	var step := dt if walking or world.player.flying else 0.
	if step > 0. or dt == 0.:
		if world.clock.day > patrols.day:
			for id in rides.cars:
				var owner_id := rides.owner(id)
				if owner_id >= 0 and not rides.cars[id].get("secured", false) and patrols.off_duty(owner_id):
					_session._notice("Rangers are looking for their missing car")
					break
			patrols.next_day(world.clock.day)
			_pending = true
		var targets := {}
		if step > 0. and not rides.cars.is_empty():
			targets = rides.searches(pos, Fleet.HORIZON)
			for group in targets:
				patrols.follow_car(group, rides.cars[targets[group]].at)
		patrols.tick(step, pos, 6 if night else 8, last_known)
		for group in targets:
			var id: int = targets[group]
			if id != rides.active and patrols.reached_car(group, rides.cars[id].at) and _recover(id):
				_session._notice("Rangers reclaimed their parked car")
		if remembered >= 0 and patrols.vacant(remembered):
			_clear_defeated(remembered)
			_session._notice("Crew defeated   ·   Patrol car available")
		var cars := patrols.nearby_cars(pos, Fleet.HORIZON)
		rides.add_to(cars, pos, Fleet.HORIZON)
		world.minimap.patrol_cars = cars.filter(func(car): return not car.get("driving", false))
		fleet.sync(cars, pos, step, night, not world.weather.muted)
		patrols.sync_riders(fleet)
	if not walking or step <= 0.:
		return
	counter_delay = maxf(0., counter_delay - step)
	_noise_delay = maxf(0., _noise_delay-step)
	_check -= step
	if _check <= 0.:
		_check = CHECK
		_observe(pos)
	if patrols.pursuing >= 0:
		_respond(step)
	if _pending:
		_pending = false
		_session.save()


func sound_event(at: Vector3) -> void:
	if not _live or _noise_delay > 0. or not _session._on_foot() or patrols.pursuing >= 0:
		return
	_noise_delay = .65
	# One reaction roll for the whole crew, including a group returning
	# to its vehicle. Route changes belong to the patrol simulation.
	var groups := {}
	for w in patrols.nearby(at, Fleet.HORIZON):
		if not patrols.dismissed(w.group):
			groups[w.group] = true
	for group in groups:
		if group == remembered or _rng.randf() < .86:
			if patrols.investigate(at, group):
				_pending = true


func recorded(item: Dictionary, point: Vector3) -> void:
	if not _live or not Trade.restricted(item) or patrols.pursuing >= 0:
		return
	if _session.world.player.flying or _session._camp():
		return
	var p: Vector3 = _session.world.player.position
	for member in patrols.nearby(p, 58.):
		if not patrols.dismissed(member.group) and _visible(member) and _clear(member, point + Vector3.UP*.55):
			_pursue(member.group, p)
			return


func _clear(member: Dictionary, point: Vector3) -> bool:
	var eye: Vector3 = member.position + Vector3.UP * (1.66 if member.mounted else 1.56)
	var query := PhysicsRayQueryParameters3D.create(eye, point, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _visible(member: Dictionary) -> bool:
	var world = _session.world
	var p = world.player
	var pos: Vector3 = p.position
	var v: Vector3 = pos - member.position
	var d := v.length()
	var height: float = p.camera.position.y
	var low: bool = not p.driving and height < 1.27
	var looking: bool = member.pursuing or member.investigating
	var forward: Vector3 = member.forward
	if d > 3. and forward.dot(v.normalized()) < (-.28 if looking else .16):
		return false
	var span := (55. if looking else 48.) * (.75 if _night() else 1.)
	if low:
		span *= .52
	if d > span:
		return false
	var cover: float = world.flora.concealment(pos, height, member.position + Vector3.UP*1.56)
	if d > 1.7 and (cover > .67 or (low and cover > .36) or d > span * (1.-cover)):
		return false
	return _clear(member, pos + Vector3.UP * height * .92)


func _observe(pos: Vector3) -> void:
	_contacts.clear()
	if _session._camp():
		end_chase()
		return
	if remembered != -1 and patrols.pursuing < 0:
		var team := patrols.members(remembered)
		if not team.any(func(member): return member.investigating):
			remembered = -1
			theft_chase = false
			chase_car = -1
	var ledger = _session.ledger
	var riding := rides.active >= 0
	var cargo := false
	if ledger.pushing:
		for item in ledger.cargo():
			if Trade.restricted(item):
				cargo = true
				break
	var seen := -1
	var looking := -1
	for member in patrols.nearby(pos, 58.):
		var group: int = member.group
		if patrols.dismissed(group):
			continue
		if patrols.pursuing >= 0 and group != patrols.pursuing:
			continue
		if not (riding or cargo or group == remembered or member.investigating or member.pursuing):
			continue
		if not _visible(member):
			continue
		if member.pursuing:
			_contacts[member.member] = member
		if riding or group == remembered or member.pursuing or (cargo and _clear(member, ledger.cart_at + Vector3.UP*.98)):
			seen = group
			if not member.pursuing:
				break
		elif member.investigating:
			looking = group
	if seen != -1:
		if riding:
			theft_chase = true
			chase_car = rides.active
		if patrols.pursuing != seen:
			_pursue(seen, pos)
		last_known = pos
		_lost = 0.
	elif patrols.pursuing >= 0:
		_lost += CHECK
		if _lost >= .62:
			if riding and rides.owner(rides.active) == remembered:
				# The driver is out of sight. Resume tracking the car itself.
				patrols.resume_tracking(rides.cars[rides.active].at)
			else:
				patrols.search_last_seen(last_known, remembered)
			_stop_fx()
			_session._notice("Rangers searching the area")
			_pending = true
	elif looking != -1 and (_watching != looking or _look <= patrols.elapsed):
		# A visitor is not an offence. A crew checking a sound pauses to
		# look again before resuming its sweep.
		_watching = looking
		_look = patrols.elapsed + 10.
		if _session.ledger.equipped and not patrols.members(looking)[0].focus.is_equal_approx(pos):
			patrols.investigate(pos, looking)
		_session._notice("Ranger patrol   ·   Checking the area")


func _pursue(group: int, pos: Vector3) -> void:
	patrols.pursue(group)
	last_known = pos
	remembered = group
	_lost = 0.
	_check = 0.
	_pending = true
	_contacts.clear()
	for i in Patrols.CREW:
		_cooldown[i] = 1.12 + i*.09
	_session._notice("Park rangers   ·   Stolen patrol car" if theft_chase else "Park rangers   ·   Restricted wildlife")


func _respond(step: float) -> void:
	var p = _session.world.player
	var total := 0
	for i in Patrols.CREW:
		var fx := pulses[i]
		_cooldown[i] = maxf(0., _cooldown[i] - step)
		if not _contacts.has(i):
			fx.clear()
			continue
		var member: Dictionary = _contacts[i]
		if patrols.condition(member.group, i).hp <= 0.:
			_contacts.erase(i)
			fx.clear()
			continue
		if not is_instance_valid(member.art) or p.position.distance_squared_to(member.position) > 30.*30.:
			fx.clear()
			continue
		if fx.animate(step, p.camera.global_position - Vector3.UP*.24):
			total += _session.ledger.supplies.reduced(POINTS)
		if _cooldown[i] <= .00001:
			_cooldown[i] = TICK
			fx.start(member.art)
	if total > 0:
		_session.park_contact(total)


# A whole-crew arcade action available with any loadout, including free hands.
func counter() -> bool:
	var group := patrols.pursuing
	if group < 0 or awaiting_bribe or counter_delay > 0. or not _session._on_foot():
		return false
	var player = _session.world.player
	if player.stamina < COUNTER_COST:
		_session._notice("Rest to refill stamina")
		return false
	var changed := false
	for m in patrols.members(group):
		if not patrols.counter(group, m.member, 50):
			continue
		changed = true
		if is_instance_valid(m.art):
			m.art.recoil_from_counter()
		_contacts.erase(m.member)
		pulses[m.member].clear()
		_cooldown[m.member] = maxf(.8, _cooldown[m.member])
	if not changed:
		return false
	player.stamina = maxf(0., player.stamina - COUNTER_COST)
	counter_delay = COUNTER_DELAY
	_check = 0.
	if patrols.vacant(group):
		_clear_defeated(group)
		_session._notice("Crew defeated   ·   Patrol car available")
	else:
		_session._notice("Counter   ·   Rangers staggered")
	_pending = true
	return true


func _stop_fx() -> void:
	_contacts.clear()
	for fx in pulses:
		fx.clear()


func hold_offer() -> void:
	awaiting_bribe = true
	_stop_fx()
	_pending = false


func end_chase(dismiss_crew := false) -> void:
	theft_chase = false
	chase_car = -1
	awaiting_bribe = false
	if remembered < 0 and patrols.pursuing < 0:
		return
	_stop_fx()
	if dismiss_crew:
		patrols.dismiss(patrols.pursuing)
	else:
		patrols.release()
	remembered = -1
	_lost = 0.
	_pending = true
