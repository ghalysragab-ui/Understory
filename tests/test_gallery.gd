extends "test_lodge.gd"
## Real mounts, furnishings and award rail through each cabinet renovation.
const Atlas := preload("res://atlas.gd")
const Rail := preload("res://forest/trail_display.gd")
const TYPES := [
	H.ELEPHANT, H.HORNBILL, H.LEOPARD, H.OKAPI, H.CHIMP, H.FRUIT_BAT,
	H.HOG, H.FISH_EAGLE, H.BONGO, H.PYTHON, H.BUFFALO, H.PANGOLIN,
	H.GORILLA, H.TURACO, H.CIVET, H.TORTOISE, H.IBIS, H.PORCUPINE
]


func run() -> void:
	world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	world.add_child(lodge)
	lodge.setup(world)
	var rail := Rail.new()
	lodge.add_child(rail)
	var atlas := Atlas.new()
	atlas.cleared = 165
	rail.refresh(atlas)
	lodge.furnish([1, 3, 2, 4])
	player = world.player
	player.set_physics_process(false)
	player.body.hide()
	world.minimap.hide()
	world.clock.cycling = false
	world.clock.hour = 18.25
	var render := "--capture" in OS.get_cmdline_user_args()
	if render:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var exhibits: Array[Node3D] = []
	var previous_top := 0.
	for tier in range(1, 4):
		lodge.set_tier(tier)
		var slots := lodge.trophy_slots()
		check(slots.size() == tier * 6, "Cabinet capacity")
		check(rail.position.y >= previous_top, "Lift the medal rail")
		previous_top = rail.position.y
		var places := {}
		for i in slots.size():
			var mount := slots[i]
			check(not places.has(mount.position), "Unique physical slot")
			places[mount.position] = true
			check((-mount.global_basis.z).normalized().dot(Vector3.LEFT) > .99, "Faces the door")
			check(mount.position.y > .76, "Walk prints remain visible")
			if i >= 6:
				var above := slots[i - 6].position
				check(above.x == mount.position.x and above.y > mount.position.y, "Match top-down upgrade diagram")
			if i % 6:
				check(mount.position.x > slots[i - 1].position.x, "Read shelves left to right")
			if i >= exhibits.size():
				var kind: int = TYPES[i]
				var item := Trophy.new()
				mount.add_child(item)
				item.setup({"kind":kind, "id":H.IDS[kind] + "/" + str(i + 1),
					"name":H.NAMES[kind], "young":false, "quality":i % 3}, world)
				exhibits.append(item)
			check(mount.get_child_count() == 1 and mount.get_child(0) == exhibits[i], "Original display remains mounted")
			var fig: MeshInstance3D = exhibits[i].get_node("Specimen")
			var outline: AABB = (mount.transform * fig.transform) * fig.mesh.get_aabb()
			var ceiling: float = [.0, 2.08, 2.67, 2.89][tier]
			for other in slots:
				if other.position.y > mount.position.y:
					ceiling = minf(ceiling, other.position.y - .077)
			check(outline.end.y < ceiling, "Display fits below its shelf")
		var before := lodge._cabin.mesh
		lodge.set_tier(tier)
		check(lodge._cabin.mesh == before, "Stable mesh on repeat refresh")
		if render:
			await view("cases-" + str(tier), 5.1, 34.5, -90., 0.)
			if tier == 3:
				await view("cases-side", 6.6, 33.1, -113., 1.)
				await view("cases-entry", -.50, 31.8, -117., 3.)
	lodge.set_tier(4)
	check(lodge.trophy_slots().size() == 18, "Reject invalid tier")
	lodge.set_tier(1)
	check(lodge.trophy_slots().size() == 6 and rail.position.y == 0., "Earlier walk restored")
	check(is_instance_valid(exhibits[0]) and not is_instance_valid(exhibits[17]), "Extra displays removed")
	if not failures:
		print("PASS 6, 12 and 18 separate trophy mounts, clearance, medal rail, upgrades and reset")
	quit(int(failures > 0))
