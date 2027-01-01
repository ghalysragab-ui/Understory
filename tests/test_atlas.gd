extends SceneTree
const Trade := preload("res://trade.gd")
const Atlas := Trade.Atlas
const Clock := preload("res://environment/forest_clock.gd")
var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1


func _initialize() -> void:
	var book := Trade.new()
	var slots: Array[StringName] = []
	slots.resize(12)
	slots[0] = &"trail_map"
	book.start(slots)
	var cash := book.credits
	var prev := 0
	for n in range(1, Atlas.CAP + 1):
		book.xp = Trade._threshold(n-1)
		check(book.level() == n and book.capacity == 12 + Atlas.pockets(n), "Level %d" % n)
		check(book.limit() == 1000.*Trade.carry_kg(n), "Capacity %d" % n)
		check(book.claim_levels() == Atlas.grant(n) and book.claim_levels() == 0, "One grant per level")
		check(book.valid(book.snapshot(slots)), "Valid reward save")
		prev += Atlas.grant(n)
		if n == 50:
			check(book.capacity == 24 and book.next_xp() > book.xp, "Old cap retains its rewards")
		if n < Atlas.CAP:
			book.xp = book.next_xp() - 1
			check(book.level() == n, "Just below threshold")
	check(book.credits == cash + prev and book.limit() == 110000. and book.breath_max() == 7.5, "All credits and level caps")
	check(book.level() == 65 and book.next_xp() == 0 and book.finish_count() == 8 and book.capacity == 30, "Final level")
	var saved := book.snapshot(slots)
	var forged := saved.duplicate(true)
	forged.xp = 0
	forged.atlas.claimed = 1
	forged.finishes[1] = 7
	check(not book.valid(forged), "No finish above rank")
	saved.xp = 0
	check(not book.valid(saved), "Reject claims above XP")
	saved.erase("atlas")
	check(book.valid(saved), "Pre-atlas")
	var clock := Clock.new()
	var terrain := preload("res://forest/basin.gd").new()
	for route in Atlas.STOPS:
		for stop in route:
			var target: Vector2 = stop[1]
			check(terrain.height_at(target.x, target.y) > 0., "Place marker on land " + stop[0])
	terrain.free()
	var walk := Atlas.new()
	check(not walk.select(6,0) and not walk.select(99,0), "Lock and bounds")
	for pass_id in 2:
		for i in Atlas.ROUTES.size():
			check(walk.select(i,clock.day), "Open %d" % i)
			for j in Atlas.STOPS[i].size():
				var spot := walk.current()
				var action: int = spot[2]
				var dest: Vector2 = spot[1]
				clock.hour = 22. if action == Atlas.MOON else 6.25
				check(Atlas.valid(walk.snapshot()), "Valid stop")
				check(walk.select(-1,clock.day) and walk.select(i,clock.day) and walk.step[i] == j, "Pause")
				walk.advance(.2,clock,dest,true,true,1.)
				check(walk.dwell > 0., "Progress on target")
				walk.advance(.2,clock,dest,false,true,1.)
				check(walk.dwell == 0., "No progress moving")
				walk.advance(.2,clock,dest+Vector2.RIGHT*80.,true,true,1.)
				check(walk.dwell == 0., "No progress away")
				if action in [Atlas.LOW, Atlas.SHOWER, Atlas.MOON, Atlas.SUNRISE]:
					check(not walk.matches(action,false,0.,12.), "Weather or stance matters")
				var stamp := walk.snapshot()
				walk.restore(stamp)
				var result := {}
				for t in 16:
					result = walk.advance(.2, clock, dest, true, true, 1.)
					if result:
						break
				check(not result.is_empty(), "Recorded stop %d of %d" % [j,i])
				if walk.active < 0:
					check(result.first == (pass_id == 0), "Medal once")
					check(result.xp == roundi(Atlas.XP[i]*(.4 if pass_id else 1.)), "Trail XP")
					check(result.credits == roundi(Atlas.PAY[i]*(.4 if pass_id else 1.)), "Trail credits")
				else:
					check(not result.xp and not result.credits, "No premature reward")
			check(walk.done(i) and not walk.select(i,clock.day), "No double pay")
		clock._add_days(1)
	check(walk.count() == 8 and Atlas.valid(walk.snapshot()), "All routes")
	var bad := walk.snapshot()
	bad.step[0] = 3
	check(not Atlas.valid(bad), "Reject a stale cursor")
	bad = Atlas.new().snapshot()
	bad.active = 7
	check(not Atlas.valid(bad), "Reject unopened route")
	var runs := Trade.Deliveries.new()
	for d in 4:
		for i in 3:
			check(runs.available(i,d), "Order ready")
			runs.current = i
			runs.returning = runs.stocked(i)
			check(Trade.Deliveries.valid(runs.snapshot()), "Repeat save")
			var expected := Vector2i(runs.FEES[i],runs.XP[i])
			if d and d%3 == i:
				expected += Vector2i(25,40)
			check(runs.finish(d) == expected and not runs.available(i,d), "Daily delivery")
			check(runs.finish(d) == Vector2i.ZERO, "No duplicate")
	if not errors:
		print("PASS Atlas, %d levels, 26 stops, 8 repeats, 12 daily deliveries and save validation" % Atlas.CAP)
	quit(1 if errors else 0)
