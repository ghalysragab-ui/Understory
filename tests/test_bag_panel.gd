extends "test_inventory.gd"
## godot --headless --path game --fixed-fps 30 --script ../tests/test_bag_panel.gd
## Add -- --capture on a display. No disk saves or changes to the user's walk.
const Trade := preload("res://trade.gd")
const Value := Trade.Value
const H := Value.H


# Run real hauling and ledger code. Count modal requests in place of opening
# the expedition's journal, help and disk save overlays.
class Session:
	var ledger := Trade.new()
	var haul := preload("res://hauling.gd").new()
	var controls := 0
	var journal := 0
	var saves := 0

	func drop_item(index: int) -> bool:
		return haul.drop_item(index)

	func show_controls() -> void:
		controls += 1

	func show_journal() -> void:
		journal += 1

	func save(_manual: bool) -> void:
		saves += 1


func specimen(k: int, tier: int) -> Dictionary:
	var id := 2000 + k
	while Value.Appearance.morph(id) != tier:
		id += 1
	var grams: float = H.MASS_MG[k] * .001
	return {
		"id": H.IDS[k] + "/" + str(id), "kind": k, "name": H.NAMES[k],
		"variant": Value.VARIANT[tier], "rarity": Value.RARITY[tier], "grams": grams,
		"price": Value.price(k, grams, tier), "young": false, "quality": 2
	}


func activate(rect: Rect2) -> void:
	click(rect.get_center(), true)
	click(rect.get_center(), false)


func capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://../build/haul/")
	DirAccess.make_dir_recursive_absolute(out)
	check(root.get_texture().get_image().save_png(out + label + ".png") == OK, label)


func run() -> void:
	var forest = load("res://walk.tscn").instantiate()
	root.add_child(forest)
	menu = forest.inventory
	var game := Session.new()
	var book := game.ledger
	forest.add_child(game.haul)
	game.haul.setup(forest, book)
	book.start(menu.slots)
	book.slots[4] = Trade.ITEMS[5]
	book.xp = 385
	var i := 0
	for k in [2, H.NAMES.find("Franquet’s epauletted fruit bat"), 6, 20, 7, 13]:
		var item := specimen(k, i % 4)
		check(Value.valid(item) and book.needs(item).is_empty(), "Valid fixture")
		book.pack.append(item)
		i += 1
	var slots: Array = menu.slots.duplicate()
	menu.expedition = game
	for frame in 3:
		await physics_frame
	tap(KEY_I)
	check(menu.visible and not menu.bag.shown, "Inventory opens gear")
	await capture("gear")
	tap(KEY_ENTER)
	check(menu.held == 0, "Pending gear move")
	tap(KEY_B)
	check(menu.bag.shown and menu.held == -1, "Bag cancels move")
	await capture("bag")
	activate(menu.CONTROLS)
	tap(KEY_SLASH)
	activate(menu.JOURNAL)
	tap(KEY_O)
	tap(KEY_P)
	check(game.controls == 2 and game.journal == 2 and game.saves == 1, "Modal requests")
	tap(KEY_F2)
	check(menu.tools.shown, "Developer over bag")
	tap(KEY_F2)
	check(not menu.tools.shown and menu.bag.shown, "Back to bag")
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	check(menu.bag.selected == 2, "Bag selection")
	activate(menu.bag.NEXT)
	check(menu.bag.selected == 5, "Last page")
	activate(menu.bag.PREV)
	tap(KEY_PAGEUP)
	check(menu.bag.selected == 0, "First page")
	tap(KEY_RIGHT)
	var last: String = book.pack.back().id
	forest.player.flying = true
	tap(KEY_ENTER)
	check(book.pack.size() == 6 and menu.bag.selected == 5, "Failed drop retains individual")
	forest.player.flying = false
	tap(KEY_ENTER)
	check(book.pack.size() == 5 and menu.bag.selected == 4, "Page disappears after drop")
	check(game.haul.bodies.has(last), "Released onto nearby ground")
	var second: String = book.pack[1].id
	activate(menu.bag._drop_area(1))
	check(book.pack.size() == 4 and game.haul.bodies.has(second), "Mouse drop exact individual")
	activate(menu.bag._row(2))
	check(menu.bag.selected == 2 and book.pack.size() == 4, "Select without dropping")
	book.xp = 30000
	for j in 5:
		tap(KEY_ENTER)
	check(not book.used() and not book.mass() and book.tracks.size() == 6, "Empty bag and inert Enter")
	await capture("bag-empty")
	activate(menu.BAG)
	check(not menu.bag.shown and menu.slots == slots, "All 12 gear slots intact")
	activate(menu.BAG)
	check(menu.bag.shown, "Mouse opens bag")
	tap(KEY_I)
	tap(KEY_I)
	check(not menu.bag.shown and menu.visible, "Reopen at gear")
	tap(KEY_I)
	if not failures:
		print("PASS bag, modal callbacks, paging, ground drops, empty bag, gear isolation")
	quit(0 if failures == 0 else 1)
