extends SceneTree
## godot --headless --path game --script ../tests/test_large_bush.gd
const Flora := preload("res://forest/flora.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _initialize() -> void:
	var plants := Flora.new()
	var coffee := Vector3(-5.09, 1., 0.)
	plants.plant(Flora.COFFEE, coffee, 1., 0.)
	plants.plant(Flora.COFFEE, Vector3.ZERO, .7, 0.)
	plants.plant(Flora.PADDLE, Vector3.RIGHT * 4., 1., 0.)
	plants.plant(Flora.PURPLE, Vector3.RIGHT * 8., 1.3, 0.)
	# Even overlapping, oversized grass and open stems are separate habitats.
	var clump := Vector3(0., 0., 5.)
	for kind in Flora.HEIGHT.size():
		if kind not in [Flora.COFFEE, Flora.PADDLE, Flora.PURPLE]:
			plants.plant(kind, clump, 2., 0.)
	plants.finish()
	check(plants.in_large_bush(coffee + Vector3.RIGHT * .38), "Inside across a bin boundary")
	check(not plants.in_large_bush(coffee + Vector3.RIGHT), "Brushing only the fringe")
	check(not plants.in_large_bush(coffee + Vector3.UP * 2.), "Above the plant")
	check(not plants.in_large_bush(coffee - Vector3.UP), "Below the root")
	check(not plants.in_large_bush(Vector3.ZERO), "Small coffee plant")
	check(plants.in_large_bush(Vector3.RIGHT * 4.), "Full-sized paddle leaves")
	check(plants.in_large_bush(Vector3.RIGHT * 8.), "Full-sized purple leaves")
	check(not plants.in_large_bush(clump), "Grass and non-bush growth")
	var patch := Flora.new()
	patch.plant(Flora.COFFEE, Vector3(24.14, 0., -24.1), 1.2, 0.)
	patch.finish(plants)
	plants.patches[Vector2i(1, -2)] = patch
	var edge := Vector3(23.88, .05, -23.82)
	check(plants.in_large_bush(edge), "Adjacent streamed tile corner")
	plants.patches.clear()
	patch.free()
	check(not plants.in_large_bush(edge), "No stale plants after tile unload")
	plants.free()
	if not failures:
		print("PASS full-sized bushes, growth types, fringe, elevation and streamed patches")
	quit(int(failures > 0))
