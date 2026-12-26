extends "res://../tests/test_decisions.gd"
## Exercise every supported rig on the same sloping, unobstructed bank.
const Needs := preload("res://fauna/needs.gd")


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	for kind in Needs.DRINKERS:
		var a := resident(kind, Vector3(7., .4, 0.))
		a.mind.needs.thirst = .99
		a._wait = .03
		a._depart(false)
		var reached := false
		for frame in 630:
			a.tick(.033, FAR, 0., 1., traces)
			if a.mind.needs.dip > .98:
				var tip: Vector3
				if kind == H.ELEPHANT:
					tip = a.rig._trunk[-1].to_global(Vector3.DOWN * a.rig.REACH)
				else:
					tip = a.mind._head.to_global(Needs.Watering.MUZZLE[kind])
				check(
					tip.x < 4. and absf(tip.y) < .045,
					"Missed water for %s at %s" % [H.IDS[kind], tip]
				)
				reached = true
				break
		check(reached, "No drink for " + H.IDS[kind])
		clear()
	if not failures:
		print("PASS ", Needs.DRINKERS.size(), " drinking rigs at water level")
	quit(1 if failures else 0)
