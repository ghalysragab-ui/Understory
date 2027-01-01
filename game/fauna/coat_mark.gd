extends RefCounted
## Paint on the already chosen character. This module has no access to encounter
## scores, health, equipment, collisions or the other animals in the world.
const Zones := preload("res://fauna/inner_zones.gd")
var source: MeshInstance3D
var part: MeshInstance3D
var spot: Vector3
var data: Dictionary


# Sample the front layer of the posed artwork once, never on animation ticks.
# The arcade ring can include empty space between pieces of a silhouette.
# In that case paint the nearest edge of this same model, never another actor.
static func stamp(rig: Node3D, camera: Camera3D, sway := Vector3.ZERO) -> Dictionary:
	return sample(rig, camera, sway).stamp


# Only a real model contact can select the hidden volume. The nearest-edge
# fallback is for cosmetic decals alone.
static func sample(rig: Node3D, camera: Camera3D, sway := Vector3.ZERO, decal := true) -> Dictionary:
	var result := {"color": -1, "stamp": {}}
	var eye := camera.global_position - sway
	var view := -camera.global_basis.z
	var layers: Array[MeshInstance3D] = []
	var front: MeshInstance3D
	var local := Vector3.ZERO
	var depth := INF
	var inner_depth := INF
	var span := 0.
	for piece: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not piece.mesh or not piece.is_visible_in_tree():
			continue
		var pose := piece.global_transform
		var box := piece.get_aabb()
		if pose.basis.determinant() == 0. or not box.has_surface():
			continue
		span = maxf(span, (pose * box).get_longest_axis_size())
		layers.append(piece)
		var inv := pose.affine_inverse()
		var start := inv.basis * (eye - pose.origin)
		var axis := (inv.basis * view).normalized()
		if box.intersects_ray(start, axis) == null:
			continue
		var sample := piece.mesh.generate_triangle_mesh().intersect_ray(start, axis)
		if not sample.is_empty():
			var z := view.dot(pose * Vector3(sample.position) - eye)
			if z < depth:
				depth = z
				front = piece
				local = sample.position
			# Animated surface details can overlap the zone carrier. Keep
			# the outer decal and the single internal color independent.
			if z < inner_depth and Zones.owns_volume(rig, piece):
				inner_depth = z
				result.color = Zones.on_model(rig, piece, sample.position, view)
	# Use the same posed view as the surface sample. A cosmetic nearest
	# edge or an empty silhouette gap cannot qualify for a yellow result.
	if front and result.color != Zones.CENTER and Zones.touches_yellow(rig, eye, view):
		result.color = Zones.CENTER
	if not decal:
		return result
	if not front:
		var closest := INF
		for piece in layers:
			var pose := piece.global_transform
			var box := pose * piece.get_aabb()
			var centre := box.get_center() - eye
			var margin := closest + box.size.length() * .5
			if centre.cross(view).length_squared() > margin * margin:
				continue
			var vertices: PackedVector3Array = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var offset := pose * vertex - eye
				var d2 := offset.cross(view).length_squared()
				if d2 < closest * closest and offset.dot(view) > 0.:
					closest = sqrt(d2)
					front = piece
					local = vertex
	if not front:
		return result
	# Child indices are stable across Continue. Generated node names are not.
	var path := PackedByteArray()
	var node: Node = front
	while node != rig:
		path.insert(0, node.get_index())
		node = node.get_parent()
	var bounds := front.get_aabb()
	var uvw := (local - bounds.position) / bounds.size.max(Vector3.ONE * .000001)
	result.stamp = {"path": path, "uvw": uvw.clamp(Vector3.ZERO, Vector3.ONE),
		"radius": clampf(span * .069, .004, .074)}
	return result


static func valid(value) -> bool:
	return (value is Dictionary and value.get("path") is PackedByteArray
		and value.path.size() > 0 and value.path.size() <= 32
		and value.get("uvw") is Vector3 and value.uvw.is_finite()
		and value.uvw == value.uvw.clamp(Vector3.ZERO, Vector3.ONE)
		and value.get("radius") is float and value.radius >= .004 and value.radius <= .074)


static func _piece(rig: Node3D, saved: Dictionary) -> MeshInstance3D:
	var node: Node = rig
	for i in saved.path:
		if i >= node.get_child_count():
			return null
		node = node.get_child(i)
	return node as MeshInstance3D


# A folded wing has a separate mesh from the extended wing. Change the
# paint carrier with the pose and go back to the original point on reopening.
func _carrier(rig: Node3D) -> MeshInstance3D:
	var node: Node3D = source
	while node != rig:
		if not node.visible:
			var bird: bool = "_fold" in rig
			if not bird and not "_cloak" in rig:
				return null
			var closed: Array = rig._fold if bird else rig._cloak
			var open: Array = rig._arms if bird else rig._fore
			for i in 2:
				if node == closed[i] and open[i].visible:
					return open[i]
				if node == open[i] and closed[i].visible:
					return closed[i]
			return null
		node = node.get_parent()
	return source


func _move_to(piece: MeshInstance3D) -> void:
	part = piece
	if not part:
		return
	var bounds := part.get_aabb()
	spot = bounds.position + bounds.size * data.uvw
	if part != source:
		# Match a real feather on the replacement mesh, not empty space.
		var best := INF
		var at := spot
		var vertices: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var d2 := vertex.distance_squared_to(at)
			if d2 < best:
				best = d2
				spot = vertex


static func _paint(piece: MeshInstance3D, at: Vector3, units: Vector3, radius: float) -> void:
	# Only the painted piece receives a private copy. Meshes stay shared.
	var ink: ShaderMaterial = piece.material_override.duplicate()
	ink.set_shader_parameter("coat_stamp", Vector4(at.x, at.y, at.z, radius))
	ink.set_shader_parameter("coat_units", units)
	piece.material_override = ink


static func apply(rig: Node3D, saved: Dictionary) -> void:
	clear(rig)
	if not valid(saved):
		return
	var paint := new()
	paint.source = _piece(rig, saved)
	if not paint.source:
		return
	paint.data = saved
	rig.coat_mark = paint
	origin(rig)


static func clear(rig: Node3D) -> void:
	if rig and rig.coat_mark:
		if rig.coat_mark.part:
			rig.coat_mark.part.material_override = rig._material
		rig.coat_mark = null


static func origin(rig: Node3D) -> Vector3:
	if not rig or not rig.coat_mark:
		return Vector3.INF
	var paint = rig.coat_mark
	var shown: MeshInstance3D = paint._carrier(rig)
	if shown != paint.part:
		if paint.part:
			paint.part.material_override = rig._material
		paint._move_to(shown)
		if shown:
			_paint(shown, paint.spot, shown.global_basis.get_scale().abs(), paint.data.radius)
	return shown.to_global(paint.spot) if shown else Vector3.INF


# Resting models have just one merged mesh. Its vertices include the seat
# transform and the same floor clamp used here. Cart resizing happens later.
static func rest(rig: Node3D, body: MeshInstance3D, seat: Transform3D, saved: Dictionary) -> void:
	if not valid(saved):
		return
	var paint := new()
	paint.source = _piece(rig, saved)
	if not paint.source:
		return
	paint.data = saved
	paint._move_to(paint._carrier(rig))
	if not paint.part:
		return
	var node: Node3D = paint.part
	var at := paint.spot
	while node != rig:
		at = node.transform * at
		node = node.get_parent()
	at = seat * rig.transform * at
	at.y = maxf(at.y, 0.)
	_paint(body, at, body.scale, saved.radius)
