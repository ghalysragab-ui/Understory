extends SceneTree
## Isolated geometry and articulation checks for both river residents.
const Giant := preload("res://fauna/river_giants.gd")
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		if failures <= 10:
			push_error(message)


func bounds(rig: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for joint in rig.find_children("*", "MeshInstance3D", true, false):
		check(joint.mesh.get_surface_count() == 1, "Expected one surface per joint")
		for v: Vector3 in joint.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point: Vector3 = joint.global_transform * v
			box = AABB(point, Vector3.ZERO) if first else box.expand(point)
			first = false
	return box


func resident(hippo: bool, young: bool, seed_id: int) -> Giant:
	var rig := Giant.new()
	root.add_child(rig)
	rig.setup(hippo, young, seed_id)
	return rig


func run():
	for hippo in [true, false]:
		for young in [true, false]:
			var a := resident(hippo, young, 42)
			var b := resident(hippo, young, 8181)
			var shape := bounds(a)
			var base := .54 if young else 1.
			var size := a.scale.y
			var again := resident(hippo, young, 42)
			check(a.scale.is_equal_approx(again.scale), "Build follows identity")
			check(not a.scale.is_equal_approx(b.scale), "Different same-age builds")
			check(absf(size / base - 1.) <= .04001, "Slight size variation")
			again.free()
			var length_m := 3.9 if hippo else 4.58
			var high := 1.78 if hippo else .66
			var front := -2.3 if hippo else -1.74
			print("hippo=", hippo, ", young=", young, ", xyz = ", shape)
			check(absf(shape.position.y) < .039 * size, "Rest pose should touch the ground")
			check(absf(shape.size.z / size - length_m) < .19, "Length")
			check(absf(shape.position.z / size - front) < .1, "Snout points along -Z")
			check(absf(shape.end.y / size - high) < .13, "Height")
			check(a._body.mesh == b._body.mesh, "Share meshes within an age group")
			check(
				(
					a._material.get_shader_parameter("animal")
					!= b._material.get_shader_parameter("animal")
				),
				"Individual coloration"
			)
			var pieces := a.find_children("*", "MeshInstance3D", true, false)
			check(pieces.size() <= 13, "Draw budget per resident")
			var tail := a._tail.back() as MeshInstance3D
			var home := tail.global_transform
			var jaw := a._jaw.rotation.x
			for i in 32:
				var u := i / 31.
				a.pose(i * .146, .78, u, u)
				for joint in pieces:
					check(joint.global_transform.is_finite(), "Finite transform")
			check(a._jaw.rotation.x < jaw - .4, "Threat display")
			check(not tail.global_transform.is_equal_approx(home), "Swimming motion")
			a.position.y = -a.waterline()
			a.pose(1., 1., 0., 1.)
			var floating := bounds(a)
			check(floating.end.y > .05 * size and floating.position.y < 0., "Head above water")
			a.free()
			b.free()
	if failures == 0:
		print("PASS articulated river residents and shared meshes")
	quit(0 if failures == 0 else 1)
