extends SceneTree
## godot --headless --path game --script ../tests/test_controls.gd
## Omit --headless and add --resolution 960x540 -- --capture for rendered panels.
const Guide := preload("res://ui/controls.gd")
const OUT := "res://../build/haul/"
var guide := Guide.new()
var failures := 0
var closed := 0


class LayerBelow:
	extends Node
	var keys := 0

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed:
			keys += 1


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func run() -> void:
	var layer := LayerBelow.new()
	root.add_child(layer)
	root.add_child(guide)
	guide.dismissed.connect(func(): closed += 1)
	await process_frame
	check(not guide.visible, "Starts hidden")
	tap(KEY_W)
	guide.open()
	check(guide.visible and guide.page == 0, "Open controls")
	for frame in [Vector2(1280, 720), Vector2(960, 540), Vector2(440, 990)]:
		guide.size = frame
		guide._fit()
		check(guide._origin.x > 0 and guide._origin.y > 0, "Panel fits " + str(frame))
		check(guide._stack == (frame.x < frame.y), "Layout orientation")
		click(guide._tab(1))
		check(guide.page == 1, "Pointer selects page")
		tap(KEY_TAB)
		check(guide.page == 2, "Fieldwork tab")
		tap(KEY_TAB)
		check(guide.page == 3, "Mushroom guide")
		tap(KEY_TAB)
		check(guide.page == 0, "Wrap back to walking")
		tap(KEY_LEFT)
		check(guide.page == 3, "Backwards wrap to mushrooms")
		click(guide._tab(0))
		tap(KEY_RIGHT)
		tap(KEY_LEFT)
		check(guide.page == 0, "Arrow navigation")
	for by in [KEY_ESCAPE, KEY_SLASH, KEY_QUESTION, KEY_NONE]:
		guide.open()
		tap(KEY_W)
		if by == KEY_NONE:
			click(guide._close_box())
		else:
			tap(by)
		check(not guide.visible and not guide.is_processing_input(), "Dismissed")
	tap(KEY_W)
	check(closed == 4 and layer.keys == 2, "Modal handling and dismissal count")
	var view := {}
	for row in Guide.PAGES[1][2].slice(1):
		view[row[0]] = row[1].to_lower()
	check("full map" in view.get("M", "") and "minimap" in view.get("N", "") and "mute" in view.get("F4", ""), "Map and sound shortcuts")
	for groups in Guide.PAGES:
		for col in 2:
			var step := Guide.row_spacing(groups, col)
			var rows: int = groups[col * 2].size() + groups[col * 2 + 1].size() - 2
			check(step >= 28 and rows * step <= 320, "Last row clears the footer")
		for section in groups:
			for row in section.slice(1):
				var f := ThemeDB.fallback_font
				check(f.get_string_size(row[0], 0, -1, 14).x < 79., "Key width " + row[0])
				check(f.get_string_size(row[1], 0, -1, 16).x < 315., "Text width " + row[1])
	if "--capture" in OS.get_cmdline_user_args():
		await render()
	if not failures:
		print("PASS guide layout, navigation, modal input and return")
	quit(1 if failures else 0)


func tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	root.push_input(event, true)


func click(box: Rect2) -> void:
	var event := InputEventMouseButton.new()
	event.position = guide._origin + box.get_center() * guide._zoom
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)


func render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var world = load("res://walk.tscn").instantiate()
	root.add_child(world)
	root.move_child(guide, -1)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.open()
	await capture("walk")
	tap(KEY_TAB)
	await capture("forest")
	tap(KEY_TAB)
	await capture("fieldwork")
	tap(KEY_TAB)
	await capture("mushrooms")
	tap(KEY_ESCAPE)
	world.inventory.open()
	guide.open()
	await capture("inventory")
	tap(KEY_ESCAPE)
	check(world.inventory.visible, "Inventory still open")


func capture(label: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	check(result.save_png(OUT + "guide-" + label + ".png") == OK, "Save " + label)
	print("Rendered ", label)
