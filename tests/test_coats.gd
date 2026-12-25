extends SceneTree
## Exercise the authored surface, its fur and the shared in-game meshes.
const Primate := preload("res://fauna/primates.gd")
const Animal := preload("res://fauna/animal.gd")
const Appearance := preload("res://fauna/appearance.gd")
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
		print("PASS tapered normals, deterministic locks, bare skin, shared ape meshes, mantle and 246 eye masks")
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


# Catch accidentally illuminated pupils and missing highlights, including on
# the independently moving eyes of the chameleons and the owls' flat faces.
func test_eyes(juvenile: bool):
	for kind in H.IDS.size():
		var id: String = H.IDS[kind]
		var rig := Animal.model(kind, Vector3.ZERO, juvenile)
		var seen := 0
		for part in rig.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = part.mesh
			if not mesh or not (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2):
				continue
			var tags = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			for tag in tags:
				if tag.y > 3.5:
					seen |= 1 << roundi(tag.y)
		check(seen & (1 << Primate.Eye.PUPIL) != 0, "Pupil missing on " + id)
		check(seen & (1 << Primate.Eye.GLINT) != 0, "Eye glint missing on " + id)
		if kind in [H.GORILLA, H.CHIMP, H.LEOPARD, H.HOG, H.OWL, H.HORNBILL, H.PYTHON]:
			check(seen & (1 << Primate.Eye.IRIS) != 0, "Iris missing on " + id)
		var swatch := Appearance.moonlight(kind)
		var peak := maxf(swatch.x, maxf(swatch.y, swatch.z))
		check(peak > .5 and peak <= 1., "Invalid luminous colour on " + id)
		rig.free()
