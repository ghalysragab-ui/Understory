extends "test_falling_body.gd"
## Check the pose against the sole of the visible model in rig coordinates.
const Elephant := preload("res://fauna/elephant.gd")


func sole(rig: Elephant, i: int) -> Vector3:
	return rig.to_local(rig._hooves[i].to_global(Vector3.DOWN * rig._foot))


func run() -> void:
	for calf in [false, true]:
		var a := actor(H.ELEPHANT, calf, false)
		root.add_child(a)
		a.position = Vector3(-27., 3., 2.)
		a.rotation.y = 1.217
		var rig: Elephant = a.rig
		rig.animate(2., 1., 0., 1., 0.)
		var rest := traces(rig)
		var tip := rig._trunk.back().global_position as Vector3
		rig.defence_pose(1., 0., 0., 0., 0.)
		check(rig._trunk.back().global_position.y > tip.y + rig.scale.y, "Visible warning")
		rig.defence_pose(0., 1., 1., 0., 1.)
		check(sole(rig, 0).y > .55, "Raised forefoot")
		var raised := traces(rig)
		for tick in 12:
			rig.defence_pose(0., 1., 1., 0., 1.)
		check(raised == traces(rig), "No cumulative joint drift")
		rig.defence_pose(0., 0., 0., 0., 0.)
		check(rest == traces(rig), "Cancellation returns to ordinary stance")
		for tick in 100:
			var t := tick / 90.
			var reach := smoothstep(0., .38, t) * (1. - smoothstep(.78, 1.10, t))
			var lift := smoothstep(0., .38, t) * (1. - smoothstep(.48, .66, t))
			var impact := smoothstep(.66, .73, t) * (1. - smoothstep(.73, 1.06, t))
			rig.animate(2. + t, 1., 0., 1., 0.)
			rig.defence_pose(0., 1. - smoothstep(.66, 1.10, t), lift, impact, reach)
			for i in range(1, 4):
				check(absf(sole(rig, i).y) < .002, "Weight on supporting legs")
			if t >= .66 and t <= .78:
				check(sole(rig, 0).distance_to(Elephant.STAMP) < .001, "Stomp meets contact point")
		rig.animate(2., 1., 0., 1., 0.)
		check(rest == traces(rig), "Regular gait restored")
		a.free()
	if not failures:
		print("PASS elephant display, planted feet, stomp, recovery and cancellation")
	quit(int(failures > 0))
