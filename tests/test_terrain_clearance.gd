extends SceneTree
## Check the fast path against an unfiltered physics query at the same
## instant. Include tile edges, inclines, tiny feet and loaded/unloaded land.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Stand := preload("res://forest/stand.gd")
const CELLS := [
	Vector2i.ZERO, Vector2i(-1, 0), Vector2i(3, 0), Vector2i(-4, 1),
	Vector2i(-85, 105), Vector2i(249, 249)
]
var forest := Stand.new()
var query := PhysicsShapeQueryParameters3D.new()
var probes := 0
var skipped := 0
var hits := 0


func _initialize():
	run.call_deferred()


func unfiltered(a: Animal, start: Vector3, end: Vector3) -> bool:
	var space := a.get_world_3d().direct_space_state
	query.shape = a.nav._shape
	query.transform = Transform3D(Basis.IDENTITY, start + a.nav._offset)
	query.motion = end - start
	if start != end:
		if space.cast_motion(query)[0] < 1.:
			return true
		if a.nav._shape.radius >= .018:
			return false
	query.motion = Vector3.ZERO
	query.transform = Transform3D(Basis.IDENTITY, end + a.nav._offset)
	return not space.intersect_shape(query, 1).is_empty()


func run():
	root.add_child(forest)
	forest.add_child(forest.flora)
	forest.make_basin()
	for cell in CELLS:
		forest.ground[cell] = forest.terrain_tile(cell)
	forest.box_at(Vector3(6., 2., 6.), Vector3(.04, 10., 3.))
	await physics_frame
	await physics_frame
	query.collision_mask = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 70735
	var a := Animal.new()
	a.forest = forest
	forest.add_child(a)
	for kind in H.IDS.size():
		a.kind = kind
		for scale_factor in [.54, 1., 1.04]:
			a.size = scale_factor
			for cell: Vector2i in CELLS:
				var corner := Vector3(cell.x, 0., cell.y) * Stand.TILE
				for i in 10:
					var start := corner + Vector3(rng.randf(), 0., rng.randf()) * Stand.TILE
					if i == 0:
						start.x = corner.x + .01
					start = forest.surface_point(start)
					var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
					var end := forest.surface_point(start + dir * rng.randf_range(.02, 1.5))
					if i == 1:
						end = start
					elif i == 2:
						end.y -= .05
					elif i == 3:
						start.y += 1.
						end.y += 1.
					var fast := a.nav.blocked(a, end, start)
					if fast != unfiltered(a, start, end):
						push_error("Terrain mismatch for %d at %s to %s" % [kind, start, end])
						quit(1)
						return
					hits += int(fast)
					skipped += int(a.nav._excluded.is_valid())
					probes += 1
	a.kind = H.HOG
	a.size = 1.
	var first := Vector3(5., 3., 6.)
	var last := Vector3(7., 3., 6.)
	if not a.nav.blocked(a, last, first) or not a.nav._excluded or skipped == 0 or hits == 0:
		push_error("Expected a blocked sweep over clear terrain")
		quit(1)
		return
	if a.nav.blocked(a, last) or a.nav._excluded:
		push_error("Stale exclusion on a placement query")
		quit(1)
		return
	print("PASS %d sweeps and placements, %d terrain exclusions, %d contacts" % [probes, skipped, hits])
	quit()
