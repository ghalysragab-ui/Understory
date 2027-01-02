extends "test_encounter.gd"
## Exercise the actual encounter, removal and movement paths on a flat bank.
const Party := preload("res://fauna/party.gd")
const Defence := preload("res://fauna/defence.gd")
const DT := 1. / 60.
var wild := field.wildlife
var impacts: Array[int] = []
var notices: Array[int] = []
var traces: Array[Vector4] = []
var guarded: Animal


func run() -> void:
	root.add_child(field)
	field.player.flying = false
	field.player.velocity = Vector3.ZERO
	var slots := []
	slots.resize(12)
	slots.fill(&"")
	book.start(slots)
	book.credits = 2000
	field.add_child(game)
	game.setup(field, book)
	equip(1)
	game.feedback.connect(func(s): feedback.append(s))
	wild.contact.connect(contact)
	wild.warning.connect(func(kind): notices.append(kind))
	await physics_frame
	for kind in [H.ELEPHANT, H.GORILLA, H.CHIMP, H.HOG, H.GIANT_HOG, H.BUFFALO]:
		direct(kind)
	loss()
	delayed_loss()
	restored_trail()
	escalation()
	shared()
	await screened()
	reset()
	field.queue_free()
	for i in 10:
		await process_frame
		OS.delay_msec(20)
	if not failures:
		print("PASS direct encounters, repeated cues, herd response, flight, delayed loss, independent guard and cover")
	quit(int(failures > 0))


func contact(kind: int, damage: int) -> void:
	impacts.append(damage)
	if guarded and wild.defence.subject == guarded:
		check(wild.defence.turn_away(kind), "Guard must reach the actual responder")


func reset() -> void:
	guarded = null
	wild.defence_enabled = false
	for a in wild.active.duplicate():
		clear(a)
	wild.defence = Defence.new()
	wild.defence_enabled = true
	impacts.clear()
	notices.clear()
	book.tracks.clear()
	game._players.clear()
	game.cooldown = 0.


func advance(frames: int) -> void:
	for i in frames:
		wild.defence.update(wild, DT)
		for a in wild.active:
			a.tick(DT, field.player.position + 1.6 * Vector3.UP, 0., 1., traces)


func direct(kind: int) -> void:
	reset()
	var a := resident(kind)
	a.rotation.y = PI
	a.stand_after = a._age + 10.
	wild.defence._cooldown = 1.
	# Use a glancing event so even the smallest adults survive the test.
	var radius := maxf(H.WIDTH[kind], H.HEIGHT[kind] * .38) * a.size
	field.player.camera.position.x += .88 * (radius + 14. * (.010 + .00029 * book.stats(1)[1]))
	game.attempt()
	check(a.tracked and a.defence != null and a.defence.provoked, "Direct response at 14 m " + H.NAMES[kind])
	if not a.defence:
		return
	check("defending" in feedback[-1], "A defender must not be reported as fleeing")
	check(notices == [kind], "One warning")
	advance(10)
	var action = a.defence
	var before: float = action.elapsed
	wild.defence.provoke(wild, a, false)
	check(a.defence == action and action.elapsed == before and notices.size() == 1, "No restart on repeated contact")
	advance(310)
	var damage := mini(100, roundi(Defence.PROFILE[kind].w * 1.25))
	check(impacts == [damage], "One stationary contact " + H.NAMES[kind] + " " + str(impacts))


func loss() -> void:
	reset()
	var adult := resident(H.ELEPHANT)
	var left := resident(H.ELEPHANT)
	var right := resident(H.ELEPHANT)
	var calf := resident(H.ELEPHANT)
	var outsider := resident(H.ELEPHANT)
	left.position.x -= 4.8
	right.position.x += 4.8
	calf.position.z -= 4.6
	calf.young = true
	outsider.position.x += 9.
	Party.new().start([adult, left, right, calf])
	var trail := game._open_trail(adult, Trade.Value.describe(adult))
	trail.progress = 1.1
	game._resolve(adult, trail, 0., -1)
	check(trail.ready and adult not in wild.active and adult.group.is_empty(), "Real party retirement")
	check(left.defence != null and right.defence != null, "Both adults witness the loss")
	check(not calf.defence and not outsider.defence, "No calf or unrelated herd charge")
	advance(55)
	check(left.defence and left.defence.phase == Defence.RUSH and right.defence and right.defence.phase == Defence.DISPLAY,
		"Responders stagger their starts")
	check(calf.state == Animal.FLEE, "Calf runs away")
	wild.defence_enabled = false
	check(not left.defence and not right.defence, "Menu cancels every response")


func delayed_loss() -> void:
	reset()
	var a := resident(H.CHIMP)
	var friend := resident(H.CHIMP)
	friend.position.x += 3.2
	Party.new().start([a, friend])
	var trail := game._open_trail(a, Trade.Value.describe(a))
	game._finish(trail, a)
	check(not friend.defence and friend._pressure >= .9, "An unexplained loss alarms companions without identifying a player")
	advance(24)
	check(friend.state == Animal.FLEE, "The alarm becomes flight")


func restored_trail() -> void:
	reset()
	var a := resident(H.ELEPHANT)
	a.position.z = -7.
	var trail := game._open_trail(a, Trade.Value.describe(a))
	trail.progress = .1
	Encounter.Bleeding.begin(trail, 0., 0.)
	game._advance(trail, DT)
	check(a.tracked and a._flinch_left > 0., "The trail reconnects on Continue")
	advance(30)
	check(not a.defence and not notices, "A restored trail is not a fresh encounter")
	a.react_to_encounter(a.position + Vector3.RIGHT, 6., false)
	advance(30)
	check(not a.defence and not notices, "A predator scare cannot implicate an idle visitor")


func escalation() -> void:
	reset()
	var a := resident(H.GORILLA)
	a.position.z = -6.
	a.react_to_encounter(field.player.position, 5.)
	advance(6)
	check(a.defence and not a.defence.provoked, "Initial warning")
	if not a.defence:
		return
	var before: float = a.defence.elapsed
	wild.defence.provoke(wild, a, false)
	check(a.defence.provoked and a.defence.elapsed == before and notices.size() == 1, "Escalate without restarting")


func shared() -> void:
	reset()
	var far := resident(H.GORILLA)
	far.position.z -= 5.
	var near := resident(H.GORILLA)
	near.position.z += 7.
	near.position.x += 4.
	far.rotation.y = PI
	near.rotation.y = PI
	guarded = near
	wild.defence.provoke(wild, far, false)
	wild.defence.provoke(wild, near, false)
	for frame in 180:
		advance(1)
		if impacts:
			break
	check(near.defence and near.defence.phase == Defence.RECOIL, "Second responder receives guard recoil")
	check(far.defence and far.defence.phase == Defence.RUSH, "First responder keeps moving")
	wild.active.erase(near)
	near.free()
	advance(2)
	check(wild.defence.subject == far, "Streamed responder is removed independently")


func screened() -> void:
	reset()
	var adult := resident(H.ELEPHANT)
	var friend := resident(H.ELEPHANT)
	friend.position.x += 6.
	Party.new().start([adult, friend])
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(.5, 6., 3.)
	wall.add_child(shape)
	field.add_child(wall)
	wall.position = adult.position + Vector3.RIGHT * 3.
	await physics_frame
	wild.defence.provoke(wild, adult, true)
	check(not friend.defence and friend._pressure == 0., "A screened loss cannot be witnessed")
	wall.free()
