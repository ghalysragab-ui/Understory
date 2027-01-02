extends SceneTree
## Compare streamed physics to the actual visible mesh over both halves of
## every quad. An unrotated height map appears right at the grid vertices
## but would give a different walking surface everywhere between them.
const Stand := preload("res://forest/stand.gd")
const CELLS := [
	Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-4, 1), Vector2i(3, 0),
	Vector2i(0, 14), Vector2i(-4, -69), Vector2i(-85, 105), Vector2i(249, 249),
	Vector2i(-100, -15), Vector2i(59, -108)
]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var world := Stand.new()
	root.add_child(world)
	world.add_child(world.flora)
	world.make_basin()
	for key: Vector2i in CELLS:
		var tile := world.terrain_tile(key)
		var reference := MeshInstance3D.new()
		reference.mesh = tile.mesh
		root.add_child(reference)
		reference.create_trimesh_collision()
		reference.get_child(0).collision_layer = 2
	await physics_frame
	await physics_frame
	var physics := root.world_3d.direct_space_state
	var worst := 0.
	var count := 0
	for key: Vector2i in CELLS:
		var start := Vector3(key.x, 0., key.y) * Stand.TILE
		for j in Stand.DIVISIONS:
			for i in Stand.DIVISIONS:
				for delta: Vector3 in [Vector3(.35, 0., .15), Vector3(.15, 0., .35)]:
					var point := start + Vector3(i, 0., j) * .5 + delta
					var ray := PhysicsRayQueryParameters3D.create(
						point + Vector3.UP * 60., point + Vector3.DOWN * 20., 1
					)
					var a := physics.intersect_ray(ray)
					ray.collision_mask = 2
					var b := physics.intersect_ray(ray)
					if not a or not b or a.normal.dot(b.normal) < .9999 or absf(a.position.y - b.position.y) > .001:
						push_error("Terrain mismatch at %s, height map %s, mesh %s" % [point, a, b])
						quit(1)
						return
					worst = maxf(worst, absf(a.position.y - b.position.y))
					count += 1
	print("PASS Ground collision matches %d mesh triangles, maximum error %.6f m" % [count, worst])
	quit()
