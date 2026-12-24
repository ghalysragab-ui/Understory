extends Node3D

# x,z centreline. The two crossings meet the same channel at different bends.
var route := PackedVector2Array(
	[
		Vector2(0, 31),
		Vector2(-0.6, 28.1),
		Vector2(-2.8, 25),
		Vector2(-2.1, 21),
		Vector2(0, 16),
		Vector2(-5, 11),
		Vector2(-13, 9),
		Vector2(-22, 12),
		Vector2(-29, 9),
		Vector2(-32, 0),
		Vector2(-31, -14),
		Vector2(-25, -22),
		Vector2(-18, -31),
		Vector2(-9, -33),
		Vector2(-5, -28),
		Vector2(2, -23),
		Vector2(10, -22),
		Vector2(19, -18),
		Vector2(23, -9),
		Vector2(21, 1),
		Vector2(24, 12),
		Vector2(21, 21),
		Vector2(16, 26),
		Vector2(13, 35),
		Vector2(7, 37),
		Vector2(0, 36),
		Vector2(0, 31)
	]
)
# Branch west out of Mbau Hall. Skirt the flooded hollow, follow the
# falls upstream to the ford, climb the east ridge and return to the landing.
var extension := PackedVector2Array(
	[
		Vector2(-22, 12),
		Vector2(-29, 16),
		Vector2(-38, 18),
		Vector2(-46, 15),
		Vector2(-55, 16),
		Vector2(-65, 24),
		Vector2(-72, 31),
		Vector2(-79, 32),
		Vector2(-87, 30),
		Vector2(-94, 25),
		Vector2(-96, 16),
		Vector2(-89, 4),
		Vector2(-90, -7),
		Vector2(-101, -24),
		Vector2(-99, -39),
		Vector2(-88, -48),
		Vector2(-76, -50),
		Vector2(-64, -63),
		Vector2(-58, -75),
		Vector2(-41, -78),
		Vector2(-33, -73),
		Vector2(-18, -71),
		Vector2(-6, -78),
		Vector2(2.9, -86),
		Vector2(4, -94),
		Vector2(8, -101),
		Vector2(21, -101),
		Vector2(29, -96),
		Vector2(38, -87),
		Vector2(39, -76),
		Vector2(51, -65),
		Vector2(68, -63),
		Vector2(84, -53),
		Vector2(91, -40),
		Vector2(88, -26),
		Vector2(81, -12),
		Vector2(82, 2),
		Vector2(87, 10),
		Vector2(98, 21),
		Vector2(100, 33),
		Vector2(90, 50),
		Vector2(77, 55),
		Vector2(62, 69),
		Vector2(55, 82),
		Vector2(42, 91),
		Vector2(30, 92),
		Vector2(22, 88),
		Vector2(15, 87),
		Vector2(0, 87),
		Vector2(-9, 83),
		Vector2(-15, 70),
		Vector2(-14, 56),
		Vector2(-6, 47),
		Vector2(0, 36)
	]
)
const Cascade = preload("res://forest/cascade.gd")
const MARSH := Vector2(-82, 24)
const RIDGE := Vector2(85, 7)
const INK = preload("res://forest/ink.png")
const SEED := 61283
var rng := RandomNumberGenerator.new()
var solids := {}
var ground := {}
var ground_mat := material(preload("res://forest/terrain.gdshader"))
var pool_mat := material(preload("res://environment/current.gdshader"))
var last_ground_center := Vector2.INF
var fall_bank := river_x(Cascade.FALL_Z) + half_width(Cascade.FALL_Z)
var water := ShaderMaterial.new()
var rings := PackedVector3Array()
var stones := PackedVector3Array()
var next_ring := 0
var path_grid := PackedFloat32Array()
var core_grid := PackedFloat32Array()
const EXTENT := 144
const SIDE := 4 * EXTENT + 1
const TILE := 24
const DIVISIONS := TILE * 2
const TILE_WIDTH := DIVISIONS + 1
var ground_faces := PackedInt32Array()


func river_x(z: float) -> float:
	return 10.0 + 4.4 * sin((z + 8) * 0.123) + 1.2 * sin(z * 0.24)


func half_width(z: float) -> float:
	return 5.25 + 0.57 * cos(z * 0.42) + 0.33 * sin(0.75 * z)


func marsh_distance(x: float, z: float) -> float:
	var delta := Vector2(x, z) - MARSH
	return (delta * Vector2(0.77, 1.0)).length() + 0.96 * sin(0.55 * x + 0.37 * z) + 0.59 * cos(z * 0.91)


func in_falls(x: float, z: float) -> bool:
	return absf(z - Cascade.FALL_Z) < 4.5 and x > fall_bank - 2.7 and x < fall_bank + 7.5


func height_at(x: float, z: float) -> float:
	var bank := absf(x - river_x(z)) - half_width(z)
	var wave := (
		0.45 * sin(x * 0.21 + z * 0.15) + 0.22 * sin(z * 0.42 - x * 0.24) + 0.055 * cos(x * 1.7 + z * 0.64)
	)
	var rise := 1.1 + wave + 0.63 * cos(z * 0.15) + 0.37 * sin(x * 0.33)
	rise = lerpf(0.43, rise, smoothstep(3, 14, Vector2(x, z - 27).length()))
	var exit := minf(absf(z + 22.5), absf(z - 36.5))
	exit = minf(exit, minf(absf(z + 101.0), absf(z - 87.0)))
	var bed := lerpf(0.155, 1.04, smoothstep(1.5, 6, exit))
	var shore := clampf(bank * 0.37, -bed, rise)
	var y := lerpf(shore, rise, smoothstep(0.3, 6, bank))
	y += 0.039 * sin(2 * x + z) * sin(1.5 * z) * smoothstep(0.5, 2.0, absf(bank))
	y = lerpf(0.497, y, smoothstep(0.0, 1.15, maxf(absf(x) - 1.8, absf(z - 31.25) - 3.35)))
	# Silt shelf at the landing gives the player a climbable bank from the deeper channel.
	y = maxf(y, 0.497 - 0.69 * maxf(0.0, maxf(absf(x) - 2.55, absf(z - 31.25) - 3.51)))
	if x < -52 and absf(z - MARSH.y) < 23:
		var radius := marsh_distance(x, z)
		# Shallow blackwater among raised root islands and a low sill on the trail.
		var mud := -0.43 + 0.58 * smoothstep(5.6, 10.6, radius) + 0.12 * wave
		mud += 0.74 * (1.0 - smoothstep(1.1, 3.9, Vector2(x + 86, z - 22).length()))
		mud += 0.55 * (1.0 - smoothstep(0.9, 3.2, Vector2(x + 76, z - 25).length()))
		y = lerpf(mud, y, smoothstep(10.8, 17.2, radius))
		# Prevent isolated low spots outside the pool from intersecting the water mesh.
		if radius > 10.8:
			y = lerpf(maxf(0.1, y), y, smoothstep(16.0, 21.0, radius))
	if x > 49:
		var ridge := (Vector2(x, z) - RIDGE) * Vector2(1.0, 0.7)
		y += 11.2 * (1.0 - smoothstep(2.5, 34.0, ridge.length()))
	if absf(z - Cascade.FALL_Z) < 11.0:
		y = Cascade.shape_bank(x - fall_bank, z - Cascade.FALL_Z, y)
	# The old headwalls have receded to the outside of the expanded forest.
	var edge := maxf(absf(x), absf(z)) + wave
	return y + smoothstep(120.5, 126.0, edge) * (2.3 + wave) + smoothstep(124, 126, edge) * 4.1


func path_distance(x: float, z: float, original := false) -> float:
	var i := clampi(roundi((x + EXTENT) * 2), 0, SIDE - 1)
	var j := clampi(roundi((z + EXTENT) * 2), 0, SIDE - 1)
	return core_grid[j * SIDE + i] if original else path_grid[j * SIDE + i]


func grove(x: float, z: float) -> bool:
	return Vector2((x + 25) * 0.83, z - 6).length() < 13


func gap(x: float, z: float) -> bool:
	return Vector2(x + 13, z + 30).length() < 11


func surface_at(pos: Vector3) -> String:
	var flooded := absf(pos.x - river_x(pos.z)) < 7.5 or Vector2(pos.x, pos.z).distance_to(MARSH) < 20
	if flooded and pos.y < 0.025 and height_at(pos.x, pos.z) < 0:
		return "water"
	if absf(pos.x) < 2.25 and absf(pos.z - 31.25) < 3.25:
		return "boards"
	return "litter" if grove(pos.x, pos.z) or path_distance(pos.x, pos.z) > 1.3 else "soil"


func material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("ink", INK)
	return m


func shape_at(shape: Shape3D, pos: Vector3, orientation := Basis.IDENTITY):
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(orientation, pos)
	# Keep physics broad-phase queries local, even on opposite sides of the map.
	var cell := Vector2i(floori(pos.x / TILE), floori(pos.z / TILE))
	if not solids.has(cell):
		solids[cell] = StaticBody3D.new()
		add_child(solids[cell])
	solids[cell].add_child(collider)


func box_at(pos: Vector3, size: Vector3, orientation := Basis.IDENTITY):
	var b := BoxShape3D.new()
	b.size = size
	shape_at(b, pos, orientation)


func bake_path(points: PackedVector2Array):
	var length := 0.0
	for k in range(1, points.size()):
		var a := points[k - 1]
		var b := points[k]
		length += a.distance_to(b)
		for j in range(floori(minf(a.y, b.y) * 2) - 16, ceili(maxf(a.y, b.y) * 2) + 17):
			for i in range(floori(minf(a.x, b.x) * 2) - 16, ceili(maxf(a.x, b.x) * 2) + 17):
				var p := Vector2(i, j) * 0.5
				var offset := (j + EXTENT * 2) * SIDE + i + EXTENT * 2
				path_grid[offset] = minf(
					path_grid[offset], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				)
	print("Route plan: %.2f m" % length)


func grid_faces(width: int, rows: int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for j in range(1, rows):
		for i in range(1, width):
			var n := j * width + i
			indices.append_array([n - width - 1, n - width, n, n - width - 1, n, n - 1])
	return indices


func patch(arrays: Array, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	inst.mesh = mesh
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return inst


# One extra sample outside each edge keeps normals and drainage continuous.
# Both the visible surface and collision use the same half-metre triangles.
func terrain_tile(cell: Vector2i) -> MeshInstance3D:
	var start := cell * TILE
	var heights := PackedFloat32Array()
	var stride := TILE_WIDTH + 2
	heights.resize(stride * stride)
	for j in stride:
		for i in stride:
			heights[j * stride + i] = height_at(start.x + (i - 1) * 0.5, start.y + (j - 1) * 0.5)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols_data := PackedColorArray()
	for j in TILE_WIDTH:
		var z := start.y + j * 0.5
		for i in TILE_WIDTH:
			var x := start.x + i * 0.5
			var k := (j + 1) * stride + i + 1
			v.append(Vector3(x, heights[k], z))
			var path := 1 - smoothstep(0.32, 1.73 + 0.16 * cos(z * 2.34 + x), path_distance(x, z))
			var exposure := 0.5 + 0.25 * sin(x * 0.85 + z * 1.47) + 0.25 * sin(z * 1.2 - x * 1.4)
			var laplace := (
				heights[k - 1] + heights[k + 1] + heights[k - stride] + heights[k + stride] - 4 * heights[k]
			)
			cols_data.append(Color(path, float(grove(x, z)), exposure, smoothstep(0.0, 0.11, laplace)))
			var dx := heights[k - 1] - heights[k + 1]
			var dz := heights[k - stride] - heights[k + stride]
			normals.append(Vector3(dx, 1.0, dz).normalized())
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = ground_faces
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols_data
	var inst := patch(arrays, ground_mat)
	inst.create_trimesh_collision()
	return inst


func stream_ground(pos: Vector3):
	var center := Vector2(pos.x, pos.z)
	if last_ground_center.distance_squared_to(center) < 4.0:
		return
	last_ground_center = center
	# Load beyond the visible haze, with a separate unload margin to avoid
	# rebuilding tiles every time the player turns around near a boundary.
	var origin := Vector2i((center / TILE).floor())
	var limit := EXTENT / TILE
	for j in range(maxi(-limit, origin.y - 4), mini(limit, origin.y + 5)):
		for i in range(maxi(-limit, origin.x - 4), mini(limit, origin.x + 5)):
			var key := Vector2i(i, j)
			var middle := (Vector2(key) + Vector2.ONE * 0.5) * TILE
			if not ground.has(key) and middle.distance_squared_to(center) < 83 * 83:
				ground[key] = terrain_tile(key)
	for key in ground.keys():
		var middle := (Vector2(key) + Vector2.ONE * 0.5) * TILE
		if middle.distance_squared_to(center) > 96 * 96:
			ground[key].queue_free()
			ground.erase(key)


func water_tile(z0: float, width: int, rows: int, still := false):
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var coords := PackedVector2Array()
	for j in rows:
		var z := z0 + j * 0.5
		var center := MARSH.x if still else river_x(z)
		for i in width:
			var x := center + (i - (width - 1) * 0.5) * 0.5
			v.append(Vector3(x, 0, z))
			coords.append(Vector2(center, -height_at(x, z)))
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = grid_faces(width, rows)
	arrays[Mesh.ARRAY_TEX_UV] = coords
	patch(arrays, pool_mat if still else water)


func make_basin():
	rng.seed = SEED
	path_grid.resize(SIDE * SIDE)
	path_grid.fill(10.0)
	bake_path(route)
	# Keep the original random sequence intact when carving new forks.
	core_grid = path_grid.duplicate()
	bake_path(extension)
	ground_faces = grid_faces(TILE_WIDTH, TILE_WIDTH)
	water = material(preload("res://environment/current.gdshader"))
	for z in range(-EXTENT, EXTENT, TILE):
		water_tile(z, 31, TILE_WIDTH)
	pool_mat.set_shader_parameter("backwater", true)
	water_tile(MARSH.y - 16, 81, 65, true)
	rings.resize(8)
	rings.fill(Vector3(0, 0, 2))
	stones.resize(16)
	stones.fill(Vector3(500, 500, 0))
	pool_mat.set_shader_parameter("stones", stones)
	var falls := Cascade.new()
	add_child(falls)
	falls.setup(self)


func step_ring(pos: Vector3):
	rings[next_ring] = Vector3(pos.x, pos.z, 0)
	next_ring = (next_ring + 1) % rings.size()


func flow(delta: float):
	for i in rings.size():
		rings[i].z += delta
	water.set_shader_parameter("rings", rings)
	pool_mat.set_shader_parameter("rings", rings)
