extends SceneTree
## Called by tools/check_web.py inside its temporary export project.
## Use the ordinary rig builder so attachments, pigments and joint order
## always match. Only the shared geometry goes into the Web package.
const Figure := preload("res://fauna/figure.gd")
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Giant := preload("res://fauna/river_giants.gd")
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
	if not bake_group("wildlife", H.IDS.size(), _animal) or not bake_group("river", 2, _river):
		quit(1)
		return
	quit()


func _animal(kind: int, young: bool, alternate: bool) -> Node3D:
	return Animal.model(kind, Vector3(.72, -.43, .91) if alternate else Vector3.ZERO, young)


func _river(kind: int, young: bool, alternate: bool) -> Node3D:
	var actor := Giant.new()
	actor.setup(kind == 0, young, 821 if alternate else 39)
	return actor


func bake_group(label: String, size: int, build: Callable) -> bool:
	generated_us = 0
	loaded_us = 0
	joints = 0
	for kind in size:
		for young in [false, true]:
			if not bake(build, kind, young):
				push_error("Rig bake failed for %s %d, young %s" % [label, kind, young])
				return false
	print(
		"Verified %d Web %s figures, %d joints. First builds %.1f ms generated, %.1f ms from disk."
		% [size * 2, label, joints, generated_us / 1000., loaded_us / 1000.]
	)
	return true


# A mesh can survive the binary round trip even if a cache hit skips a joint.
# Check the same hierarchy, mesh assignments and poses before and after loading.
func rig_state(actor: Node3D, meshes: Array) -> Array:
	var nodes := actor.find_children("*", "MeshInstance3D", true, false)
	var state := [actor.transform, actor.get_child_count()]
	for joint in nodes:
		state.append(
			[meshes.find(joint.mesh), joint.get_child_count(), joint.transform, joint.visible]
		)
	if actor is Giant:
		actor.pose(1., .25, .1, .3)
	else:
		actor.animate(1., .25, .1, .3, .1)
	for joint in nodes:
		state.append([joint.transform, joint.visible])
	return state


func bake(build: Callable, kind: int, young: bool) -> bool:
	var start := Time.get_ticks_usec()
	var actor: Node3D = build.call(kind, young, false)
	generated_us += Time.get_ticks_usec() - start
	var key: String = actor._key
	var path := Figure.baked_path(key)
	var meshes: Array = Figure._library[key]
	var expected := rig_state(actor, meshes)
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
	actor = build.call(kind, young, true)
	loaded_us += Time.get_ticks_usec() - start
	actor.free()
	var stored: Array = Figure._library[key]
	# Match traits so only the geometry source differs between poses.
	actor = build.call(kind, young, false)
	var cached := rig_state(actor, stored)
	actor.free()
	if expected != cached:
		push_error("Cached rig changed joint placement or mesh order " + key)
		return false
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
	if not verify_group("wildlife", H.IDS.size(), _animal) or not verify_group("river", 2, _river):
		quit(1)
		return
	quit()


func verify_group(label: String, size: int, build: Callable) -> bool:
	var count := 0
	loaded_us = 0
	for kind in size:
		for young in [false, true]:
			var start := Time.get_ticks_usec()
			var actor: Node3D = build.call(kind, young, true)
			loaded_us += Time.get_ticks_usec() - start
			var twin: Node3D = build.call(kind, young, false)
			var path := Figure.baked_path(actor._key)
			for mesh in Figure._library[actor._key]:
				if not mesh is ArrayMesh or not mesh.resource_path.begins_with(path + "::"):
					push_error("Missing packaged geometry " + path)
					return false
				count += 1
			var body: MeshInstance3D = actor.get_child(0)
			var other: MeshInstance3D = twin.get_child(0)
			if body.mesh != other.mesh or body.material_override == other.material_override:
				push_error("Expected shared geometry and individual coats " + path)
				return false
			if actor is Giant:
				actor.pose(1., .25, .1, .3)
			else:
				actor.animate(1., .25, .1, .3, .1)
			actor.free()
			twin.free()
	print(
		"Verified %d packaged %s joints. First builds %.1f ms from PCK."
		% [count, label, loaded_us / 1000.]
	)
	return true
