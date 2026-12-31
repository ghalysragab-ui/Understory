extends RefCounted
## Reuse the live art for a field record or a miniature. The caller flattens
## this one pose and applies either the saved size or a cabinet fit.
const River := preload("res://fauna/river_notes.gd")
const Figure := preload("res://fauna/figure.gd")
const Giant := preload("res://fauna/river_giants.gd")


static func figure(kind: int, individual: int, young: bool, resting: bool) -> Figure:
	var local := kind - River.BASE
	var rig: Figure
	var side := -1. if individual & 1 else 1.
	if local < River.HIPPO:
		rig = _fish(local, individual)
		if resting:
			rig.rotation.z = side * 1.47
	else:
		var giant := Giant.new()
		var hippo := local == River.HIPPO
		giant.setup(hippo, young, individual)
		giant.scale = Vector3.ONE
		if resting:
			giant.pose(.73, 0., 0., 0.)
			giant.rotation.z = side * (1.48 if hippo else .105)
			giant._head.rotation = Vector3(-.12, .14 * side, 0.)
			for leg in giant._legs:
				leg.rotation.x = (.38 if leg.position.z < 0. else -.53) if hippo else -.77
			if not hippo:
				for link in giant._tail:
					link.rotation.y += side * .095
		else:
			giant.pose(.42, .18, .13, 0.)
		rig = giant
	rig._material.set_shader_parameter("specimen", true)
	return rig


static func _fish(local: int, individual: int) -> Figure:
	var rig := Figure.new()
	var model := MeshInstance3D.new()
	var fish := River.Schools.SCALES.new().build(local)
	rig._material = fish.surface_get_material(0)
	# A scaled, rotated mount no longer has the original longitudinal
	# coordinate that drives the painted pattern. Keep it in the free UV set.
	var arrays := fish.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var markings := PackedVector2Array()
	var phase := (individual & 65535) / 65535.
	for p in points:
		markings.append(Vector2(p.z, phase))
	arrays[Mesh.ARRAY_TEX_UV2] = markings
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	model.mesh = mesh
	model.scale = Vector3.ONE * River.Schools.LENGTH[local]
	rig.add_child(model)
	return rig
