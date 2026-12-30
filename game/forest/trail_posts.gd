extends Node3D
## Set the posts back from the trail, facing the route. Only change the
## meshes and small collision boxes when a site is stocked or a walk loads.
const Runs := preload("res://deliveries.gd")
const Art := preload("res://forest/post_art.gd")
var posts: Array[StaticBody3D] = []
var _built := -1
# Reuse both surfaces within a walk. Release them with the forest.
var _meshes := {}


func refresh(world, runs: Runs) -> void:
	if _built == runs.built:
		return
	for i in Runs.SITES.size():
		if i >= posts.size():
			var body := StaticBody3D.new()
			var at: Vector2 = Runs.SITES[i]
			var dir: Vector2 = Runs.TRAIL[i] - at
			body.position = world.floor_point(at.x, at.y)
			body.rotation.y = atan2(dir.x, dir.y)
			add_child(body)
			posts.append(body)
			body.add_child(CollisionShape3D.new())
		elif (_built & (1 << i)) == (runs.built & (1 << i)):
			continue
		else:
			# A restored walk can change the same stop twice in a frame.
			var old := posts[i].get_child(1)
			posts[i].remove_child(old)
			old.queue_free()
		var stocked := runs.stocked(i)
		var shape: CollisionShape3D = posts[i].get_child(0)
		var box := BoxShape3D.new()
		box.size = Vector3(1.18, 1.42, .64) if stocked else Vector3(.15, 1.58, .15)
		shape.shape = box
		shape.position = Vector3(0, .7, 0) if stocked else Art.MAST + Vector3.UP * .75
		var model := Art.post(int(stocked), _meshes)
		model.visibility_range_end = 75.
		posts[i].add_child(model)
	_built = runs.built
