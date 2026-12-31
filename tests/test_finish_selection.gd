extends "test_expedition.gd"
## Use -- --capture on a display to click the actual swatches at the trading desk.
const OUT := "res://../build/paths/finishes"


func workshop_frame(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var samples: Array = panel._buttons.filter(func(b): return b[1] == "apply_finish")
	check(samples.size() == Trade.FINISH.size(), "All finish samples visible")
	for i in samples.size():
		check(samples[i][2] == i, "Sample order")
		check(Rect2(Vector2.ZERO, panel.FRAME).encloses(samples[i][0]), "Sample inside workshop")
		for j in i:
			check(not samples[i][0].intersects(samples[j][0]), "Swatches overlap")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	check(root.get_texture().get_image().save_png(OUT.path_join(label + ".png")) == OK, label)


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var book: Trade = session.ledger
	check(not session.apply_finish(1, 2), "Desk must be open")
	tap(KEY_F)
	await select_button("detail", 1)
	check(panel.detail == 1 and book.finish_count() == 3, "Starter finish choices")
	await workshop_frame("workshop")
	var revision: int = session.saves.revision
	await select_button("apply_finish", 7)
	check(book.finishes[1] == 0 and revision == session.saves.revision, "Locked selection is read-only")
	check("level 45" in panel._note, "Unlock requirement")
	await workshop_frame("workshop-locked")
	await select_button("finish")
	check(book.finishes[1] == 1, "Previous cycle button")
	await select_button("apply_finish", 0)
	check(book.finishes[1] == 0, "Select an earlier finish directly")
	for i in range(3, Trade.FINISH.size()):
		var needed: int = Trade.Finishes.LEVELS[i]
		book.xp = Trade._threshold(needed - 1) - 1
		check(not session.apply_finish(1, i), "Locked below level %d" % needed)
		book.xp += 1
		book.claim_levels()
		var before := book.credits
		await select_button("apply_finish", i)
		check(book.finishes[1] == i and book.credits == before, "Milestone %d" % needed)
		check(session.encounter.art._showing == Vector2i(1, i), "Paint refresh")
	check(not session.apply_finish(2, 3), "Unowned style")
	await workshop_frame("workshop-unlocked")
	await load_game()
	tap(KEY_ENTER)
	check(session.active and session.ledger.finishes[1] == 7, "Direct choice autosaved")
	check(session.encounter.art._showing == Vector2i(1, 7), "Continue retains the finish")
	if not failures:
		print("PASS workshop, unlock boundaries, direct selection, legacy cycling and Continue")
	quit(1 if failures else 0)
