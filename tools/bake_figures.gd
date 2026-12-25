extends SceneTree
## Called by tools/check_web.py inside its temporary export project.
## Use the ordinary rig builder so attachments, pigments and joint order
## always match. Only the shared geometry goes into the Web package.
const Figure := preload("res://fauna/figure.gd")
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
var generated_us := 0
var loaded_us := 0
var joints := 0


func _initialize():
	if OS.get_cmdline_user_args() == PackedStringArray(["--verify"]):
		verify_pack()
		return
	var destination := ProjectSettings.globalize_path(Figure.BAKED)
	# Require an explicit, empty staging directory. Never overwrite an old cache.
	var args := OS.get_cmdline_user_args()
	if (
		args.size() != 1
		or args[0].simplify_path() != destination.simplify_path()
		or DirAccess.dir_exists_absolute(destination)
	):
		push_error("Specify the new staging folder " + destination)
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(destination) != OK:
		push_error("Cannot create " + destination)
		quit(1)
		return
	for kind in H.IDS.size():
		for young in [false, true]:
			if not bake(kind, young):
				push_error("Rig bake failed for %s, young %s" % [H.IDS[kind], young])
				quit(1)
				return
	print(
		(
			"Verified %d Web figures, %d joints. First builds %.1f ms generated, %.1f ms from disk."
			% [H.IDS.size() * 2, joints, generated_us / 1000., loaded_us / 1000.]
		)
	)
	quit()


func bake(kind: int, young: bool) -> bool:
	var start := Time.get_ticks_usec()
	var actor := Animal.model(kind, Vector3.ZERO, young)
	generated_us += Time.get_ticks_usec() - start
	var key: String = actor._key
	var path := Figure.baked_path(key)
	var meshes: Array = Figure._library[key]
	actor.free()
	var resource := Resource.new()
	resource.set_meta("joints", meshes)
	var flags := ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_OMIT_EDITOR_PROPERTIES
	if ResourceSaver.save(resource, path, flags) != OK:
		return false
	# Exercise the real first-encounter load, and require a binary round-trip
	# of every attribute, including coating coordinates, colours and normals.
	Figure._library.erase(key)
	start = Time.get_ticks_usec()
	actor = Animal.model(kind, Vector3(.72, -.43, .91), young)
	loaded_us += Time.get_ticks_usec() - start
	actor.free()
	var stored: Array = Figure._library[key]
	if stored.size() != meshes.size():
		return false
	for i in meshes.size():
		if not stored[i] is ArrayMesh or not meshes[i] is ArrayMesh:
			return false
		if not stored[i].resource_path.begins_with(path + "::"):
			return false
		if stored[i].surface_get_arrays(0) != meshes[i].surface_get_arrays(0):
			return false
	joints += meshes.size()
	Figure._library.erase(key)
	return true


# Run against the released PCK, outside the source and staging projects. Check
# that the loader uses the exported resources and shares them between actors.
func verify_pack():
	var count := 0
	for kind in H.IDS.size():
		for young in [false, true]:
			var start := Time.get_ticks_usec()
			var actor := Animal.model(kind, Vector3(.57, -.17, .3), young)
			loaded_us += Time.get_ticks_usec() - start
			var twin := Animal.model(kind, Vector3.ZERO, young)
			var path := Figure.baked_path(actor._key)
			for mesh in Figure._library[actor._key]:
				if not mesh is ArrayMesh or not mesh.resource_path.begins_with(path + "::"):
					push_error("Missing packaged geometry " + path)
					quit(1)
					return
				count += 1
			var body: MeshInstance3D = actor.get_child(0)
			var other: MeshInstance3D = twin.get_child(0)
			if body.mesh != other.mesh or body.material_override == other.material_override:
				push_error("Expected shared geometry and individual coats " + path)
				quit(1)
				return
			actor.animate(1., .25, .1, .3, .1)
			actor.free()
			twin.free()
	print(
		"Verified %d packaged joints. First builds %.1f ms from PCK." % [count, loaded_us / 1000.]
	)
	quit()
