extends SceneTree
## Write the static survey in the temporary Web project (tools/check_web.py).
## godot --headless --path STAGING --script /path/to/tools/bake_minimap.gd -- --write
## Without --write, compare every sample to the shipped resource.
const Map := preload("res://minimap.gd")
const Basin := preload("res://forest/basin.gd")


func _initialize() -> void:
	var basin := Basin.new()
	var survey := Map.bake_relief(basin)
	basin.free()
	if "--write" in OS.get_cmdline_user_args():
		if FileAccess.file_exists(Map.RELIEF):
			push_error("Expected a clean staging project for " + Map.RELIEF)
			quit(1)
			return
		if ResourceSaver.save(survey, Map.RELIEF, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Failed to write " + Map.RELIEF)
			quit(1)
			return
	var stored: Resource = load(Map.RELIEF)
	if not stored or not equal(stored, survey):
		push_error("Rebuild the minimap with tools/bake_minimap.gd -- --write")
		quit(1)
		return
	print("PASS minimap basin, landing and pond outlines")
	quit()


func equal(a: Resource, b: Resource) -> bool:
	for key in ["basin", "landing"]:
		var image: Image = a.get_meta(key)
		var source: Image = b.get_meta(key)
		if image.get_size() != source.get_size() or image.get_data() != source.get_data():
			return false
	return a.get_meta("origin") == b.get_meta("origin") and a.get_meta("shores") == b.get_meta("shores")
