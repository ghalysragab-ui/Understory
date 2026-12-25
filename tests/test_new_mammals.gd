extends SceneTree
## godot --headless --path game --script ../tests/test_new_mammals.gd
## Physical envelopes are measured on the posed mesh in metres. No animal
## placement, encounter scoring or rendering device is required.
const Mammals := preload("res://fauna/mammals_new.gd")
const Sizes := Mammals.Sizes
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, problem: String):
	if not ok:
		failures += 1
		if failures < 14:
			push_error(problem)


func envelope(joints: Array) -> AABB:
	var extent := AABB()
	for limb in joints:
		if not limb or not limb.mesh or not limb.is_visible_in_tree():
			continue
		var t: Transform3D = limb.global_transform
		for v in limb.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			extent = extent.expand(t * v)
	return extent


func specimen(id: String, young: bool, traits: Vector3):
	var rig = Mammals.create(id)
	rig.juvenile = young
	rig.traits = traits
	rig.appetite = 0.
	rig.prepare(id)
	root.add_child(rig)
	rig.animate(0., 0., 0., 0., 0.)
	return rig


func run():
	check(Sizes.DIM.size() == 42, "Missing size reference")
	var tested := 0
	for id: String in Sizes.DIM:
		var adult = specimen(id, false, Vector3.ZERO)
		var young = specimen(id, true, Vector3.ONE)
		var twin = specimen(id, false, -Vector3.ONE)
		var bat: bool = adult.has_method("_wing")
		var a: MeshInstance3D = adult.get_child(0)
		var b: MeshInstance3D = twin.get_child(0)
		var c: MeshInstance3D = young.get_child(0)
		check(a.mesh == b.mesh and b.mesh != c.mesh, id + " age cache")
		check(a.material_override != b.material_override, id + " separate materials")
		var copy: Vector4 = b.material_override.get_shader_parameter("markings")
		var chick: Vector4 = c.material_override.get_shader_parameter("markings")
		check(
			copy.w != a.material_override.get_shader_parameter("markings").w and chick.z == 1.,
			id + " coat"
		)
		check(young.get_focus().scale.x > adult.get_focus().scale.x, id + " juvenile proportions")
		var reference: Vector3 = Sizes.DIM[id] * .001
		var joints := adult.find_children("*", "MeshInstance3D", true, false)
		var bounds := envelope(joints)
		if bat:
			check(
				absf(bounds.end.y) < .01 and bounds.position.y < -.84 * reference.z,
				id + " branch grip"
			)
			adult.animate(0., PI, .7, 0., 1.)
			var spread := envelope(joints)
			var wing: float = adult.BODY[id][3]
			check(absf(spread.size.x - wing) < .05 * wing, id + " open wings")
		else:
			check(absf(bounds.position.y) < .012 * reference.z, id + " ground contact")
		var trunk := envelope([a, adult.get("_neck"), adult.get_focus(), adult.get("_nose_tip")])
		check(
			absf(trunk.size.z / reference.z - 1.) < .032, id + " nose to rump " + str(trunk.size.z)
		)
		twin.free()
		for model in [adult, young]:
			var pieces: Array = model.find_children("*", "MeshInstance3D", true, false)
			var first: Transform3D = model.get_focus().global_transform
			for i in 32:
				model.appetite = 1. if i < 8 else 0.
				var leap: float = (i - 16) / 15.
				model.jump_phase = leap if i >= 16 and not bat else -1.
				model.animate(
					i * .161,
					i * .57,
					.0 if i < 8 else .81,
					.55 if i > 8 else 0.,
					maxf(0., leap) if bat else 0.
				)
				for limb in pieces:
					check(
						(
							limb.mesh != null
							and limb.global_transform.is_finite()
							and absf(limb.basis.determinant()) > 0.
						),
						id + " invalid joint"
					)
				if id == "anomalurus_derbianus" and i == 23:
					check(envelope(model._sail).size.x > reference.z * .61, "Gliding membrane")
			check(first != model.get_focus().global_transform, id + " static head")
			model.free()
			tested += 1
	if failures == 0:
		print(
			"PASS ",
			tested,
			" mammal rigs, exact mesh reuse, distinct coats, neutral length, grips, spread and jump poses"
		)
	quit(1 if failures else 0)
