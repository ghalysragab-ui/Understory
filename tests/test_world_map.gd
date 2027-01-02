extends "test_expedition.gd"
## Run the map through the real field, keyboard, inventory and save slots.
const Country := preload("res://forest/country.gd")


func run():
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var hp = world.player.health
	var p = world.player
	var here := Vector2(p.position.x, p.position.z)
	var mute: bool = world.weather.muted
	key(KEY_W, true)
	tap(KEY_M)
	var chart = session.world_map
	check(chart and chart.visible and session._modal == chart, "M opens a modal map")
	check(not p.is_processing_input() and p.keys.is_empty() and world.weather.muted == mute, "Opening it stops movement and keeps sound")
	for sites in [Country.LANDMARKS, Country.REGIONS]:
		for name in sites:
			check(chart._places.get(name) == sites[name], "Named region " + name)
	check(chart.span >= 2. * Country.LIMIT, "Forest overview")
	await shot("forest", "stands")
	tap(KEY_2)
	check(chart.center.distance_to(here) < .01 and chart.span == chart.NEAR, "Near me")
	tap(KEY_RIGHT)
	tap(KEY_EQUAL)
	check(chart.center.x > here.x and chart.span < chart.NEAR, "Pan and zoom")
	var origin: Vector2 = chart.center
	var screen: Vector2 = chart._origin + chart.CHART.get_center() * chart._zoom
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = screen
	press.pressed = true
	root.push_input(press, true)
	var drag := InputEventMouseMotion.new()
	drag.position = screen + Vector2(65., -37.)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag, true)
	press.position = drag.position
	press.pressed = false
	root.push_input(press, true)
	check(origin.distance_to(chart.center) > 5. and not chart.is_editing(), "Drag does not make a point")
	tap(KEY_2)
	var post := here + Vector2(-45., 33.)
	click(chart._origin + (chart.CHART.position + chart._project(post)) * chart._zoom)
	check(chart.editor.visible and chart.editor.has_focus(), "Click to name a point")
	for k in [KEY_M, KEY_I, KEY_R, KEY_3, KEY_C, KEY_H]:
		tap(k)
	check(chart.editor.visible and p.keys.is_empty() and not world.inventory.visible, "Typing never triggers controls")
	chart.editor.text = "    Quiet bend    "
	tap(KEY_ENTER)
	var pins: Array = world.minimap.notes
	check(pins.size() == 1 and pins[0].label == "Quiet bend" and chart._point(0).distance_to(post) < .001, "Save in metres")
	tap(KEY_R)
	chart.editor.text = "Raffia stand"
	tap(KEY_ENTER)
	check(pins.size() == 1 and pins[0].label == "Raffia stand", "Rename in place")
	tap(KEY_H)
	chart.editor.text = "Camp lookout"
	tap(KEY_ENTER)
	check(pins.size() == 2 and chart._point(1).distance_to(here) < .01, "Mark here")
	await shot("pins", "stands")
	tap(KEY_DELETE)
	tap(KEY_ESCAPE)
	check(chart.visible and pins.size() == 2 and not chart.is_editing(), "Cancel deletion")
	tap(KEY_DELETE)
	tap(KEY_ENTER)
	check(pins.size() == 1 and pins[0].label == "Raffia stand", "Remove only the selected point")
	tap(KEY_M)
	check(not chart.visible and p.is_processing_input() and hp.points == 100, "Return to forest")
	tap(KEY_I)
	tap(KEY_M)
	check(chart.visible and world.inventory.visible, "M from pack")
	tap(KEY_TAB)
	check(chart.selected == 0 and chart.center.distance_to(post) < .001, "Find the pin again")
	tap(KEY_ESCAPE)
	check(world.inventory.is_processing_input() and not p.is_processing_input(), "Return to pack")
	tap(KEY_I)
	check(p.is_processing_input(), "Return from pack")
	var data: Dictionary = session.saves.latest(world, session.ledger)
	check(data.notes == pins, "Latest save includes deletions and renames")
	pins.clear()
	session.saves.restore(data, world, session.ledger)
	check(pins.size() == 1 and pins[0].label == "Raffia stand", "Restore marker with the walk")
	tap(KEY_F4)
	check(world.weather.muted != mute, "F4 toggles mute")
	if not failures:
		print("PASS map, names, keyboard, pointer, drag, controls, save, restore, delete, inventory")
	quit(1 if failures else 0)
