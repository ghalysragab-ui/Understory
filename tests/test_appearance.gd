extends SceneTree
## Measure the actual posed meshes, without random population or encounter tests.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const Appearance := preload("res://fauna/appearance.gd")
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, detail: String):
	if not ok:
		failures += 1
		if failures < 20:
			push_error(detail)


func extent(joints: Array) -> AABB:
	var box := AABB()
	for joint in joints:
		if joint == null or not joint.mesh:
			continue
		var transform: Transform3D = joint.global_transform
		for v in joint.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			box = box.expand(transform * v)
	return box


func metric(actor: Node3D, kind: int) -> float:
	if kind in H.BIRDS:
		var tail: MeshInstance3D = actor.get("_tail")
		return tail.mesh.get_aabb().end.z * tail.scale.z
	return extent([actor.get_child(0), actor.get("_neck"), actor.get_focus()]).size.z


func pose(actor: Node3D, kind: int, age: String):
	var name: String = H.IDS[kind] + " " + age
	var pieces := actor.find_children("*", "MeshInstance3D", true, false)
	var low := INF
	var reach := 0.
	var hands: Array = []
	if kind == H.CHIMP:
		hands = actor.get("_hooves")
		check(actor.get("_tail") == null, "Unexpected ape tail")
		var scaps: PackedVector3Array = actor.get("_sockets")
		var lengths: Array = actor.get("_bones")
		check(scaps[0].y - scaps[2].y > .20, name + " sloping trunk")
		check(
			lengths[0].x + lengths[0].y > 1.26 * (lengths[2].x + lengths[2].y), name + " arm reach"
		)
		if age == "adult":
			var bounds := extent(pieces)
			check(bounds.end.y > 1.07 and bounds.end.y < 1.18, name + " crown")
			check(bounds.size.x > .58, name + " shoulder breadth")
	for i in 48:
		actor.appetite = 1. if i < 12 else 0.
		var jump := (i - 36) / 11.
		actor.jump_phase = jump if i >= 36 and not kind in [H.ELEPHANT, H.PANGOLIN] else -1.
		var flight := sin(PI * jump) if i >= 36 and kind in H.BIRDS else 0.
		actor.animate(
			i * .196,
			i * TAU / 12.,
			0. if i < 12 else .34 if i < 24 else 1.,
			.9 if i >= 24 else 0.,
			flight
		)
		for p in pieces:
			if not p.transform.is_finite() or not p.mesh:
				check(false, name + " joint " + p.name)
		if kind == H.CHIMP:
			var knuckles := extent(hands)
			low = minf(low, knuckles.position.y)
			reach = maxf(reach, knuckles.size.z)
	if kind == H.CHIMP:
		check(absf(low) < .002 and reach > .8, name + " planted knuckles and stride")


func run():
	check(Appearance.PROFILE.size() == H.WHITE_BELLY, "Size table coverage")
	for k in H.WHITE_BELLY:
		var id: String = H.IDS[k]
		var reference = Appearance.PROFILE[id]
		var actor = Animal.model(k)
		var other = Animal.model(k, Vector3(.82, -.56, .44))
		var same = Animal.model(k, Vector3(.82, -.56, .44))
		var young = Animal.model(k, Vector3.ZERO, true)
		for m in [actor, other, same, young]:
			root.add_child(m)
			m.appetite = 0.
			m.animate(0., 0., 0., 0., 0.)
		var length_mm := metric(actor, k) * 1e3
		check(absf(length_mm / reference.x - 1.) < .025, id + " target length " + str(length_mm))
		var adult_head: Node3D = actor.get_focus()
		check(actor.get_child(0).mesh == other.get_child(0).mesh, id + " shared mesh")
		check(actor.get_child(0).mesh != young.get_child(0).mesh, id + " separate age mesh")
		check(young.get_focus().scale.x > adult_head.scale.x, id + " relative juvenile skull")
		var material: ShaderMaterial = actor.get_child(0).material_override
		var pattern: Vector4 = material.get_shader_parameter("markings")
		var variation: Vector4 = other.get_child(0).material_override.get_shader_parameter(
			"markings"
		)
		check(pattern.w != variation.w, id + " coat individuality")
		check(
			variation == same.get_child(0).material_override.get_shader_parameter("markings"),
			id + " repeatability"
		)
		check(
			young.get_child(0).material_override.get_shader_parameter("markings").z == 1.,
			id + " juvenile coat"
		)
		for j in [actor.get_child(0), adult_head]:
			var arrays: Array = j.mesh.surface_get_arrays(0)
			check(
				arrays[Mesh.ARRAY_TEX_UV].size() == arrays[Mesh.ARRAY_VERTEX].size(),
				id + " joint coordinates"
			)
		if k == H.LEOPARD:
			check(pattern.y <= .32, id + " subtle rosettes")
		print(id, " ", snappedf(length_mm, .1), " mm")
		pose(actor, k, "adult")
		pose(young, k, "juvenile")
		for m in [actor, other, same, young]:
			m.free()
	if not failures:
		print("PASS 40 metric references, 80 age poses, deterministic coat variation, chimp stance")
	quit(1 if failures else 0)
