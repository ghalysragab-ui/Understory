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
const INK = preload("res://forest/ink.png")
const SEED := 61283
var rng := RandomNumberGenerator.new()
var solids := StaticBody3D.new()
var water := ShaderMaterial.new()
var rings := PackedVector3Array()
var stones := PackedVector3Array()
var next_ring := 0
var path_grid := PackedFloat32Array()
const SIDE := 289
const EXTENT := 72


func river_x(z: float) -> float:
	return 10.0 + 4.4 * sin((z + 8) * 0.123) + 1.2 * sin(z * 0.24)


func half_width(z: float) -> float:
	return 5.25 + 0.57 * cos(z * 0.42) + 0.33 * sin(0.75 * z)


func height_at(x: float, z: float) -> float:
	var bank := absf(x - river_x(z)) - half_width(z)
	var wave := (
		0.45 * sin(x * 0.21 + z * 0.15) + 0.22 * sin(z * 0.42 - x * 0.24) + 0.055 * cos(x * 1.7 + z * 0.64)
	)
	var rise := 1.1 + wave + 0.63 * cos(z * 0.15) + 0.37 * sin(x * 0.33)
	rise = lerpf(0.43, rise, smoothstep(3, 14, Vector2(x, z - 27).length()))
	var exit := minf(absf(z + 22.5), absf(z - 36.5))
	var bed := lerpf(0.155, 1.04, smoothstep(1.5, 6, exit))
	var shore := clampf(bank * 0.37, -bed, rise)
	var y := lerpf(shore, rise, smoothstep(0.3, 6, bank))
	y += 0.039 * sin(2 * x + z) * sin(1.5 * z) * smoothstep(0.5, 2.0, absf(bank))
	y = lerpf(0.497, y, smoothstep(0.0, 1.15, maxf(absf(x) - 1.8, absf(z - 31.25) - 3.35)))
	# Silt shelf at the landing gives the player a climbable bank from the deeper channel.
	y = maxf(y, 0.497 - 0.69 * maxf(0.0, maxf(absf(x) - 2.55, absf(z - 31.25) - 3.51)))
	# Steep, uneven headwalls beyond the explored core. The short,
	# steep part prevents climbing out of the river over the watershed.
	var edge := maxf(absf(x), absf(z)) + wave
	return y + smoothstep(55.5, 61.0, edge) * (2.3 + wave) + smoothstep(59, 61, edge) * 4.1


func path_distance(x: float, z: float) -> float:
	var i := clampi(roundi((x + EXTENT) * 2), 0, SIDE - 1)
	var j := clampi(roundi((z + EXTENT) * 2), 0, SIDE - 1)
	return path_grid[j * SIDE + i]


func grove(x: float, z: float) -> bool:
	return Vector2((x + 25) * 0.83, z - 6).length() < 13


func gap(x: float, z: float) -> bool:
	return Vector2(x + 13, z + 30).length() < 11


func surface_at(pos: Vector3) -> String:
	if pos.y < 0.025 and height_at(pos.x, pos.z) < 0:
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
	solids.add_child(collider)


func box_at(pos: Vector3, size: Vector3, orientation := Basis.IDENTITY):
	var b := BoxShape3D.new()
	b.size = size
	shape_at(b, pos, orientation)


func bake_paths():
	path_grid.resize(SIDE * SIDE)
	path_grid.fill(10.0)
	var length := 0.0
	for k in range(1, route.size()):
		var a := route[k - 1]
		var b := route[k]
		length += a.distance_to(b)
		for j in range(floori(minf(a.y, b.y) * 2) - 16, ceili(maxf(a.y, b.y) * 2) + 17):
			for i in range(floori(minf(a.x, b.x) * 2) - 16, ceili(maxf(a.x, b.x) * 2) + 17):
				var p := Vector2(i, j) * 0.5
				var offset := (j + EXTENT * 2) * SIDE + i + EXTENT * 2
				path_grid[offset] = minf(
					path_grid[offset], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				)
	print("Route plan: %.2f m" % length)


# Split the bed and soil into local tiles. Heights and normals are shared
# across seams, with identical triangles for rendering and physics.
func grid(cols: int, rows: int, mat: Material, river: bool):
	var stride := 48
	var heights := PackedFloat32Array()
	if not river:
		heights.resize(cols * rows)
		for j in rows:
			for i in cols:
				heights[j * cols + i] = height_at(i * 0.5 - EXTENT, j * 0.5 - EXTENT)
	var width := mini(stride + 1, cols)
	var indices := PackedInt32Array()
	for j in range(1, stride + 1):
		for i in range(1, width):
			var n := j * width + i
			indices.append_array([n - width - 1, n - width, n, n - width - 1, n, n - 1])
	for z0 in range(0, rows - 1, stride):
		for x0 in range(0, cols - 1, stride):
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			var v := PackedVector3Array()
			var normals := PackedVector3Array()
			var cols_data := PackedColorArray()
			var coords := PackedVector2Array()
			for j in range(z0, z0 + stride + 1):
				var z := j * 0.5 - EXTENT
				for i in range(x0, x0 + width):
					var x := i * 0.5 - EXTENT
					if river:
						x = (i - 15) * 0.5 + river_x(z)
						v.append(Vector3(x, 0, z))
						coords.append(Vector2(river_x(z), -height_at(x, z)))
					else:
						var k := j * cols + i
						v.append(Vector3(x, heights[k], z))
						var path := 1 - smoothstep(0.32, 1.73 + 0.16 * cos(z * 2.34 + x), path_grid[k])
						var exposure := 0.5 + 0.25 * sin(x * 0.85 + z * 1.47) + 0.25 * sin(z * 1.2 - x * 1.4)
						var basin := 0.0
						if k > cols and k < heights.size() - cols:
							var laplace := (
								heights[k - 1]
								+ heights[k + 1]
								+ heights[k - cols]
								+ heights[k + cols]
								- 4 * heights[k]
							)
							basin = smoothstep(0.0, 0.11, laplace)
						cols_data.append(Color(path, float(grove(x, z)), exposure, basin))
						var dx := heights[maxi(0, k - 1)] - heights[mini(k + 1, heights.size() - 1)]
						var dz := heights[maxi(0, k - cols)] - heights[mini(k + cols, heights.size() - 1)]
						normals.append(Vector3(dx, 1.0, dz).normalized())
			arrays[Mesh.ARRAY_VERTEX] = v
			arrays[Mesh.ARRAY_INDEX] = indices
			if river:
				arrays[Mesh.ARRAY_TEX_UV] = coords
			else:
				arrays[Mesh.ARRAY_NORMAL] = normals
				arrays[Mesh.ARRAY_COLOR] = cols_data
			var inst := MeshInstance3D.new()
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			inst.mesh = mesh
			inst.material_override = mat
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)
			if not river:
				shape_at(mesh.create_trimesh_shape(), Vector3.ZERO)


func make_basin():
	rng.seed = SEED
	add_child(solids)
	bake_paths()
	grid(SIDE, SIDE, material(preload("res://forest/terrain.gdshader")), false)
	water = material(preload("res://environment/current.gdshader"))
	grid(31, SIDE, water, true)
	rings.resize(8)
	rings.fill(Vector3(0, 0, 2))
	stones.resize(16)
	stones.fill(Vector3(500, 500, 0))


func step_ring(pos: Vector3):
	rings[next_ring] = Vector3(pos.x, pos.z, 0)
	next_ring = (next_ring + 1) % rings.size()


func flow(delta: float):
	for i in rings.size():
		rings[i].z += delta
	water.set_shader_parameter("rings", rings)
