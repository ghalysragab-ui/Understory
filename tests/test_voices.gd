extends SceneTree
## Controlled sound events only. No population or encounter measurements.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Voices := preload("res://fauna/voices.gd")
const DT := 1. / 30.
const EYE := Vector3(0., 1.65, 0.)
var voices := Voices.new()
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1


func source(kind: int, x := 0.) -> Animal:
	var a := Animal.new()
	a.kind = kind
	a.position = Vector3(x, 0., -1.)
	a._ray.collision_mask = 1
	root.add_child(a)
	voices.track(a)
	return a


func active():
	return voices._pool.filter(func(v): return v.started)


func run():
	var listener := Camera3D.new()
	root.add_child(listener)
	listener.position = EYE
	root.add_child(voices)
	await physics_frame
	var distant := source(H.HORNBILL)
	distant.state = Animal.WATCH
	voices.mix(EYE, DT)
	check(active().is_empty(), "Wildlife audible before click")
	voices.start()
	distant.state = Animal.REST
	distant.state = Animal.FORAGE
	voices.mix(Vector3(0, 0, 50), DT)
	check(active().is_empty(), "Distant or previous cue audible")
	distant.free()
	var sounds := {}
	for k in H.IDS.size():
		var a := source(k)
		voices.mix(EYE, 3.)
		a.state = Animal.FORAGE
		if k in Voices.FEEDING:
			voices.mix(EYE, DT)
			check(active().is_empty(), "Chewing before food was found")
			a.state = Animal.REST
			a.feeding_started.emit()
		voices.mix(EYE, DT)
		var current = active()
		check(current.size() == 1, "No calm cue for " + H.IDS[k])
		if current.is_empty():
			continue
		var calm = current[0]
		check(calm.stream == voices.calm[k], "Wrong feeding sound")
		var db: float = calm.volume_db
		a.state = Animal.WATCH
		if k == H.SHREW:
			a.state = Animal.FLEE
		voices.mix(EYE, DT)
		current = active()
		check(
			current.size() == 1 and current[0].stream == voices.alarms[k], "Alarm did not replace calm cue"
		)
		var alarm = current[0]
		check(alarm.volume_db > db, "Alarm not foregrounded")
		check(alarm.global_position.is_equal_approx(a._ear()), "Wrong 3D source")
		check(voices.calm[k].data != voices.alarms[k].data, "Identical calm and alarm")
		for clip in [voices.calm[k], voices.alarms[k]]:
			check(clip.mix_rate == 22050 and not clip.stereo, "Wrong format for " + H.IDS[k])
			var fingerprint := hash(clip.data)
			check(not sounds.has(fingerprint), "Reused recording edit " + H.IDS[k])
			sounds[fingerprint] = true
			check(
				clip.loop_mode == AudioStreamWAV.LOOP_DISABLED and clip.get_length() > 0.12, "Invalid clip"
			)
		var initial: float = alarm.volume_db
		a.position.x += 0.62 * Voices.REACH[k]
		voices.mix(EYE, 0.1)
		check(
			alarm.volume_db < initial and alarm.global_position.is_equal_approx(a._ear()),
			"Distance, tracking"
		)
		a.position.x = 40.
		voices.mix(EYE, DT)
		check(active().is_empty(), "Leaked distant call")
		a.position.x = 0.
		a.state = Animal.SHELTER
		a.state = Animal.WATCH
		voices.mix(EYE, DT)
		check(active().is_empty(), "Repeated startle spam")
		a.free()
	check(sounds.size() == H.IDS.size() * 2, "Separate sound pair per species")
	for k in [H.GUINEAFOWL, H.HOG]:
		var a := source(k, -0.61)
		var b := source(k, 0.63)
		a.group = [a, b]
		b.group = a.group
		a.state = Animal.WATCH
		b.state = Animal.WATCH
		voices.mix(EYE, DT)
		check(active().size() == 1, "Stagger responses")
		for i in 22:
			voices.mix(EYE, DT)
		var both = active()
		check(both.size() == 2, "Missing overlapping answers")
		if both.size() == 2:
			check(both[0].stream.data != both[1].stream.data, "Identical reply")
			check(both[0].global_position.x * both[1].global_position.x < 0, "Separate group positions")
		AudioServer.set_bus_mute(0, true)
		voices.mix(EYE, DT)
		check(active().is_empty(), "Leaked muted voice")
		AudioServer.set_bus_mute(0, false)
		voices.mix(EYE, DT)
		check(active().is_empty(), "Mute queued stale calls")
		a.free()
		b.free()
	# A large flock should leave room for an unrelated nearby voice.
	var flock := []
	for i in 6:
		flock.append(source(H.PLUMED, i * 0.29))
	for member in flock:
		member.group = flock
		member.state = Animal.WATCH
	var other := source(H.LEOPARD)
	other.state = Animal.WATCH
	for i in 23:
		voices.mix(EYE, DT)
	check(active().size() == 3, "Flock overwhelmed the mixer")
	check(active().any(func(v): return v.animal == other), "Flock masked a nearby alarm")
	other.free()
	for member in flock:
		member.free()
	voices.mix(EYE, DT)
	var bird := source(H.IBIS)
	bird.state = Animal.WATCH
	voices.mix(EYE, DT)
	await physics_frame
	await physics_frame
	check(active().size() == 1 and active()[0].playing, "Actual voice did not start")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var panel := BoxShape3D.new()
	panel.size = Vector3(1.0, 2.5, 0.1)
	collider.shape = panel
	wall.add_child(collider)
	wall.position = Vector3(0., 1., -0.55)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	var clear: float = active()[0].volume_db
	voices.mix(EYE, 0.15)
	check(active()[0].volume_db < clear - 6., "Solid did not muffle a call")
	wall.free()
	await physics_frame
	voices.mix(EYE, 0.15)
	check(is_equal_approx(active()[0].volume_db, clear), "Call remained muffled after clearing obstacle")
	bird.free()
	voices.mix(EYE, DT)
	check(active().is_empty(), "Unloaded animal left sound")
	voices.queue_free()
	for i in 10:
		await process_frame
		OS.delay_msec(15)
	if failures == 0:
		print(
			"PASS 123 calm/alarm pairs, spatial tracking, range, obstruction, two group answers, mute and unloading"
		)
	quit(1 if failures else 0)
