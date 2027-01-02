extends "test_defence.gd"
## Reuse the level glade to isolate posture, approach and actual footfalls
## from changes in terrain, population, wind direction or overlapping scents.
const Walker := preload("res://walker.gd")
const Flora := preload("res://forest/flora.gd")
var walker := Walker.new()
var river := preload("res://fauna/river_life.gd").new()
var shoals := preload("res://fauna/shoals.gd").new()


func run():
	root.add_child(glade)
	wild.warning.connect(func(kind): calls.append(kind))
	wild.contact.connect(func(_kind, damage): hits.append(damage))
	await physics_frame
	await physics_frame
	glade.add_child(walker)
	walker.set_physics_process(false)
	glade.add_child(river)
	river.process_mode = Node.PROCESS_MODE_DISABLED
	river.add_child(river.voices)
	glade.add_child(shoals)
	shoals.process_mode = Node.PROCESS_MODE_DISABLED
	glade.weather.breeze = {"strength": 0.}
	quiet_and_approaching()
	footsteps()
	in_cover()
	reset()
	if not failures:
		print("PASS quiet observation, crouch, visible approach, cover, masked steps and close detection")
	quit(int(failures > 0))


func travel(ticks: int, height: float, speed := 0.):
	var movement := speed * .32 if height == Walker.LOW else speed
	glade.player.velocity = Vector3.BACK * speed
	for frame in ticks:
		glade.player.position += glade.player.velocity * DT
		var feet: Vector3 = glade.player.position
		wild.defence.update(wild, DT)
		for a in wild.active:
			a.tick(DT, feet + height * Vector3.UP, movement, 1., traces, feet)


func quiet_and_approaching():
	reset()
	var ape := resident(H.GORILLA, 4.8)
	travel(20, Walker.EYE)
	check(ape._seen_visitor > 0. and ape.awareness.pausing(ape), "Pauses to watch a quiet visitor")
	check(ape._memory == 0. and calls.is_empty(), "Distant observer causes no alarm")
	travel(18, Walker.EYE, Walker.WALK)
	check(ape._memory > 0., "Approach is a stronger cue than a stationary visitor")
	for kind in [H.DUIKER, H.GORILLA]:
		for low in [false, true]:
			reset()
			var a := resident(kind, H.SIGHT[kind] * .36)
			a.rotation.y = PI
			travel(10, Walker.LOW if low else Walker.EYE, Walker.STEALTH if low else Walker.WALK)
			check((a._seen_visitor > 0.) == (not low), "Posture from behind, " + H.IDS[kind])
			check(a._heard_visitor < 0., "Visual scan does not manufacture a footstep")


# The glade has a location-only player. Dispatch through the normal sensory
# channels with a real walker's posture and stamina for each controlled step.
func step_on(surface: String):
	wild.forest = {"player": walker, "weather": glade.weather, "river_life": river, "shoals": shoals}
	wild.footfall(glade.player.position, surface)
	wild.forest = glade


func footsteps():
	for surface in ["water", "boards", "litter", "wet_litter", "soil", "sand"]:
		reset()
		var a := resident(H.DUIKER)
		a.position = ORIGIN + Vector3.BACK * (.93 * H.HEAR[a.kind] * a.temper)
		step_on(surface)
		var loud: bool = surface in ["water", "boards", "litter"]
		check((a._heard_visitor > 0.) == loud, "Sound propagation on " + surface)
		check(a.awareness.pausing(a) == loud and a._memory == 0., "Distant footfall prompts a glance")
		check(a._seen_visitor < 0., "Sound alone does not grant sight")
	for mode in ["rain", "crouch", "walk", "sprint"]:
		reset()
		var a := resident(H.DUIKER)
		a.position = ORIGIN + Vector3.BACK * (.93 * H.HEAR[a.kind] * a.temper)
		glade.weather.rain = 1. if mode == "rain" else 0.
		walker.keys.clear()
		if mode == "crouch":
			walker.keys[KEY_C] = true
		if mode == "sprint":
			walker.keys[KEY_SHIFT] = true
		step_on("litter")
		check((a._heard_visitor > 0.) == (mode in ["walk", "sprint"]), "Hearing in " + mode)
		check((a._memory > 0.) == (mode == "sprint"), "Urgency at walking distance · " + mode)
	walker.keys.clear()


func in_cover():
	var patch := Flora.new()
	patch.plant(Flora.COFFEE, ORIGIN + Vector3.BACK * .35, .7, 0.)
	patch.finish(glade.flora)
	glade.flora.patches[Vector2i(1, 0)] = patch
	reset()
	var ape := resident(H.GORILLA, 2.55)
	travel(9, Walker.LOW, Walker.STEALTH)
	check(ape._seen_visitor < 0. and calls.is_empty(), "Hidden approach alone cannot trigger a stand")
	travel(9, Walker.EYE, Walker.WALK)
	check(ape._seen_visitor > 0. and calls == [H.GORILLA], "Exposed close approach triggers warning")
	reset()
	var a := resident(H.DUIKER, 2.5)
	travel(8, Walker.LOW)
	check(a._seen_visitor < 0., "Quiet crouch behind a shrub")
	walker.keys[KEY_C] = true
	walker.keys[KEY_SHIFT] = true
	step_on("litter")
	walker.keys.clear()
	check(a._memory > 0. and a._heard_visitor > 0., "Leaves still rustle in cover")
	reset()
	a = resident(H.DUIKER, .55)
	travel(8, Walker.LOW)
	check(a._seen_visitor > 0. and a._memory > 0., "Cover fails at arm's length")
	glade.flora.patches.clear()
	patch.free()
