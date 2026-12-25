extends SceneTree
## Actual main scene and two generations, isolated from the player's files.
const Trade := preload("res://trade.gd")
const Scene := preload("res://start.tscn")
var failures := 0
var game
var menu
var session
var world
var panel
var memory := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	root.push_input(e, true)


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	root.push_input(m, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		root.push_input(e, true)


func select_button(action: String, id := -1) -> void:
	if DisplayServer.get_name() == "headless":
		panel._activate(action, id)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	for b in panel._buttons:
		if b[1] == action and (id == -1 or id == b[2]):
			click(panel._origin + b[0].get_center() * panel._zoom)
			return
	check(false, "Missing button %s %d" % [action, id])


func shot(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/shots/lodge/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_png(dir + label + ".png") == OK, label)


func load_game() -> void:
	if is_instance_valid(game):
		game.free()
		await process_frame
	game = Scene.instantiate()
	session = game.get_node("Expedition")
	session.saves.memory_only = true
	session.saves.memory = memory
	root.add_child(game)
	menu = game.get_node("Menu")
	world = game.get_node("Ituri")
	panel = session.panel
	await process_frame


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(session.active and session.saves.revision == 1, "First autosave")
	check(not session.saves.latest(world, session.ledger).is_empty(), "Save at initial spawn is valid")
	for i in 5:
		await physics_frame
	await shot("arrival")
	var book = session.ledger
	tap(KEY_E)
	check(panel.trading and panel.tab == panel.WEAPONS, "Desk opens on the pier")
	check(not session.purchase(2), "Cannot overspend")
	tap(KEY_W)
	check(world.player.keys.is_empty(), "No walking at desk")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		await process_frame
		await process_frame
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Late pointer capture released")
	await shot("shop")
	await select_button("detail", 1)
	check(panel.detail == 1, "Customize the starter")
	await select_button("finish")
	await select_button("ammo")
	await select_button("ammo")
	check(book.finishes[1] == 1, "Jade finish")
	await shot("custom")
	tap(KEY_TAB)
	await shot("tools")
	await select_button("buy", 5)
	check(book.credits == 35 and book.capacity == 24, "Bought a bag")
	tap(KEY_TAB)
	check(panel.tab == panel.MARKET, "Market tab")
	await shot("empty")
	tap(KEY_E)
	tap(KEY_I)
	var pack = world.inventory
	check(pack.slots[1] == Trade.ITEMS[1], "Starter gear")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(pack.slots[2] == Trade.ITEMS[1], "Moved gear")
	await shot("pack")
	tap(KEY_I)
	tap(KEY_X)
	check(not book.equipped, "Stow")
	tap(KEY_X)
	check(book.equipped == 1, "Equip")
	world.developer.set_enabled(true)
	world.developer.set_month(4)
	world.developer._random.seed = 7
	print(world.developer.spawn(9))
	check(world.developer.count > 1, "Staged herd")
	if world.developer.count == 0:
		quit(1)
		return
	var animal = world.wildlife.guests.front()
	world.player.camera.look_at(session.encounter._centre(animal))
	await shot("field")
	world.player.camera.look_at(session.encounter._centre(animal))
	world.player.hunt_requested.emit()
	check(not book.tracks.is_empty(), "Started trail at landing")
	if book.tracks.is_empty():
		print(panel._note)
		quit(1)
		return
	var trail: Dictionary = book.tracks[0]
	await shot("escape")
	session.encounter._process(trail.left + .1)
	check(trail.ready, "Tracking resolves into a collectible")
	if not trail.ready:
		print(trail)
		quit(1)
		return
	world.player.position = trail.at
	tap(KEY_E)
	check(book.records.size() == 1, "E picks up once")
	if book.records.is_empty():
		quit(1)
		return
	var item: Dictionary = book.records[0]
	check(Trade.Value.valid(item), "Valid specimen")
	tap(KEY_R)
	tap(KEY_E)
	check(panel.tab == panel.MARKET, "Market offered on return")
	await shot("market")
	await select_button("detail", 0)
	await shot("parts")
	await select_button("part_keep", Trade.Loot.MEAT)
	check(book.trophies.size() == 1 and not session.trade(0, -1, false), "Part precludes whole")
	check(not session.trade(0, Trade.Loot.MEAT, false), "No duplicate part")
	tap(KEY_E)
	# The remaining exhibits are staged to check paging and restricted buyers.
	for k in [7, 8, 19, 38, 39]:
		var extra = preload("res://fauna/animal.gd").new()
		extra.kind = k
		extra.life = preload("res://fauna/life.gd").new(204 + k, 1., 0.)
		var sample := Trade.Value.describe(extra)
		sample.merge({"quality": 1, "young": false, "taken": []})
		book.records.append(sample)
		extra.free()
	tap(KEY_E)
	check(not session.trade(5, -1, false), "Separate restricted buyer")
	tap(KEY_TAB)
	await shot("black-market")
	check(not session.trade(1, -1, false), "Regular game refused")
	await select_button("sell", 5)
	check(book.records.size() == 5, "Restricted sale")
	panel._select(panel.MARKET)
	await select_button("keep", 1)
	check(book.trophies.size() == 2, "Keep a miniature")
	tap(KEY_E)
	world.player.position = Vector3(5.1, .55, 34.5)
	world.player.rotation.y = -PI / 2.
	world.player.camera.rotation = Vector3(-.07, 0., 0.)
	tap(KEY_E)
	check(panel.decorating and not session.purchase(7), "Cabin access only")
	await select_button("spot", 2)
	await select_button("place", 1)
	await select_button("spot", 3)
	await select_button("place", 0)
	await shot("trophies")
	tap(KEY_TAB)
	await select_button("place", 1)
	await select_button("spot", 3)
	await select_button("place", 4)
	await shot("furniture")
	tap(KEY_E)
	session.equip(0)
	await shot("cabin")
	session.equip(1)
	check(book.furniture == [1, 0, 0, 4] and book.mounts == [-1, -1, 1, 0, -1, -1], "Decoration")
	var balance: int = book.credits
	var unsold: Dictionary = book.records[1]
	tap(KEY_R)
	world.developer.set_hour(13.25)
	world.developer.set_temperature(29.)
	world.developer.set_flight(true)
	world.player.position = Vector3(322., 48., -511.)
	world.player.rotation.y = 1.25
	world.player.camera.rotation = Vector3(-.36, 0., 0.)
	world.stream_ground(world.player.position)
	for i in 3:
		await physics_frame
	tap(KEY_E)
	check(not panel.trading and not session.trade(0, -1, false), "No remote sale")
	tap(KEY_N)
	var seed_before: int = world.wildlife.population_seed
	tap(KEY_P)
	var revision: int = session.saves.revision
	check(revision >= 4, "Autosaves and manual save")
	print("Save length ", memory[revision % 2].length())
	await load_game()
	check(session.saves.revision == revision and menu.resume and menu.resume.has_focus(), "Continue available")
	if session.previous.is_empty():
		quit(1)
		return
	await shot("continue")
	click(menu.new_game.get_global_rect().get_center())
	tap(KEY_ENTER)
	check(menu.confirm.visible and menu.cancel.has_focus(), "Protect existing save")
	await shot("confirm")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(menu.resume.has_focus() and session.saves.revision == revision, "Cancel returns safely")
	tap(KEY_ENTER)
	check(world.player.position.is_equal_approx(Vector3(322., 48., -511.)), "Remote position")
	check(is_equal_approx(world.player.rotation.y, 1.25) and is_equal_approx(world.player.camera.rotation.x, -.36), "View direction")
	check(world.developer.flying and not world.minimap.visible, "Flight and map preference")
	check(world.clock.month == 4 and is_equal_approx(world.clock.hour, 13.25) and not world.clock.cycling, "Date and time")
	check(world.weather.temperature == 29., "Temperature")
	check(world.inventory.slots[2] == Trade.ITEMS[1] and session.ledger.equipped == 1, "Gear and equip persisted")
	book = session.ledger
	check(book.credits == balance and book.records.size() == 4 and book.finishes[1] == 1, "Wallet, gear and game")
	check(book.trophies.size() == 2 and book.mounts[3] == 0 and book.furniture[3] == 4, "Cabin persisted")
	check(session.lodge.trophy_slots()[3].get_child_count() == 1, "Physical trophy recreated")
	check(world.wildlife.population_seed == seed_before, "Same population")
	await physics_frame
	await shot("resumed")
	tap(KEY_R)
	tap(KEY_E)
	var quote := Trade.price(unsold, world.clock.day)
	await select_button("sell", 1)
	check(book.credits == balance + quote and book.records.size() == 3, "Sale pays the quote once")
	var snapshot: Dictionary = session.saves.latest(world, book)
	check(not snapshot.is_empty() and snapshot.trade.records.size() == 3, "Sale persisted")
	memory[session.saves.revision % 2] = "broken!"
	check(not session.saves.latest(world, session.ledger).is_empty() and session.saves.damaged, "Backup after damage")
	memory[session.saves.revision % 2] = "broken!"
	check(session.saves.latest(world, session.ledger).is_empty(), "Bad data discarded")
	if not failures:
		print("PASS landing, arcade encounters, both buyers, cabin, travel, Continue, sale, backup")
	quit(1 if failures else 0)
