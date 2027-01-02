extends SceneTree
## Run against the staged project as well as source to exercise baked rigs.
const Figure := preload("res://fauna/figure.gd")
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)


func settle(menu, wild) -> Array:
	for frame in 96:
		if not menu.is_processing():
			break
		var count: int = wild._prepared.size()
		await process_frame
		check(wild._prepared.size() <= count + 2, "Too many packs in one frame")
	check(not menu.is_processing(), "Title kept processing after preparation")
	check(wild._prepared.size() == wild._approaching.size(), "Incomplete or stale queue")
	var keys: Array = wild._prepared.keys()
	keys.sort()
	check(keys.is_empty() != wild._packed_rigs, "Expected packs only in staged build")
	return keys


func run():
	var memory := {}
	var fresh := []
	for continuing in [false, true]:
		var scene = load("res://start.tscn").instantiate()
		var world = scene.get_node("Ituri")
		var expedition = scene.get_node("Expedition")
		var menu = scene.get_node("Menu")
		var wild = world.wildlife
		wild.population_seed = 93831 if continuing else 61283
		expedition.saves.memory_only = true
		expedition.saves.memory = memory
		root.add_child(scene)
		var before := hash(wild.save_state())
		var saved := hash(expedition.previous)
		await process_frame
		check(wild._prepared.is_empty(), "First frame should only draw the menu")
		var ready := await settle(menu, wild)
		check(hash(expedition.previous) == saved, "Title changed saved data")
		if continuing:
			check(menu.resume.visible, "Continue available")
			menu._choose(1)
			check(await settle(menu, wild) == fresh, "Initial autosave needs its original seed")
			menu._choose(2)
			var empty := await settle(menu, wild)
			check(not menu.resume.visible, "Third slot should be empty")
			check(not wild._packed_rigs or empty != ready, "Changed seed should change the queue")
			menu._choose(0)
			await process_frame
			menu._show_maps(true)
			check(await settle(menu, wild) == empty, "New Game needs the fresh landing")
			menu._show_maps(false)
			check(await settle(menu, wild) == ready, "Returning to Continue restores its queue")
		else:
			fresh = ready
		check(hash(wild.save_state()) == before and wild.active.is_empty(), "Title changed wildlife")
		check(not world.weather._ambience._playing, "Title started sound")
		check(Figure._library.is_empty(), "Unseen packs should only be temporary")
		var joint_ids := {}
		for key in wild._prepared:
			joint_ids[key] = wild._prepared[key].get_meta("joints")[0].get_instance_id()
		menu._enter_forest(continuing)
		var initial: Dictionary = memory.duplicate()
		wild._physics_process(1. / 30.)
		check(not wild.active.is_empty() and wild._prepared.is_empty(), "Release after first tick")
		var reused := 0
		for key in joint_ids:
			if Figure._library.has(key):
				check(joint_ids[key] == Figure._library[key][0].get_instance_id(), "Reloaded " + key)
				reused += 1
		check(not wild._packed_rigs or reused > 0, "No prepared resources used")
		if not continuing:
			check(expedition.saves.save(world, expedition.ledger), "Save an active group")
			for key in initial:
				memory[key + 2] = initial[key]
		scene.free()
		Figure._library.clear()
		await process_frame
	if not failures:
		print("PASS title budget, first save, Continue, slot changes, resource reuse and release")
	quit(int(failures > 0))
