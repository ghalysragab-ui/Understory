extends SceneTree
## Run in the clean, disposable Web staging directory, before the ground
## and map bakes. Each output is derived from the same seed as the source.
const Forest := preload("res://forest/expansion.gd")
const Hands := preload("res://grip_art.gd")
const Litter := preload("res://forest/litter.gd")


class Layout extends Forest:
	var records := PackedFloat64Array()

	func _place_tree(id: int, pos: Vector3, yaw: float, s: float, sy: float):
		records.append_array([id, pos.x, pos.y, pos.z, yaw, s, sy])

	func _place_rock(pos: Vector3, angle: float, r: float, h: float):
		records.append_array([6, pos.x, pos.y, pos.z, angle, r, h])


class Leaves extends Litter:
	var data := {}

	func _finish():
		var tiles := []
		var lookup := {}
		for brush in _tiles.values():
			lookup[_meshes[brush]] = tiles.size()
			tiles.append(_arrays(brush))
		var owners := PackedInt32Array()
		for mesh in _owners:
			owners.append(lookup[mesh])
		data = {
			"tiles": tiles, "centers": _centers, "offsets": _offsets, "owners": owners,
			"deck": _deck_start, "motion_state": _rng.state
		}


func write(path: String, values: Dictionary) -> bool:
	var res := Resource.new()
	for key in values:
		res.set_meta(key, values[key])
	if ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS) != OK:
		return false
	var disk := load(path)
	if not disk:
		return false
	for key in values:
		if disk.get_meta(key) != values[key]:
			push_error("Landing bake changed " + key)
			return false
	print("Verified ", path, " bytes ", FileAccess.get_file_as_bytes(path).size())
	return true


# The first-person hand is shown with the first residents. Verify all its
# surfaces in the exported pack, including normals, colour and UV data.
func hand_meshes(writing: bool) -> bool:
	for path in [Hands.UPRIGHT, Hands.CUPPED, Hands.RAISED]:
		var source := Hands.new().build_mesh(path == Hands.CUPPED, 192. if path == Hands.RAISED else 0.)
		if writing:
			if FileAccess.file_exists(path) or ResourceSaver.save(source, path, ResourceSaver.FLAG_COMPRESS) != OK:
				push_error("Could not bake " + path)
				return false
		if not ResourceLoader.exists(path):
			push_error("Missing " + path)
			return false
		var mesh := load(path) as ArrayMesh
		if not mesh or mesh.get_surface_count() != 1 or mesh.surface_get_arrays(0) != source.surface_get_arrays(0):
			push_error("Hand bake changed " + path)
			return false
	print("Verified three first-person hand poses")
	return true


func _initialize() -> void:
	if OS.get_cmdline_user_args() == PackedStringArray(["--verify"]):
		for path in [Forest.TRAILS, Forest.OUTER, Litter.LEAVES]:
			if not ResourceLoader.exists(path):
				push_error("Missing landing data " + path)
				quit(1)
				return
		if not hand_meshes(false):
			quit(1)
			return
		print("Verified packed landing resources")
		quit()
		return
	if OS.get_cmdline_user_args() != PackedStringArray(["--write"]) or not [Forest.TRAILS, Forest.OUTER, Litter.LEAVES].all(
			func(path): return not FileAccess.file_exists(path)):
		push_error("Use --write in an empty Web staging project.")
		quit(1)
		return
	if not hand_meshes(true):
		quit(1)
		return
	var layout := Layout.new()
	layout.make_basin()
	var ok := write(Forest.TRAILS, {"paths": layout.path_grid, "core": layout.core_grid, "prior": layout.prior_grid})
	layout.populate_core()
	layout.records.clear()
	layout._seed_outer()
	ok = ok and write(Forest.OUTER, {"stands": layout.records, "plants": layout.flora._cells})
	var leaves := Leaves.new()
	leaves.setup(layout)
	ok = ok and write(Litter.LEAVES, leaves.data)
	leaves.free()
	layout.free()
	quit(0 if ok else 1)
