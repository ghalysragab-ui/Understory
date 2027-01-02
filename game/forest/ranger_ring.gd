extends RefCounted
## The disc follows the uniform and the yellow orb follows the animated
## head. Both use the same camera plane in the game and the review scene.
const Zones := preload("res://fauna/inner_zones.gd")
const Art := preload("res://forest/ranger_art.gd")
const RADIUS := .20
const PEARL_RADIUS := .055
const GEM_SIZE := .22 * Zones.YELLOW_SCALE * 1.15


static func gem_offset(model: Art, camera_basis: Basis, radius := RADIUS) -> Vector2:
	var local := model._head.transform * Zones.head_center(model._head.mesh)
	var delta := model._body.global_basis * (local - model._body.get_aabb().get_center())
	return Vector2(delta.dot(camera_basis.x), delta.dot(camera_basis.y)) / radius


# Span the visible gap from rim to rim, even as the model turns or leans.
static func pearls(gem: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var gap := gem.length() - 1. - GEM_SIZE
	if gap > 0.:
		var direction := gem.normalized()
		var count := maxi(6, ceili(gap / (1.95 * PEARL_RADIUS)))
		for i in count:
			points.append(direction * (1. + gap * (i + .5) / count))
	return points


static func color(q: Vector2, gem: Vector2, beads: PackedVector2Array) -> int:
	if q.distance_squared_to(gem) <= GEM_SIZE * GEM_SIZE:
		return Zones.YELLOW
	for bead in beads:
		if q.distance_squared_to(bead) <= PEARL_RADIUS * PEARL_RADIUS:
			return Zones.YELLOW
	# The whole lower half is one red sector on this token.
	var sector := Zones.at(Zones.U * q.x - Zones.V * q.y)
	return Zones.RED if sector == Zones.MINT else sector


static func center(model: Art) -> Vector3:
	return model._body.to_global(model._body.get_aabb().get_center())


# Ignore cosmetic shadows and use the actual posed artwork. Shared geometry
# is cached on each mesh, while the position is sampled anew on every event.
static func _depth(piece: MeshInstance3D, eye: Vector3, view: Vector3) -> float:
	if not piece.is_visible_in_tree():
		return INF
	var inv := piece.global_transform.affine_inverse()
	var origin := inv * eye
	var axis := inv.basis * view
	if piece.get_aabb().intersects_ray(origin, axis) == null:
		return INF
	var mesh := piece.mesh
	if not mesh.has_meta(&"ring_geometry"):
		mesh.set_meta(&"ring_geometry", mesh.generate_triangle_mesh())
	var geom: TriangleMesh = mesh.get_meta(&"ring_geometry")
	var sample := geom.intersect_ray(origin, axis)
	return INF if sample.is_empty() else view.dot(piece.to_global(sample.position) - eye)


static func find(park, camera: Camera3D, reach: float, limit: float) -> Dictionary:
	var eye := camera.global_position
	var view := -camera.global_basis.z
	var nearest := minf(reach, limit)
	var result := {}
	for person in park.patrols.nearby(eye, reach + 2.):
		var model: Art = person.art
		if not model or not model.is_visible_in_tree():
			continue
		var shift := center(model) - eye
		var plane := Vector2(-shift.dot(camera.global_basis.x), -shift.dot(camera.global_basis.y))
		if plane.length_squared() > 2.25 or shift.dot(view) < 0.:
			continue
		for piece in model._parts:
			var depth := _depth(piece, eye, view)
			if depth > camera.near and depth < nearest:
				nearest = depth
				result = person
				result.token = plane / RADIUS
				result.framing = 1. - clampf(plane.length(), 0., 1.)
	if result.is_empty():
		return {}
	if park.fleet.occludes(eye, view, nearest):
		return {}
	var query := PhysicsRayQueryParameters3D.create(eye, eye + view * nearest, 1)
	query.hit_from_inside = true
	if not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return {}
	result.gem = gem_offset(result.art, camera.global_basis)
	return result
