extends SceneTree
## Compare the distance shortcut to always projecting a nearby companion
## onto the entire stride. Include intersecting and separating paths.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")


func contact(a: Animal, other: Animal, p: Vector3, start: Vector3) -> bool:
	var radius: float = 1.375 * (H.WIDTH[a.kind] * a.size + H.WIDTH[other.kind] * other.size)
	var nearest := p
	if start.is_finite() and start != p:
		nearest = Geometry3D.get_closest_point_to_segment(other.position, start, p)
	var gap := nearest.distance_squared_to(other.position)
	if gap >= radius * radius:
		return false
	var origin := start if start.is_finite() else a.position
	var initial := origin.distance_squared_to(other.position)
	if not a.rig or initial >= radius * radius or initial >= p.distance_squared_to(other.position):
		return true
	return start.is_finite() and gap + .000001 < initial


func _initialize():
	var a := Animal.new()
	var b := Animal.new()
	a.group = [a, b]
	var rng := RandomNumberGenerator.new()
	rng.seed = 82301
	var probes := 0
	var contacts := 0
	for moving in [false, true]:
		if moving:
			a.rig = Node3D.new()
			a.add_child(a.rig)
		for k in H.IDS.size():
			a.kind = k
			b.kind = k
			for scale_factor in [.54, 1., 1.04]:
				a.size = scale_factor
				b.size = 1.04
				var width: float = H.WIDTH[k] * (a.size + b.size)
				for i in 32:
					var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
					a.position = Vector3(5472., 1., -5120.) if i % 2 else Vector3.ZERO
					var p := a.position + dir * rng.randf_range(0., 4.)
					var start := a.position if moving else Vector3.INF
					var sideways := Vector3.UP.cross(dir) * width * rng.randf_range(-2., 2.)
					b.position = a.position.lerp(p, rng.randf_range(-.5, 1.5)) + sideways
					if i % 4 == 0:
						b.position = a.position.lerp(p, .5)
					elif i % 4 == 1:
						b.position = a.position - dir * width * .1
					elif i % 4 == 2:
						b.position += dir * 12.
					var expected := contact(a, b, p, start)
					if a._crowded(p, start) != expected:
						push_error("Herd spacing mismatch for %s, case %d" % [H.IDS[k], i])
						quit(1)
						return
					contacts += int(expected)
					probes += 1
	a.free()
	b.free()
	print("PASS %d herd spacing checks with %d contacts" % [probes, contacts])
	quit()
