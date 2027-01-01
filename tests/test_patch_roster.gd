extends "test_patches.gd"
## Sample rendered mesh data in the regular forest scene, including actors
## built from the Web pack. No encounter events are used for this check.
const H := Animal.H
var histogram := [0, 0, 0, 0, 0]


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	session.encounter.set_process(false)
	var completed := 0
	for kind in H.IDS.size():
		var a := stage(kind)
		if not a:
			check(false, "Could not stage " + H.NAMES[kind])
			continue
		var layout = a.rig._material.get_shader_parameter("patch_layout")
		if layout is Vector4 and layout.is_finite() and layout.x > 0.:
			coverage(a.rig, layout, H.NAMES[kind])
			completed += 1
		else:
			check(false, "Missing shader layout " + H.NAMES[kind])
		a.free()
	check(completed == H.IDS.size(), "Missing layouts")
	check(histogram.min() > 0, "Plain background and all four pigments present")
	check(book.tracks.is_empty() and book.xp == 0, "Sampling must be passive")
	print("Vertex samples, plain then four colors ", histogram)
	if not failures:
		print("PASS shader layouts on %d live forest species" % completed)
	quit(int(failures > 0))


func coverage(rig: Node3D, layout: Vector4, label: String) -> void:
	var total := 0
	var colored := 0
	for piece: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not piece.mesh or not piece.is_visible_in_tree():
			continue
		for surface in piece.mesh.get_surface_count():
			var positions: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var stride := maxi(1, floori(positions.size() / 160.))
			for i in range(0, positions.size(), stride):
				var index := Patches.at(positions[i], layout)
				if index < -1 or index >= Patches.BONUS.size():
					check(false, "Unknown pigment " + label)
					return
				histogram[index + 1] += 1
				total += 1
				if index >= 0:
					colored += 1
	check(total > 0 and colored > 0, "Visible mesh pigment " + label)
	if colored < .05 * total:
		print("Low coverage ", label, " ", colored, "/", total)


func stage(kind: int) -> Animal:
	for i in 6:
		var a := Animal.new()
		a.staged = true
		world.wildlife.add_child(a)
		var z := 24. - 4. * i
		var spot: Vector3 = world.floor_point(-30.8 + 3. * i, .47)
		if kind in H.AQUATIC:
			spot = Vector3(world.river_x(z), 0., z)
		if a.setup(world, kind, spot, 911 + kind, 0):
			return a
		a.free()
	return null
