extends RefCounted
## Hidden color volumes in the animated model's local space.
## There are no random offsets, per-individual rolls or equipment tables.
const NAMES := ["Pink", "Blue", "Red", "Mint", "Yellow"]
const COLORS := [Color("ff90df"), Color("74caff"), Color("ff5362"), Color("82ffbf"), Color("ffdf39")]
const FACTORS := [1.25, 1.25, 2.50, 1.10, 3.00]
const NORMAL_RATE := .5

# Apply the yellow bonus only to the two orbs. Pearls keep their original layout.
const ORB_SCALE := .80
const YELLOW_SCALE := 1.15
const ARC_LIFT := .095
# One central bonus sphere takes precedence over the four equal sectors.
# Its radius is a fraction of the normalized orb, independent of model scale.
const CENTER := 4
const CENTER_RADIUS := .30 * YELLOW_SCALE
const U := Vector3(.6, 0., .8)
const V := Vector3(.48, .8, -.36)


# Timed effects are refreshed, never compounded on top of a prior rate.
static func rate_factor(color: int) -> float:
	if color < 0 or color >= FACTORS.size():
		return NORMAL_RATE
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


# Return unit-sphere transforms in rig space. The first is the extra orb,
# followed by its curved string of pearls. The review renderer uses these
# same transforms, without adding any review meshes to the live game.
static func yellow_shapes(rig: Node3D) -> Array[Transform3D]:
	var shapes: Array[Transform3D] = []
	if not rig.has_method("get_focus") or not rig.get_child_count():
		return shapes
	var focus := rig.get_focus() as MeshInstance3D
	var carrier := rig.get_child(0) as MeshInstance3D
	if not focus or not focus.mesh or not focus.is_visible_in_tree():
		return shapes
	var long_profile: bool = "_hippo" in rig and not rig._hippo
	var box := focus.get_aabb()
	var center := box.get_center()
	if long_profile:
		center.z += box.size.z * .16
	var radius := box.get_shortest_axis_size() * (.185 if long_profile else .22)
	if radius <= 0.:
		return shapes
	var gem := _relative_pose(rig, focus) * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius), center)
	if not gem.is_finite() or gem.basis.determinant() == 0.:
		return shapes
	shapes.append(_scaled_orb(gem, YELLOW_SCALE))
	if not carrier or not carrier.mesh or not carrier.is_visible_in_tree():
		return shapes
	# On linked models the first segment is the near end of the continuous body.
	var core := _relative_pose(rig, carrier) * _fitted_frame(carrier.mesh)
	if not core.is_finite() or core.basis.determinant() == 0.:
		return shapes
	var outer := gem * ((gem.affine_inverse() * core.origin).normalized() * .94)
	var end := core * ((core.affine_inverse() * gem.origin).normalized() * .97)
	# Size each pearl from the original span, before moving the two ends
	# out to the smaller orbs. Reusing the longer span would enlarge it.
	var pearl_radius := ORB_SCALE * _pearl_radius(end - outer, gem.basis.x.length())
	if pearl_radius <= 0.:
		return shapes
	outer = gem.origin.lerp(outer, ORB_SCALE)
	end = core.origin.lerp(end, ORB_SCALE)
	var span := outer.distance_to(end)
	if span <= 0.:
		return shapes
	# The end slopes bound the arc's speed. Add enough pearls to preserve
	# overlap even on steep poses, with a limit for degenerate art meshes.
	var slope := Vector3.UP * PI * ARC_LIFT * span
	var longest := maxf((end - outer + slope).length(), (end - outer - slope).length())
	var count := clampi(ceili(longest / (1.8 * pearl_radius)), 8, 96)
	var bead := Basis.IDENTITY.scaled(Vector3.ONE * pearl_radius)
	for i in count + 1:
		var f := float(i) / count
		var point := outer.lerp(end, f) + Vector3.UP * sin(PI * f) * ARC_LIFT * span
		shapes.append(Transform3D(bead, point))
	return shapes


static func _scaled_orb(shape: Transform3D, extra_scale := 1.) -> Transform3D:
	return Transform3D(shape.basis.scaled(Vector3.ONE * ORB_SCALE * extra_scale), shape.origin)


# The original X-ray artwork uses 8 to 11 intervals and slightly larger
# pearls on steep curves. This preserves the size reference for each pose.
static func _pearl_radius(delta: Vector3, gem_radius: float) -> float:
	var span := delta.length()
	var count := clampi(ceili(4.8 * span / gem_radius), 8, 11)
	var step := delta / count
	var rise := Vector3.UP * sin(PI / count) * ARC_LIFT * span
	var longest := maxf((step + rise).length(), (step - rise).length())
	return maxf(.61 * span / count, .52 * longest)


# Accumulate joint transforms locally so small pearls retain precision
# even when the rig is several kilometres from the world origin.
static func _relative_pose(rig: Node3D, piece: Node3D) -> Transform3D:
	var pose := piece.transform
	var parent := piece.get_parent_node_3d()
	while parent and parent != rig:
		pose = parent.transform * pose
		parent = parent.get_parent_node_3d()
	return pose


# Called once after a real surface contact. A single true result handles
# overlap with the original core, a sector or several adjacent pearls.
static func touches_yellow(rig: Node3D, eye: Vector3, view: Vector3) -> bool:
	if rig.global_basis.determinant() == 0.:
		return false
	var inv := rig.global_basis.inverse()
	var origin := inv * (eye - rig.global_position)
	var direction := inv * view
	for shape in yellow_shapes(rig):
		var basis := shape.basis.inverse()
		var p := basis * (origin - shape.origin)
		var d := (basis * direction).normalized()
		var along := -p.dot(d)
		if along > 0. and (p + d * along).length_squared() <= 1.:
			return true
	return false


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
		return at(p / ORB_SCALE)
	# The first baked joint is the common reference across every art rig.
	# Only this joint owns the four sectors and original yellow core.
	if piece != rig.get_child(0):
		return -1
	var inv := frame(piece.mesh).affine_inverse()
	return at(project(inv * local, inv.basis * axis, Vector3.ZERO, Vector3.ONE))


static func frame(mesh: Mesh) -> Transform3D:
	return _scaled_orb(_fitted_frame(mesh))


# Fit once per shared art mesh, including the pre-baked Web meshes. A
# bounding box includes tufts, ridges and empty corners. Sample the shell
# across its length to give the inset shape the model's slope and taper.
static func _fitted_frame(mesh: Mesh) -> Transform3D:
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
