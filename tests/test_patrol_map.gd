extends "test_expedition.gd"
## Stage the supplied vehicle positions on the live map independently of
## patrol motion. Use -- --capture for the local and both full chart views.
const Map := preload("res://minimap.gd")
const Chart := preload("res://ui/world_map.gd")


func run() -> void:
	world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	world.player.set_physics_process(false)
	var map: Map = world.minimap
	map.ledger = Trade.new()
	var here: Vector3 = world.player.position
	map._center = Vector2(here.x, here.z)
	var base := map._places(true).size()
	check(map.patrol_cars.is_empty(), "No extraneous markers")
	map.patrol_cars = [{"position": here}, {"position": here + Vector3(0, 0, 189)}]
	var pins := map._places(true)
	check(pins.size() == base + 2 and pins[2].kind == Map.PATROL and pins[3].kind == Map.PATROL,
		"Include both cars")
	check(not pins[2].distant and pins[3].distant, "Outlying marker uses the edge")
	for i in [2, 3]:
		check(pins[i].at.distance_to(Vector2.ONE * Map.HALF) > 17., "Keep heading visible")
		check(Rect2(16., 16., 156., 156.).has_point(pins[i].at), "Keep shield in the map")
		for j in i:
			check(pins[i].at.distance_to(pins[j].at) > 17., "Separate from camp, cart and other patrols")
	map.patrol_cars[0].position = here + Vector3(51., 0., -27.)
	map._pins.queue_redraw()
	await shot("local", "patrol-map")
	var chart := Chart.new()
	root.add_child(chart)
	chart.setup(world)
	chart.open_map()
	var p := chart._project(chart._here())
	chart._occupied = [Rect2(p - Vector2.ONE * 15., Vector2.ONE * 30.)]
	var first := chart._car_slot(p)
	var second := chart._car_slot(p)
	check(first.distance_to(p) >= 31. and second.distance_to(first) >= 31.,
		"Overlapping markers at forest scale separate")
	await shot("overview", "patrol-map")
	chart._activate(Chart.NEARBY)
	await shot("nearby", "patrol-map")
	map.patrol_cars = []
	check(map._places(true).size() == base and map.notes.is_empty(), "Clear transient positions")
	if not failures:
		print("PASS patrol shields, map edges, local, full, nearby and marker removal")
	quit(int(failures > 0))
