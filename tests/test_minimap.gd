extends SceneTree
## Use -- --capture on desktop for local and inventory views at the landing.
const Map := preload("res://minimap.gd")
const Trade := preload("res://trade.gd")
var failed := false
var book := Trade.new()
var map: Map
var player: Node3D


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	if capture:
		var forest = load("res://walk.tscn").instantiate()
		root.add_child(forest)
		player = forest.player
		player.set_physics_process(false)
		map = forest.minimap
	else:
		player = Node3D.new()
		map = Map.new()
		map._player = player
		# The renderer-free fixture uses only the projection and layout code.
		for node in [map._paper, map._freight, map._rim, map._cloud, map._marker, map._caption, map._nearby, map._pins]:
			map.add_child(node)
	map.ledger = book
	check_paper()
	player.position = Map.CAMP
	map._center = Vector2(player.position.x, player.position.z)
	for local in [true, false]:
		var starter := map._places(local)
		check(starter.size() == 2 and starter[1].kind == Map.CART, "Starter wheelbarrow next to camp")
	book.slots = [Trade.ITEMS[6]]
	book.tracks = [
		mark("waiting", Map.CAMP, false), mark("loaded", Map.CAMP, true, true),
		mark("drag", Map.CAMP), mark("ready", Map.CAMP), mark("pair", Map.CAMP),
		mark("distant", Vector3(-2100., 0., 600.))
	]
	book.dragging = "drag"
	var places := map._places(true)
	check(places.size() == 3, "Camp, parked cart and one group of loose records")
	if places.size() == 3:
		check(places[2].kind == Map.FIELD and places[2].multiple, "Nearby records cluster")
		check(places[0].at.distance_to(places[1].at) > 17., "Separate cart and camp")
	check(map._places(false).size() == 4, "Atlas includes distant records")
	book.pushing = true
	check(map._places(true).size() == 2, "No duplicate marker while pushing")
	book.pushing = false
	if capture:
		book.tracks.append(mark("near", Map.CAMP + Vector3(66., 0., 55.)))
		await shot("local")
		book.cart_at = Vector3(1600., 0., -2030.)
		player.get_parent().inventory.open()
		await shot("atlas")
		player.get_parent().inventory.close(false)
		book.cart_at = Trade.CART_HOME
	for i in 48:
		var bearing := Vector2.from_angle(TAU * i / 48.)
		player.position = Map.CAMP + Vector3(bearing.x, 0., bearing.y) * 1000.
		map._center = Vector2(player.position.x, player.position.z)
		var pins := map._places(true)
		check(pins[0].distant and pins[1].distant, "Return indicators")
		check(pins[0].at.distance_to(pins[1].at) > 17., "Shared bearing stays readable")
		for pin in pins:
			check(Rect2(16, 16, 156, 156).has_point(pin.at), "Keep pins within frame")
			check(pin.at.distance_to(Vector2.ONE * Map.HALF) > 18., "Keep heading visible")
			check(not (pin.at.x < 39. and pin.at.y < 42.), "Compass clearance")
			check(not (pin.at.x < 60. and pin.at.y > 144.), "Ruler clearance")
	if not capture:
		player.free()
		map.free()
	if not failed:
		print("PASS Camp, cart, loose records, atlas, clustering and 48 off-map bearings")
	quit(1 if failed else 0)


func check_paper() -> void:
	var saved := map._tile
	for place: Vector2 in Map.Country.LANDMARKS.values():
		map._tile = place
		# At maximum scroll a circle just beyond the window can still
		# overlap its last pixel. Keep those fringe markers on the paper.
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			var edge: Vector2 = direction * (Map.SCROLL + Map.LOCAL * .5 + 7. * Map.LOCAL / Map.SIDE)
			check(map._on_paper(place + edge), "Marker retained at maximum scroll")
			check(not map._on_paper(place + direction * 400.), "Distant marker omitted locally")
	map._tile = Map.Country.ISLANDS
	check(map._on_paper(map._tile + Vector2(-24., -9.)), "Local island marker")
	map._tile = saved


func mark(id: String, at: Vector3, ready := true, loaded := false) -> Dictionary:
	return {"item": {"id": id}, "at": at, "ready": ready, "loaded": loaded}


func shot(label: String) -> void:
	map._pins.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/haul")
	DirAccess.make_dir_recursive_absolute(dir)
	var file := dir.path_join("map-" + label + ".png")
	check(root.get_texture().get_image().save_png(file) == OK, "Capture")
