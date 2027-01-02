extends "test_brush.gd"
## Compare habitat cover against the original plant transforms at the
## horizontal and vertical boundaries of every growth habit.


func _initialize() -> void:
	var plants := Flora.new()
	for kind in Flora.HEIGHT.size():
		var root_at := Vector3(-5.05, .23 * kind, -90. + 12. * kind)
		plants.plant(kind, root_at, .71 + .065 * kind, .37 * kind)
	plants.finish()
	for i in plants._poses.size():
		var pose := plants._poses[i]
		var kind := plants._instances[i].z
		var radius: float = Flora.WIDTH[kind] * pose.basis.x.length()
		var crown: float = pose.origin.y + Flora.HEIGHT[kind] * pose.basis.y.length()
		var shade := .24 if kind == Flora.SEDGE else .56
		for offset: float in [-.000001, 0., .000001]:
			var p := pose.origin + Vector3.RIGHT * (radius + offset)
			var inside := pose.origin.distance_squared_to(p) <= radius * radius
			var expected := shade if inside else 0.
			check(plants.cover_at(p, crown - .001) == expected, "Root reach for form %d" % kind)
		check(plants.cover_at(pose.origin, crown) == 0., "Crown height for form %d" % kind)
	plants.free()
	if not failed:
		print("PASS exact plant cover across growth habits, bin edges and crown heights")
	quit(int(failed))
