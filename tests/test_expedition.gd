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


func shot(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/shots/trade/")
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
	tap(KEY_E)
	check(panel.trading and not panel.market, "Shop opens at the physical desk")
	check(not session.purchase(2), "Cannot spend more than available")
	tap(KEY_W)
	check(world.player.keys.is_empty(), "No player movement at desk")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		await process_frame
		await process_frame
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Late pointer capture released at desk")
	await shot("shop")
	click(panel._origin + panel._action(0).get_center() * panel._zoom)
	check(session.ledger.credits == 60 and session.charms.index == 1, "Mouse purchase equipped")
	check(not session.purchase(1), "Only one copy")
	tap(KEY_TAB)
	check(panel.market, "Market tab")
	await shot("empty")
	tap(KEY_E)
	check(not panel.trading, "Close desk")
	tap(KEY_I)
	var pack = world.inventory
	check(pack.slots[1] == Trade.ITEMS[1], "First charm in inventory")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(pack.slots[2] == Trade.ITEMS[1], "Moved gear")
	await shot("pack")
	tap(KEY_I)
	tap(KEY_X)
	check(session.charms.index == 0, "Stow")
	tap(KEY_X)
	check(session.charms.index == 1, "Equip")
	world.developer.set_enabled(true)
	world.developer.set_month(4)
	world.developer._random.seed = 7
	print(world.developer.spawn(9))
	check(world.developer.count > 1, "Staged test herd")
	if world.developer.count == 0:
		quit(1)
		return
	var animal = world.wildlife.guests.front()
	world.player.camera.look_at(session.charms._centre(animal))
	await shot("charm")
	world.player.cast_requested.emit()
	check(session.ledger.records.size() == 1, "Captured imprint from spell")
	if session.ledger.records.is_empty():
		quit(1)
		return
	var item: Dictionary = session.ledger.records[0]
	check(not session.ledger.collect(item, world.clock.day), "No duplicate")
	check(Trade.Value.valid(item), "Valid specimen")
	await shot("cast")
	tap(KEY_E)
	check(panel.market, "Market offered when returning with an imprint")
	await shot("market")
	tap(KEY_E)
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
	check(not panel.trading and session.sell(0) == 0, "No remote sale")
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
	check(world.inventory.slots[2] == Trade.ITEMS[1] and session.charms.index == 1, "Gear and equip persisted")
	check(session.ledger.credits == 60 and session.ledger.records.size() == 1, "Wallet and imprints")
	check(world.wildlife.population_seed == seed_before, "Same population")
	await physics_frame
	await shot("resumed")
	tap(KEY_R)
	tap(KEY_E)
	var quote := Trade.price(item, world.clock.day)
	tap(KEY_ENTER)
	check(session.ledger.credits == 60 + quote and session.ledger.records.is_empty(), "Sold once at today's offer")
	check(session.sell(0) == 0, "Cannot sell twice")
	var snapshot: Dictionary = session.saves.latest(world, session.ledger)
	check(not snapshot.is_empty() and snapshot.trade.records.is_empty(), "Sale persisted")
	check(not session.ledger.collect(item, world.clock.day), "No immediate recapture after sale")
	memory[session.saves.revision % 2] = "broken!"
	check(not session.saves.latest(world, session.ledger).is_empty() and session.saves.damaged, "Backup after damage")
	memory[session.saves.revision % 2] = "broken!"
	check(session.saves.latest(world, session.ledger).is_empty(), "Bad data discarded")
	if not failures:
		print("PASS new game, local gear and market, spell, travel, Continue, sale, backup")
	quit(1 if failures else 0)
