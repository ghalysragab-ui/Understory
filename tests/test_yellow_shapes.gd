extends SceneTree
## Probe every solid yellow shape in two poses, without changing game state.
const Animal := preload("res://fauna/animal.gd")
const Giant := preload("res://fauna/river_giants.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const Paint := preload("res://fauna/coat_mark.gd")
var failures := 0
var models := 0
var pearls := 0
var relocated := 0
var reduced := 0
var camera := Camera3D.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 10:
			push_error(label)


func run() -> void:
	root.add_child(camera)
	for young in [false, true]:
		for kind in Animal.H.IDS.size():
			var rig := Animal.model(kind, Vector3(.25, -.4, .35), young)
			root.add_child(rig)
			for phase in [.1, 1.37]:
				rig.animate(phase, 1.4, .8, .3, 1.)
				probe(rig)
			check_fit(rig, kind, young)
			rig.free()
			models += 1
		for hippo in [true, false]:
			var rig := Giant.new()
			root.add_child(rig)
			rig.setup(hippo, young, 176)
			for phase in [.1, 1.37]:
				rig.pose(phase, .37, .3, .2)
				probe(rig)
			check_fit(rig, -1, young, not hippo)
			rig.free()
			models += 1
	silhouette()
	print("Yellow layout on %d rigs, two poses, %d pearls, %d errors" % [models, pearls, failures])
	if failures == 0:
		print("PASS yellow fits on %d rigs, %d relocated, %d reduced" % [models, relocated, reduced])
	quit(int(failures > 0))


func check_fit(rig: Node3D, kind: int, young: bool, long_profile := false) -> void:
	var focus := rig.get_focus() as MeshInstance3D
	var faces := Zones._front_faces(focus.mesh)
	if faces.is_empty():
		check(false, "Missing front mesh %d" % kind)
		return
	var box := focus.get_aabb()
	var old := box.get_center()
	if long_profile:
		old.z += box.size.z * .16
	var size := box.get_shortest_axis_size() * (.185 if long_profile else .22) * Zones.ORB_SCALE * Zones.YELLOW_SCALE
	var local := (rig.global_transform.affine_inverse() * focus.global_transform).affine_inverse() * Zones.yellow_shapes(rig)[0]
	var radius := local.basis.x.length()
	var moved := not local.origin.is_equal_approx(old)
	var smaller := radius < size - .00001
	relocated += int(moved)
	reduced += int(smaller)
	check(radius > 0. and radius <= size + .00001, "Unexpected size %d" % kind)
	if kind in [Animal.H.HOG, Animal.H.GIANT_HOG, Animal.H.ELEPHANT]:
		check(not moved and not smaller, "Changed reference model %d" % kind)
	if kind == Animal.H.BONGO:
		if young:
			check(not moved and not smaller, "Changed the already fitted young bongo")
		else:
			check(local.origin.y < old.y - box.size.y * .10, "Bongo still follows the horns")
	# Work in final orb units so even the smallest rigs are well above the
	# engine's absolute triangle intersection tolerances.
	var surface := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = local.affine_inverse() * faces
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shell := surface.generate_triangle_mesh()
	for i in 96:
		var y := 1. - (i + .5) / 48.
		var w := sqrt(1. - y * y)
		var direction := Vector3(w * cos(i * 2.399963), y, w * sin(i * 2.399963))
		var result := shell.intersect_ray(Vector3.ZERO, direction)
		if result.is_empty() or result.position.length() < .99999:
			check(false, "Exposed orb %d, direction %d" % [kind, i])
			break


func probe(rig: Node3D) -> void:
	var layout := Zones.yellow_shapes(rig)
	if layout.size() < 10 or layout.size() > 98:
		check(false, "Orb or strand missing on " + rig.name)
		return
	var saved := rig.transform
	rig.rotation = Vector3(.18, -.53, .07)
	rig.scale *= 1.67
	var direction := rig.global_basis.x.normalized()
	var eye := rig.to_global(layout[0].origin) - direction * 4.
	check(not Zones.touches_yellow(rig, eye, -direction), "Reverse direction selected yellow")
	check(not Zones.touches_yellow(rig, eye, Vector3.ZERO), "Zero direction selected yellow")
	for i in layout.size():
		var point := rig.to_global(layout[i].origin)
		check(Zones.touches_yellow(rig, point - direction * 4., direction), "Missing shape %d" % i)
		if i > 0:
			pearls += 1
		if i > 1:
			var mid := point.lerp(rig.to_global(layout[i - 1].origin), .5)
			check(Zones.touches_yellow(rig, mid - direction * 4., direction), "Gap in pearl overlap")
	rig.transform = saved


class Fixture extends Node3D:
	func get_focus() -> Node3D:
		return get_child(1)


func silhouette() -> void:
	var rig := Fixture.new()
	root.add_child(rig)
	for x in [-2., 2.]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.position.x = x
		rig.add_child(mesh)
	var layout := Zones.yellow_shapes(rig)
	# Unit boxes have known original dimensions. Check all three axes,
	# the fixed centers, and the 15% increase on the separate yellow orb alone.
	var piece := rig.get_child(0) as MeshInstance3D
	var core := Zones.frame(piece.mesh)
	check(core.origin.is_zero_approx(), "Changed main center")
	check(core.basis.get_scale().is_equal_approx(Vector3(.300, .296, .2912)), "Main size")
	camera.position = piece.position + Vector3.BACK * 4.
	check(Paint.sample(rig, camera).color == 0, "Body center must use the pink sector at the tie")
	check(layout[0].origin == Vector3.RIGHT * 2., "Changed extra center")
	check(layout[0].basis.get_scale().is_equal_approx(Vector3.ONE * .2024 * 1.15), "Extra size")
	var from_edge := layout[0].origin + Vector3.UP * .225 + Vector3.BACK * 4.
	check(Zones.touches_yellow(rig, from_edge, Vector3.FORWARD), "Missing enlarged yellow rim")
	check(not Zones.touches_yellow(rig, from_edge + Vector3.UP * .014, Vector3.FORWARD), "Extra orb too large")
	var size := .8 * .61 * (4. - .94 * .22 - .97 * .375) / 11.
	for i in range(1, layout.size()):
		check(layout[i].basis.get_scale().is_equal_approx(Vector3.ONE * size), "Pearl size")
	var mid := layout[layout.size() >> 1].origin
	camera.position = mid + Vector3.BACK * 4.
	check(Zones.touches_yellow(rig, camera.position, Vector3.FORWARD), "Missing test pearl")
	var gap := Paint.sample(rig, camera)
	check(gap.color == -1 and not gap.stamp.is_empty(), "A cosmetic fallback counted as a real contact")
	var bridge := MeshInstance3D.new()
	bridge.mesh = BoxMesh.new()
	bridge.position = mid
	rig.add_child(bridge)
	var result := Paint.sample(rig, camera, Vector3.ZERO, false)
	check(result.color == Zones.YELLOW and result.stamp.is_empty(), "No-decal contact missed")
	camera.position += Vector3.UP
	check(Paint.sample(rig, camera, Vector3.UP).color == Zones.YELLOW, "View offset missed")
	camera.position = layout[0].origin + Vector3.BACK * 4. + Vector3.UP * .26
	check(Paint.sample(rig, camera).color == -1, "Halo incorrectly selected yellow")
	rig.free()
