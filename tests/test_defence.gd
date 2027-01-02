extends SceneTree
## Test the actual warning, movement and contact loop in a level glade.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Defence := preload("res://fauna/defence.gd")
const DT := 1. / 30.
const ORIGIN := Vector3(24., .4, 12.)
var failures := 0
var calls: Array[int] = []
var hits: Array[int] = []
var traces: Array[Vector4] = []


class Glade:
	extends Node3D
	var flora := preload("res://forest/flora.gd").new()
	var wildlife := preload("res://fauna/wildlife.gd").new()
	var weather := {"rain": 0., "temperature": 24.}
	var clock := {"hour": 12., "day": 0}
	var player := {"position": ORIGIN, "velocity": Vector3.ZERO, "flying": false}

	func _ready():
		add_child(flora)
		flora.finish()
		add_child(wildlife)
		wildlife.set_physics_process(false)
		wildlife.add_child(wildlife.voices)
		wildlife.forest = self
		wildlife.foraging = preload("res://fauna/forage.gd").new()
		add_child(wildlife.foraging)
		wildlife.foraging.setup(self)

	func height_at(_x: float, _z: float) -> float:
		return .4

	func river_x(_z: float) -> float:
		return 0.

	func half_width(_z: float) -> float:
		return 4.

	func path_distance(_x: float, _z: float) -> float:
		return 3.


var glade := Glade.new()
var wild := glade.wildlife


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures < 14:
			push_error(message)


func reset():
	wild.defence_enabled = false
	for a in wild.active:
		a.free()
	wild.active.clear()
	wild.defence = Defence.new()
	wild.defence_enabled = true
	glade.player.position = ORIGIN
	glade.player.velocity = Vector3.ZERO
	glade.player.flying = false
	calls.clear()
	hits.clear()


func resident(kind: int, gap := 3., young := false, id := 911) -> Animal:
	var a := Animal.new()
	glade.add_child(a)
	a.young = young
	var site := ORIGIN + Vector3.BACK * gap
	check(a.setup(glade, kind, site, id, 0), "Place " + H.NAMES[kind])
	a.position = site
	a.home = site
	a._target = site
	a.rotation.y = 0.
	wild.active.append(a)
	return a


func advance(ticks: int):
	for i in ticks:
		wild.defence.update(wild, DT)
		for a in wild.active:
			a.tick(DT, glade.player.position + 1.6 * Vector3.UP, glade.player.velocity.length(), 1., traces)


func run():
	root.add_child(glade)
	wild.warning.connect(func(kind): calls.append(kind))
	wild.contact.connect(func(_kind, damage): hits.append(damage))
	await physics_frame
	await physics_frame
	for kind in Defence.APES:
		adult(kind)
		approach(kind)
		running_approach(kind)
		protection(kind)
		counter(kind)
	elephants()
	unprovoked()
	interrupted()
	other_predators()
	await barrier(H.CHIMP)
	await barrier(H.ELEPHANT)
	guardian_choice()
	await recoil()
	reset()
	if not failures:
		print("PASS ape counter, family defence, retreat, cover, cooldown, elephant hit, misses, interruption and other stands")
	quit(1 if failures else 0)


func adult(kind: int):
	reset()
	var a := resident(kind)
	a.react_to_encounter(ORIGIN, 4.)
	advance(18)
	check(calls == [kind] and hits.is_empty() and a.rig.defending > .25, "Warning before movement")
	check(a.position == a.home and a.mind.hunt.quarry == null, "Hunting a human")
	for tick in 45:
		advance(1)
		if wild.defence.phase == Defence.RECOVER and wild.defence.elapsed == 0.:
			var hand: Vector3 = a.rig._hooves[1].global_position - ORIGIN
			check(absf(hand.z) < .4 and hand.y > .82, "Hand at the visitor on the contact frame")
	check(hits == [int(Defence.PROFILE[kind].w)], "Single contact for " + H.NAMES[kind])
	check(a.position.distance_to(ORIGIN) < Defence.PROFILE[kind].y * 1.1, "Out of reach")
	var other := resident(kind, 2.5)
	other.react_to_encounter(ORIGIN, 4.)
	advance(60)
	check(calls.size() == 1 and hits.size() == 1, "No immediate succession of charges")
	check(not a.defence and a.state == a.FLEE and a.rig.defending == 0. and a.rig.striking == 0., "Resume fleeing")
	reset()
	a = resident(kind, 2.)
	glade.player.velocity = Vector3.BACK * 2.
	advance(6)
	check(calls == [kind], "Ignored crowding")
	glade.player.position = ORIGIN + 1.45 * Vector3.FORWARD
	glade.player.velocity = Vector3.FORWARD * 2.
	advance(60)
	check(hits.is_empty() and a.state == a.FLEE, "Followed a retreating player")


# Start outside the response radius. Only normal motion, footfalls and
# observation should turn an interrupted escape into a brief stand.
func approach(kind: int):
	for gap in [5., 11., 15.]:
		reset()
		var a := resident(kind, gap)
		glade.player.velocity = Vector3.BACK * 2.3
		var foot := .22
		var fleeing := false
		for frame in 126:
			glade.player.position += glade.player.velocity * DT
			foot -= glade.player.velocity.length() * DT
			if foot <= 0.:
				foot += .76
				a.hear(glade.player.position, 1.)
			if calls.is_empty() and a.state == Animal.FLEE:
				fleeing = true
			advance(1)
			if not calls.is_empty():
				glade.player.velocity = Vector3.ZERO
		check(fleeing, "Avoidance first")
		if gap < 12.:
			check(hits.size() == 1, "Repeated approach after escape")
		else:
			check(calls.is_empty(), "Distant animal preferred escape")


# Keep moving at the normal player sprint pace instead of stopping when
# warned. The first display should finish before the visitor passes.
func running_approach(kind: int):
	for gap in [5., 8., 9.5]:
		reset()
		var a := resident(kind, gap)
		glade.player.velocity = Vector3.BACK * preload("res://walker.gd").SPRINT
		var warning := -1
		var contact := -1
		for frame in 80:
			glade.player.position += glade.player.velocity * DT
			if frame % 5 == 0:
				a.hear(glade.player.position, 2.25)
			advance(1)
			if warning < 0 and calls:
				warning = frame
			if hits:
				contact = frame
				break
		check(warning >= 0 and contact - warning >= 12, "A sprint still gets a warning")
		check(hits == [62 if kind == H.GORILLA else 44], "A direct sprint meets the adult")
		check(a.position.distance_to(glade.player.position) <= wild.defence._reach, "Physical contact required")


func protection(kind: int):
	reset()
	var a := resident(kind, 4.)
	var young := resident(kind, 1.8, true)
	young.position.x += 1.8
	a.group = [a, young]
	young.group = a.group
	advance(8)
	check(wild.defence.subject == a, "Parent response")
	advance(80)
	check(calls == [kind] and hits.size() == 1, "A single adult defends young")
	reset()
	resident(kind, 1.9, true).react_to_encounter(ORIGIN, 4.)
	advance(65)
	check(calls.is_empty() and hits.is_empty(), "Juvenile defended")


func unprovoked():
	for kind in [H.CHIMP, H.GORILLA, H.ELEPHANT, H.BUFFALO, H.LEOPARD]:
		reset()
		var a := resident(kind, 3.6)
		a._hunger = 1.
		advance(100)
		check(calls.is_empty() and hits.is_empty() and a.mind.hunt.quarry == null, "Attacked a quiet observer")
	reset()
	resident(H.CHIMP, 10.).react_to_encounter(ORIGIN, 8.)
	advance(60)
	check(calls.is_empty(), "Turned a distant alarm into pursuit")
	reset()
	resident(H.DUIKER, 1.4).react_to_encounter(ORIGIN, 4.)
	advance(48)
	check(calls.is_empty(), "Unexpected stand by a duiker")


func interrupted():
	for reason in ["menu", "air", "out of range", "lost"]:
		reset()
		var a := resident(H.GORILLA)
		a.react_to_encounter(ORIGIN, 4.)
		for tick in 60:
			advance(1)
			if wild.defence.phase == Defence.RUSH:
				break
		check(wild.defence.phase == Defence.RUSH, "No rush to interrupt")
		match reason:
			"menu":
				wild.defence_enabled = false
				wild.defence_enabled = true
				check(not a.defence and wild.defence.phase == Defence.IDLE, "Instant menu cancellation")
				check(a.rig.defending == 0. and a.rig.striking == 0., "No frozen pose")
			"air": glade.player.flying = true
			"out of range": glade.player.position.x += Defence.PROFILE[a.kind].x + 1.
			"lost":
				wild.active.erase(a)
				a.free()
		advance(96)
		check(hits.is_empty() and wild.defence.phase == Defence.IDLE, "Interrupted rush " + reason)
		if is_instance_valid(a):
			check(a.position.distance_to(glade.player.position) > 3. and a.state == Animal.FLEE, "Escape after " + reason)


func other_predators():
	for kind in Defence.PROFILE:
		if kind in Defence.APES or kind == H.ELEPHANT:
			continue
		var independent := 0
		var stands := 0
		var contact := 0
		for id in 60:
			reset()
			var a: Animal = resident(kind, Defence.PROFILE[kind].x * .81, false, id + 614)
			a.react_to_encounter(ORIGIN, 4.)
			advance(3)
			independent += 1
			if not calls.is_empty():
				advance(68)
				stands += 1
				contact += hits.size()
			if stands and stands < independent and independent >= 8:
				break
		check(stands > 0 and stands < independent and contact == stands, "Occasional stand by " + H.NAMES[kind])


func barrier(kind: int):
	for high in [false, true]:
		reset()
		var a := resident(kind)
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4., 3. if high else .32, .14)
		shape.shape = box
		wall.add_child(shape)
		wall.position = ORIGIN + Vector3(0., box.size.y / 2., .58)
		glade.add_child(wall)
		await physics_frame
		await physics_frame
		a.react_to_encounter(ORIGIN, 4.)
		advance(130)
		check(calls.size() == (0 if high else 1), "Line of sight around cover")
		check(hits.is_empty() and a.position.z > ORIGIN.z + .58, "Contact through cover")
		wall.free()


func guardian_choice():
	reset()
	var a := resident(H.GORILLA, 4.)
	var b := resident(H.GORILLA, 5.)
	b.position.x += 4.8
	var young := resident(H.GORILLA, 2., true)
	a.group = [a, b, young]
	b.group = a.group
	young.group = a.group
	check(not a.nav.corridor(a, a.position, ORIGIN) and b.nav.corridor(b, b.position, ORIGIN), "Only one route is clear")
	young.hear(ORIGIN, 1.)
	advance(1)
	check(wild.defence.subject == b, "Troop chooses an open approach instead of rushing through a youngster")
	advance(110)
	check(calls.size() == 1, "Only one adult from a troop rushes")


func recoil():
	for solid in [false, true]:
		reset()
		var a := resident(H.GORILLA)
		check(not wild.defence.turn_away(a.kind), "No response to a quiet observer")
		a.react_to_encounter(ORIGIN, 4.)
		for frame in 67:
			advance(1)
			if hits:
				break
		var start := a.position
		check(not wild.defence.turn_away(H.CHIMP), "Other residents are unaffected")
		check(wild.defence.turn_away(a.kind), "Startled by successful defence")
		check(not wild.defence.turn_away(a.kind), "Only once per contact")
		var wall := StaticBody3D.new()
		if solid:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(4., 3., .16)
			shape.shape = box
			wall.add_child(shape)
			wall.position = start + Vector3(0., 1., .74)
			glade.add_child(wall)
			await physics_frame
			await physics_frame
		var previous := start
		for frame in 14:
			advance(1)
			check(a.position.distance_to(previous) < .21, "No jump in position")
			check(is_equal_approx(a.position.y, ORIGIN.y), "Kept on the forest floor")
			previous = a.position
		var travel := a.position.z - start.z
		check(travel < .68 if solid else travel > .9, "Respect the space behind the animal")
		wall.free()
		advance(12)
		check(a.state == Animal.FLEE and not a.dead and a._encounter_left > 9., "Startled resident escapes")
		check(hits.size() == 1, "One encounter")


func elephants():
	for response in ["still", "step", "inside", "leave", "high", "menu", "flight", "retreat"]:
		reset()
		var a := resident(H.ELEPHANT, 8.)
		a.react_to_encounter(ORIGIN, 6.)
		advance(30)
		check(calls == [H.ELEPHANT] and a.position == a.home and hits.is_empty(), "Display before any charge")
		if response == "retreat":
			glade.player.position.z -= 2.
		var committed := false
		for i in 180:
			advance(1)
			if response in ["step", "inside", "leave"] and calls.size() == 1:
				check(hits.is_empty(), "The first stomp must miss")
			if response == "leave" and calls.size() == 2:
				glade.player.position = ORIGIN + 16. * Vector3.RIGHT
			if not committed and wild.defence.phase == Defence.STOMP:
				committed = true
				check(hits.is_empty(), "No contact before forefoot lands")
				match response:
					"step", "leave": glade.player.position.x += 1.2
					"inside": glade.player.position = a.position + .2 * Vector3.RIGHT
					"high": glade.player.position.y += .85
					"menu": wild.defence_enabled = false
					"flight": glade.player.flying = true
		check(committed == (response != "retreat"), "Charge uses distance and ends when the visitor retreats " + response)
		check(calls.size() == (2 if response in ["step", "inside", "leave"] else 1), "Warning count " + response)
		check(hits == ([100] if response in ["still", "step", "inside"] else []), "Elephant stomp contact " + response)
		check(not a.defence, "Stomp clears " + response)
	reset()
	resident(H.ELEPHANT, 3., true).react_to_encounter(ORIGIN, 4.)
	advance(120)
	check(hits.is_empty() and calls.is_empty(), "Calves leave instead of charging")


func counter(kind: int):
	reset()
	var adult := resident(kind, 6.)
	adult._notice(ORIGIN, false, true)
	adult._depart(true)
	glade.player.velocity = Vector3.BACK * 2.55
	for frame in 128:
		glade.player.position += glade.player.velocity * DT
		advance(1)
		if calls:
			glade.player.velocity = Vector3.ZERO
	check(calls == [kind] and hits.size() == 1, "A pursued adult turns to defend itself " + H.NAMES[kind])
	reset()
	adult = resident(kind, 6.)
	adult.react_to_encounter(ORIGIN, 5.)
	advance(110)
	check(calls == [kind] and hits.size() == 1, "A startled adult holds ground within reach " + H.NAMES[kind])
