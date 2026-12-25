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
		put_tree(kind, p.x, p.y, width, high, rng.randf() * TAU)
	var center := start + Vector2(12., 12.)
	var near_gap := country.clearing(center) < 34. or country.pool_radius(center) < 38.
	for i in 350 if near_gap else 113:
		var p := start + Vector2(rng.randf(), rng.randf()) * TILE
		if maxf(absf(p.x), absf(p.y)) < 197.0:
			continue
		if country.pool_radius(p) < 17. or country.clearing(p) < 17.:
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
	assemble()
	flora.finish(basin.flora)
