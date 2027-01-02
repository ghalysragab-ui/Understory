extends "test_patches.gd"
## Sample the hidden volume in each animated art rig. The probes use
## actual mesh geometry, including joints loaded from the Web export.
const H := Animal.H
const Giants := preload("res://fauna/river_giants.gd")
var total := 0
var histogram := [0, 0, 0, 0, 0]


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	session.encounter.set_process(false)
	for kind in H.IDS.size():
		for young in [false, true]:
			var model := Animal.model(kind, Vector3(.25, -.4, .35), young)
			world.add_child(model)
			model.animate(8., 1.4, .8, .3, 1.)
			coverage(model, H.NAMES[kind])
			model.free()
	for hippo in [false, true]:
		for young in [false, true]:
			var model := Giants.new()
			world.add_child(model)
			model.setup(hippo, young, 176)
			model.pose(.25, .37, .3, .2)
			coverage(model, "Hippo" if hippo else "Crocodile")
			model.free()
	for kind in River.HIPPO:
		shoal_coverage(kind)
	check(total == (H.IDS.size() + 2) * 2, "Missing rigs")
	check(histogram.min() > 0, "All four body sectors plus neutral contacts")
	check(book.tracks.is_empty() and book.xp == 0, "Sampling must be passive")
	print("Neutral and four body colors ", histogram)
	if not failures:
		print("PASS four body sectors on %d animated rigs across both ages and three shoals with moving yellow orbs" % total)
	quit(int(failures > 0))


func coverage(rig: Node3D, label: String) -> void:
	var counts := [0, 0, 0, 0, 0]
	var parts: Array = rig._segments if "_segments" in rig else [rig.get_child(0)]
	for piece: MeshInstance3D in parts:
		var box := piece.get_aabb()
		var geom := piece.mesh.generate_triangle_mesh()
		var grid := 10 if parts.size() > 1 else 16
		var axis := piece.global_basis.x.normalized()
		for row in grid:
			for col in grid:
				var start := box.position + box.size * Vector3(-.1, (row + .5) / grid, (col + .5) / grid)
				var contact := geom.intersect_ray(start, Vector3.RIGHT)
				if contact.is_empty():
					continue
				var id := Zones.on_model(rig, piece, contact.position, axis)
				if id < -1 or id >= Zones.YELLOW:
					check(false, "Unexpected body color on " + label)
					continue
				counts[id + 1] += 1
				histogram[id + 1] += 1
				if id >= 0 and counts[id + 1] == 1:
					var saved := rig.transform
					rig.rotate_y(.71)
					rig.scale *= 1.37
					var moved := Zones.on_model(rig, piece, contact.position, piece.global_basis.x.normalized())
					rig.transform = saved
					check(moved == id, "Transform changed zone " + label)
	check(counts.slice(1).min() > 0, "Missing inner color on %s %s" % [label, counts])
	total += 1


func shoal_coverage(kind: int) -> void:
	var swimmer = find_resident(kind)
	if not swimmer:
		check(false, "Missing shoal " + River.NAMES[kind])
		return
	var lens := Camera3D.new()
	lens.near = .001
	root.add_child(lens)
	var pose: Transform3D = world.shoals.global_transform * swimmer.pose()
	lens.global_basis = pose.basis.orthonormalized() * Basis(Vector3.UP, -.5 * PI)
	# An isolated copy keeps other swimmers from crossing the close view.
	var solo := River.Schools.new()
	var copy := River.Schools.Fish.new()
	copy.kind = kind
	copy.position = Vector3.UP * 50.
	copy.size = swimmer.size
	copy.yaw = swimmer.yaw
	copy.velocity = swimmer.velocity
	solo.fish.append(copy)
	var old: float = swimmer.beat
	for beat in [.13, .63]:
		swimmer.beat = beat
		var label: String = River.NAMES[kind]
		var head := River.Schools.yellow_frame(kind, beat)
		var radius := head.basis.x.length()
		var counts := [0, 0, 0, 0, 0, 0]
		copy.beat = beat
		lens.global_position = copy.pose() * (head.origin + Vector3.LEFT)
		check(solo.observe(lens) == kind and solo.framing >= 0., "Close view missed " + label)
		# Independently average opposite vertices from the animated ring.
		var hull = world.shoals._surfaces[kind]
		var ends := [INF, -INF]
		lens.global_position = pose * (head.origin + Vector3.LEFT)
		check(world.shoals.zone_color(swimmer, lens) == Zones.YELLOW, "Missing yellow " + label)
		lens.global_position += pose.basis.y * radius * 1.1
		check(world.shoals.zone_color(swimmer, lens) != Zones.YELLOW, "Large yellow " + label)
		for index in hull.rest.size():
			var v: Vector3 = hull.rest[index]
			if hull.uv[index].x < .5 and is_equal_approx(v.z, -.4) and absf(v.y) < .00001:
				ends[0] = minf(ends[0], hull.bent[index].x)
				ends[1] = maxf(ends[1], hull.bent[index].x)
		var midpoint := Vector3((ends[0] + ends[1]) * .5, 0., -.4)
		check(head.origin.is_equal_approx(midpoint), "Off-center fish orb " + label)
		for i in 12:
			for j in 12:
				lens.global_position = pose * Vector3(-1., (i - 5.5) / 40., (j - 7.5) / 17.)
				var color: int = world.shoals.zone_color(swimmer, lens)
				if color < -1 or color > Zones.YELLOW:
					check(false, "Unexpected shoal color on " + River.NAMES[kind])
					continue
				counts[color + 1] += 1
		check(counts.min() > 0, "Missing shoal color %s %s" % [River.NAMES[kind], counts])
	swimmer.beat = old
	solo.free()
	lens.free()
