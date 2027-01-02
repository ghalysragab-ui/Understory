extends "test_expedition.gd"
## Browser-format records in memory, independent of the player's walks.
const Map := preload("res://minimap.gd")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var store = session.saves
	var ledger = session.ledger
	var notes: Array = world.minimap.notes
	var old: Dictionary = store.latest(world, ledger)
	old.erase("notes")
	check(store._valid(old, world, ledger), "Older walks remain valid")
	var label := Map.clean_label("  Éléphants\t\n" + String.chr(127) + String.chr(138) + " 雨  ")
	check(label == "Éléphants 雨", "Control characters removed, Unicode retained")
	for i in Map.MAX_NOTES:
		notes.append({"x": 6000. - i, "z": -6000. + i, "label": label + str(i)})
	notes.back().label = Map.clean_label("A".repeat(40))
	check(notes.back().label.length() == Map.MAX_LABEL, "Label clipped")
	check(session.save(), "Full map saves")
	var full: Dictionary = store.latest(world, ledger)
	check(full.notes == notes, "Both borders and all labels survive compression")
	notes.append(notes.front())
	check(not session.save(), "Overfull map cannot overwrite a working save")
	notes.pop_back()
	var malformed := full.duplicate(true)
	for fault in [{"x": NAN}, {"z": INF}, {"x": 6000.1}, {"z": -6000.1}, {"x": "0"},
			{"label": 123}, {"label": "oops\nline"}, {"label": " space"}, {"label": "Z".repeat(29)}]:
		malformed.notes[0] = full.notes.front().merged(fault, true)
		check(not store._valid(malformed, world, ledger), "Reject malformed note " + str(fault))
	store.choose(1, world, ledger)
	notes.clear()
	notes.append({"x": 1.5, "z": -2.25, "label": "Second walk"})
	check(session.save(), "Separate map saves")
	store.restore(store.choose(0, world, ledger), world, ledger)
	check(is_same(notes, world.minimap.notes) and notes == full.notes, "Restore in place")
	notes.front().label = "Edited"
	check(store.choose(0, world, ledger).notes == full.notes, "Unsaved edit isolated")
	check(store.choose(1, world, ledger).notes.front().label == "Second walk", "Slots isolated")
	store.restore(old, world, ledger)
	check(notes.is_empty() and world.minimap.notes.is_empty(), "Earlier format starts unmarked")
	if not failures:
		print("PASS map notes, Unicode labels, record validation, slot isolation and migration")
	quit(int(failures > 0))
