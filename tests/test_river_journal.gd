extends SceneTree
## Exercise real sightlines, save validation and the river section without
## instantiating a whole forest or touching the player's saves.
const Journal := preload("res://ui/journal.gd")
const Trade := Journal.Trade
const River := Journal.River
const OUT := "res://../build/shots/river-journal/"
var watch := River.new()
var schools := River.Schools.new()
var camera := Camera3D.new()
var book := Trade.new()
var journal := Journal.new()
var failures := 0
var capture := false


class Visitor extends Node3D:
	var hippo := true
	var young := true


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1


func record(group: Array) -> int:
	var result := -1
	for i in 5:
		result = maxi(result, watch.watch(camera, schools, group, book.river_seen, 2, .09))
	return result


func run():
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.add_child(camera)
	root.add_child(journal)
	var gear := []
	gear.resize(12)
	gear.fill(&"")
	gear[0] = &"trail_map"
	book.start(gear)
	var hippo := Visitor.new()
	root.add_child(hippo)
	hippo.position = Vector3(0., -.72, -11.)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	root.add_child(wall)
	wall.position.z = -1.4
	var fish := River.Schools.Fish.new()
	fish.position = Vector3(0., 0., -3.)
	fish.size = .15
	schools.fish.append(fish)
	await physics_frame
	await physics_frame
	check(record([hippo]) < 0 and book.river_seen.is_empty(), "No sight through a wall")
	wall.free()
	await physics_frame
	check(watch.frame(camera, schools, [hippo]) == fish.kind and watch.subject == fish, "Fish in front of hippo")
	hippo.position.z = -2.
	check(watch.frame(camera, schools, [hippo]) == River.HIPPO and watch.subject == hippo, "Fish behind hippo")
	hippo.position.z = -11.
	fish.position.x = 3.
	hippo.position.x = 4.
	check(record([hippo]) < 0, "No records outside the field of view")
	hippo.position.x = 0.
	watch.watch(camera, schools, [hippo], book.river_seen, 2, .1)
	watch.watch(camera, schools, [], book.river_seen, 2, .1)
	check(book.river_seen.is_empty(), "A glance is too brief")
	check(record([hippo]) == River.HIPPO, "Hippo sighting")
	check(record([hippo]) == -1, "Same sighting twice")
	hippo.hippo = false
	hippo.young = false
	hippo.position.y = -.5
	check(record([hippo]) == River.NILE, "Crocodile sighting")
	hippo.free()
	fish.position.x = 0.
	for kind in River.Schools.NAMES.size():
		fish.kind = kind
		check(record([]) == kind, "Fish sighting %d" % kind)
	check(book.xp == 0 and book.journal.is_empty(), "Sightings remain separate")
	var saved := book.snapshot(gear)
	check(book.valid(saved), "River save")
	var copy := Trade.new()
	copy.restore(saved, [])
	check(copy.river_seen == book.river_seen, "All five sightings persisted")
	check(copy.river_seen[River.IDS[River.HIPPO]].young, "Calf persisted")
	check(copy.river_seen[River.IDS[River.NILE]].day == 3, "Day persisted")
	saved.river_seen["unknown"] = {}
	check(not book.valid(saved), "Reject unknown IDs")
	saved.erase("river_seen")
	check(book.valid(saved), "Previous save format")
	copy.restore(saved, [])
	check(copy.river_seen.is_empty(), "No leakage to another walk")
	journal.open(copy)
	var offset := Journal.H.IDS.size()
	check(journal._matches.size() == offset + River.IDS.size(), "Unified catalogue")
	journal._set_filter(Journal.LOCKED)
	for kind in River.IDS.size():
		check(offset + kind in journal._matches, "Unseen river entry %d" % kind)
	tap(KEY_R)
	check(journal._filter == Journal.RIVER and journal._matches.size() == 5, "River shortcut")
	journal._select(River.HIPPO)
	check(not journal._portrait, "Locked page")
	await shot("locked")
	tap(KEY_ESCAPE)
	journal.open(book)
	var click := InputEventMouseButton.new()
	click.position = journal._origin + journal._tab(Journal.RIVER).get_center() * journal._zoom
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	check(journal._filter == Journal.RIVER and journal._index == 2, "River tab and latest sighting")
	for kind in River.IDS.size():
		journal._select(kind)
		check(journal._portrait is Journal.RiverPortrait, "River portrait")
		check(journal._portrait.span > .1 and journal._portrait.span < 1., "Model fits frame")
		await shot(River.IDS[kind])
		journal._portrait.turn(.5)
	tap(KEY_SLASH)
	for ch in "nile":
		tap(ch.unicode_at(0) - 32, ch.unicode_at(0))
	tap(KEY_ENTER)
	check(journal._matches == [River.NILE], "Find species")
	tap(KEY_R)
	check(journal._filter == Journal.ALL and journal._matches[journal._index] == offset + River.NILE,
		"Returning to All keeps the same river species selected")
	check(journal._portrait is Journal.RiverPortrait, "Correct river portrait in All")
	journal._set_filter(Journal.SEEN)
	check(journal._matches.size() == 5, "All five river sightings in Seen")
	journal._set_filter(Journal.HUNTED)
	check(journal._matches.is_empty() and not journal._portrait, "No hunts on observation alone")
	for kind in River.IDS.size():
		var family = River.Schools.Family.founder(kind, 242 + kind, true)
		for i in 2:
			book.award(Trade.Value.river_record(family, i), "encounter")
		check(book.river_seen[River.IDS[kind]].count == 2, "Repeat river record")
	var hunted := book.snapshot(gear)
	check(book.valid(hunted), "Combined journal save")
	copy.restore(hunted, [])
	journal.refresh()
	check(journal._matches.size() == 5, "All five river species in Hunted")
	for kind in River.IDS.size():
		journal._select(journal._matches.find(offset + kind))
		check(journal._portrait is Journal.RiverPortrait, "Hunted river portrait")
	await shot("river-hunted")
	journal._set_filter(Journal.SEEN)
	check(journal._matches.size() == 5, "Hunting never erases the sighting")
	journal._set_filter(Journal.LOCKED)
	check(journal._matches.size() == offset, "Only unseen forest entries remain")
	journal._set_filter(Journal.ALL)
	journal._query = "Crocodylus"
	journal._filter_list()
	check(journal._matches == [offset + River.NILE], "Find scientific name in All")
	journal._query = "Peters' elephantnose"
	journal._filter_list()
	check(journal._matches == [offset + 2], "Find a fish in All using a straight apostrophe")
	tap(KEY_O)
	check(not journal.visible and journal.get_child_count() == 0, "Released journal viewport")
	journal.open(copy)
	check(journal._matches[journal._index] == offset + River.NILE, "Restored latest river species")
	check(journal._portrait is Journal.RiverPortrait, "Reopened on river portrait")
	await shot("all-river")
	tap(KEY_O)
	schools.free()
	if failures == 0:
		print("PASS river journal, five sightings, occlusion, save migration and portraits")
	quit(1 if failures else 0)


func tap(key: Key, unicode := 0):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	event.unicode = unicode
	root.push_input(event, true)


func shot(label: String):
	if capture:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OUT + label + ".png") == OK, label)
