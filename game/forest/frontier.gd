extends "res://forest/stand.gd"


## Outer belt of the forest. Each habitat has a separate seed so reworking a
## patch of forest never changes a crossing on the other side of the map.
func frontier_forest():
	rng.seed = SEED + 303
	belt()
	rng.seed = SEED + 404
	mineral_clearing()
	rng.seed = SEED + 505
	outcrop()
	rng.seed = SEED + 606
	tunnel()
	rng.seed = SEED + 707
	gorge()
	rng.seed = SEED + 808
	swamp()


func belt():
	# Continue beyond the old 31-cell grove using slower changes in canopy
	# height. Local clearings, a succession mosaic, and wet banks break ranks.
	for j in range(-45, 46):
		for i in range(-45, 46):
			if maxi(absi(i), absi(j)) <= 31:
				continue
			var x := i * 4.4 + rng.randf_range(-1.86, 1.86)
			var z := j * 4.4 + rng.randf_range(-1.86, 1.86)
			var p := Vector2(x, z)
			var d := path_distance(x, z)
			var bank := absf(river_x(z) - x) - half_width(z)
			if d < 2.08 or bank < 0.7:
				continue
			if ((p - BAI) * Vector2(0.80, 1.16)).length() < 16.8 or p.distance_to(DOME) < 25:
				continue
			if ((p - FEN) * Vector2(0.79, 1.14)).length() < 17.0:
				continue
			if absf(z - RAVINE.y) < 24 and absf(x - RAVINE.x - 3.1 * sin(0.15 * (z - RAVINE.y))) < 10:
				continue
			var open := sin(0.09 * x + z * 0.052) + cos(z * 0.108 - x * 0.044)
			var h := rng.randf_range(0.76, 1.27) - 0.13 * open
			var s := rng.randf_range(0.66, 1.18)
			var id := Timber.DISTANT
			if d < 8.0 or bank < 3.2:
				if d < 3.6:
					id = Timber.SAPLING
				elif open > 1.23:
					id = Timber.MUSANGA
				elif open < -0.87:
					id = Timber.MBAU
				else:
					id = Timber.JULBERNARDIA if rng.randf() < 0.52 else Timber.CYNOMETRA
				if id in [Timber.CYNOMETRA, Timber.MBAU, Timber.JULBERNARDIA]:
					s = minf(s, (d - 1.0) / 4.75)
			elif open > 1.07 and rng.randf() < 0.46:
				continue
			put_tree(id, x, z, s, h, rng.randf() * TAU)

	# Scatter connected stands densely along the route and sparsely in the
	# hinterland. The same small batches and LODs serve the entire forest.
	for i in 10400:
		var p := Vector2(rng.randf_range(-197, 197), rng.randf_range(-197, 197))
		if (
			maxf(absf(p.x), absf(p.y)) < 127
			or p.distance_to(BAI) < 20
			or p.distance_to(DOME) < 25
			or p.distance_to(FEN) < 21
		):
			continue
		var d := path_distance(p.x, p.y)
		var k := int(rng.randi() % 5)
		var form := [Flora.PADDLE, Flora.PURPLE, Flora.FERN, Flora.ROSETTE, Flora.ROSETTE][k] as int
		if d > 7 and i % 4 == 0:
			rock(p.x, p.y, rng.randf_range(0.28, 1.1))
		for j in 5 if d < 9 else 3:
			var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 1.6)
			if height_at(q.x, q.y) < 0.02 or path_distance(q.x, q.y) < 1.46:
				continue
			var species := form if j < 2 else Flora.ROSETTE
			sprout(species, q.x, q.y, rng.randf_range(0.69, 1.43))
	for i in 350:
		var z := rng.randf_range(127, 197) * (-1 if i % 2 else 1)
		var x := river_x(z) + (half_width(z) + rng.randf_range(-0.5, 0.3)) * (-1 if rng.randi() % 2 else 1)
		rock(x, z, rng.randf_range(0.26, 0.91))


func mineral_clearing():
	# A salt-lick clearing with low rush beds, open mud and drowned snags.
	for i in 420:
		var p := BAI + Vector2.from_angle(rng.randf() * TAU) * Vector2(1.22, 0.87) * rng.randf_range(6, 17)
		if path_distance(p.x, p.y) < 1.35 or cos(p.x * 0.62 + p.y * 0.39) > 0.68:
			continue
		var h := height_at(p.x, p.y)
		sprout(Flora.SEDGE if h < 0 else Flora.TUSSOCK, p.x, p.y, rng.randf_range(0.52, 1.2))
	for q in [Vector2(-150, -44), Vector2(-162, -47), Vector2(-164, -44), Vector2(-172, -36)]:
		var asset := Timber.new(rng.randi())
		var lean := asset.radial(rng.randf() * TAU)
		var high := rng.randf_range(2.4, 5.7)
		var bole := Vector3.UP * high * 0.47 + lean * 0.13
		var breakage := bole + Vector3.UP * high * 0.33 + lean * 0.57
		var top := breakage + Vector3.UP * high * 0.2 + lean * 0.13
		var bark := Color("855952")
		asset.limb([-Vector3.UP * 0.41, bole, breakage, top], [0.38, 0.21, 0.13, 0.034], bark, 7)
		for i in rng.randi_range(2, 5):
			var arm := bole.lerp(breakage, i * 0.22)
			var side := lean.rotated(Vector3.UP, i * 2.4)
			var joint := arm + side * rng.randf_range(0.41, 0.73) + Vector3.UP * rng.randf_range(-0.24, 0.66)
			var end := joint + side * 0.27 + Vector3.UP * rng.randf_range(0.56, 1.3)
			asset.limb([arm, joint, end], [0.13, 0.066, 0.015], bark, 5)
			var spur := joint + side.rotated(Vector3.UP, 0.53) * 0.69
			asset.limb([joint, spur, spur + side * 0.34 + Vector3.UP * 0.21], [0.06, 0.03, 0.006], bark, 4)
		var pos := floor_point(q.x, q.y)
		fixed(asset, pos)
		column(pos, 0.28, top.y)


func outcrop():
	# Rounded slabs of exfoliating granite. Their actual shape is solid.
	for i in 31:
		var p := DOME + Vector2.from_angle(i * 2.4) * rng.randf_range(5.4, 24)
		var d := path_distance(p.x, p.y)
		if d < 4.9:
			continue
		var r := minf(d - 1.6, rng.randf_range(1.47, 3.22))
		var tilt := rng.randf_range(-0.33, 0.33)
		var pos := floor_point(p.x, p.y)
		for j in rng.randi_range(1, 3):
			var base := Vector3(0.18 * j, j * 1.04 - 0.6, -0.097 * j)
			var w := r * (1. - 0.14 * j)
			var stone := Timber.new(rng.randi())
			var size := Vector3(w, rng.randf_range(1.23, 1.83), w * 0.72)
			granite(stone, size, tilt)
			var shape := ConvexPolygonShape3D.new()
			shape.points = stone.v
			shape_at(shape, pos + base)
			fixed(stone, pos + base)
	for i in 310:
		var p := DOME + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3, 27)
		if path_distance(p.x, p.y) < 1.3 or sin(p.x * 0.46 + p.y * 0.35) > 0.25:
			continue
		sprout(Flora.TUSSOCK, p.x, p.y, rng.randf_range(0.4, 1.2))
		if i % 3 == 0:
			sprout(Flora.ROSETTE, p.x + 0.36, p.y, rng.randf_range(0.34, 0.81))


# Gently dipping exfoliation sheets, a dark seam between rounded shoulders,
# and small variations in the grain. Each ring follows the same slab tilt.
func granite(rock_mesh: Timber, size: Vector3, tilt: float):
	var phase := rock_mesh.rand(0., TAU)
	var shade := rock_mesh.rand(0.77, 1.13)
	for j in 7:
		var height: float = [-1., -0.36, -0.08, 0.21, 0.45, 0.55, 0.64][j]
		var radius: float = [0., 0.78, 1., 0.97, 0.76, 0.49, 0.][j]
		var tone: float = [0.58, 0.48, 0.65, 0.86, 0.97, 1.08, 1.0][j]
		for i in 13:
			var a := i * TAU / 12.
			var rough := 1.0 + 0.08 * sin(3 * a + phase) + 0.07 * cos(4 * a - phase)
			var dir := rock_mesh.radial(a)
			var point := (dir * radius * rough + Vector3.UP * height) * size
			point.y += tilt * point.x + 0.14 * point.z + 0.12 * radius * sin(2 * a - phase)
			var n := (dir * radius + Vector3.UP * height * 1.5).normalized()
			var pigment := Color(0.41, 0.37, 0.47) * shade * tone * (0.92 + 0.12 * cos(4 * a + phase))
			pigment.a = 0.69
			rock_mesh.add(point, n, a, height, pigment)
			if i and j:
				rock_mesh.bridge(rock_mesh.v.size() - 1, 13)


func tunnel():
	# Dense Marantaceae grow from the margins, leaving room for the camera.
	for i in 610:
		var p := THICKET + Vector2(rng.randf_range(-24, 24), rng.randf_range(-13, 13))
		var d := path_distance(p.x, p.y)
		if d > 8 or d < 1.72:
			continue
		sprout(Flora.PADDLE if i % 4 else Flora.PURPLE, p.x, p.y, rng.randf_range(1.44, 2.01))
		if i % 5 == 0:
			sprout(Flora.GINGER, p.x + 0.32, p.y, rng.randf_range(0.84, 1.16))


func gorge():
	# Tangled lianas descend from suspended boughs spanning the ravine.
	for z in [-59., -46., -35.]:
		var x := RAVINE.x + 3.1 * sin(0.15 * (z - RAVINE.y))
		var anchor := floor_point(x, z)
		var asset := Timber.new(rng.randi())
		var a := Vector3(-11, 8.7, 0)
		var b := Vector3(11, 8.5, 0)
		var mid := Vector3(-1, 6.9, 1.4)
		asset.limb([a, mid, b], [0.54, 0.39, 0.31], Timber.ROOT, 8)
		for j in 7:
			var left := a.lerp(mid, 0.18 + 0.11 * j)
			var right := mid.lerp(b, rng.randf_range(0.12, 0.96))
			asset.hanging(left, right, rng.randf_range(1.2, 4.2))
		for sx in [-1., 1.]:
			put_tree(Timber.DISTANT, x + sx * 11, z, 1.62, 1.07, 0.0)
			# These surface roots follow the slope all the way down to the clay.
			for k in 4:
				var pts := []
				for j in 7:
					var tx: float = x + sx * (11 - j * 1.18)
					var tz: float = z + (k - 1.5) * j * 0.52 + 0.49 * sin(1.4 * j)
					var root := floor_point(tx, tz) - anchor
					root.y += (0.85 if j == 0 else -0.14 if j == 6 else 0.056)
					pts.append(root)
				asset.limb(pts, [0.4, 0.31, 0.26, 0.17, 0.1, 0.06, 0.023], Timber.ROOT, 6)
		fixed(asset, anchor)
	for i in 175:
		var z := RAVINE.y + rng.randf_range(-22, 22)
		var x := RAVINE.x + 3.1 * sin(0.15 * (z - RAVINE.y)) + rng.randf_range(-6, 6)
		if path_distance(x, z) > 1.65:
			sprout(Flora.FERN if i % 3 else Flora.GINGER, x, z, rng.randf_range(0.74, 1.27))


func swamp():
	for i in 245:
		var p := FEN + Vector2.from_angle(2.4 * i) * Vector2(1.30, 0.82) * rng.randf_range(4, 19)
		if path_distance(p.x, p.y) < 2.2:
			continue
		var form := Flora.PALM if i % 3 else Flora.SEDGE
		sprout(form, p.x, p.y, rng.randf_range(0.71, 1.65))
		if i % 9 == 0:
			put_tree(Timber.DISTANT, p.x, p.y, 0.67, 1.3, rng.randf() * TAU)
