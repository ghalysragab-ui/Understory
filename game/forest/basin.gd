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
		# Skirt the south wall of the cabin and its submerged foundation.
		Vector2(10.9, 39.1),
		Vector2(4, 39.1),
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
# Join the western stream walk at two different bends. Both fords are
# carved directly into the same meandering channel as the first two walks.
const BAI := Vector2(-158, -39)
const DOME := Vector2(-137, -149)
const THICKET := Vector2(-59, -171)
const RAVINE := Vector2(165, -44)
const FEN := Vector2(88, 155)
var frontier := PackedVector2Array(
	[
		Vector2(-101, -24),
		Vector2(-112, -19),
		Vector2(-119, -21),
		Vector2(-129, -31),
		Vector2(-137, -34),
		Vector2(-147, -32),
		Vector2(-154, -33),
		Vector2(-163, -36),
		Vector2(-170, -42),
		Vector2(-173, -49),
		Vector2(-169, -64),
		Vector2(-171, -76),
		Vector2(-180, -86),
		Vector2(-181, -101),
		Vector2(-175, -112),
		Vector2(-162, -117),
		Vector2(-152, -127),
		Vector2(-148, -135),
		Vector2(-138, -143),
		DOME,
		Vector2(-135, -155),
		Vector2(-124, -164),
		Vector2(-112, -168),
		Vector2(-103, -165),
		Vector2(-93, -159),
		Vector2(-78, -160),
		Vector2(-71, -169),
		THICKET,
		Vector2(-48, -176),
		Vector2(-36, -172),
		Vector2(-29, -160),
		Vector2(-17, -156),
		Vector2(-8, -163),
		Vector2(2, -167),
		Vector2(24, -167),
		Vector2(32, -170),
		Vector2(46, -178),
		Vector2(61, -177),
		Vector2(76, -167),
		Vector2(88, -161),
		Vector2(97, -162),
		Vector2(114, -175),
		Vector2(131, -172),
		Vector2(138, -162),
		Vector2(137, -149),
		Vector2(144, -136),
		Vector2(157, -128),
		Vector2(162, -114),
		Vector2(157, -106),
		Vector2(148, -95),
		Vector2(151, -82),
		Vector2(162, -74),
		Vector2(165, -64),
		Vector2(162, -55),
		RAVINE,
		Vector2(168, -33),
		Vector2(165, -24),
		Vector2(160, -17),
		Vector2(151, -9),
		Vector2(150, 8),
		Vector2(162, 24),
		Vector2(167, 37),
		Vector2(165, 52),
		Vector2(174, 63),
		Vector2(178, 76),
		Vector2(174, 89),
		Vector2(160, 95),
		Vector2(155, 109),
		Vector2(160, 124),
		Vector2(157, 137),
		Vector2(147, 148),
		Vector2(134, 149),
		Vector2(114, 142),
		Vector2(108, 146),
		Vector2(99, 147),
		Vector2(92, 151),
		Vector2(87, 153),
		Vector2(83, 159),
		Vector2(76, 164),
		Vector2(72, 171),
		Vector2(59, 177),
		Vector2(50, 174),
		Vector2(39, 162),
		Vector2(30, 161),
		Vector2(20, 165),
		Vector2(-4, 165),
		Vector2(-13, 170),
		Vector2(-23, 170),
		Vector2(-39, 157),
		Vector2(-55, 154),
		Vector2(-63, 161),
		Vector2(-68, 173),
		Vector2(-81, 177),
		Vector2(-98, 171),
		Vector2(-112, 158),
		Vector2(-125, 155),
		Vector2(-140, 160),
		Vector2(-154, 159),
		Vector2(-166, 152),
		Vector2(-171, 139),
		Vector2(-160, 128),
		Vector2(-155, 111),
		Vector2(-164, 93),
		Vector2(-164, 76),
		Vector2(-150, 65),
		Vector2(-139, 66),
		Vector2(-128, 58),
		Vector2(-124, 46),
		Vector2(-114, 40),
		Vector2(-100, 39),
		Vector2(-87, 30)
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
var _approaching: Array[Vector2i] = []
var fall_bank := river_x(Cascade.FALL_Z) + half_width(Cascade.FALL_Z)
var water := ShaderMaterial.new()
var rings := PackedVector3Array()
var _impulses := PackedVector3Array()
const Spray := preload("res://environment/foot_spray.gd")
var spray: Spray
var stones := PackedVector3Array()
var next_ring := 0
var _ripples := false
var path_grid := PackedFloat32Array()
var core_grid := PackedFloat32Array()
var prior_grid := PackedFloat32Array()
const Country = preload("res://forest/country.gd")
var country: Country:
	get:
		if not country:
			country = Country.new()
		return country
var expeditions: Array[PackedVector2Array]:
	get:
		return country.paths
# The dense path texture covers the original basin only. Beyond it, look
# up the nearest trail segment in a sparse, world-space grid.
const EXTENT := 216
const HORIZON := int(Country.LIMIT) + 96
const CORE_RIVER := 192
const UPLANDS := 1056.
const BENDS := [355., -1640., 3670., -5320.]
const FORDS := [-881., 876., -2380., 2460., -3260., 3080., -4210., 4620., -5710., 5650.]
const SIDE := 4 * EXTENT + 1
const TILE := 24
const DIVISIONS := TILE * 2
const TILE_WIDTH := DIVISIONS + 1
var ground_faces := PackedInt32Array()


# Terrain and foliage repeatedly sample the same cross-section.
var _ford_z := INF
var _last_ford := 0.


func ford_distance(z: float) -> float:
	if z == _ford_z:
		return _last_ford
	var d := INF
	for crossing: float in FORDS:
		d = minf(d, absf(z - crossing))
	_ford_z = z
	_last_ford = d
	return d


# Long bends on the floodplain, with a straight, shallow sill where the
# trails cross. Leave the landing, waterfall and hand-planted valley intact.
func river_x(z: float) -> float:
	var x := 10.0 + 4.4 * sin((z + 8) * 0.123) + 1.2 * sin(z * 0.24)
	if absf(z) <= CORE_RIVER:
		return x
	var reach := smoothstep(CORE_RIVER, 350., absf(z))
	var bends := 21. * sin(z * .013) + 31. * cos(z * .0056)
	var drift := bends * smoothstep(200., 970., absf(z)) + 4. * sin(z * .052)
	drift *= smoothstep(6., 158., ford_distance(z))
	return lerpf(x, 10. + drift, reach)


func half_width(z: float) -> float:
	var w := 5.25 + 0.57 * cos(z * 0.42) + 0.33 * sin(0.75 * z)
	if absf(z) <= CORE_RIVER:
		return w
	var reach := smoothstep(CORE_RIVER, 306., absf(z))
	var floodplain := 22. + 4.8 * cos(.018 * z) + 2.6 * sin(.047 * z)
	for bend: float in BENDS:
		if absf(z - bend) < 185.:
			floodplain = lerpf(37. + 2.6 * sin(.031 * z), floodplain, smoothstep(66., 185., absf(z - bend)))
	var ripple := .84 * sin(.137 * z) + .33 * sin(.37 * z)
	floodplain = lerpf(9., floodplain, smoothstep(4., 93., ford_distance(z)))
	return lerpf(w, floodplain + ripple, reach)


# A low, curved spit builds up on alternating sides. Its shallow lee gives
# way to a deeper uninterrupted channel, even at the widest part of a pool.
func river_bed(x: float, z: float, offset: float, width: float, wave: float, y: float) -> float:
	var bank := absf(offset) - width
	if bank >= 4. or absf(z) <= CORE_RIVER:
		return y
	var deep := smoothstep(16., 35., width)
	var thalweg := 1. - smoothstep(.13, .89, absf(offset) / width)
	var floor_y := -.78 - (.25 + .34 * deep) * thalweg + .089 * wave
	var sweep := sin(z * .026 + 1.1 * cos(z * .011))
	var crest := signf(sweep) * width * (.59 + .083 * cos(z * .077))
	var ridge := 1. - smoothstep(.65, width * .31, absf(offset - crest + wave * .73))
	var shoal := smoothstep(.38, .95, absf(sweep)) * ridge * smoothstep(10., 19., width)
	floor_y = lerpf(floor_y, .24 + .08 * sin(z * .21) + .11 * wave, shoal)
	var depth := lerpf(.14, 1.47, smoothstep(2., 11., ford_distance(z)))
	var shelf := bank * (.205 + .054 * sin(.11 * x + z * .067) + .042 * wave)
	var bed := maxf(shelf, maxf(-depth, floor_y))
	var weight := smoothstep(CORE_RIVER, 242., absf(z)) * (1. - smoothstep(.5, 4., bank))
	return lerpf(y, bed, weight)


func marsh_distance(x: float, z: float) -> float:
	var delta := Vector2(x, z) - MARSH
	return (delta * Vector2(0.77, 1.0)).length() + 0.96 * sin(0.55 * x + 0.37 * z) + 0.59 * cos(z * 0.91)


func in_falls(x: float, z: float) -> bool:
	return absf(z - Cascade.FALL_Z) < 4.5 and x > fall_bank - 2.7 and x < fall_bank + 7.5


func height_at(x: float, z: float) -> float:
	return _height(x, z, river_x(z), half_width(z))


func _height(x: float, z: float, middle: float, width: float) -> float:
	var bank := absf(x - middle) - width
	var wave := (
		0.45 * sin(x * 0.21 + z * 0.15) + 0.22 * sin(z * 0.42 - x * 0.24) + 0.055 * cos(x * 1.7 + z * 0.64)
	)
	var edge := maxf(absf(x), absf(z))
	if edge >= 1096.:
		var level := country.uplands(Vector2(x, z), bank, wave)
		level = river_bed(x, z, x - middle, width, wave, level)
		if edge > Country.LIMIT - 1.:
			level += smoothstep(Country.LIMIT, Country.LIMIT + 7., edge + wave) * (3.7 + wave)
			level += smoothstep(Country.LIMIT + 5., Country.LIMIT + 8., edge + wave) * 6.4
		return level
	var rise := 1.1 + wave + 0.63 * cos(z * 0.15) + 0.37 * sin(x * 0.33)
	rise = lerpf(0.43, rise, smoothstep(3, 14, Vector2(x, z - 27).length()))
	var exit := minf(absf(z + 22.5), absf(z - 36.5))
	exit = minf(exit, minf(absf(z + 101.0), absf(z - 87.0)))
	exit = minf(exit, minf(absf(z + 167.0), absf(z - 165.0)))
	exit = minf(exit, minf(absf(z + 881.), absf(z - 876.)))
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
	edge += wave
	if edge > 101.0:
		y = outer_relief(x, z, y, wave)
	if edge > 186.:
		var hills := sin(x * 0.013 + 0.54 * cos(z * 0.019)) + 0.77 * sin(z * 0.026 - x * 0.009)
		var relief := 1.9 + 1.3 * cos(0.038 * z + 0.018 * x) + 12. * smoothstep(-0.5, 1.7, hills)
		y += relief * smoothstep(186., 260., edge) * smoothstep(3., 63., bank)
	if edge > 202. or (x < -10 and x > -63 and z > 32 and z < 76):
		var radius := country.pool_radius(Vector2(x, z))
		if radius < 47.:
			var before_pool := y
			var rim := 0.05 + 0.61 * smoothstep(10., 16., radius) + 0.09 * wave
			var basin := lerpf(-0.82, rim, smoothstep(5., 11., radius))
			y = lerpf(basin, maxf(0.09, y), smoothstep(15., 46., radius))
			if edge < 180.:
				y = lerpf(y, before_pool, smoothstep(15., 20., radius))
	if edge - wave > 1000.:
		y = lerpf(y, country.uplands(Vector2(x, z), bank, wave), smoothstep(1000., 1096., edge - wave))
	return river_bed(x, z, x - middle, width, wave, y)


# Landscape relief in the new belt. The hot inner terrain path skips these
# functions. Pool margins ramp back into the existing soil above water level.
func outer_relief(x: float, z: float, y: float, wave: float) -> float:
	var p := Vector2(x, z)
	if x < -123 and z < -5 and z > -72:
		var d := p - BAI
		var clay := (d * Vector2(0.82, 1.15)).length() + wave * 1.4
		var stream := absf(d.y + sin(d.x * 0.38) * 2.1)
		var low := 0.07 + 0.19 * wave - 0.25 * (1. - smoothstep(0., 3.0, stream))
		var bank := 0.14 * smoothstep(6., 13., clay)
		y = lerpf(low + bank, maxf(y, 0.12), smoothstep(10., 19., clay))
	if x < -86 and z < -98:
		var d := (p - DOME) * Vector2(0.94, 1.06)
		var shoulder := 1.0 - smoothstep(4.0, 42.0, d.length())
		y = lerpf(y, 1.2 + wave * 0.12, shoulder) + 15.2 * shoulder
	if x > 126 and absf(z - RAVINE.y) < 39:
		var d := p - RAVINE
		var gorge := absf(d.x - 3.1 * sin(0.15 * d.y))
		var wall := smoothstep(2., 10., gorge) * (1.0 - smoothstep(11., 27., gorge))
		y += (6.1 + wave) * wall * (1.0 - smoothstep(15., 34., absf(d.y)))
	if x > 50 and absf(z - FEN.y) < 32:
		var d := p - FEN
		var r := (d * Vector2(0.79, 1.14)).length() + wave * 2.2
		var bed := -0.21 + 0.27 * wave + 0.09 * sin(d.x * 0.71 + d.y * 0.23)
		bed += 0.37 * smoothstep(8.0, 14.0, r)
		y = lerpf(bed, maxf(0.13, y), smoothstep(12., 21., r))
	return y


func path_distance(x: float, z: float, original := false) -> float:
	if not original and maxf(absf(x), absf(z)) > 196.:
		return country.trail(Vector2(x, z))
	var i := clampi(roundi((x + EXTENT) * 2), 0, SIDE - 1)
	var j := clampi(roundi((z + EXTENT) * 2), 0, SIDE - 1)
	return core_grid[j * SIDE + i] if original else path_grid[j * SIDE + i]


func prior_distance(x: float, z: float) -> float:
	var i := roundi((x + EXTENT) * 2)
	var j := roundi((z + EXTENT) * 2)
	return prior_grid[j * SIDE + i]


func grove(x: float, z: float) -> bool:
	return Vector2((x + 25) * 0.83, z - 6).length() < 13


func gap(x: float, z: float) -> bool:
	return Vector2(x + 13, z + 30).length() < 11


func surface_at(pos: Vector3) -> String:
	var point := Vector2(pos.x, pos.z)
	var remote := maxf(absf(pos.x), absf(pos.z)) >= UPLANDS
	var bank := absf(pos.x - river_x(pos.z)) - half_width(pos.z)
	var flooded := remote or bank < 1.7 or point.distance_to(MARSH) < 20
	flooded = flooded or point.distance_to(BAI) < 27 or point.distance_to(FEN) < 27
	flooded = flooded or country.pool_radius(point) < 14.
	if flooded and pos.y < 0.025 and height_at(pos.x, pos.z) < 0:
		return "water"
	if preload("res://forest/lodge.gd").on_boards(pos):
		return "boards"
	if absf(pos.x) < 2.25 and absf(pos.z - 31.25) < 3.25:
		return "boards"
	# An exposed silt and sand shelf follows the river and the low fords.
	if (bank < 1.25 or country.pool_radius(point) < 13.) and pos.y < 0.48:
		return "sand"
	return "soil"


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


# Build the identical tile in short batches when it is still beyond the haze.
# Do not add partial meshes, collisions or trees to the scene.
const STRIDE := TILE_WIDTH + 2
const TILE_ROWS := STRIDE + TILE_WIDTH
var _building: TerrainJob
const LANDING_GROUND := "res://forest/landing_ground.res"
var _landing_tiles := {}
var _samples: Dictionary[Vector2i, PackedFloat64Array] = {}


class TerrainJob:
	var cell: Vector2i
	var row := 0
	var wet := false
	var channel := false
	var has_pools := false
	var has_gaps := false
	var profile := PackedVector2Array()
	var samples := PackedFloat64Array()
	var heights := PackedFloat32Array()
	var collision := PackedFloat32Array()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var habitat := PackedVector2Array()

	func _init(key: Vector2i):
		cell = key
		samples.resize(STRIDE * STRIDE)
		heights.resize(STRIDE * STRIDE)
		collision.resize(TILE_WIDTH * TILE_WIDTH)
		vertices.resize(TILE_WIDTH * TILE_WIDTH)
		normals.resize(TILE_WIDTH * TILE_WIDTH)
		colors.resize(TILE_WIDTH * TILE_WIDTH)
		habitat.resize(TILE_WIDTH * TILE_WIDTH)


# Animal feet, shadows and path queries use the same three height samples
# repeatedly. Retain the unrounded values while their tile is loaded.
func surface_point(at: Vector3) -> Vector3:
	var x := floori(at.x * 2.)
	var z := floori(at.z * 2.)
	var u := at.x * 2. - x
	var v := at.z * 2. - z
	var cell := Vector2i(floori(at.x / TILE), floori(at.z / TILE))
	if _samples.has(cell):
		var h := _samples[cell]
		var k := (z - cell.y * DIVISIONS + 1) * STRIDE + x - cell.x * DIVISIONS + 1
		at.y = h[k] * (1. - maxf(u, v))
		at.y += h[k + (1 if u > v else STRIDE)] * absf(u - v)
		at.y += h[k + STRIDE + 1] * minf(u, v)
	else:
		at.y = height_at(x * .5, z * .5) * (1. - maxf(u, v))
		at.y += height_at((x + int(u > v)) * .5, (z + int(u <= v)) * .5) * absf(u - v)
		at.y += height_at((x + 1) * .5, (z + 1) * .5) * minf(u, v)
	return at


# Bound every triangle in the sweep's footprint with one supporting plane.
# A capsule lies entirely above it if the lower sphere clears at both ends,
# since height above a plane varies linearly along the sweep. The corner
# samples only choose a slope. Every covered vertex must pass the test.
func clear_terrain_body(start: Vector3, end: Vector3, radius: float, lift: float) -> RID:
	var cell := Vector2i(floori(start.x / TILE), floori(start.z / TILE))
	if not ground.has(cell) or not _samples.has(cell):
		return RID()
	# Stay clear of the numerical tolerance of the physics solver. Leave
	# adjacent tiles active even when part of the motion crosses an edge.
	var pad := radius + .0015
	var x := cell.x * DIVISIONS
	var z := cell.y * DIVISIONS
	var left := maxi(x, floori((minf(start.x, end.x) - pad) * 2.))
	var right := mini(x + DIVISIONS, ceili((maxf(start.x, end.x) + pad) * 2.))
	var top := maxi(z, floori((minf(start.z, end.z) - pad) * 2.))
	var bottom := mini(z + DIVISIONS, ceili((maxf(start.z, end.z) + pad) * 2.))
	var width := right - left
	var depth := bottom - top
	if width <= 0 or depth <= 0:
		return RID()
	var h := _samples[cell]
	var first := (top - z + 1) * STRIDE + left - x + 1
	var last := first + depth * STRIDE
	var across := h[last + width] - h[first]
	var back := h[first + width] - h[last]
	# Grid spacing is half a metre, so the mean of the two edge slopes
	# in each direction is the sum of their height differences / cells.
	var sx := (across + back) / width
	var sz := (across - back) / depth
	var a := start.y - sx * (start.x - .5 * left) - sz * (start.z - .5 * top)
	var b := end.y - sx * (end.x - .5 * left) - sz * (end.z - .5 * top)
	var low := minf(a, b) + lift - pad * sqrt(1. + sx * sx + sz * sz)
	for row in depth + 1:
		var limit := low + .5 * row * sz
		var offset := first + row * STRIDE
		for col in width + 1:
			if h[offset + col] >= limit + .5 * col * sx:
				if not _above_squares(start, end, pad, lift, left, top, width, depth, h, first):
					return RID()
				return ground[cell].get_child(0).get_rid()
	return ground[cell].get_child(0).get_rid()


# Curved ground may need a different supporting plane for each half-metre
# square. Opposite corners have equal height relative to its mean slope,
# so the higher of the two diagonals bounds both triangles.
func _above_squares(
	start: Vector3, end: Vector3, pad: float, lift: float, left: int, top: int,
	width: int, depth: int, h: PackedFloat64Array, first: int
) -> bool:
	var x0 := start.x - .5 * left
	var z0 := start.z - .5 * top
	var x1 := end.x - .5 * left
	var z1 := end.z - .5 * top
	for row in depth:
		var off := first + row * STRIDE
		for col in width:
			var pt := off + col
			var h0 := h[pt]
			var h1 := h[pt + 1]
			var h2 := h[pt + STRIDE]
			var h3 := h[pt + STRIDE + 1]
			var sx := h1 - h0 + h3 - h2
			var sz := h2 - h0 + h3 - h1
			var a := start.y - sx * (x0 - .5 * col) - sz * (z0 - .5 * row)
			var b := end.y - sx * (x1 - .5 * col) - sz * (z1 - .5 * row)
			var low := minf(a, b) + lift - pad * sqrt(1. + sx * sx + sz * sz)
			if low > maxf(h0, h1 - .5 * sx):
				continue
			# At the sides the rounded foot cannot reach as far down.
			# Bound its vertical extent at the nearest possible distance
			# from the swept centre's bounding rectangle to this square.
			var dx := maxf(0., maxf(minf(x0, x1) - .5 * (col + 1), .5 * col - maxf(x0, x1)))
			var dz := maxf(0., maxf(minf(z0, z1) - .5 * (row + 1), .5 * row - maxf(z0, z1)))
			var sq := pad * pad - dx * dx - dz * dz
			if sq > 0. and minf(start.y, end.y) + lift <= maxf(maxf(h0, h1), maxf(h2, h3)) + sqrt(sq):
				return false
	return true


func _build_rows(job: TerrainJob, rows: int):
	var start := job.cell * TILE
	var baked := _landing_tiles.has(job.cell)
	if baked and job.row == 0:
		# The landing already has permanent river and pond surfaces. Only the
		# unrounded heights and the two mesh attributes need to travel by Web.
		var entry: Array = _landing_tiles[job.cell]
		job.samples = entry[0]
		job.heights = PackedFloat32Array(Array(job.samples))
		job.habitat = entry[2]
		job.row = STRIDE
	elif job.row == 0:
		# The sparse habitat grids cover far less than the whole map. Check
		# every grid cell touching this tile once before sampling the vertices.
		var lo := country._key(Vector2(start))
		var hi := country._key(Vector2(start) + Vector2.ONE * TILE)
		for z in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				job.has_pools = job.has_pools or country.pools.has(Vector2i(x, z))
				job.has_gaps = job.has_gaps or country.gaps.has(Vector2i(x, z))
	var until := mini(TILE_ROWS, job.row + rows)
	var heights := job.heights
	var samples := job.samples
	var vertices := job.vertices
	var normals := job.normals
	var colors := job.colors
	var habitat := job.habitat
	var collision := job.collision
	var has_pools := job.has_pools
	var has_gaps := job.has_gaps
	var pigment: PackedByteArray = _landing_tiles[job.cell][1] if baked else PackedByteArray()
	var stride := STRIDE
	# One extra sample outside each edge keeps normals and drainage continuous.
	for j in range(job.row, mini(until, stride)):
		var z := start.y + (j - 1) * .5
		var middle := river_x(z)
		var width := half_width(z)
		job.profile.append(Vector2(middle, width))
		for i in stride:
			var h := _height(start.x + (i - 1) * .5, z, middle, width)
			samples[j * stride + i] = h
			heights[j * stride + i] = h
	for j in range(maxi(0, job.row - stride), until - stride):
		var z := start.y + j * 0.5
		var profile := Vector2.ZERO if baked else job.profile[j + 1]
		for i in TILE_WIDTH:
			var x := start.x + i * 0.5
			var k := (j + 1) * stride + i + 1
			var n := j * TILE_WIDTH + i
			vertices[n] = Vector3(x, heights[k], z)
			# Rotate by a quarter turn to match the diagonal of the visible faces.
			collision[i * TILE_WIDTH + DIVISIONS - j] = heights[k] * 2.
			var dx := heights[k - 1] - heights[k + 1]
			var dz := heights[k - stride] - heights[k + stride]
			normals[n] = Vector3(dx, 1.0, dz).normalized()
			if baked:
				var offset := n * 4
				colors[n] = Color8(pigment[offset], pigment[offset + 1], pigment[offset + 2], pigment[offset + 3])
				continue
			var bank := absf(x - profile.x) - profile.y
			if heights[k] < 0.:
				job.channel = job.channel or bank < .5
				job.wet = job.channel or job.wet or maxf(absf(x), absf(z)) >= UPLANDS
				job.wet = job.wet or country.pool_radius(Vector2(x, z)) < 14.
			var path := 1 - smoothstep(0.32, 1.73 + 0.16 * cos(z * 2.34 + x), path_distance(x, z))
			var exposure := 0.5 + 0.25 * sin(x * 0.85 + z * 1.47) + 0.25 * sin(z * 1.2 - x * 1.4)
			var laplace := (
				heights[k - 1] + heights[k + 1] + heights[k - stride] + heights[k + stride] - 4 * heights[k]
			)
			colors[n] = Color(path, float(grove(x, z)), exposure, smoothstep(0.0, 0.11, laplace))
			var p := Vector2(x, z)
			var grass := 1. - smoothstep(12., 20., country.clearing(p)) if has_gaps else 0.
			var silt := 1. - smoothstep(10., 16., country.pool_radius(p)) if has_pools else 0.
			if absf(z) > CORE_RIVER and bank < 3.:
				silt = maxf(silt, smoothstep(CORE_RIVER, 246., absf(z)) * (1. - smoothstep(.8, 3., bank)))
			habitat[n] = Vector2(grass, silt)
	job.row = until


func _finish_ground(job: TerrainJob) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = job.vertices
	arrays[Mesh.ARRAY_INDEX] = ground_faces
	arrays[Mesh.ARRAY_NORMAL] = job.normals
	arrays[Mesh.ARRAY_COLOR] = job.colors
	arrays[Mesh.ARRAY_TEX_UV2] = job.habitat
	var inst := patch(arrays, ground_mat)
	# Height maps use the opposite diagonal to grid_faces. The transposed,
	# reversed samples above and this exact 90° basis preserve both triangles.
	# Uniform half-scale keeps the normals and 50 cm spacing intact.
	var height_map := HeightMapShape3D.new()
	height_map.map_width = TILE_WIDTH
	height_map.map_depth = TILE_WIDTH
	height_map.map_data = job.collision
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = height_map
	var center := Vector2(job.cell) * TILE + Vector2.ONE * (TILE * .5)
	body.position = Vector3(center.x, 0., center.y)
	body.basis = Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT).scaled(Vector3.ONE * .5)
	body.add_child(collider)
	inst.add_child(body)
	_samples[job.cell] = job.samples
	if job.wet:
		if maxf(absf(center.x), absf(center.y)) >= CORE_RIVER:
			_wet_surface(inst, job, job.channel)
	return inst


# Reuse the collision samples for local depths. A transparent quad grid
# covers only wet tiles. Dry banks occlude it depth-exactly, even across
# seams, and the parent terrain tile owns the surface's lifetime.
func _wet_surface(parent: MeshInstance3D, job: TerrainJob, running: bool):
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	v.resize(job.vertices.size())
	uv.resize(v.size())
	var spans := PackedVector2Array()
	if running:
		spans.resize(v.size())
	for row in TILE_WIDTH:
		var profile := job.profile[row + 1] if running else Vector2.ZERO
		for i in TILE_WIDTH:
			var index := row * TILE_WIDTH + i
			var p := job.vertices[index]
			uv[index] = Vector2(profile.x, -p.y)
			if running:
				spans[index] = Vector2(profile.y, 0.)
			v[index] = Vector3(p.x, 0., p.z)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if running:
		arrays[Mesh.ARRAY_TEX_UV2] = spans
	arrays[Mesh.ARRAY_INDEX] = ground_faces
	var surface := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	surface.mesh = mesh
	surface.material_override = water if running else pool_mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.name = "Channel" if running else "Backwater"
	parent.add_child(surface)


func terrain_tile(cell: Vector2i) -> MeshInstance3D:
	var job := TerrainJob.new(cell)
	_build_rows(job, TILE_ROWS)
	return _finish_ground(job)


func _load_ground(key: Vector2i):
	if _building and _building.cell == key:
		_build_rows(_building, TILE_ROWS)
		ground[key] = _finish_ground(_building)
		_building = null
	else:
		ground[key] = terrain_tile(key)
	if key.x < -8 or key.y < -8 or key.x >= 8 or key.y >= 8:
		_add_stand(key, ground[key])


func _advance_ground():
	if not _building:
		if _approaching.is_empty():
			return
		# Finish the nearest tile first so it won't cross the synchronous
		# load boundary while more distant cells are still being prepared.
		var nearest := 0
		var distance := INF
		for i in _approaching.size():
			var middle := (Vector2(_approaching[i]) + Vector2.ONE * .5) * TILE
			var d := middle.distance_squared_to(last_ground_center)
			if d < distance:
				distance = d
				nearest = i
		_building = TerrainJob.new(_approaching.pop_at(nearest))
	_build_rows(_building, 8)
	if _building.row == TILE_ROWS:
		_load_ground(_building.cell)


func stream_ground(pos: Vector3):
	if last_ground_center == Vector2.INF and ResourceLoader.exists(LANDING_GROUND):
		_landing_tiles = load(LANDING_GROUND).get_meta("tiles")
	var center := Vector2(pos.x, pos.z)
	var moved := last_ground_center.distance_squared_to(center)
	if moved < 4.0:
		_advance_ground()
		return
	_approaching.clear()
	last_ground_center = center
	# Load beyond the visible haze, with a separate unload margin to avoid
	# rebuilding tiles every time the player turns around near a boundary.
	var origin := Vector2i((center / TILE).floor())
	var limit := HORIZON / TILE
	for j in range(maxi(-limit, origin.y - 4), mini(limit, origin.y + 5)):
		for i in range(maxi(-limit, origin.x - 4), mini(limit, origin.x + 5)):
			var key := Vector2i(i, j)
			var middle := (Vector2(key) + Vector2.ONE * 0.5) * TILE
			if not ground.has(key) and middle.distance_squared_to(center) < 83 * 83:
				# Spread work over successive frames during a walk. At startup,
				# after a teleport or near the player, finish before physics.
				if moved < 100. and middle.distance_squared_to(center) > 73. * 73.:
					_approaching.append(key)
				else:
					_load_ground(key)
	if _building:
		if _building.cell in _approaching:
			_approaching.erase(_building.cell)
		else:
			_building = null
	_advance_ground()
	for key in ground.keys():
		var middle := (Vector2(key) + Vector2.ONE * 0.5) * TILE
		if middle.distance_squared_to(center) > 96 * 96:
			_remove_stand(key)
			ground[key].queue_free()
			ground.erase(key)
			_samples.erase(key)


func _add_stand(_key: Vector2i, _parent: Node3D):
	pass


func _remove_stand(_key: Vector2i):
	pass


func water_tile(z0: float, width: int, rows: int, pool_x := INF):
	var still := is_finite(pool_x)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var coords := PackedVector2Array()
	for j in rows:
		var z := z0 + j * 0.5
		var center := pool_x if still else river_x(z)
		for i in width:
			var x := center + (i - (width - 1) * 0.5) * 0.5
			v.append(Vector3(x, 0, z))
			coords.append(Vector2(center, -height_at(x, z)))
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = grid_faces(width, rows)
	arrays[Mesh.ARRAY_TEX_UV] = coords
	patch(arrays, pool_mat if still else water)


# The three path grids are immutable during play. The export step builds them
# once in an empty staging directory. Source projects use the same generator.
const TRAILS := "res://forest/landing_trails.res"


func _trails() -> void:
	if ResourceLoader.exists(TRAILS):
		var baked := load(TRAILS)
		path_grid = baked.get_meta("paths")
		core_grid = baked.get_meta("core")
		prior_grid = baked.get_meta("prior")
		return
	path_grid.resize(SIDE * SIDE)
	path_grid.fill(10.0)
	bake_path(route)
	# Keep the original random sequence intact when carving new forks.
	core_grid = path_grid.duplicate()
	bake_path(extension)
	prior_grid = path_grid.duplicate()
	bake_path(frontier)
	for path in expeditions:
		var section := PackedVector2Array()
		for point in path:
			if maxf(absf(point.x), absf(point.y)) > 207.:
				break
			section.append(point)
		if section.size() > 1:
			bake_path(section)
	# Sample the transition band too, including the first segment whose
	# far endpoint is outside the dense inner grid.
	for j in range(-392, 393):
		for i in range(-392, 393):
			if maxi(absi(i), absi(j)) < 340:
				continue
			var idx := (j + EXTENT * 2) * SIDE + i + EXTENT * 2
			path_grid[idx] = minf(path_grid[idx], country.trail(Vector2(i, j) * 0.5))


func make_basin():
	rng.seed = SEED
	_trails()
	ground_faces = grid_faces(TILE_WIDTH, TILE_WIDTH)
	water = material(preload("res://environment/current.gdshader"))
	for z in range(-CORE_RIVER, CORE_RIVER, TILE):
		water_tile(z, 31, TILE_WIDTH)
	pool_mat.set_shader_parameter("backwater", true)
	water_tile(MARSH.y - 16, 81, 65, MARSH.x)
	for center: Vector2 in Country.POOLS:
		if maxf(absf(center.x), absf(center.y)) >= CORE_RIVER:
			continue
		water_tile(center.y - 14, 73, 57, center.x)
	for center in [BAI, FEN]:
		water_tile(center.y - 20, 97, 81, center.x)
	spray = Spray.new()
	add_child(spray)
	rings.resize(8)
	_impulses.resize(8)
	rings.fill(Vector3(0, 0, 2))
	stones.resize(16)
	stones.fill(Vector3(500, 500, 0))
	pool_mat.set_shader_parameter("stones", stones)
	var falls := Cascade.new()
	add_child(falls)
	falls.setup(self)


func step_ring(pos: Vector3, velocity := Vector3.ZERO):
	var speed := Vector2(velocity.x, velocity.z).length()
	var displaced := smoothstep(.0, .19, -pos.y) * (1. - .24 * smoothstep(.54, 1.1, -pos.y))
	var power := (.19 + .81 * smoothstep(.0, 5.8, speed)) * (.42 + .58 * displaced)
	_impulses[next_ring] = Vector3(velocity.x, velocity.z, power)
	spray.splash(pos, velocity, power)
	rings[next_ring] = Vector3(pos.x, pos.z, 0)
	next_ring = (next_ring + 1) % rings.size()
	_ripples = true


func flow(delta: float):
	if not _ripples:
		return
	# Only upload the live ripples, in their original accumulation order.
	# A zero count stops the fragment loop until the next footstep.
	spray.advance(delta)
	var active := PackedVector3Array()
	var impulses := PackedVector3Array()
	for i in rings.size():
		rings[i].z += delta
		if rings[i].z < 1.7:
			active.append(rings[i])
			impulses.append(_impulses[i])
	var count := active.size()
	_ripples = count > 0
	if _ripples:
		active.resize(rings.size())
		impulses.resize(rings.size())
	for mat: ShaderMaterial in [water, pool_mat]:
		mat.set_shader_parameter("ring_count", count)
		if _ripples:
			mat.set_shader_parameter("rings", active)
			mat.set_shader_parameter("impulses", impulses)
