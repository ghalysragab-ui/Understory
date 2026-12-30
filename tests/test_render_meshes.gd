extends SceneTree
## Verify the indexed meshes without needing a GPU. Run with the same engine
## on the previous project to compare the expanded triangle fingerprints.
var failed := false


class Platform extends Node3D:
	func box_at(_where, _size, _axes := Basis.IDENTITY):
		pass


func inspect(label: String, mesh: ArrayMesh):
	var data := mesh.surface_get_arrays(0)
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] != null else []
	var n: int = data[Mesh.ARRAY_VERTEX].size()
	if order.is_empty():
		order = PackedInt32Array(range(n))
	if n >= order.size() or order.size() % 3 != 0:
		if not "--reference" in OS.get_cmdline_user_args():
			failed = true
			push_error("Expected shared vertices in " + label)
	# Hash in triangle order so packing the same vertices differently is harmless.
	var fingerprint := 0
	for i in order:
		if i < 0 or i >= n:
			failed = true
			push_error("Invalid vertex in " + label)
			return
		for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if data[slot] != null:
				fingerprint = hash([fingerprint, data[slot][i]])
	print(label, " vertices ", n, " / corners ", order.size(), " / fingerprint ", fingerprint)


func _initialize():
	var platform := Platform.new()
	for fixture in [preload("res://forest/landing.gd").new(), preload("res://forest/trading_desk.gd").new()]:
		fixture.setup(platform)
		var model: MeshInstance3D = fixture.find_children("*", "MeshInstance3D", false, false)[0]
		inspect(fixture.get_script().resource_path, model.mesh)
		fixture.free()
	var field := preload("res://environment/precipitation.gd").new()
	inspect("Rain", field._build_drop())
	field.free()
	platform.free()
	if not failed:
		print("PASS landing, desk and precipitation geometry")
	quit(1 if failed else 0)
