extends "res://forest/frontier.gd"
## The surrounding Ituri forest shares the original route's landscape and materials.
## Seed it separately so changes in one habitat don't replant the starting view.


const OUTER := "res://forest/landing_stands.res"


func _seed_outer() -> void:
	rng.seed = SEED + 101
	outer_canopy()
	shores()
	rng.seed = SEED + 202
	outer_clumps()
	wetland()
	flowers()
	ford_reeds()
	prior_grid.clear()
	rng.seed = SEED + 303
	belt()


# Replay accepted placements in generation order. Tree trunks, perches,
# rock shapes, interactive plant bins and render batches use the same code
# as a fresh seed, with full precision for the angles and dimensions.
func _restore_outer(baked: Resource) -> void:
	prior_grid.clear()
	var records: PackedFloat64Array = baked.get_meta("stands")
	for i in range(0, records.size(), 7):
		var kind := int(records[i])
		var pos := Vector3(records[i + 1], records[i + 2], records[i + 3])
		if kind == 6:
			_place_rock(pos, records[i + 4], records[i + 5], records[i + 6])
		else:
			_place_tree(kind, pos, records[i + 4], records[i + 5], records[i + 6])
	flora._cells = baked.get_meta("plants")


func populate():
	var planted := ResourceLoader.exists(OUTER)
	populate_core(not planted)
	if planted:
		# finish() consumes the plant arrays. Keep each world's copy private.
		_restore_outer(ResourceLoader.load(OUTER, "", ResourceLoader.CACHE_MODE_IGNORE))
	else:
		_seed_outer()
	frontier_forest()
	nearby_clearings()
	assemble()
	flora.finish()
	core_grid.clear()


func pioneer_gap(x: float, z: float) -> bool:
	return Vector2(x + 61, z + 67).length() < 13 or Vector2(x - 63, z - 70).length() < 15


func outer_canopy():
	# Continue the established 4.4 m jittered lattice across the old boundary.
	for j in range(-31, 32):
		for i in range(-31, 32):
			if maxi(absi(i), absi(j)) <= 15:
				continue
			var x := i * 4.4 + rng.randf_range(-1.7, 1.7)
			var z := j * 4.4 + rng.randf_range(-1.7, 1.7)
			var d := prior_distance(x, z)
			var bank := absf(x - river_x(z)) - half_width(z)
			if bank < 0.82 or d < 2.08 or in_falls(x, z):
				continue
			if marsh_distance(x, z) < 11 or canopy_window(x, z):
				continue
			var id := Timber.DISTANT
			var width := rng.randf_range(0.59, 1.24)
			var height := rng.randf_range(0.77, 1.33)
			if pioneer_gap(x, z):
				if rng.randf() < 0.66:
					continue
				id = Timber.MUSANGA
			elif d < 8.0 or bank < 3.5 or rng.randf() < 0.10:
				id = Timber.JULBERNARDIA if rng.randf() < 0.54 else Timber.CYNOMETRA
				if d < 3.1 or rng.randf() < 0.19:
					id = Timber.SAPLING
				else:
					width = minf(width, (d - 0.88) / 4.4)
			put_tree(id, x, z, width, height, rng.randf() * TAU)
	# Buttresses on two distinct islands rise straight out of the water.
	put_tree(Timber.CYNOMETRA, -86, 22, 1.19, 1.08, 0.45)
	put_tree(Timber.JULBERNARDIA, -76, 25, 0.84, 0.86, 1.25)
	put_tree(Timber.MUSANGA, -92.6, 18.4, 0.94, 0.89, -0.9)
	# A few umbrella crowns just below the ridge, framing the distant canopy.
	put_tree(Timber.MUSANGA, 72.0, -2.7, 1.16, 0.73, 0.63)
	put_tree(Timber.MUSANGA, 69.1, 11.7, 0.93, 1.02, -0.44)
	put_tree(Timber.JULBERNARDIA, 57.0, 7.6, 1.1, 1.53, -1.1)


func shores():
	for i in 475:
		var z := rng.randf_range(55, 124) * (-1 if i % 2 else 1)
		var x := (
			river_x(z) + (half_width(z) + rng.randf_range(-0.41, 1.08)) * (-1 if rng.randf() < 0.5 else 1)
		)
		if not in_falls(x, z):
			rock(x, z, rng.randf_range(0.09, 0.72))
	for i in 580:
		var x := rng.randf_range(-124, 124)
		var z := rng.randf_range(-124, 124)
		if maxf(absf(x), absf(z)) <= 55 or in_falls(x, z) or height_at(x, z) < 0.35:
			continue
		rock(x, z, rng.randf_range(0.26, 1.56))


func outer_clumps():
	# Broad Marantaceae on wet banks. Patchy ferns, seedlings and low
	# rosettes on the drier ridges leave room to see over the valley.
	for i in 8500:
		var x := rng.randf_range(-128, 128)
		var z := rng.randf_range(-128, 128)
		var bank := absf(x - river_x(z)) - half_width(z)
		if maxf(absf(x), absf(z)) < 55 or bank < -0.25 or marsh_distance(x, z) < 12:
			continue
		var damp := bank < 3.0 or height_at(x, z) < 0.78
		var habit := Flora.ROSETTE
		var k := rng.randf()
		if canopy_window(x, z):
			habit = Flora.SEEDLING if k < 0.54 else Flora.FERN
		elif k < 0.14:
			habit = Flora.PURPLE
		elif k < (0.48 if damp else 0.34):
			habit = Flora.FERN
		elif k < (0.79 if damp or pioneer_gap(x, z) else 0.51):
			habit = Flora.PADDLE
		var count := rng.randi_range(3, 7) if prior_distance(x, z) < 8 else rng.randi_range(2, 4)
		for j in count:
			var px := x + rng.randf_range(-1.65, 1.65)
			var pz := z + rng.randf_range(-1.65, 1.65)
			var d := prior_distance(px, pz)
			if d < 1.18 or height_at(px, pz) < 0.03 or in_falls(px, pz):
				continue
			var form := habit if j < 2 else Flora.ROSETTE
			if d < 1.6:
				form = Flora.SEEDLING
			sprout(form, px, pz, rng.randf_range(0.67, 1.39) * (1.34 if form == Flora.ROSETTE else 1.0))


func wetland():
	# Raphia laurentii at the edge of the flooded forest. Cyperus papyrus
	# forms patches in the open shallows, leaving windows onto the islands.
	for i in 58:
		var angle := i * TAU / 58 + rng.randf_range(-0.15, 0.15)
		var radial := Vector2(cos(angle) * 1.28, sin(angle))
		var p := MARSH + radial * rng.randf_range(10.0, 14.5)
		if prior_distance(p.x, p.y) > 2.45:
			sprout(Flora.PALM, p.x, p.y, rng.randf_range(0.83, 1.68))
		if sin(angle * 5.0) < -0.23:
			continue
		for j in 5:
			var q := MARSH + radial * rng.randf_range(7.3, 10.1) + Vector2.from_angle(j * 2.4) * 0.66
			if prior_distance(q.x, q.y) > 1.16:
				sprout(Flora.SEDGE, q.x, q.y, rng.randf_range(0.76, 1.46))
	# Ferns take hold just above the waterline between buttresses.
	for q in [Vector2(-86, 22), Vector2(-76, 25)]:
		for j in 9:
			var p: Vector2 = q + Vector2.from_angle(j * 2.4) * rng.randf_range(0.73, 1.76)
			sprout(Flora.FERN if j % 2 else Flora.ROSETTE, p.x, p.y, rng.randf_range(0.53, 1.05))
	for side in [-1, 1]:
		for i in 13:
			var x := fall_bank + rng.randf_range(1.8, 7.8)
			var z: float = Cascade.FALL_Z + side * rng.randf_range(4.69, 6.9)
			sprout(Flora.FERN if i % 3 else Flora.PADDLE, x, z, rng.randf_range(0.72, 1.26))


func flowers():
	# White and rose Costus afer along light breaks, especially at the fork.
	for p in [
		Vector2(-5.4, 12.9),
		Vector2(-23.5, 14.8),
		Vector2(-29.4, 17.9),
		Vector2(-12.1, -34.6),
		Vector2(19.8, -12.2),
		Vector2(-62.5, 19.8),
		Vector2(-75, 34),
		Vector2(-98, 20),
		Vector2(-61, -64),
		Vector2(1.1, -87),
		Vector2(2.7, -91.2),
		Vector2(31, -90),
		Vector2(42, -78),
		Vector2(67, -61),
		Vector2(76, 52),
		Vector2(66, 69),
		Vector2(55, 86),
		Vector2(23, 86),
		Vector2(62, 70),
		Vector2(-64, -65),
		Vector2(-17.0, -32.9),
		Vector2(-30, -17),
		Vector2(-6, 84),
		Vector2(-18, 67),
		Vector2(-9, 46),
		Vector2(-3.6, 41)
	]:
		for j in 8:
			var q: Vector2 = p + Vector2.from_angle(j * 2.4) * rng.randf_range(0.25, 1.45)
			if prior_distance(q.x, q.y) > 1.15 and height_at(q.x, q.y) > 0.035:
				sprout(Flora.GINGER, q.x, q.y, rng.randf_range(0.74, 1.31))


func ford_reeds():
	# Sunlit slack water beside the crossings, away from the fast central channel.
	for mark in [
		Vector2(-1, -26.8),
		Vector2(1, -17.2),
		Vector2(1, 42.2),
		Vector2(-1, 63.5),
		Vector2(1, 92.8),
		Vector2(-1, -106.4)
	]:
		for i in 28:
			var z: float = mark.y + rng.randf_range(-1.9, 1.9)
			var palm := i < 4
			var depth := rng.randf_range(0.7, 2.5) if palm else rng.randf_range(-0.63, 0.21)
			var x: float = river_x(z) + mark.x * (half_width(z) + depth)
			if prior_distance(x, z) > (2.7 if palm else 1.38):
				sprout(Flora.PALM if palm else Flora.SEDGE, x, z, rng.randf_range(0.61, 1.21))


var outlying := {}
const WildPatch = preload("res://forest/wild_patch.gd")


func _add_stand(key: Vector2i, parent: Node3D):
	if prototypes.is_empty():
		return
	var patch := WildPatch.new()
	parent.add_child(patch)
	patch.grow(self, key)
	flora.patches[key] = patch.flora
	boughs.merge_patch(patch.boughs)
	outlying[key] = patch


func _remove_stand(key: Vector2i):
	if outlying.has(key):
		boughs.remove_patch(outlying[key].boughs)
		flora.patches.erase(key)
		outlying.erase(key)


func nearby_clearings():
	rng.seed = SEED + 909
	for center: Vector2 in [Country.POOLS[0], Country.GAPS[0]]:
		for i in 1250:
			opening(center + Vector2(rng.randf_range(-21, 21), rng.randf_range(-17, 17)))
		for i in 31:
			var direction := Vector2.from_angle(i * 2.4)
			var q := center + direction * Vector2(1.22, 1.) * rng.randf_range(15.8, 20.1)
			if path_distance(q.x, q.y) > 2.48:
				sprout(Flora.ENSETE if i % 3 == 0 else Flora.COFFEE, q.x, q.y, rng.randf_range(0.97, 1.37))
	# A few close colonies and fruiting branches give the trail a different
	# understory even before reaching the first major fork.
	for p in [
		Vector2(-6.4, 18.), Vector2(-11.5, 5.), Vector2(-20., -18.), Vector2(18., 29.), Vector2(3.5, 12.)
	]:
		for i in 20:
			var q: Vector2 = p + Vector2.from_angle(i * 2.4) * rng.randf_range(0.5, 3.6)
			if height_at(q.x, q.y) > 0.1 and path_distance(q.x, q.y) > 1.86:
				sprout(
					[Flora.POLLIA, Flora.COFFEE, Flora.ASPLENIUM, Flora.GINGER][i % 4],
					q.x,
					q.y,
					rng.randf_range(0.9, 1.27)
				)
