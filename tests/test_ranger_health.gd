extends SceneTree
## Per-member state in isolation, including exact boundaries and Continue.
const Health := preload("res://forest/ranger_health.gd")
const Zones := preload("res://fauna/inner_zones.gd")
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func resume(original: Health) -> Health:
	var saved: Dictionary = bytes_to_var(var_to_bytes(original.snapshot()))
	check(Health.valid(saved), "Invalid snapshot: %s" % saved)
	var copy := Health.new()
	copy.restore(saved)
	saved.hp = -1.
	check(is_equal_approx(copy.hp, original.hp) and copy.left == original.left,
		"Restore must preserve HP and remaining time")
	return copy


func check_old_saves() -> void:
	var legacy := Health.new().snapshot()
	legacy.erase("max_hp")
	for points in [0., 18., 100.]:
		legacy.hp = points
		var state := Health.new()
		state.restore(legacy)
		check(is_equal_approx(state.hp, points * 3.), "Legacy HP fraction")
		check(is_equal_approx(resume(state).hp, points * 3.), "Repeated Continue scaled HP twice")
	legacy.hp = 101.
	check(not Health.valid(legacy), "Invalid legacy HP")
	legacy.merge({"hp": 70., "left": 7., "progress": .2, "loss_rate": .01}, true)
	var active := Health.new()
	active.restore(legacy)
	check(active.hp == 210. and active.left == 7., "Legacy timer and health")
	active.advance(1.)
	check(is_equal_approx(active.hp, 207.) and active.left == 6., "Legacy rate is a fraction")


func _initialize() -> void:
	check_old_saves()
	var ordinary := Health.new()
	var other := Health.new()
	ordinary.apply(20., -1)
	check(ordinary.hp == 280. and ordinary.left == 12., "Ordinary initial effect")
	check(other.hp == 300. and other.left == 0., "Crew members must be independent")
	for color in Zones.FACTORS.size():
		var effect := Health.new()
		effect.apply(20., color)
		var ratio := 4. if color < 3 else 2.
		check(effect.hp == 280. and effect.left > 12., "Color applied twice or timer shortened")
		check(is_equal_approx(effect.snapshot().loss_rate, ratio * ordinary.snapshot().loss_rate),
			"Unexpected rate for color %d" % color)
		effect.advance(3.)
		var copy := resume(effect)
		copy.apply(5., -1)
		check(is_equal_approx(copy.hp, effect.hp - 5.) and copy.left == effect.left
			and copy.snapshot().loss_rate == effect.snapshot().loss_rate, "Ordinary replaced color")
		copy.apply(5., color)
		var fresh := Health.new()
		fresh.apply(30., color)
		check(is_equal_approx(copy.snapshot().loss_rate, fresh.snapshot().loss_rate),
			"Repeated color stacked its rate")
	ordinary.advance(5.)
	var survivor := resume(ordinary)
	survivor.advance(7.)
	var remaining := survivor.hp
	check(remaining < 280. and survivor.left == 0., "Gradual loss stops at 12 seconds")
	survivor.advance(2.)
	ordinary.advance(9.)
	check(is_equal_approx(survivor.hp, remaining + 4.) and is_equal_approx(survivor.hp, ordinary.hp),
		"Only excess time regenerates HP")
	survivor = resume(survivor)
	survivor.advance(200.)
	check(survivor.hp == 300., "Survivor HP must be capped")
	other.apply(320., Zones.YELLOW)
	check(other.hp == 0. and other.left == 0., "Immediate defeat")
	other.advance(8.)
	other.apply(20., 1)
	var defeated := resume(other)
	defeated.advance(86400.)
	check(defeated.hp == 0. and defeated.left == 0., "Elapsed time alone cannot respawn a ranger")
	var delayed := Health.new()
	delayed.apply(299., -1)
	delayed.advance(delayed.left + 300.)
	check(delayed.hp == 0. and delayed.left == 0., "No regeneration after timed defeat")
	var state := defeated.snapshot()
	for bad in [null, [], {}, {"hp": -1.}, {"hp": NAN}, {"hp": 301.}, {"max_hp": 1.}, {"max_hp": null}, {"left": 1.},
			{"left": INF}, {"progress": -1.}, {"orb_active": 1}, {"loss_rate": 1.}]:
		if bad is Dictionary and not bad.is_empty():
			bad = state.merged(bad, true)
		check(not Health.valid(bad), "Accepted invalid state %s" % [bad])
	for invalid in [NAN, INF, -1., 0.]:
		defeated.advance(invalid)
		survivor.apply(invalid, 2)
	check(defeated.snapshot() == state and survivor.hp == 300., "Invalid inputs changed HP")
	if not failures:
		print("PASS individual HP, five timed colors, survivor recovery, persistent defeat and Continue")
	quit(int(failures > 0))
