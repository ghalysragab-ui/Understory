extends "res://forest/basin.gd"

const Timber = preload("res://forest/trees.gd")
const Canopy = preload("res://forest/river_trees.gd")
const Feature = preload("res://forest/landmarks.gd")
const Flora = preload("res://forest/flora.gd")
var wood := material(preload("res://forest/wood.gdshader"))
var flora := Flora.new()
var prototypes := []
var cells := {}
var trunks := []
var boughs := preload("res://forest/boughs.gd").new()
var rock_index := 0
var rock_faces := PackedVector3Array()


func floor_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


func fixed(asset, pos: Vector3) -> MeshInstance3D:
	asset.coarse.clear()
	var m := MeshInstance3D.new()
	m.mesh = asset.mesh()
	m.material_override = wood
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(m)
	return m


func instance(id: int, pos: Vector3, yaw: float, size: Vector3):
	var key := Vector3i(floori(pos.x / 18), id, floori(pos.z / 18))
	if not cells.has(key):
		cells[key] = []
	cells[key].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), pos))


func assemble():
	for key in cells:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = prototypes[key.y]
		batch.instance_count = cells[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, cells[key][i])
		var stand := MultiMeshInstance3D.new()
		stand.multimesh = batch
		stand.material_override = wood
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		stand.visibility_range_end = 61 if key.y != 6 else 32
		add_child(stand)
	cells.clear()


func root_collisions(asset, point: Vector3, yaw: float, scale_x: float, sy: float):
	if not asset.root_faces.is_empty():
		# Bake the exact dimensions, including the asymmetrical split root.
		# A scaled collision node can otherwise distort contact normals.
		var faces := ConcavePolygonShape3D.new()
		faces.backface_collision = true
		var scale_axes := Transform3D(Basis.from_scale(Vector3(scale_x, sy, scale_x)), Vector3.ZERO)
		faces.set_faces(scale_axes * asset.root_faces)
		shape_at(faces, point, Basis(Vector3.UP, yaw))
	# Musanga has separate arched stilt roots, not plank buttresses.
	for support in asset.supports:
		var a: float = support.x - yaw
		var length: float = support.y * scale_x
		var rise: float = support.z * sy
		var direction := Vector3(cos(a), 0, sin(a))
		var width := minf(0.4, asset.radius * scale_x * 0.58)
		var side := direction.cross(Vector3.UP) * width
		var end := direction * length * 0.86
		var ridge := direction * length * 0.49
		var hull := ConvexPolygonShape3D.new()
		hull.points = PackedVector3Array(
			[
				side - Vector3.UP * 0.4,
				-side - Vector3.UP * 0.4,
				Vector3.UP * rise * 0.78,
				ridge + Vector3.UP * rise * 0.32,
				end + Vector3.UP * rise * 0.095,
				end + side * 0.4 - Vector3.UP * 0.4,
				end - side * 0.4 - Vector3.UP * 0.4
			]
		)
		shape_at(hull, point)


func column(pos: Vector3, r: float, h: float):
	var trunk := CylinderShape3D.new()
	trunk.radius = r
	trunk.height = h + 0.5
	shape_at(trunk, pos + Vector3.UP * (h - 0.5) * 0.5)


func landmark_trees():
	var root := Feature.new(SEED)
	root.split()
	root.radius = 0.86
	var pos := floor_point(0.61, 21.1)
	fixed(root, pos)
	column(pos, 0.98, 5.1)
	column(pos + Vector3(-4.48, 0, 0.34), 0.58, 2.32)
	root_collisions(root, pos, 0, 1, 1)
	var plate := Feature.new(SEED + 1)
	plate.windthrow()
	pos = floor_point(-17, -26.85)
	fixed(plate, pos)
	box_at(pos + Vector3(0, 1.1, 0), Vector3(1.82, 3.3, 4.24))
	box_at(pos + Vector3(5.2, 0.75, 0.18), Vector3(9.7, 1.52, 1.4))
	var snag := Timber.new(SEED + 18)
	snag.limb(
		[Vector3(-5, 5, 1), Vector3(-2, 4.5, 0), Vector3(2.2, 5.4, -0.52), Vector3(4, 7, 0)],
		[0.41, 0.33, 0.22, 0.04],
		Timber.BARK,
		8
	)
	snag.hanging(Vector3(-3, 5, 0.4), Vector3(2.2, 5.4, -0.52), 1.9)
	snag.limb(
		[Vector3(-2, 4.5, 0), Vector3(-1, 4.03, -1.5), Vector3(1, 3.81, -1.52)],
		[0.16, 0.11, 0.02],
		Timber.ROOT
	)
	fixed(snag, floor_point(-31, 1))


func put_tree(id: int, x: float, z: float, s: float, sy: float, yaw: float):
	var pos := floor_point(x, z)
	# Preserve the random draws for the original stands. Remove only trees
	# that would block the two new western connections.
	if x < -82.0 and not prior_grid.is_empty():
		var gap := path_distance(x, z)
		if gap < 1.7 + s * 4.7 and gap + 0.01 < prior_distance(x, z):
			return
	var p := Vector2(x, z)
	var pool := country.pool_radius(p)
	var meadow := country.clearing(p)
	if pool < 16. or meadow < 13.:
		return
	if (
		maxf(absf(x), absf(z)) < 201.
		and (pool < 35. or meadow < 31. or z > 36. or x > 30. or (x < -10. and z < -19.))
	):
		# Replant the existing stands in patches. Keep the landing's
		# silhouette and do not enlarge buttresses along the old walks.
		if pool < 26. and yaw < 4.:
			id = Canopy.OIL
		elif meadow < 25. and yaw < 3.:
			id = Canopy.FORK
		elif z > 36. and yaw < 2.4 and path_distance(x, z) > 4.8:
			id = Canopy.FIG
		elif x > 30. and yaw < 3.:
			id = Canopy.FLUSH
		elif x < -10. and z < -19. and yaw < 2.8:
			id = Canopy.FLUSH
	if x < 0 and z > 34. and z < 85. and x > -69. and path_distance(x, z) < 1.4 + s * 3.7:
		return
	_place_tree(id, pos, yaw, s, sy)


func _place_tree(id: int, pos: Vector3, yaw: float, s: float, sy: float):
	instance(id, pos, yaw, Vector3(s, sy, s))
	if maxf(absf(pos.x), absf(pos.z)) < Country.LIMIT + TILE:
		var tree = trunks[id]
		boughs.register(
			id, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, sy, s)), pos), tree
		)
		column(pos, tree.radius * s * 1.13, 5.6)
		root_collisions(tree, pos, yaw, s, sy)


func populate_core(seed_plants := true):
	for k in 6:
		var tree := Timber.new(SEED + 77 * k)
		tree.tree(k)
		trunks.append(tree)
		prototypes.append(tree.mesh())
	# Slot 6 is the rock prototype, kept in sync with the instance table.
	trunks.append(null)
	prototypes.append(null)
	for id in range(Canopy.OIL, Canopy.FORK + 1):
		var tree := Canopy.new(SEED + id * 77)
		tree.grow(id)
		trunks.append(tree)
		prototypes.append(tree.mesh())
	landmark_trees()
	for p in [
		[1, -5.7, 26.3, 0.88],
		[2, -4.9, 30, 1.08],
		[2, -6.5, 19.3, 1.1],
		[1, 12.76, 24.3, 1.18],
		[4, 14.1, 26.2, 0.89],
		[2, 14.1, 20.6, 0.92],
		[4, 16.3, 17.7, 0.84],
		[2, 5, 14, 0.86],
		[1, -6.4, 16.6, 0.87],
		[4, 4.6, 10, 1.3],
		[2, 7.4, 6.5, 0.8],
		[0, -36, 2, 1],
		[0, -27, 1, 1],
		[3, -11.1, -29.5, 0.82],
		[3, -6, -33, 0.82],
		[3, -16, -36, 1.2],
		[3, -9, -26.1, 0.72]
	]:
		put_tree(p[0], p[1], p[2], p[3], p[3], rng.randf() * TAU)
	for j in range(-15, 16):
		for i in range(-15, 16):
			var x := i * 4.4 + rng.randf_range(-1.7, 1.7)
			var z := j * 4.4 + rng.randf_range(-1.7, 1.7)
			var d := path_distance(x, z, true)
			var river := absf(river_x(z) - x) - half_width(z)
			if river < 0.67 or d < 1.74 or (x > -7 and x < 15 and z > 16 and z < 34.8):
				continue
			var stand := grove(x, z)
			var id := Timber.CYNOMETRA if rng.randf() < 0.47 else Timber.JULBERNARDIA
			if stand:
				id = Timber.MBAU
			elif gap(x, z):
				if rng.randf() < 0.84:
					continue
				id = Timber.MUSANGA
			elif d >= 8 or (x > 7 and x < 31 and z < 8 and z > -18):
				id = Timber.DISTANT
			elif rng.randf() < 0.27:
				id = Timber.SAPLING
			var width := rng.randf_range(0.56, 1.26)
			if d < 4 and id in [0, 1, 2]:
				width = minf(width, (d - 0.66) / 3.98)
			var h := rng.randf_range(0.68, 1.31)
			var yaw := rng.randf() * TAU
			# Leave a narrow sight line through the crowns beyond the bend.
			if x > 12 and z < 14 and z > -10 and absf(x - 0.56 * (31 - z)) < 3.9:
				continue
			# Keep the accepted stands except where the outer trail or overlook opens.
			var trail := path_distance(x, z)
			if (trail < d and trail < 1.85) or canopy_window(x, z):
				continue
			if trail < d and id == Timber.DISTANT and trail < 6 and trail > 3.6:
				id = Timber.JULBERNARDIA
				width = minf(width, 0.78)
			put_tree(id, x, z, width, h, yaw)
	rocks()
	add_child(flora)
	if seed_plants:
		understory()


func rock(x: float, z: float, r: float, wet := false):
	var pos := floor_point(x, z)
	if wet:
		pos.y = maxf(-r * 0.36, pos.y)
	var h := r * rng.randf_range(0.54, 1.06)
	var angle := rng.randf() * TAU
	if not wet and (country.pool_radius(Vector2(x, z)) < 16. or country.clearing(Vector2(x, z)) < 12.):
		return
	if not wet and path_distance(x, z) < r + 1.05:
		return
	_place_rock(pos, angle, r, h)
	if wet and rock_index < 16:
		stones[rock_index] = Vector3(x, z, r * 0.86)
		rock_index += 1


func _place_rock(pos: Vector3, angle: float, r: float, h: float):
	instance(6, pos, angle, Vector3(r, h, r * 0.89))
	if r >= 0.16:
		# Use the visible facets, including the narrow crown. A convex
		# hull can catch the walking capsule even on a nearly flat edge.
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		var dimensions := Transform3D(Basis.from_scale(Vector3(r, h, r * 0.89)), Vector3.ZERO)
		shape.set_faces(dimensions * rock_faces)
		shape_at(shape, pos, Basis(Vector3.UP, angle))


func rocks():
	var geometry := Timber.new(SEED)
	geometry.dome(Vector3.ZERO, Vector3.ONE, Color(0.221, 0.202, 0.338, 0.5), 8, 0.2)
	for index in geometry.idx:
		rock_faces.append(geometry.v[index])
	prototypes[6] = geometry.mesh()
	for p in [
		[2.1, 27.2, 0.64],
		[1.5, 25.6, 0.56],
		[3.56, 24, 0.45],
		[1.1, 23.2, 0.51],
		[1.4, 22.3, 0.86],
		[4.92, 18, 0.79],
		[10.85, 25, 0.92],
		[11.5, 22.4, 0.54],
		[3.8, -24, 0.64],
		[5.1, -24.3, 0.44],
		[7.2, -21, 0.38],
		[9.4, -20.4, 0.57],
		[6.1, 34.7, 0.44],
		[8, 34.4, 0.69],
		[8.45, 38, 0.46],
		[10, 38.4, 0.61]
	]:
		rock(p[0], p[1], p[2], true)
	# Each stone influences only fragments within sqrt(2.8) metres.
	# Let the river skip the entire wake loop beyond the rock groups.
	var bounds := Rect2(Vector2(stones[0].x, stones[0].y), Vector2.ZERO)
	for i in rock_index:
		bounds = bounds.expand(Vector2(stones[i].x, stones[i].y))
	bounds = bounds.grow(1.68)
	water.set_shader_parameter(
		"wake_area", Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y)
	)
	for i in 360:
		var z := rng.randf_range(-55, 55)
		var x := river_x(z) + (half_width(z) + rng.randf_range(-0.24, 1.06)) * (1 if i % 2 else -1)
		if path_distance(x, z, true) > 1.4 and not (absf(x) < 2.7 and absf(z - 31) < 3.7):
			rock(x, z, rng.randf_range(0.08, 0.71))
	for i in 250:
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-55, 55)
		if path_distance(x, z, true) > 2.5 and height_at(x, z) > 0.22:
			rock(x, z, rng.randf_range(0.22, 1.32))


func sprout(kind: int, x: float, z: float, s: float):
	var yaw := rng.randf() * TAU
	if x < -82.0 and not prior_grid.is_empty() and path_distance(x, z) < minf(1.3, prior_distance(x, z)):
		return
	var p := Vector2(x, z)
	if country.pool_radius(p) < 16. or country.clearing(p) < 13.:
		return
	if (
		kind in [Flora.ROSETTE, Flora.PADDLE, Flora.PURPLE, Flora.FERN, Flora.SEEDLING]
		and p.distance_to(Vector2(0, 31)) > 5.
	):
		var bank := absf(river_x(z) - x) - half_width(z)
		var area := country.biome(p, bank)
		var distance := path_distance(x, z)
		if distance < 1.19:
			return
		if area == Country.GALLERY and yaw < 3.6:
			kind = Flora.PLUME if bank < 2. else Flora.POLLIA
		elif area == Country.GRASS:
			kind = Flora.PLUME if yaw < 5.3 else Flora.TUSSOCK
		elif area == Country.PALM and yaw < 3.6:
			kind = Flora.PALM if distance > 2.4 and yaw < 0.7 else Flora.POLLIA
		elif area == Country.MBAU and yaw < 2.1:
			kind = Flora.ASPLENIUM if yaw < 1.35 else Flora.POLLIA
		elif area == Country.FIG and yaw < 3.:
			kind = Flora.COFFEE if distance > 1.85 and yaw < 0.9 else Flora.ASPLENIUM
		elif area == Country.RIDGE and yaw < 3.:
			kind = Flora.PLUME if yaw < 1.8 else Flora.TUSSOCK
		elif area == Country.COPPER and yaw < 3.8:
			kind = Flora.POLLIA if yaw < 2.9 else Flora.COFFEE
		if kind >= Flora.PLUME:
			s = minf(s, 1.15 if distance > 2. else 0.82)
	flora.plant(kind, floor_point(x, z) - Vector3.UP * 0.033, s, yaw)


func understory():
	for p in [
		[1, -3.42, 28.24, 1.59],
		[1, -4.2, 27.5, 1.13],
		[2, -2.75, 27.72, 1.1],
		[3, -4.56, 25.4, 1.18],
		[1, 3.6, 28.46, 1.15],
		[0, 0.49, 24.12, 1.4],
		[0, -0.43, 23.6, 0.88],
		[3, -0.48, 22.3, 0.74],
		[1, -4.9, 23.55, 0.89],
		[0, 1.37, 26.39, 0.73],
		[2, 1.31, 19.3, 0.92],
		[0, 2.15, 27.82, 0.96]
	]:
		sprout(p[0], p[1], p[2], p[3])
	for i in 2200:
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-55, 55)
		var bank := absf(x - river_x(z)) - half_width(z)
		var mbau := grove(x, z)
		var open := gap(x, z)
		if bank < -0.34 or (mbau and rng.randf() < 0.71):
			continue
		var k := rng.randf()
		var moist := bank < 3 or height_at(x, z) < 0.75
		var habit := Flora.ROSETTE
		if mbau:
			habit = Flora.SEEDLING
		elif k < 0.16:
			habit = Flora.PURPLE
		elif k < (0.46 if moist else 0.31):
			habit = Flora.FERN
		elif k < (0.72 if moist or open else 0.49):
			habit = Flora.PADDLE
		var count := rng.randi_range(3, 7)
		for j in count:
			var px := x + rng.randf_range(-1.46, 1.46)
			var pz := z + rng.randf_range(-1.46, 1.46)
			var dist := path_distance(px, pz, true)
			if dist < 1.21 or height_at(px, pz) < 0.06 or (absf(px) < 2.75 and absf(pz - 31) < 3.7):
				continue
			var species := habit if j < 2 or mbau else Flora.ROSETTE
			if dist < 1.7:
				species = Flora.SEEDLING
			var size := rng.randf_range(0.7, 1.43) * (1.4 if species == Flora.ROSETTE else 1.0)
			if path_distance(px, pz) < 1.21:
				rng.randf()  # Preserve all later clumps when clearing the new trail.
				continue
			sprout(species, px, pz, size)


# A wedge of open sky from the ridge crest, framed by taller trees.
func canopy_window(x: float, z: float) -> bool:
	var west := RIDGE.x - x
	return west > -3.0 and west < 32.0 and absf(z - RIDGE.y + 0.28 * west) < 4.8 + west * 0.34


# Dense sweeps of seed heads are broken by exposed paths. In the pools
# place pads at water level, with papyrus growing from the submerged bed.
func opening(p: Vector2):
	var pool := country.pool_radius(p)
	var gap := country.clearing(p)
	var yaw := rng.randf() * TAU
	var pos := floor_point(p.x, p.y)
	if pool < 10.8 and pos.y < -0.038:
		if pool > 6. and sin(p.x * 0.57 - p.y * 0.8) > 0.17:
			flora.plant(Flora.LILY, Vector3(p.x, 0.033, p.y), rng.randf_range(0.72, 1.38), yaw)
		elif pool > 9.1 and cos(p.y * 0.92 + p.x * 0.53) > 0.42:
			flora.plant(Flora.SEDGE, pos, rng.randf_range(0.64, 1.27), yaw)
		return
	var d := path_distance(p.x, p.y)
	if d < 1.33 or pos.y < 0.:
		return
	var kind := Flora.PLUME
	var size := rng.randf_range(0.74, 1.36)
	if pool < 17.:
		if yaw < 1.3:
			kind = Flora.GINGER
		elif pool < 12.:
			kind = Flora.SEDGE
		elif yaw < 2.1 and d > 2.6:
			kind = Flora.PALM
		else:
			kind = Flora.TUSSOCK
	elif gap < 18.:
		if cos(0.53 * p.x + 0.41 * p.y) > 0.53 or d < 2.:
			kind = Flora.TUSSOCK
		if gap > 12. and yaw < 0.45:
			kind = Flora.GINGER
		if kind == Flora.PLUME:
			size *= 0.85
	else:
		return
	flora.plant(kind, pos - Vector3.UP * 0.03, size, yaw)
