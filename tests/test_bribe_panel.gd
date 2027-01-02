extends "test_expedition.gd"
## Modal focus, payment consent and insufficient credits in isolation.
const Offer := preload("res://ui/bribe_panel.gd")
var choices := []


func run() -> void:
	panel = Offer.new()
	panel.decided.connect(func(pay: bool): choices.append(pay))
	root.add_child(panel)
	await process_frame
	check(not panel.visible, "Hidden until offered")
	panel.offer(5000, 7635, 7000)
	await shot("open", "bribe")
	var pay: Vector2 = panel._origin + panel._button(1).get_center() * panel._zoom
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = pay
	up.pressed = false
	root.push_input(up, true)
	check(choices.is_empty() and panel.visible, "Orphan click release does nothing")
	tap(KEY_ENTER)
	check(not panel.visible and choices == [false], "First selection declines")
	panel.offer(5000, 7635, 7000)
	tap(KEY_TAB)
	await shot("pay", "bribe")
	tap(KEY_ENTER)
	check(not panel.visible and choices == [false, true], "Explicit keyboard payment")
	panel.offer(7000, 2635, 9000)
	click(pay)
	tap(KEY_RIGHT)
	check(choices.size() == 2 and panel.visible, "Unavailable option stays inactive")
	await shot("short", "bribe")
	tap(KEY_ESCAPE)
	check(not panel.visible and choices == [false, true, false], "Escape declines")
	panel.offer(5000, 5000, 7000)
	click(pay)
	check(not panel.visible and choices == [false, true, false, true], "Exact balance allows pointer payment")
	if not failures:
		print("PASS offer focus, explicit click and keyboard decisions, unavailable payment and Esc")
	quit(int(failures > 0))
