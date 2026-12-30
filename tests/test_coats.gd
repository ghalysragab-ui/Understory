extends SceneTree
## Exercise the authored surface, its fur and the shared in-game meshes.
const Primate := preload("res://fauna/primates.gd")
const Animal := preload("res://fauna/animal.gd")
const Appearance := preload("res://fauna/appearance.gd")
const Giant := preload("res://fauna/river_giants.gd")
const Eye := preload("res://fauna/eye.gd")
const H := preload("res://fauna/habitats.gd")
var failures := 0


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)


func _initialize():
	test_surface()
	for juvenile in [false, true]:
		test_eyes(juvenile)
		test_ape(H.GORILLA, juvenile)
		test_ape(H.CHIMP, juvenile)
	if failures == 0:
		print("PASS tapered normals, deterministic locks, bare skin, shared ape meshes, mantle and 250 pairs of eyes")
	quit(1 if failures else 0)


func test_surface():
	var model := Primate.new()
	var previous := PackedVector3Array()
	for pass_index in 2:
		var arm := model.part(model, Vector3.ZERO)
		model.tube(arm, [Vector3.ZERO, Vector3.DOWN], [.4, .2], Color.BLACK, 12)
		var piece: Primate.Piece = model._draft[arm]
		var expected := (Vector3.RIGHT + .2 * Vector3.DOWN).normalized()
		check(piece.normals[0].is_equal_approx(expected), "Normal must follow taper")
		var before := piece.points.size()
		model._locks(arm, Vector3.DOWN, .08, 100.)
		check(piece.points.size() > before, "No silhouette hair on the arm")
		if pass_index:
			check(previous == piece.points, "Baking the same surface changed its hair")
		previous = piece.points
		for i in range(before, piece.points.size()):
			check(piece.points[i].is_finite(), "Invalid hair vertex")
			check(piece.normals[i].is_normalized(), "Invalid hair normal")
	model.free()


func test_ape(kind: int, juvenile: bool):
	var actor := Animal.model(kind, Vector3.ZERO, juvenile)
	var twin := Animal.model(kind, Vector3.ONE, juvenile)
	var pieces := actor.find_children("*", "MeshInstance3D", true, false)
	var others := twin.find_children("*", "MeshInstance3D", true, false)
	var cost := 0
	for i in pieces.size():
		var mesh: ArrayMesh = pieces[i].mesh
		check(mesh == others[i].mesh, "Joint did not reuse its mesh")
		check(mesh.get_surface_count() == 1, "Extra surface per joint")
		cost += mesh.surface_get_array_len(0)
	check(cost < 30000, "Ape geometry exceeds the vertex budget")
	var arm: MeshInstance3D = actor.get("_upper")[0]
	check(arm.mesh.surface_get_array_len(0) > 500, "Arm is missing its locks")
	var hand: MeshInstance3D = actor.get("_hooves")[0]
	for color in hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		check(color.a < .01, "Hair on exposed fingers")
	if kind == H.GORILLA:
		var patch: MeshInstance3D = actor.get("_mantle")
		if juvenile:
			check(not patch, "Young gorilla has a silver mantle")
		else:
			actor.silverback(false)
			check(not patch.visible, "Female gorilla shows silverback markings")
			actor.silverback(true)
			check(patch.visible, "Missing silverback markings")
	actor.free()
	twin.free()


# Check both lids and all pigments, including on independent turrets.
func test_eyes(juvenile: bool):
	for kind in H.IDS.size():
		var id: String = H.IDS[kind]
		var rig := Animal.model(kind, Vector3.ZERO, juvenile)
		var mobile := kind not in H.FISH and kind not in H.SNAKES and kind not in [
			H.OWEN, H.BOULENGER, H.DWARF_CLAW, H.PETERS_CLAW, H.CONGO_CLAW
		]
		check_eyes(rig, id, mobile)
		var swatch := Appearance.moonlight(kind)
		var peak := maxf(swatch.x, maxf(swatch.y, swatch.z))
		check(peak > .5 and peak <= 1., "Invalid luminous colour on " + id)
		rig.free()
	for hippo in [false, true]:
		var giant := Giant.new()
		giant.setup(hippo, juvenile, 209)
		check_eyes(giant, "hippopotamus" if hippo else "crocodile", true)
		giant.free()


func check_eyes(rig: Node3D, id: String, mobile: bool):
	var eyes := 0
	for part in rig.find_children("*", "MeshInstance3D", true, false):
		var mesh: ArrayMesh = part.mesh
		if not mesh or not (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2):
			continue
		var data := mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var pigments := 0
		var last := -1
		for i in tags.size():
			if tags[i].y < Eye.IRIS:
				continue
			var region := roundi(tags[i].y)
			check(tags[i].x == float(mobile), "Incorrect lid movement on " + id)
			check(uv[i].length_squared() <= 1.001, "Eye UV outside lens on " + id)
			if region == last:
				continue
			last = region
			pigments |= 1 << region
			if region == Eye.PUPIL:
				# No gap between the iris and its pupil, even for slit pupils.
				for step in Eye.SIDES:
					var j := i + step
					check(points[j] == points[j - Eye.SIDES], "Split iris on " + id)
					check(uv[j] == uv[j - Eye.SIDES], "UV seam on " + id)
			if region == Eye.GLINT:
				check(pigments == (1 << Eye.IRIS | 1 << Eye.PUPIL | 1 << Eye.GLINT), "Missing pigment on " + id)
				pigments = 0
				eyes += 1
		check(not pigments, "Incomplete eye on " + id)
	check(eyes == 2, "Expected two eyes on " + id)
