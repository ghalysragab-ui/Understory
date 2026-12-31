extends SceneTree
## godot --headless --path game --script ../tests/test_journal.gd
## Omit --headless and add --resolution 1280x720 -- --capture for rendered pages.
const Journal := preload("res://ui/journal.gd")
const Trade := Journal.Trade
const Notes := Journal.Notes
const H := Notes.H
const River := Journal.River
const OUT := "res://../build/haul/"
var book := Trade.new()
var panel := Journal.new()
var failures := 0
var closed := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize() -> void:
	run.call_deferred()


func discover(kind: int) -> void:
	var id := 1381 + kind
	var tier := Trade.Value.Appearance.morph(id)
	var mass: float = H.MASS_MG[kind] * .001
	book.discover({"id": H.IDS[kind] + "/" + str(id), "kind": kind, "name": H.NAMES[kind],
		"grams": mass, "variant": Trade.Value.VARIANT[tier], "rarity": Trade.Value.RARITY[tier],
		"young": false, "price": Trade.Value.price(kind, mass, tier)})


func run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		var world = load("res://walk.tscn").instantiate()
		root.add_child(world)
		world.player.set_physics_process(false)
		world.minimap.hide()
	root.add_child(panel)
	panel.dismissed.connect(func(): closed += 1)
	await process_frame
	panel.open(book)
	check(panel._matches.size() == H.IDS.size() + River.IDS.size() and not panel._portrait, "Complete locked catalogue")
	tap(KEY_RIGHT)
	check(panel._first() == Journal.ROWS, "Page forward")
	tap(KEY_LEFT)
	click(panel._tab(Journal.PREVIEW))
	check(panel._matches.size() == H.SITE_CHECK.size(), "Six preview entries")
	if capture:
		await shot("locked")
	tap(KEY_O)
	check(closed == 1 and not panel.visible, "Close with O")
	for k in [H.BONGO, H.HORNBILL, H.LEOPARD, H.OKAPI, H.CHIMP, H.EPULU, H.ELEPHANT, H.HOG]:
		discover(k)
	check(book.xp == 0, "Observation alone gives no experience")
	book.sightings[H.BONGO].count = 2
	panel.open(book)
	check(panel._matches[panel._index] == H.HOG, "Open on latest sighting")
	click(panel._tab(Journal.HUNTED))
	check(panel._matches == [H.BONGO], "Hunt count determines status")
	click(panel._tab(Journal.LOCKED))
	check(panel._matches.size() == H.IDS.size() + River.IDS.size() - 8, "Filter by locked species")
	for k in [H.BONGO, H.HORNBILL, H.LEOPARD, H.CHIMP, H.EPULU, H.ELEPHANT]:
		click(panel._tab(Journal.HUNTED if k == H.BONGO else Journal.SEEN))
		click(panel._row(panel._matches.find(k)))
		check(panel._matches[panel._index] == k and panel._portrait != null, "Portrait selected")
		if capture:
			await shot(H.IDS[k])
	tap(KEY_SLASH)
	for ch in "okapi":
		tap(ch.unicode_at(0) - 32, ch.unicode_at(0))
	tap(KEY_ENTER)
	check(panel._matches == [H.OKAPI], "Search while O is text")
	var angle := panel._portrait._angle
	click(Journal.ART)
	var drag := InputEventMouseMotion.new()
	drag.position = panel._origin + (Journal.ART.get_center() + Vector2(45, 0)) * panel._zoom
	drag.relative = Vector2(45, 0) * panel._zoom
	root.push_input(drag, true)
	click(Journal.ART, false)
	check(panel._portrait._angle != angle and not panel._rotate, "Turn model and release")
	if capture:
		await shot("search")
	# A delayed success can finish while the journal is open. The same
	# entry now belongs in both Seen and Hunted. Preserve the query.
	book.award(book.sightings[H.OKAPI].duplicate(true), "encounter")
	panel.refresh()
	check(panel._matches == [H.OKAPI] and panel._portrait != null, "Resolved hunt still seen")
	click(panel._tab(Journal.HUNTED))
	check(panel._matches == [H.OKAPI] and panel._portrait != null, "Hunted filter includes resolved animal")
	tap(KEY_ESCAPE)
	check(closed == 2 and not panel._portrait and panel.get_child_count() == 0, "Viewport released")
	if not capture:
		for k in H.IDS.size():
			if k not in book.journal:
				discover(k)
		panel.open(book)
		for k in H.IDS.size():
			panel._select(panel._matches.find(k))
			check(panel._portrait.span > 0. and panel._portrait.span < 1., "Width " + H.NAMES[k])
			check(panel._portrait.ground > .5 and panel._portrait.ground < 1., "Height " + H.NAMES[k])
			check(not Notes.diet(k).is_empty(), "Diet " + H.NAMES[k])
			check(ThemeDB.fallback_font.get_string_size(Notes.note(k), 0, -1, 15).x < 533., "Note " + H.NAMES[k])
		# Use both ledgers at once and verify there is only one global
		# entry per species, including preview species and older sightings.
		for k in H.IDS.size():
			book.award(book.sightings[k].duplicate(true), "encounter")
		for k in River.IDS.size():
			book.river_seen[River.IDS[k]] = {"day": 1, "young": false, "z": 58.}
			var animal = River.Schools.Family.founder(k, 551 + k, false)
			book.award(Trade.Value.river_record(animal, 0), "encounter")
		for filter_id in [Journal.ALL, Journal.SEEN, Journal.HUNTED]:
			panel._set_filter(filter_id)
			var indices := panel._matches.duplicate()
			indices.sort()
			check(indices == range(H.IDS.size() + River.IDS.size()), "Whole roster filter %d" % filter_id)
		panel._set_filter(Journal.LOCKED)
		check(panel._matches.is_empty() and not panel._portrait, "All species known")
		click(panel.CLOSE)
		check(closed == 3 and not panel._portrait, "Close button")
	if not failures:
		print("PASS journal paging, filters, search, portraits and viewport cleanup")
	quit(1 if failures else 0)


func tap(key: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	event.unicode = unicode
	root.push_input(event, true)


func click(box: Rect2, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = panel._origin + box.get_center() * panel._zoom
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)


func shot(label: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	check(result.save_png(OUT + "journal-" + label + ".png") == OK, "Save " + label)
	print("Rendered ", label)
