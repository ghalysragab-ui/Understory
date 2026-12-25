extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_trophies.gd
## For the cabinet portraits omit --headless and add --resolution 1280x720 -- --capture
const Trophy := preload("res://trophy_display.gd")
const Wild := preload("res://fauna/wildlife.gd")
const V := preload("res://fauna/valuation.gd")
const Y := Trophy.Yields
const Animal := Wild.Animal
const H := Wild.H
const AT := Vector3(21., .4, 13.)
const OUT := "res://../build/lodge/"
var failures := 0


class Clearing:
	extends Node3D
	var flora := preload("res://forest/flora.gd").new()
	var wildlife := Wild.new()
	var clock := preload("res://environment/forest_clock.gd").new()
	var inventory := {"visible": false}
	var weather := {"rain": 0.}

	func _ready():
		add_child(flora)
		flora.finish()
		add_child(wildlife)
		wildlife.forest = self
		wildlife.set_physics_process(false)
		wildlife.add_child(wildlife.voices)
		wildlife.foraging = Wild.Forage.new()
		wildlife.add_child(wildlife.foraging)
		wildlife.foraging.setup(self)
		wildlife.population_seed = 721

	func height_at(_x: float, _z: float) -> float:
		return .4

	func path_distance(_x: float, _z: float) -> float:
		return 2.

	func box_at(_at: Vector3, _size: Vector3, _basis := Basis.IDENTITY):
		pass


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		if failures < 10:
			push_error(label)
		failures += 1


func run():
	var wood := Clearing.new()
	root.add_child(wood)
	await physics_frame
	check_losses(wood)
	if OS.get_cmdline_user_args().has("--capture"):
		await views(wood)
	else:
		check_displays()
	if not failures:
		print("PASS trophy checks")
	quit(1 if failures else 0)


func check_losses(wood: Clearing):
	var wild := wood.wildlife
	var site := Wild.Site.new()
	site.kind = H.CHIMP
	site.anchor = AT
	while not H.occupied(site.kind, site.index, 0, wild.population_seed):
		site.index += 1
	wild._settle(site, 0)
	wild._awake.append(site)
	wild.active.append_array(site.residents)
	check(site.residents.size() >= 3, "Family missing")
	if failures:
		return
	var first := site.residents[0]
	var next := site.residents[1]
	var guest := Animal.new()
	guest.staged = true
	wild.add_child(guest)
	check(guest.setup(wood, H.LEOPARD, AT + Vector3.LEFT * 6., 1113, 0), "Guest setup")
	check(not wild.harvest(guest), "Accepted inactive guest")
	wild.guests.append(guest)
	wild.active.append(guest)
	guest.mind.hunt.quarry = first
	guest.mind.hunt.seen = first.position
	guest.mind.hunt.rushing = true
	check(wild.harvest(first), "Loss rejected")
	check(not first.visible and first.is_queued_for_deletion(), "Still on display")
	check(first.dead and first.life.lost and not wild._homes.has(first), "Still resident")
	check(not wild.harvest(first) and not wild.capture(guest, first), "Duplicate loss")
	check(next.leader == null and site.residents.back().leader == next, "No guide")
	check(guest.mind.hunt.quarry == null and not guest.mind.hunt.rushing, "Stale pursuit")
	check(wild.harvest(guest) and wild.guests.is_empty() and wild.remains.is_empty(), "Guest")
	while site.residents.size() > 1:
		if not wild.harvest(site.residents.back()):
			check(false, "Family loss")
			return
	check(wild.active == [next] and next.party == null, "Survivor lost")
	var snapshot: Dictionary = bytes_to_var(var_to_bytes(wild.save_state()))
	check(Wild.valid_state(snapshot), "Invalid save")
	var copy := Clearing.new()
	root.add_child(copy)
	copy.wildlife.restore_state(snapshot)
	copy.wildlife._resume_nearby()
	var returned := copy.wildlife._awake[0]
	check(returned.residents.size() == 1, "Failed to restore the survivor")
	if returned.residents.size() == 1:
		check(V.describe(returned.residents[0]) == V.describe(next), "Different survivor")
	var later := 1
	while not H.occupied(site.kind, site.index, later, wild.population_seed):
		later += 1
	copy.wildlife._settle(returned, later)
	check(returned.residents.size() == 1 and returned.family[0].lost, "Lost members revived")
	copy.free()
	# A family member that failed its initial placement has no snapshot.
	# Its absence must not suppress the sole survivor on the saved day.
	site.family.append(Wild.Life.new(9233, 1., 0.))
	var partial := Clearing.new()
	root.add_child(partial)
	partial.wildlife.restore_state(wild.save_state())
	partial.wildlife._resume_nearby()
	check(partial.wildlife._awake[0].residents.size() == 1, "Unplaced sibling hid survivor")
	partial.free()
	print("Checked guest, natural family, duplicate, competing predator, Continue and later date")


func record(kind: int, tier: int, young: bool) -> Dictionary:
	var id := 0xffffff00
	while Animal.Appearance.morph(id) != tier:
		id -= 1
	var a := Animal.new()
	a.kind = kind
	a.life = Wild.Life.new(id, .33 if young else 1., 0.)
	a.size = a.life.scale_at(kind)
	var item := V.describe(a)
	item.young = young
	item.quality = kind % 3
	a.free()
	return item


func check_displays():
	var types_seen := {}
	var rewards := 0
	var largest := 0
	var started := Time.get_ticks_msec()
	check(Y.types(-1).is_empty() and Y.types(H.IDS.size()).is_empty(), "Invalid species")
	check(Y.types(H.LEOPARD).has(Y.TOOTH) and Y.TOOLS[Y.TOOTH] == 3, "Pliers")
	check(Y.types(H.HORNBILL).has(Y.FEATHER) and not Y.types(H.HORNBILL).has(Y.FUR), "Bird")
	check(Y.types(H.EPULU).has(Y.FIN) and Y.types(H.PORCUPINE).has(Y.QUILL), "Special items")
	for k in H.IDS.size():
		for young in [false, true]:
			var tier := k % 4
			var item := record(k, tier, young)
			var mount := Trophy.new()
			mount.setup(item, null)
			check(mount.get_child_count() == 3, "Unexpected live nodes")
			for child in mount.get_children():
				check(not child.is_processing() and not child.is_physics_processing(), "Ticking")
				if child is MeshInstance3D:
					var bounds: AABB = child.transform * child.mesh.get_aabb()
					check(bounds.is_finite() and bounds.has_volume(), "Empty " + item.name)
					check(AABB(Vector3(-.45, 0, -.35), Vector3(.9, 1., .7)).encloses(bounds),
						"Outside shelf " + item.name)
			var figure: MeshInstance3D = mount.get_node("Specimen")
			var coat: ShaderMaterial = figure.material_override
			var id := String(item.id).get_slice("/", 1).to_int()
			check(coat.get_shader_parameter("morph") == Animal.Appearance.TINT[tier], "Wrong tint")
			check(coat.get_shader_parameter("colouring") == Animal.traits_for(id), "Wrong traits")
			check(coat.get_shader_parameter("markings").z == float(young), "Wrong age")
			check(figure.mesh.get_surface_count() == 1, "Unbatched specimen")
			var channels: int = figure.mesh.surface_get_format(0)
			check(channels & Mesh.ARRAY_FORMAT_TEX_UV2 != 0, "Lost markings " + item.name)
			largest = maxi(largest, figure.mesh.surface_get_array_len(0))
			mount.free()
		var types := Y.types(k)
		var unique := {}
		var share := 0.
		check(types.size() >= 2 and types.size() <= 4, "Item count " + H.IDS[k])
		for part in types:
			check(not unique.has(part), "Repeated collectible")
			unique[part] = true
			check(Y.TOOLS[part] in [0, 1, 2, 3], "Invalid tool")
			share += Y.SHARE[part]
			rewards += 1
			if types_seen.has(part):
				continue
			types_seen[part] = k
			var item := record(k, k % 4, false)
			item.part = part
			var token := Trophy.new()
			token.setup(item, null)
			check(not token.has_node("Specimen"), "Whole animal on keepsake")
			check(token.get_node("Keepsake").text == Y.NAMES[part], "Engraving")
			check(token.get_node("Inscription").text == H.NAMES[k], "Plaque")
			token.free()
		check(share > 1.1, "Missing full set premium " + H.IDS[k])
	check(types_seen.size() == Y.NAMES.size(), "Unreachable item")
	print("Checked ", H.IDS.size() * 2, " mounts and ", types_seen.size(), " badges, ",
		rewards, " species/item pairs in ", Time.get_ticks_msec() - started,
		" ms. Largest specimen ", largest, " vertices")


func views(wood: Clearing):
	if DisplayServer.get_name() == "headless":
		check(false, "Use a display for cabinet shots")
		return
	var lodge := Trophy.Lodge.new()
	root.add_child(lodge)
	lodge.setup(wood)
	var kinds := [H.LEOPARD, H.TURACO, H.HOG, H.HORNBILL, H.OKAPI, H.CHIMP]
	for i in kinds.size():
		var item := record(kinds[i], i % 4, false)
		if i == 1:
			item.part = Y.PLUME
		var display := Trophy.new()
		lodge.trophy_slots()[i].add_child(display)
		display.setup(item, wood)
	var lens := Camera3D.new()
	lodge.add_child(lens)
	lens.fov = 45.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 2:
		var x := -1.5 if i == 0 else 1.5
		lens.position = Vector3(x, 1.65, .34)
		lens.look_at(lodge.to_global(Vector3(x, 1.45, -2.05)))
		RenderingServer.global_shader_parameter_set("walker", lens.global_position)
		if i == 1:
			RenderingServer.global_shader_parameter_set("sky_tint", Vector3(.19, .24, .41))
		for frame in 2:
			await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		check(shot.save_png(OUT + "trophies-%d.png" % i) == OK, "Image save")
