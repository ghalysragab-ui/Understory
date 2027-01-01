extends "test_expedition.gd"
## The new round glass must follow the existing blend, clear when interrupted,
## stay circular on a wide display and leave the neighbouring panels usable.
const Focus := preload("res://ui/focus_art.gd")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var book: Trade = session.ledger
	var e = session.encounter
	session.set_process(false)
	book.credits = 10000
	panel._duration = 0.
	world.player.position = world.floor_point(-2.8,25.)
	world.player.rotation.y = -.13
	world.clock.set_hour(18.25)
	await physics_frame
	var original: float = world.player.camera.fov
	for item in Focus.LENSES:
		check(book.buy(item), "Prepare appearance")
		session.equip(item)
		e.art._process(.4)
		check(e.zoom == 0. and not e.aiming, "No glass at rest")
		tap(KEY_E)
		e.update_focus(.1,false)
		check(e.zoom > 0. and e.zoom < 1., "Continuous transition")
		e.update_focus(.12,false)
		panel.queue_redraw()
		await process_frame
		await shot("glass-%d" % item,"lens")
		check(e.zoom == 1. and Focus._glass != null, "Reached round view")
		if "--capture" in OS.get_cmdline_user_args():
			var view := root.get_texture().get_image()
			var middle := view.get_size() / 2
			var edge := roundi(mini(middle.x,middle.y)*.98)
			for offset in [Vector2i(-edge,0), Vector2i(edge,0)]:
				check(view.get_pixelv(middle+offset).get_luminance()<.17, "Opaque surround")
		tap(KEY_E)
		e.update_focus(.25,false)
		check(e.zoom == 0. and not e.aiming and is_equal_approx(world.player.camera.fov,original),"Restore plain view")
	tap(KEY_E)
	e.update_focus(.25,false)
	tap(KEY_I)
	check(world.inventory.visible and e.zoom == 0. and not e.aiming, "No stale lens behind pack")
	tap(KEY_I)
	session.equip(1)
	check(e.art._showing.x == 1 and e.zoom == 0.,"Return to original art")
	if not failures:
		print("PASS three round lens styles, enter, exit, UI interruption and view restore")
	quit(int(failures > 0))
