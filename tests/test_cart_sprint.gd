extends "test_hauling.gd"
## Exercise real sprint input, cargo, floor checks and cart motion in the walk.
## Use --fixed-fps 30 and append -- --capture with a display for HUD proofs.


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 5:
		await physics_frame
	var book: Trade = session.ledger
	var haul = session.haul
	var p = world.player
	tap(KEY_Z)
	check(book.pushing and haul.can_sprint(), "Take the starter barrow")
	key(KEY_W, true)
	var start: Vector3 = p.position
	var old_cart := book.cart_at
	for i in 8:
		await physics_frame
	check(is_equal_approx(p.velocity.z, -2.8) and p.stamina == 1., "Ordinary push preserves stamina")
	key(KEY_SHIFT, true)
	tap(KEY_SPACE)
	for i in 10:
		await physics_frame
	var quick: float = -p.velocity.z
	check(quick > haul.speed_limit() and quick < p.SPRINT, "Push sprint between walk and foot sprint")
	check(is_equal_approx(quick, haul.speed_limit(true)) and p.stamina < 1., "Empty sprint consumes stamina")
	check(book.cart_at.z < old_cart.z - .6 and p.position.z < start.z - .6, "Both cart and player moved")
	check(p.is_on_floor() and p.noise_gain() > 1., "Heavy footfalls, no jumping")
	book.tracks.append({"at":book.cart_at, "item":specimen(H.HOG, 138000.), "ready":true, "loaded":true,
		"points":PackedVector3Array(), "progress":1., "wear":0., "left":0.})
	haul.refresh()
	p.stamina = .68
	for i in 8:
		await physics_frame
	var loaded: float = -p.velocity.z
	check(loaded < quick and loaded > haul.speed_limit(), "Loaded sprint speed")
	check(p.stamina < .68 and haul.sprint_seconds() < 12., "Load increases effort")
	check(book.cart_count() == 1 and book.pushing, "Load stays aboard")
	panel._refresh = 0.
	await shot("rolling", "sprint")
	# Cross the exact exhaustion boundary in motion.
	p.stamina = .0001
	for i in 4:
		await physics_frame
	check(p.exhausted and p.stamina == 0., "Winded with barrow")
	check(is_equal_approx(-p.velocity.z, haul.speed_limit()), "Falls back to ordinary push")
	check(book.pushing and is_equal_approx(p.noise_gain(),1.), "Cart remains engaged, walk gait")
	key(KEY_W,false)
	p.stamina = .19
	panel._refresh = 0.
	await shot("rest", "sprint")
	key(KEY_SHIFT,false)
	tap(KEY_Z)
	check(not book.pushing and p.exhausted, "Parking cannot clear fatigue")
	if not failures:
		print("PASS cart sprint %.2f m/s empty, %.2f m/s loaded, walking fallback, cargo and handoff" % [quick,loaded])
	quit(int(failures > 0))
