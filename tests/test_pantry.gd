extends "test_mushrooms.gd"
## End-to-end with the real Shift+F input and the pouch tab. Reopen the
## same slot without writing a save to the user's profile.


func stash(kind: int) -> void:
	stand(Glade.BANKS[kind] + Vector2.DOWN * .85, -.8)
	var target := kind + 1
	check(session.nearby_cap().get("id", -1) == target, "Reach " + Caps.NAMES[kind])
	check("Shift+F" in panel._pickup and Caps.RARITY[kind] in panel._pickup and "20% dud" in panel._pickup, "Prompt includes controls, rarity and risk")
	key(KEY_SHIFT, true)
	tap(KEY_F)
	key(KEY_SHIFT, false)
	check(not cluster(target), "Picked colony gone")
	check(not world.player.caps.has(kind) and world.player.caps.pouch[kind] == 1, "No early effect")


func run():
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	freeze()
	world.weather.select_preset(5)
	world.clock.select_preset(3)
	world.clock.advance(3.)
	var p = world.player
	var caps: Caps = p.caps
	var stock = world.inventory
	var store = session.saves
	var old: Dictionary = store.latest(world, session.ledger)
	old.caps.erase("pouch")
	old.caps.remaining = [33., 0., 0., 24., 0., 8.]
	old.caps.picked[7] = world.clock.elapsed_days + .5
	check(store._valid(old, world, session.ledger), "Last six-species release remains valid")
	var before := Caps.new()
	before.restore(old.caps, world.clock.elapsed_days)
	check(before.remaining == [33., 0., 0., 24., 0., 8., 0.] and before.pouch.count(0) == 7 and before.picked == old.caps.picked, "Migrate six powers and harvesting history")
	stand(Glade.BANKS[Caps.SPEED] + Vector2.DOWN * 1.18, -.79)
	await shot("rushcap", "pantry")
	for i in Caps.NAMES.size():
		stash(i)
	tap(KEY_I)
	tap(KEY_C)
	check(stock.visible and stock.caps_open and stock._cap_cursor == 0, "Pouch opens to first stocked mushroom")
	tap(KEY_UP)
	check(stock._cap_cursor == Caps.SPEED, "Arrow wraps")
	await shot("pouch", "pantry")
	var data: Dictionary = store.latest(world, session.ledger)
	check(data.caps == caps.snapshot() and data.caps.pouch.count(1) == 7, "All seven stored on pickup")
	var invalid := data.duplicate(true)
	for count in [1.5, NAN, "2", -1, 10]:
		invalid.caps.pouch[2] = count
		check(not store._valid(invalid, world, session.ledger), "Reject invalid counts")
	invalid.caps.pouch = []
	check(not store._valid(invalid, world, session.ledger), "Reject truncated pouch")
	tap(KEY_I)
	await load_game()
	tap(KEY_ENTER)
	freeze()
	p = world.player
	caps = p.caps
	caps._rolls.seed = 1
	stock = world.inventory
	store = session.saves
	check(caps.snapshot() == data.caps, "Continue retains inventory")
	tap(KEY_I)
	tap(KEY_C)
	tap(KEY_UP)
	tap(KEY_ENTER)
	check(not stock.visible and caps.pouch[Caps.SPEED] == 0 and caps.has(Caps.SPEED), "Enter eats one and returns to walk")
	check(store.latest(world, session.ledger).caps == caps.snapshot(), "Eating saves immediately")
	check(not caps.eat(Caps.SPEED, p), "No duplicate consumption")
	p.position = p.START
	p.keys = {KEY_W: true}
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), p.WALK * 1.3), "Walk speed")
	p.keys[KEY_SHIFT] = true
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), p.SPRINT * 1.3), "Sprint speed")
	p.health.restore(40, 2.)
	p._physics_process(DT)
	check(is_equal_approx(p.velocity.slide(Vector3.UP).length(), p.WALK * p.STUN_SPEED), "Stun overrides speed")
	p.keys.clear()
	tap(KEY_I)
	click(stock._origin + stock.POUCH.get_center() * stock._zoom)
	click(stock._origin + stock._cap_row(Caps.HEAL).get_center() * stock._zoom)
	check(stock.caps_open and stock._cap_cursor == Caps.HEAL, "Mouse selection")
	click(stock._origin + stock.EAT.get_center() * stock._zoom)
	check(not stock.visible and p.health.points == 60 and caps.pouch[Caps.HEAL] == 0, "Click eats Roseheart")
	caps.advance(60., p.health)
	check(not caps.has(Caps.SPEED) and p.health.points == 90, "Speed expires and healing completes")
	# A full pouch leaves the cluster available to eat in place.
	world.clock.elapsed_days += 1.01
	session._physics_process(.1)
	stand(Vector2(0., 27.65), -.13)
	caps.pouch[0] = Caps.STACK
	key(KEY_SHIFT, true)
	tap(KEY_F)
	key(KEY_SHIFT, false)
	check(not cluster(1).is_empty() and not caps.has(0) and caps.pouch[0] == Caps.STACK, "No loss when full")
	tap(KEY_F)
	check(caps.has(0) and not cluster(1) and caps.pouch[0] == Caps.STACK, "Immediate eating still possible")
	if not failures:
		print("PASS pouch, seven powers, keyboard, pointer, migration, expiry, speed, full stack and Continue")
	quit(int(failures > 0))
