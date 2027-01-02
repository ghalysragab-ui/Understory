extends SceneTree
## Exercise all forty identities and both poses without spawning patrol AI.
const Art := preload("res://forest/ranger_art.gd")
const OUT := "res://../build/shots/ranger-art/"
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, reason: String):
	if not ok:
		failures += 1
		push_error(reason)


func run():
	var heads := {}
	var seats := {}
	for variant in 40:
		var ranger := Art.new()
		root.add_child(ranger)
		ranger.setup(variant)
		ranger.position = Vector3(5., 0., 2.)
		check(ranger._parts.size() == 12, "Twelve articulated surfaces")
		heads[ranger._head.mesh] = true
		for segment in ranger._parts:
			check(segment.mesh != null and segment.mesh.get_surface_count() == 1, "Single surface per joint")
		var t := 0.
		for speed: float in [0., 1.6, 5., 0.]:
			for frame in 32:
				t += .033
				ranger.pose(t, speed, speed > 2., variant * .7)
				for boot in ranger._boots:
					var sole: Vector3 = boot.to_global(Vector3.DOWN * .093)
					check(sole.is_finite() and sole.y >= -.015 and sole.y < .42, "Stride follows ground")
				if speed > 2. and frame == 31:
					var beacon := ranger.beacon_position() - ranger.position
					check(beacon.z < -.48 and beacon.y > .85, "Alert light faces forward")
		ranger.tagged = true
		check(ranger._signal.albedo_color.g > .98, "Lit lens")
		ranger.free()
		var seat := Art.seated(variant)
		seats[seat.mesh] = true
		var bounds := seat.mesh.get_aabb()
		check(bounds.position.z < -.55 and bounds.position.y < -.49 and bounds.end.y > .77, "Seated hip origin")
		check(seat.mesh.get_surface_count() == 1, "One draw per passenger")
		seat.free()
	check(heads.size() == 4 and seats.size() == 4, "Reuse across patrols")
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
	if not failures:
		print("PASS four cached walking and seated figures, idle, patrol, running and signal")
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
	for i in 4:
		var point := patrol[i].position + Vector3.UP * 1.44
		patrol[i].rotation.y = -.28
		patrol[i].pose(0.,0.,false,.5)
		await photo(camera, "portrait%d" % i, point + Vector3(0.,.164,-1.), point, 48.)
		patrol[i].hide()
		var rider := Art.seated(i)
		root.add_child(rider)
		rider.position = Vector3((1.5-i)*.861,.52,0.)
		rider.rotation.y = -.47
	await photo(camera, "seats", Vector3(0.,1.14,-3.42), Vector3.UP*.67, 35.)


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
