extends SceneTree
## Exercise all forty identities and all three poses without spawning patrol AI.
const Art := preload("res://forest/ranger_art.gd")
const Ring := preload("res://forest/ranger_ring.gd")
const OUT := "res://../build/shots/ranger-art/"
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, reason: String):
	if not ok:
		failures += 1
		push_error(reason)


# Each pose keeps its uniform, including the gloves and buttoned cuffs.
func covered(mesh: Mesh) -> bool:
	var paint: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var cuff := 0
	var glove := 0
	for color in paint:
		if color in Art.SKINS:
			return false
		if color == Art.CUFF:
			cuff += 1
		if color == Art.GLOVE:
			glove += 1
	return cuff >= 16 and glove >= 64


func counter_check(ranger: Art, t: float, speed: float):
	# Compare with an uninterrupted stride at the same timestamps.
	var control := Art.new()
	root.add_child(control)
	control.setup(0)
	for rig in [ranger, control]:
		rig.pose(0., speed, false, .4)
		rig.pose(t, speed, false, .4)
	var origin := ranger.transform
	ranger.recoil_from_counter()
	for offset: float in [.04, .084, .21, .31, .43]:
		ranger.pose(t + offset, speed, false, .4)
		control.pose(t + offset, speed, false, .4)
		check(ranger.transform == origin, "Flinch never moves the patrol")
		var lean := ranger._body.rotation.x - control._body.rotation.x
		if is_equal_approx(offset, .084):
			check(lean > .15 and lean < .23, "Brief measured lean")
			ranger.recoil_from_counter()
		if is_equal_approx(offset, .31):
			check(lean > 0. and lean < .06, "Ease back after leaning")
		if speed == 0.:
			for boot in ranger._boots:
				check(absf(boot.to_global(Vector3.DOWN * .093).y) < .001, "Both soles planted")
	for i in control._parts.size():
		check(ranger._parts[i].transform.is_equal_approx(control._parts[i].transform),
			"Recover the previous gait without shifting cadence")
	control.free()


func check_anchor(ranger: Art) -> void:
	var local := Ring.Zones.head_center(ranger._head.mesh)
	check(local.distance_to(Vector3(0., .125, -.005)) < .018, "Head center excludes hats and packs")
	var delta := ranger._head.to_global(local) - Ring.center(ranger)
	for angle in [0., PI * .5, PI, -.72]:
		var view := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, .17)
		var gem := Ring.gem_offset(ranger, view)
		var expected := Vector2(delta.dot(view.x), delta.dot(view.y))
		check((gem * Ring.RADIUS).distance_to(expected) < .00001, "Animated head projection")
		var beads := Ring.pearls(gem)
		var edge := gem.normalized()
		for bead in beads:
			check(bead.distance_to(edge) <= 2. * Ring.PEARL_RADIUS, "Disconnected strand")
			edge = bead
		check(gem.length() < 1. or edge.distance_to(gem) <= Ring.GEM_SIZE + Ring.PEARL_RADIUS,
			"Strand misses yellow orb")


func run():
	var heads := {}
	var trackers := {}
	for variant in 40:
		var ranger := Art.new()
		root.add_child(ranger)
		ranger.setup(variant)
		ranger.position = Vector3(5., 0., 2.)
		check(ranger._parts.size() == 14, "Twelve body pieces plus scanner and daypack")
		heads[ranger._head.mesh] = true
		trackers[ranger._tracker.mesh] = true
		var joints := ranger._parts.duplicate()
		var meshes := []
		var standing := []
		for segment in ranger._parts:
			meshes.append(segment.mesh)
			standing.append(segment.transform)
			check(segment.mesh != null and segment.mesh.get_surface_count() == 1, "Single surface per joint")
		for wrist in ranger._wrists:
			check(covered(wrist.mesh), "Full sleeves and gloves on foot")
		var t := 0.
		for speed: float in [0., 1.6, 5., 0.]:
			for frame in 32:
				t += .033
				ranger.pose(t, speed, speed > 2., variant * .7)
				if frame in [0, 16, 31]:
					check_anchor(ranger)
				for boot in ranger._boots:
					var sole: Vector3 = boot.to_global(Vector3.DOWN * .093)
					check(sole.is_finite() and sole.y >= -.015 and sole.y < .42, "Stride follows ground")
				if speed > 2. and frame == 31:
					var beacon := ranger.beacon_position() - ranger.position
					check(beacon.z < -.48 and beacon.y > .85, "Alert light faces forward")
		if variant == 0:
			counter_check(ranger, t, 0.)
			counter_check(ranger, t, 5.)
		ranger.tagged = true
		check(ranger._signal.albedo_color.g > .98, "Lit lens")
		# Cycle between all poses on the same instance, including a seat change.
		for place in [0, 3, variant % 4]:
			ranger.pose_seated(place)
			check_anchor(ranger)
			check(ranger._body.position.is_zero_approx(), "Seated hip origin")
			check(not ranger._shadow.visible and not ranger._tracker.visible and not ranger._pack.visible,
				"Passenger accessories stowed")
			check(not ranger._tracker.get_child(0).is_visible_in_tree(), "No floating beacon")
			check(is_zero_approx(ranger._head.rotation.y) == (place == 0), "Driver looks forward")
			for i in 2:
				var wrist := ranger._wrists[i]
				check(wrist.is_visible_in_tree() and covered(wrist.mesh), "Both gloves and sleeves when seated")
				var foot := ranger.to_local(ranger._boots[i].global_position)
				check(is_equal_approx(foot.z, -Art.LENGTH) and is_equal_approx(foot.y, -Art.LENGTH),
					"Seated knees and feet")
			check(joints == ranger._parts, "Rider keeps existing joints")
		ranger.pose_defeated()
		check_anchor(ranger)
		check(ranger._body.position.y < .12 and ranger._head.rotation.x < 0., "Seated at rest")
		check(not ranger._tracker.visible and ranger._shadow.visible, "Resting without scanner")
		for i in 2:
			var heel := ranger._boots[i].to_global(Vector3(0., -.078, .069))
			check(absf(heel.y) < .015, "Resting heel on ground")
			var hand := ranger._wrists[i].to_global(Vector3.DOWN * .276)
			var knee := ranger._shins[i].global_position
			check(hand.y < .37 and hand.z < knee.z, "Arms resting over knees")
		check(joints == ranger._parts, "Resting ranger keeps existing joints")
		ranger.pose(0., 0., false, 0.)
		check(ranger._tracker.visible and ranger._shadow.visible and ranger._pack.visible, "Walking accessories")
		check(joints == ranger._parts, "Walking ranger keeps existing joints")
		for i in joints.size():
			check(joints[i].mesh == meshes[i], "Mesh identity retained")
			check(joints[i].transform.is_equal_approx(standing[i]), "Restore joint %d after pose changes" % i)
		ranger.free()
	check(heads.size() == 4 and trackers.size() == 4, "Reuse across patrols")
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
	if not failures:
		print("PASS 40 animated head anchors, four views, persistent joints, walking, seated, resting, full sleeves, gloves, signal and flinch")
	quit(int(failures > 0))


func capture():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var camera := Camera3D.new()
	root.add_child(camera)
	var floor_mesh := MeshInstance3D.new()
	root.add_child(floor_mesh)
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(80,80)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("194048")
	floor_plane.material = mat
	floor_mesh.mesh = floor_plane
	var patrol: Array[Art] = []
	for i in 4:
		var ranger := Art.new()
		patrol.append(ranger)
		root.add_child(ranger)
		ranger.setup(i)
		ranger.position.x = (1.5-i) * 1.025
		ranger.rotation.y = [-.3, .51, 2.63, .42][i]
		ranger.pose(1.75, [0.,1.35,1.6,5.][i], i == 3, .8 + i * .51)
	await photo(camera, "group", Vector3(0.,1.38,-3.76), Vector3.UP*.936, 35.)
	var arm := patrol[0].position + Vector3(-.224, 1.013, -.108)
	await photo(camera, "cuff", arm + Vector3(-.614,.182,-.513), arm, 45.)
	for i in 4:
		patrol[i].rotation.y = -.84
		patrol[i].pose(0., 0., false, .2)
		patrol[i].recoil_from_counter()
		patrol[i].pose([0., .084, .25, .43][i], 0., false, .2)
	await photo(camera, "counter", Vector3(0.,1.38,-3.76), Vector3.UP*.936, 35.)
	for i in 4:
		var point := patrol[i].position + Vector3.UP * 1.44
		patrol[i].rotation.y = -.28
		patrol[i].pose(0.,0.,false,.5)
		await photo(camera, "portrait%d" % i, point + Vector3(0.,.164,-1.), point, 48.)
		patrol[i].hide()
	for i in 4:
		var rider := patrol[i]
		rider.show()
		rider.pose_seated(i)
		rider.position = Vector3((1.5-i)*.861,.54,0.)
		rider.rotation.y = -.47
	await photo(camera, "seats", Vector3(0.,1.14,-3.92), Vector3.UP*.67, 35.)
	for i in 4:
		patrol[i].position = Vector3.RIGHT * (1.5-i) * 1.06
		patrol[i].rotation.y = [-1.14, -.62, -.17, .55][i]
		patrol[i].pose_defeated()
	await photo(camera, "resting", Vector3(0.,1.35,-5.14), Vector3.UP*.43, 35.)


func photo(camera: Camera3D, label: String, at: Vector3, to: Vector3, fov: float):
	camera.position = at
	camera.look_at(to)
	camera.fov = fov
	RenderingServer.global_shader_parameter_set("walker", at)
	RenderingServer.global_shader_parameter_set("daylight", 1.)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(OUT + label + ".png") == OK, "Save image")
