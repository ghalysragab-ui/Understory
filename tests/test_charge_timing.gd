extends "test_defence.gd"
## Reuse the level glade and movement from the game. Test the same input
## delays as the pre-change build, independent of the chance of a stand.
const Walker := preload("res://walker.gd")
const STEP := 1. / 60.
const GAP := {H.ELEPHANT: 8., H.GORILLA: 8., H.CHIMP: 8., H.GIANT_HOG: 5., H.HOG: 4.}
# b1e4fd7, seed 911. Number of 50 ms delays tested, successful sprint
# delays and successful walking delays. Both directions gave the same counts.
const BASELINE := {
	H.ELEPHANT: Vector3i(55, 52, 48),
	H.GORILLA: Vector3i(23, 19, 13),
	H.CHIMP: Vector3i(23, 20, 15),
	H.GIANT_HOG: Vector3i(19, 16, 12),
	H.HOG: Vector3i(15, 13, 10)
}


func run():
	root.add_child(glade)
	wild.warning.connect(func(kind): calls.append(kind))
	wild.contact.connect(func(_kind, damage): hits.append(damage))
	await physics_frame
	await physics_frame
	var prior := 0
	var current := 0
	var trials := 0
	for kind in GAP:
		var name: String = H.NAMES[kind]
		var base: Vector3i = BASELINE[kind]
		var stationary := trial(kind, 0., 0)
		check(stationary > 0, name + " stationary control missed")
		for sign_x in [-1., 1.]:
			var sprint := 0
			var walk := 0
			for i in base.x:
				var sprint_safe := trial(kind, sign_x * Walker.SPRINT, i * 3) < 0
				var walk_safe := trial(kind, sign_x * Walker.WALK, i * 3) < 0
				sprint += int(sprint_safe)
				walk += int(walk_safe)
				if i == 0:
					check(sprint_safe, name + " early sprint must avoid contact")
				if i == base.x - 1:
					check(not sprint_safe and not walk_safe, name + " late control escaped")
			check(sprint < base.y and walk < base.z, name + " dodge window did not narrow")
			print("%s side %+d, contact frame %d, sprint %d/%d, walk %d/%d successful starts vs baseline" %
				[name, int(sign_x), stationary, sprint, base.y, walk, base.z])
			prior += base.y + base.z
			current += sprint + walk
			trials += base.x * 2
	reset()
	# Balance target is roughly half the original set of successful start
	# times. Do not require every species to have the same reaction window.
	var ratio := float(current) / prior
	check(ratio >= .4 and ratio <= .6, "Combined timing window outside balance range")
	if not failures:
		print("PASS %d sidestep trials, %d successful starts vs %d previously (%.1f%% retained)" %
			[trials, current, prior, ratio * 100.])
	quit(int(failures > 0))


func trial(kind: int, pace: float, delay: int) -> int:
	reset()
	var a := resident(kind, GAP[kind], false, 911)
	a.react_to_encounter(ORIGIN, 6.)
	wild.defence._begin(wild, a, ORIGIN, true)
	var started := -1
	for frame in 300:
		# Delay zero starts on the first moving tick after the warning.
		if started < 0 and wild.defence.phase == Defence.RUSH:
			started = frame
			check(frame > 0 and calls == [kind], "Missing warning")
		if started >= 0 and frame - started >= delay:
			glade.player.velocity = Vector3.RIGHT * pace
			glade.player.position += glade.player.velocity * STEP
		wild.defence.update(wild, STEP)
		a.tick(STEP, glade.player.position + Vector3.UP * Walker.EYE, glade.player.velocity.length(), 1., traces)
		if hits:
			check(started >= 0, "Contact before the rush")
			return frame - started
		if wild.defence.phase in [Defence.RECOVER, Defence.IDLE]:
			check(started >= 0, "Missing rush phase")
			return -1
	check(false, "Timed out")
	return -1
