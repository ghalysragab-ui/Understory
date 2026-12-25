extends SceneTree
## Exercise the configured entry scene through real viewport events.
## With a display, append -- --capture for the title, picker and first frame.

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	root.push_input(event, true)


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func capture(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../build/shots/start/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_png(dir + label + ".png") == OK, label)


func run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.get_node("Expedition").saves.memory_only = true
	root.add_child(game)
	var menu = game.get_node_or_null("Menu")
	if not menu or not menu.get("new_game"):
		push_error("Missing start menu")
		quit(1)
		return
	var forest = game.get_node("Ituri")
	var player = forest.player
	var hour: float = forest.clock.hour
	await process_frame
	await process_frame
	check(menu.new_game.is_visible_in_tree() and not menu.maps.visible, "Title is first")
	check(not forest.can_process() and not forest.minimap.visible, "Hide HUD and hold world")
	await capture("title")
	click(Vector2(10, 10))
	key(KEY_W, true)
	for code in [KEY_I, KEY_1, KEY_H, KEY_N]:
		tap(code)
	await physics_frame
	check(not forest.inventory.visible and not forest.stats.visible, "No play shortcuts on title")
	check(player.keys.is_empty() and not player.pending_jump, "No queued movement")
	check(not forest.weather._ambience._playing, "No sound before starting")
	check(menu.title.visible, "Outside click ignored")
	if failures:
		quit(1)
		return
	tap(KEY_ENTER)
	check(menu.congo.is_visible_in_tree() and not menu.title.visible, "Enter shows Congo Jungle")
	var choices: Array[Node] = menu.maps.find_children("*", "Button", false, false)
	choices.erase(menu.back)
	check(choices.size() == 1 and choices[0] == menu.congo, "Only one playable map")
	check("Congo Jungle" in menu.congo.accessibility_name and
			"Africa" in menu.congo.accessibility_name, "Map and continent identified")
	check(menu.congo.has_focus(), "Map is keyboard-accessible")
	tap(KEY_ESCAPE)
	check(menu.title.visible and not menu.maps.visible, "Escape returns to title")
	click(menu.new_game.get_global_rect().get_center())
	check(menu.maps.visible and not menu.title.visible, "Mouse shows picker")
	if failures:
		quit(1)
		return
	await capture("map")
	click(menu.back.get_global_rect().get_center())
	check(menu.title.visible and not menu.maps.visible, "Back to title")
	tap(KEY_SPACE)
	check(menu.maps.visible, "Space opens picker")
	await physics_frame
	check(forest.clock.hour == hour and player.position == player.START, "Landing held at dusk")
	check(not forest.minimap.visible and not forest.weather._ambience._playing, "No HUD or sound")
	if "--keyboard" in OS.get_cmdline_user_args():
		tap(KEY_ENTER)
	else:
		click(menu.congo.get_global_rect().get_center())
	check(forest.can_process() and forest.minimap.visible, "Walk and local map enabled")
	check(forest.weather._ambience._playing, "Gesture enables sound")
	check(player.keys.is_empty() and not player.pending_jump, "No input leaked from picker")
	key(KEY_W, false)
	await process_frame
	await process_frame
	check(not is_instance_valid(menu), "Start screen removed")
	check(forest.clock.hour > hour and forest.clock.cycling, "Clock advanced")
	await capture("landing")
	tap(KEY_I)
	check(forest.inventory.visible, "Field pack opens")
	tap(KEY_I)
	check(not forest.inventory.visible, "Field pack closes")
	key(KEY_W, true)
	for i in 12:
		await physics_frame
	key(KEY_W, false)
	check(player.position.z < player.START.z - 0.1, "Walking works after starting")
	tap(KEY_R)
	check(player.position == player.START and forest.can_process(), "Recovery stays in game")
	if failures == 0:
		print("PASS title, map, back, input isolation, clock, sound, inventory, walk and return")
	quit(1 if failures else 0)
