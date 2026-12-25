extends SceneTree
## Exercise both ages of every river rig. Motion runs in local coordinates,
## without streaming, population rolls or the shared AI.
const River := preload("res://fauna/river_new.gd")
var failures := 0
var seen := {}


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures < 24:
			push_error(label)


func animal(id: String, young: bool, traits := Vector3.ZERO) -> Node3D:
	var rig = River.create(id)
	root.add_child(rig)
	rig.traits = traits
	rig.juvenile = young
	rig.prepare(id)
	rig.appetite = 0.
	rig.animate(.0, .0, .0, .0, .0)
	return rig


func bounds(rig: Node3D) -> AABB:
	var box := AABB()
	for piece in rig.find_children("*", "MeshInstance3D", true, false):
		if piece.is_visible_in_tree() and piece.mesh:
			for v: Vector3 in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				box = box.expand(piece.global_transform * v)
	return box


func run():
	for family in River.RIGS:
		for id in family.SPEC:
			check(not seen.has(id), "Duplicate " + id)
			seen[id] = true
			var a = animal(id, false)
			var b = animal(id, true)
			var twin = animal(id, false, Vector3(.52, -.23, .64))
			var bb := bounds(a)
			print(id, " xyz m ", bb.size, " min ", snappedf(bb.position.y, .0001))
			check(a.get_child(0).mesh == twin.get_child(0).mesh, "No mesh reuse " + id)
			check(a.get_child(0).mesh != b.get_child(0).mesh, "Unchanged cohort mesh " + id)
			check(b.get_focus().scale.x > a.get_focus().scale.x, "No juvenile traits " + id)
			check(
				(
					twin._material.get_shader_parameter("markings").w
					!= a._material.get_shader_parameter("markings").w
				),
				"Identical pigment " + id
			)
			if family == River.BIRDS:
				var reference: float = family.SPEC[id][0]
				check(absf(a._tail.mesh.get_aabb().end.z * 1000. - reference) < .5, "Tail " + id)
			else:
				var reference: float = family.SPEC[id][0]
				check(is_equal_approx(reference, a.scale.x), "Scale " + id)
				if family == River.SNAKES:
					var length_m := .066
					for i in a.COUNT:
						length_m += a._bend[i].distance_to(a._bend[i + 1])
					check(absf(length_m - 1.) < .015, "Coil length " + id)
				elif family == River.FROGS:
					var nape: float = (a._head.transform * a._head.mesh.get_aabb().position).z
					var rear: float = a._torso.mesh.get_aabb().end.z
					check(absf(rear - nape - 1.) < .07, "SVL " + id)
				elif family == River.FISH:
					check(absf(bb.size.z - reference) < .05 * reference, "Total length " + id)
			for rig in [a, b, twin]:
				var parts: Array = rig.find_children("*", "MeshInstance3D", true, false)
				var focus: Transform3D = rig.get_focus().global_transform
				var moved := false
				for i in 34:
					var phase := TAU * i / 13.
					rig.jump_phase = i / 33. if family == River.FROGS else -1.
					if rig.has_method("swim"):
						rig.swim(.16 if i > 23 else 0.)
					rig.animate(
						1. + i * .109,
						phase,
						.83,
						.7,
						sin(PI * i / 33.) if family == River.BIRDS else 0.
					)
					moved = moved or not focus.is_equal_approx(rig.get_focus().global_transform)
					for p in parts:
						check(
							(
								p.mesh != null
								and p.global_transform.is_finite()
								and p.scale[p.scale.min_axis_index()] > 0.
							),
							"Broken pose " + id
						)
				check(moved, "Static head " + id)
				rig.free()
	var entries: Array = (
		JSON
		. parse_string(
			FileAccess.get_file_as_string("res://../future/wildlife/Understory-Wildlife.json")
		)
		. species
	)
	for index in range(78, 122):
		if index not in [83, 84, 85, 87]:
			check(seen.has(entries[index].id), "Missing permanent ID " + entries[index].id)
	check(seen.size() == 40, "Expected forty species")
	if not failures:
		print("PASS 40 river species, both ages, joint motion, body landmarks and mesh reuse")
	quit(1 if failures else 0)
