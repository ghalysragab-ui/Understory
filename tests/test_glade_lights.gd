extends SceneTree

const Glade := preload("res://forest/glade_lights.gd")
const Caps := preload("res://forest/caps.gd")
const Palette := preload("res://environment/palette.gd")
var player := {"position": Vector3(0., 2.2, 31.)}
var failures := 0


func surface_point(p: Vector3) -> Vector3:
	p.y = .35
	return p


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)


func _initialize():
	run.call_deferred()


func run():
	var scene := Glade.new()
	root.add_child(scene)
	scene.setup(self)
	var landing := Vector2i(scene._caps.visible_instance_count, scene._lights.visible_instance_count)
	check(landing.x >= 18 and landing.y >= 15, "Bank clusters present")
	var cap: Mesh = scene._caps.mesh
	check(cap.get_aabb().size.y > .22 and cap.get_aabb().size.x > .12, "Gills and fluted cap have volume")
	var histogram := [0, 0, 0, 0, 0, 0, 0]
	var total := 0
	for i in 400:
		var eye := Vector3(2819.3 * cos(i), 1., 2907. * sin(i))
		scene.update_patches(eye)
		for cluster in scene.clusters:
			histogram[cluster.kind] += 1
			total += 1
		for data in [scene._caps, scene._lights]:
			check(data.visible_instance_count >= 0 and data.visible_instance_count <= data.instance_count, "Bounded patch size")
	# Deterministic sample of 10,000 all-lowland cells outside the starter sites.
	check(total > 2900 and total < 3500, "Lowland availability near 32 percent")
	for i in histogram.size():
		var observed: float = histogram[i] * 100. / maxf(1., total)
		check(absf(observed - Caps.WEIGHTS[i]) < 2.5, "Observed frequency of " + Caps.NAMES[i])
	print("Lowland sample ", total, " / 10000, counts ", histogram)
	scene.update_patches(player.position)
	check(landing == Vector2i(scene._caps.visible_instance_count, scene._lights.visible_instance_count), "Clusters repeat after travel")
	var palette := Palette.new()
	root.add_child(palette)
	check(root.msaa_3d == Viewport.MSAA_4X and is_equal_approx(root.scaling_3d_scale,1.), "Native high quality")
	palette.quality(false)
	check(root.msaa_3d == Viewport.MSAA_DISABLED and root.scaling_3d_scale < .8, "Lighter setting")
	palette.quality(true)
	check(root.msaa_3d == Viewport.MSAA_4X, "Restore edge quality")
	if failures == 0:
		print("PASS grid-stable glow, mesh bounds and quality switches")
	quit(1 if failures else 0)
