extends "test_trophies.gd"
## godot --headless --path game --script ../tests/test_specimens.gd
## For native cabinet and trade views use --resolution 1280x720 -- --capture
const Study := preload("res://fauna/specimen_art.gd")
const DeskView := preload("res://trade_panel.gd")
const Trade := preload("res://trade.gd")
const OUTPUT := "res://../build/field/"


func run():
	if OS.get_cmdline_user_args().has("--capture"):
		await cabinet()
	else:
		check_catalogue()
	if not failures:
		print("PASS specimen catalogue")
	quit(1 if failures else 0)


func check_catalogue():
	var labels := {}
	var notes := {}
	var saved := PackedStringArray()
	# New pieces follow the original IDs in these sets.
	const ADDED := {
		H.ELEPHANT: Y.TUSK,
		H.GORILLA: Y.BONE,
		H.CHIMP: Y.PELT,
		H.MONGOOSE: Y.CLAW,
		H.PANGOLIN: Y.BONE,
		H.TREE_PANGOLIN: Y.PATTERN,
		H.CROWNED: Y.PLUME,
		H.FISH_EAGLE: Y.BONE,
		H.GOLIATH: Y.PLUME,
		H.SADDLE: Y.PATTERN,
		H.MONITOR: Y.SKIN,
		H.PYTHON: Y.SKIN,
		H.MAMBA: Y.PATTERN,
		H.TORTOISE: Y.BONE,
		H.COBRA: Y.PATTERN,
		H.SOFTSHELL: Y.SKIN,
	}
	for kind in H.IDS.size():
		var parts := Y.types(kind)
		var mark := Y.signature(kind)
		if kind in ADDED:
			check(parts.back() == ADDED[kind], "New part appended for " + H.IDS[kind])
		check(mark in parts, "Missing signature for " + H.IDS[kind])
		check(not notes.has(Y.note(kind)), "Duplicate field note")
		notes[Y.note(kind)] = true
		var total := 0.
		for part in parts:
			if ADDED.get(kind, -1) != part:
				saved.append("%d/%d" % [kind, part])
			var title := Y.label(kind, part)
			check(not labels.has(title), "Duplicate " + title)
			labels[title] = true
			total += Y.share(kind, part)
			check(Y.share(kind, part) <= Y.share(kind, mark), "Signature value " + title)
			var study := Study.new(kind, part)
			check(study.cuts.size() > 4 and study.cuts.size() < 800, "Cut count " + title)
			for cut in study.cuts:
				for point in cut:
					check(point.is_finite() and absf(point.x) < 1.3 and absf(point.y) < 1.16, "Frame " + title)
			var item := record(kind, kind % 4, false)
			item.part = part
			var display := Trophy.new()
			display.setup(item, null)
			check(display.get_node("Mark").text == title, "Engraving " + title)
			display.free()
		check(total >= 1.1 and total <= 1.6, "Set value " + H.IDS[kind])
	# Ordered species / part pairs in saves made before the catalogue.
	check(saved.slice(378) == PackedStringArray(["122/0", "122/2", "122/15"]), "Gorilla part IDs")
	check(",".join(saved.slice(0, 378)).sha256_text() == "abe47738a902717b690f482da83f8e829365fb90c6f5fc5b66aa1809c7e3d4ff", "Legacy part IDs changed")
	print("Checked ", notes.size(), " field marks and ", labels.size(), " individual pieces")


func save_view(title: String):
	for i in 2:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + title + ".png") == OK, "Image save")


func cabinet():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var wood := Clearing.new()
	root.add_child(wood)
	var lodge := Trophy.Lodge.new()
	root.add_child(lodge)
	lodge.setup(wood)
	var kinds := [H.LEOPARD, H.BONGO, H.PEAFOWL, H.BLACK_CASQUE, H.PANGOLIN, H.OKAPI]
	var collectibles := []
	for i in kinds.size():
		var item := record(kinds[i], i % 4, false)
		item.part = Y.signature(item.kind)
		var display := Trophy.new()
		lodge.trophy_slots()[i].add_child(display)
		display.setup(item, wood)
		collectibles.append(item)
	var lens := Camera3D.new()
	lodge.add_child(lens)
	lens.fov = 45.
	for i in 2:
		var x := -1.5 if i == 0 else 1.5
		lens.position = Vector3(x, 1.65, .34)
		lens.look_at(lodge.to_global(Vector3(x, 1.45, -2.05)))
		RenderingServer.global_shader_parameter_set("walker", lens.global_position)
		await save_view("specimens-%d" % i)
	var desk := DeskView.new()
	root.add_child(desk)
	desk.set_process(false)
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.session = {"_modal": false, "world": {"inventory": {"visible": false}}}
	desk.trading = true
	desk.book = Trade.new()
	desk.book.credits = 900
	var slots: Array[StringName] = []
	slots.resize(12)
	desk.book.start(slots)
	for tool in [7, 8, 9]:
		desk.book.buy(tool)
	desk.book.trophies.assign(collectibles)
	var item := record(H.BONGO, 1, false)
	item.taken = []
	desk.book.records.append(item)
	desk.tab = DeskView.PRIVATE if Trade.restricted(item) else DeskView.MARKET
	desk.detail = 0
	desk._fit()
	await save_view("specimen-market")
	desk.detail = -1
	desk.tab = DeskView.TROPHIES
	desk.decorating = true
	desk.queue_redraw()
	await save_view("specimen-shelf")
