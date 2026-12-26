extends "res://forest/stand.gd"
## One 24 m stand lives exactly as long as the terrain under it. Vegetation,
## collision and real perches share the same seed and the same prototype meshes.
var basin


func height_at(x: float, z: float) -> float:
	return basin.height_at(x, z)


func path_distance(x: float, z: float, original := false) -> float:
	return basin.path_distance(x, z, original)


func grow(world, cell: Vector2i):
	basin = world
	country = world.country
	wood = world.wood
	prototypes = world.prototypes
	trunks = world.trunks
	rock_faces = world.rock_faces
	add_child(flora)
	var start := Vector2(cell) * TILE
	var center := start + Vector2.ONE * (TILE * .5)
	var site := country.district(center)
	var remote := maxf(absf(center.x), absf(center.y)) > 1000.
	rng.seed = SEED + 23917 * cell.x + 71047 * cell.y
	for i in 36:
		var p := (
			start
			+ Vector2(i % 6, floori(i / 6.)) * 4.
			+ Vector2(rng.randf_range(0.3, 3.7), rng.randf_range(0.3, 3.7))
		)
		if maxf(absf(p.x), absf(p.y)) < 200.:
			continue
		var d := path_distance(p.x, p.y)
		var bank := absf(p.x - river_x(p.y)) - half_width(p.y)
		if d < 2.2 or bank < 0.88 or country.pool_radius(p) < 15.8 or country.clearing(p) < 13.8:
			continue
		if site >= 0 and _reserved(site, p):
			continue
		var area := country.biome(p, bank)
		var k := rng.randf()
		var kind := Timber.DISTANT
		var width := rng.randf_range(0.65, 1.24)
		var high := rng.randf_range(0.76, 1.29)
		match area:
			Country.GALLERY:
				kind = Canopy.FORK if k < 0.39 else (Canopy.OIL if k < 0.67 else Timber.JULBERNARDIA)
			Country.PALM:
				if k < 0.26:
					continue
				kind = Canopy.OIL if k < 0.73 else Timber.SAPLING
			Country.COPPER:
				kind = Canopy.FLUSH if k < 0.59 else Timber.JULBERNARDIA
			Country.MBAU:
				kind = Timber.MBAU if k < 0.45 else Timber.DISTANT
				high *= 1.28
			Country.FIG:
				kind = Canopy.FIG if k < 0.20 else (Canopy.FORK if k < 0.56 else Timber.CYNOMETRA)
			Country.GRASS:
				if k < 0.82:
					continue
				kind = Canopy.FORK if k < 0.96 else Timber.MUSANGA
			Country.RIDGE:
				if k < 0.43:
					continue
				kind = Canopy.FLUSH if k < 0.80 else Timber.SAPLING
				high *= 0.78
		if d < 5.2:
			kind = Canopy.FORK if area != Country.PALM else Canopy.OIL
		if remote:
			if height_at(p.x, p.y) < .05:
				continue
			if d < 7.:
				width = minf(width, (d - 1.15) / 3.12)
				if width < .57:
					continue
		put_tree(kind, p.x, p.y, width, high, rng.randf() * TAU)
	var near_gap := country.clearing(center) < 34. or country.pool_radius(center) < 38.
	for i in 350 if near_gap else 113:
		var p := start + Vector2(rng.randf(), rng.randf()) * TILE
		if maxf(absf(p.x), absf(p.y)) < 197.0:
			continue
		if country.pool_radius(p) < 17. or country.clearing(p) < 17.:
			if site == Country.GLADE and height_at(p.x, p.y) < .17:
				if rng.randf() < .16:
					_tuft(p, Flora.SEDGE, .47)
			else:
				opening(p)
			continue
		if i >= 113:
			continue
		var d := path_distance(p.x, p.y)
		var bank := absf(p.x - river_x(p.y)) - half_width(p.y)
		if bank < -0.14 or d < 1.31:
			continue
		var area := country.biome(p, bank)
		var k := rng.randf()
		var kind := Flora.FERN
		var size := rng.randf_range(0.68, 1.34)
		match area:
			Country.GALLERY:
				kind = Flora.SEDGE if bank < 1. else (Flora.ENSETE if k < 0.13 else Flora.PALM)
			Country.MBAU:
				if k < 0.50:
					continue
				kind = Flora.SEEDLING if k < 0.72 else Flora.ASPLENIUM
			Country.FIG:
				kind = Flora.COFFEE if k < 0.21 else (Flora.ASPLENIUM if k < 0.62 else Flora.PURPLE)
			Country.PALM:
				kind = Flora.PALM if k < 0.35 else (Flora.GINGER if k < 0.54 else Flora.PADDLE)
			Country.GRASS:
				kind = Flora.PLUME if k < 0.83 else Flora.TUSSOCK
			Country.COPPER:
				kind = Flora.ENSETE if k < 0.15 else (Flora.POLLIA if k < 0.53 else Flora.FERN)
			Country.RIDGE:
				if k < 0.17:
					rock(p.x, p.y, size * 1.34)
					continue
				kind = Flora.TUSSOCK if k < 0.59 else Flora.ROSETTE
		if site >= Country.FIRST_BEND and _reserved(site, p):
			kind = Flora.SEDGE
			size *= .52
		if d < 2.5 and kind in [Flora.PALM, Flora.ENSETE, Flora.COFFEE]:
			kind = Flora.GINGER
		for j in 4 if kind in [Flora.PLUME, Flora.TUSSOCK] else 2:
			var q := p + Vector2.from_angle(j * 2.4) * j * 0.35
			if j > 0 and path_distance(q.x, q.y) < 1.13:
				continue
			var at := floor_point(q.x, q.y)
			if at.y < -0.01:
				continue
			var habit := kind if not j or kind in [Flora.PLUME, Flora.TUSSOCK] else Flora.ROSETTE
			flora.plant(habit, at - Vector3.UP * 0.036, size, rng.randf() * TAU)
	if site >= 0:
		_landscape(site, start, cell)
	if absf(center.y) > CORE_RIVER and absf(center.x - river_x(center.y)) < half_width(center.y) + 35.:
		_river_fringes(start)
	assemble()
	flora.finish(basin.flora)


# Clumps in sheltered shallows. Leave open sand between them so a player
# can follow a bank or mistake a quiet patch of water for a safe approach.
func _river_fringes(start: Vector2):
	var palm := false
	for i in 54:
		var seed_at := start + Vector2(rng.randf(), rng.randf()) * TILE
		var offset := seed_at.x - river_x(seed_at.y)
		var width := half_width(seed_at.y)
		if absf(offset) > width + 1. or absf(offset) < .32 * width:
			continue
		if ford_distance(seed_at.y) < 6. or path_distance(seed_at.x, seed_at.y) < 2.:
			continue
		var lee := sin(seed_at.y * .19 + .12 * seed_at.x) + .61 * cos(seed_at.x * .35)
		if lee < -.19:
			continue
		var elevation := height_at(seed_at.x, seed_at.y)
		if elevation < -.57 or elevation > .3:
			continue
		# A single pioneer on a raised bar leaves the channel itself clear.
		if not palm and elevation > .13 and absf(offset) < .79 * width:
			put_tree(Canopy.OIL, seed_at.x, seed_at.y, .82, .79, rng.randf() * TAU)
			palm = true
		for j in 5:
			var p := seed_at + Vector2.from_angle(j * 2.4 + lee) * sqrt(float(j)) * .61
			var at := floor_point(p.x, p.y)
			var size := rng.randf_range(.66, 1.23)
			var yaw := rng.randf() * TAU
			if at.y < -.12 and at.y > -.58:
				if lee > .25:
					flora.plant(Flora.LILY, Vector3(p.x, .022, p.y), size, yaw)
			elif at.y >= -.12 and at.y < .29:
				var kind := Flora.SEDGE if at.y < .09 or j % 2 else Flora.PLUME
				flora.plant(kind, at - Vector3.UP * .032, size, yaw)


func _reserved(site: int, p: Vector2) -> bool:
	var d: Vector2 = p - country.centres[site]
	if site >= Country.FIRST_BEND:
		# Open a short, fan-shaped view down to the pod from its trail.
		return d.x > -2.8 and d.x < 14. and absf(d.y) < 3. + d.x * 1.14
	match site:
		Country.CROWN, Country.STEPS:
			return d.length() < 29.
		Country.GORGE, Country.GATE, Country.CATHEDRAL, Country.ORCHID:
			return absf(d.x) < 12. and absf(d.y) < 27.
		Country.FALL:
			return d.length() < 23.
	return false


func _tuft(p: Vector2, kind: int, s: float):
	if path_distance(p.x, p.y) > 1.23:
		flora.plant(kind, floor_point(p.x, p.y) - Vector3.UP * .035, s, rng.randf() * TAU)


func _landscape(site: int, start: Vector2, cell: Vector2i):
	var center: Vector2 = country.centres[site]
	for i in 70:
		var q := start + Vector2(rng.randf(), rng.randf()) * TILE
		if q.distance_squared_to(center) > 55. * 55.:
			continue
		var size := rng.randf_range(.59, 1.18)
		match site:
			Country.CROWN, Country.STEPS:
				_tuft(q, Flora.TUSSOCK if i % 5 else Flora.ASPLENIUM, size)
			Country.GORGE:
				_tuft(q, Flora.FERN if i % 4 else Flora.GINGER, size)
			Country.ORCHID:
				if absf(q.x - center.x) < 7. and sin(q.y * .74 + q.x * .28) > .08:
					_tuft(q, Flora.ORCHID, size * 1.16)
				else:
					_tuft(q, Flora.ASPLENIUM, size)
			Country.GATE:
				_tuft(q, Flora.PURPLE if i % 4 else Flora.ENSETE, size)
			Country.FALL:
				_tuft(q, Flora.GINGER if i % 3 else Flora.PADDLE, size)
			Country.GLADE:
				if height_at(q.x, q.y) > .05:
					_tuft(q, Flora.TUSSOCK, size * .71)
			Country.CATHEDRAL:
				if i % 3 == 0:
					_tuft(q, Flora.SEEDLING, size)
			Country.REACH, Country.ISLES:
				if country.pool_radius(q) < 11. and height_at(q.x, q.y) < -.035:
					if i % 2 == 0:
						flora.plant(Flora.LILY, Vector3(q.x, .028, q.y), size * 1.21, rng.randf() * TAU)
				elif height_at(q.x, q.y) > .03:
					_tuft(q, Flora.PALM if i % 6 == 0 else Flora.POLLIA, size)
			Country.NORTH, Country.SOUTH:
				var edge := absf(q.x - river_x(q.y)) - half_width(q.y)
				if edge > -.39 and edge < 3.:
					_tuft(q, Flora.SEDGE if i % 2 else Flora.GINGER, size)
	# A single tile owns each composition and its collision. The adjacent
	# stands share the same clearances independent of streaming order.
	if Vector2i((center / TILE).floor()) != cell:
		return
	rng.seed = SEED + site * 12381
	match site:
		Country.CROWN, Country.STEPS:
			for i in 21:
				var q := center + Vector2.from_angle(i * 2.4) * rng.randf_range(7., 24.)
				if (
					path_distance(q.x, q.y) < 5.
					or (site == Country.CROWN and q.y < center.y - 2. and absf(q.x - center.x) < 10.)
				):
					continue
				_tor(q, rng.randf_range(1.23, 2.68), 2 + (i % 3 if site == Country.CROWN else 0))
			if site == Country.CROWN:
				_tor(center + Vector2(-5, -5), 2.18, 5)
				_tor(center + Vector2(6, -8), 2.3, 3)
		Country.GORGE, Country.ORCHID:
			for i in 15:
				var side := 1. if i % 2 else -1.
				var q := center + Vector2(side * rng.randf_range(3.85, 6.), -21. + i * 2.93)
				if path_distance(q.x, q.y) > 3.8:
					_tor(q, 1.43, 3 if site == Country.GORGE else 1, site == Country.GORGE)
			if site == Country.GORGE:
				_bridge(center + Vector2(0, -8.), 7., 6.5)
		Country.GATE, Country.CATHEDRAL:
			var rows := 5 if site == Country.CATHEDRAL else 2
			for i in rows:
				var q := center + Vector2(0, 6. - i * 7.5)
				for side in [-1., 1.]:
					var p := q + Vector2(side * (5.6 if site == Country.CATHEDRAL else 4.4), side * 1.2)
					put_tree(
						Timber.MBAU if rows == 5 else Canopy.FIG, p.x, p.y, 1.3, 1.41, rng.randf() * TAU
					)
			if site == Country.GATE:
				_bridge(center + Vector2(0, -3.5), 4.7, 4.6)
				_bridge(center + Vector2(0, -13.), 5.4, 6.3)
		Country.FALL:
			var asset := Feature.new(SEED + site)
			asset.windthrow()
			var base := floor_point(center.x + 3.9, center.y - 5.6)
			fixed(asset, base)
			box_at(base + Vector3(0, 1.1, 0), Vector3(1.82, 3.3, 4.24))
			box_at(base + Vector3(5.2, .75, .18), Vector3(9.7, 1.52, 1.4))
			for i in 7:
				var q := center + Vector2(-rng.randf_range(4., 14.), -16. + i * 4.)
				put_tree(Timber.MUSANGA, q.x, q.y, .74, 1.06, rng.randf() * TAU)
		Country.REACH, Country.ISLES:
			if site == Country.ISLES:
				for d in [Vector2(-10, 4), Vector2(13, -3), Vector2(-24, -9)]:
					var p: Vector2 = Country.ISLANDS + d
					var base := floor_point(p.x, p.y)
					instance(Canopy.OIL, base, rng.randf() * TAU, Vector3(1., 1.22, 1.))
					column(base, .49, 5.8)
					for i in 6:
						_tuft(p + Vector2.from_angle(i * 2.4) * 2.1, Flora.PALM, 1.22)
			else:
				_snags(center, [Vector2(-8, -7), Vector2(-10, -9), Vector2(8, -14)])
		Country.GLADE:
			_snags(center, [Vector2(-8, -7), Vector2(-9, -8), Vector2(11, -12), Vector2(8, 2)])
		Country.NORTH, Country.SOUTH:
			for i in 18:
				var z := center.y + (-1 if i % 2 else 1) * rng.randf_range(2.7, 9.)
				var x := river_x(z) + rng.randf_range(-4., 4.)
				rock(x, z, rng.randf_range(.39, 1.3))


func _tor(p: Vector2, r: float, count: int, red := false):
	var foot := floor_point(p.x, p.y)
	var crag := Timber.new(rng.randi())
	for j in count:
		var block := Timber.new(rng.randi())
		var width := r * (1. - .083 * j)
		var size := Vector3(width, r * .68, width * rng.randf_range(.69, 1.))
		var offset := Vector3(j * .13, r * (j * .76 + .01), j * .083)
		var tint := Color(.46, .196, .142, .5) if red else Color(.235, .211, .315, .5)
		block.dome(offset, size, tint.darkened(.075 * (j % 2)), 9, .13)
		var shape := ConvexPolygonShape3D.new()
		shape.points = block.v
		shape_at(shape, foot)
		var index := crag.v.size()
		crag.v.append_array(block.v)
		crag.n.append_array(block.n)
		crag.color.append_array(block.color)
		crag.uv.append_array(block.uv)
		for k in block.idx:
			crag.idx.append(index + k)
	fixed(crag, foot)


# Two intertwined living stems and draping lianas span the trail.
func _bridge(p: Vector2, width: float, rise: float):
	var anchor := floor_point(p.x, p.y)
	var tree := Timber.new(rng.randi())
	for s in [-1., 1.]:
		var q := floor_point(p.x + width * s, p.y) - anchor
		var bend := Vector3(width * s * .81, rise * .8, .14 * s)
		var apex := Vector3(.26 * s, rise + .18 * s, 0)
		var tip := apex + Vector3(-width * s * .48, 1.64, 1.91 * s)
		tree.limb(
			[q - Vector3.UP * .94, q + Vector3.UP * 1.48, bend, apex, tip],
			[.91, .67, .58, .45, .13],
			Timber.BARK,
			10
		)
		column(q + anchor, .69, 3.2)
		tree.canopy(tip, 2.28, .86, false)
		for j in 4:
			var top := bend.lerp(apex, j * .19)
			tree.hanging(top, top + Vector3(-s * 1.41, 0, -.42), rng.randf_range(.68, 2.13))
	fixed(tree, anchor)


func _snags(p: Vector2, points: Array):
	for d: Vector2 in points:
		var q := p + d
		var tree := Timber.new(rng.randi())
		var foot := floor_point(q.x, q.y)
		var top := Vector3(.32, rng.randf_range(3., 5.), .15)
		tree.limb([-Vector3.UP * 1.1, top * .45, top], [.47, .31, .14], Color("66434b"), 9)
		for i in 5:
			var spur := top * (.47 + i * .112)
			var elbow := spur + tree.radial(2.4 * i) * .86 + Vector3.UP * .41
			tree.limb([spur, elbow, elbow + Vector3.UP * .48], [.15, .09, .018], Timber.ROOT, 5)
		column(foot, .34, top.y)
		fixed(tree, foot)
