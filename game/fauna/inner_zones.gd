extends RefCounted
## A single invisible arcade volume in the animated model's local space.
## There are no random offsets, per-individual rolls or equipment tables.
const NAMES := ["Pink", "Blue", "Red", "Mint", "Yellow"]
const COLORS := [Color("ff90df"), Color("74caff"), Color("ff5362"), Color("82ffbf"), Color("ffdf39")]
const FACTORS := [1.25, 1.25, 2.50, 1.10, 4.00]

# One central bonus sphere takes precedence over the four equal sectors.
# Its radius is a fraction of the normalized orb, independent of model scale.
const CENTER := 4
const CENTER_RADIUS := .30
const U := Vector3(.6, 0., .8)
const V := Vector3(.48, .8, -.36)


# Timed effects are refreshed, never compounded on top of a prior rate.
static func rate_factor(color: int) -> float:
	return 2. if color in [0, 1, 2] else 1.


static func at(q: Vector3) -> int:
	if not q.is_finite() or q.length_squared() > 1.:
		return -1
	if q.length_squared() <= CENTER_RADIUS * CENTER_RADIUS:
		return CENTER
	return int(q.dot(U) > .00001) + 2 * int(q.dot(V) > .00001)


# Pick one point inside the projected ellipsoid, closest to its center.
# A grazing silhouette can be outside this smaller volume. Evaluate once
# per accepted event, never during rendering, navigation or observation.
static func project(point: Vector3, direction: Vector3, center: Vector3, radii: Vector3) -> Vector3:
	if not point.is_finite() or not radii.is_finite() or radii[radii.min_axis_index()] <= 0.:
		return Vector3.INF
	var p := (point - center) / radii
	var d := (direction / radii).normalized()
	if not d.is_finite() or d.is_zero_approx():
		return Vector3.INF
	var along := -p.dot(d)
	return p + along * d if along > 0. else Vector3.INF


static func owns_volume(rig: Node3D, piece: MeshInstance3D) -> bool:
	if "_segments" in rig:
		return piece in rig._segments
	return piece == rig.get_child(0)


static func on_model(rig: Node3D, piece: MeshInstance3D, local: Vector3, view: Vector3) -> int:
	var box := piece.get_aabb()
	var axis := piece.global_basis.inverse() * view
	if "_segments" in rig:
		# One continuous coordinate across the bend, not four new zones on
		# every link. The circular cross-section follows each animated link.
		var links: Array = rig._segments
		var index := links.find(piece)
		if index < 0:
			return -1
		var p := project(local, axis, box.get_center(), box.size * Vector3(.41, .41, .55))
		if not p.is_finite():
			return -1
		p.z = 2. * ((index + clampf(local.z / rig.STEP, 0., 1.)) / links.size() - .5)
		return at(p)
	# The first baked joint is the common reference across every art rig.
	# Only this joint owns a volume. Overlapping accessories cannot copy it.
	if piece != rig.get_child(0):
		return -1
	var inv := frame(piece.mesh).affine_inverse()
	return at(project(inv * local, inv.basis * axis, Vector3.ZERO, Vector3.ONE))


# Fit once per shared art mesh, including the pre-baked Web meshes. A
# bounding box includes tufts, ridges and empty corners. Sample the shell
# across its length to give the inset shape the model's slope and taper.
static func frame(mesh: Mesh) -> Transform3D:
	if mesh.has_meta(&"zone_frame"):
		return mesh.get_meta(&"zone_frame")
	var box := mesh.get_aabb()
	var size := box.size
	var center := box.get_center()
	var geom := mesh.generate_triangle_mesh()
	var extent := size.z * .364
	var sections: Array[Vector3] = []
	var sum := 0.
	var slope := 0.
	var variance := 0.
	for step in range(-4, 5):
		var t := step * .22
		var p := center + Vector3(size.x * .002, 0., t * extent)
		var top := geom.intersect_ray(p + Vector3.UP * size.y, Vector3.DOWN)
		var base := geom.intersect_ray(p + Vector3.DOWN * size.y, Vector3.UP)
		if top.is_empty() or base.is_empty():
			continue
		var a: float = base.position.y
		var b: float = top.position.y
		sections.append(Vector3(t, a, b))
		sum += (a + b) * .5
		slope += t * (a + b) * .5
		variance += t * t
	var radii := Vector3(size.x * .375, size.y * .37, extent)
	var shear := 0.
	if sections.size() == 9:
		center.y = sum / sections.size()
		shear = slope / variance
		for section in sections:
			var t := section.x
			var p := center + Vector3(0., t * shear, t * extent)
			var scale := .84 / sqrt(1. - t * t)
			var h := minf(section.z - p.y, p.y - section.y)
			radii.y = minf(radii.y, maxf(.15 * size.y, h * scale))
			var cut := geom.intersect_ray(p + Vector3.RIGHT * size.x, Vector3.LEFT)
			if not cut.is_empty():
				var w: float = cut.position.x - p.x
				radii.x = minf(radii.x, maxf(.15 * size.x, w * scale))
	var basis := Basis(Vector3.RIGHT * radii.x, Vector3.UP * radii.y, Vector3(0., shear, extent))
	var fit := Transform3D(basis, center)
	mesh.set_meta(&"zone_frame", fit)
	return fit
