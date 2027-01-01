extends "test_market.gd"
## Reuse the real ledger and specimen fixtures. No player slots are accessed.
const Marks := Trade.BloodMarks
const Bleeding := Trade.Bleeding
const DRY := {"rain": 0.}


class Shower:
	extends Node

	func rain_at(p: Vector2) -> float:
		return 1. if p.x > 0. and p.y < 0. else 0.


func _initialize() -> void:
	local_rain()
	save_and_resume()
	old_paths()
	health()
	pressure()
	if not errors:
		print("PASS individual drops, local rain, recovery, save migration and bounded history")
	quit(1 if errors else 0)


func local_rain() -> void:
	var pool := Marks.new()
	var weather := Shower.new()
	pool.deposit(Vector3(-2, 1, -4), Vector3.ZERO, true, .2, 1)
	pool.age(weather, 30.)
	pool.deposit(Vector3(2, 1, -4), Vector3.FORWARD, false, .6, 2)
	pool.deposit(Vector3(2, 1, 4), Vector3.RIGHT, false, .6, 3)
	pool.age(weather, 179.)
	check(pool.marks.size() == 3 and pool.marks[1].left == 2., "Storm affects only the wet corner")
	pool.age(weather, 1.)
	check(pool.marks.size() == 2 and pool.marks[0].seed == 1 and pool.marks[1].seed == 3,
		"Later wet drop expires first at 180 seconds")
	pool.age(weather, 149.)
	check(pool.marks.size() == 2 and pool.marks[0].left == 1., "First dry drop at 359 seconds")
	pool.age(weather, 1.)
	check(pool.marks.size() == 1 and pool.marks[0].left == 30., "First dry drop alone expires at 360")
	pool.age(weather, 30.)
	check(pool.marks.is_empty(), "Second dry drop lives the extra thirty seconds")
	pool.deposit(Vector3(3, 0, 5), Vector3.RIGHT, false, .5, 4)
	pool.deposit(Vector3(0, 0, 31), Vector3.ZERO, true, .5, 5)
	check(pool.marks.size() == 1 and is_equal_approx(pool.marks[0].at.y, .56),
		"Submerged ground stays clear and landing contacts lie on the boards")
	weather.free()
	print("Staggered drop expiry times in seconds 210 (local rain), 360 and 390 (dry)")


func save_and_resume() -> void:
	var book := ledger()
	book.blood.deposit(Vector3(-7, 1, -4), Vector3(1, 4, 3), true, .22, 43)
	book.blood.age(DRY, 240.)
	book.blood.deposit(Vector3(2, 1, -4), Vector3.ZERO, false, .8, 65535)
	book.blood.marks[0].frame = Transform3D.IDENTITY
	var saved: Dictionary = bytes_to_var(var_to_bytes(book.snapshot(book.slots)))
	check(book.valid(saved), "Valid serialized ground marks without an active encounter")
	var copy := Trade.new()
	copy.restore(saved, [])
	check(copy.blood.snapshot() == saved.blood_marks, "Age, shape, direction and intensity round-trip")
	check(not copy.blood.marks[0].has("frame") and copy.blood.marks[0].minor, "Transform is transient")
	copy.blood.age(DRY, 120.)
	check(copy.blood.marks.size() == 1 and copy.blood.marks[0].left == 240., "Continue keeps the age gap")
	check(book.blood.marks.size() == 2, "Restored marks do not mutate another walk")
	for bad in [[], PackedVector4Array([Vector4.ZERO]), PackedVector4Array([Vector4.ONE, Vector4.ZERO])]:
		check(not book.valid(saved.merged({"blood_marks": bad}, true)), "Reject malformed mark data")
	for invalid in [NAN, INF, -1., 0., 361.]:
		var bad: PackedVector4Array = saved.blood_marks.duplicate()
		bad[0].w = invalid
		check(not book.valid(saved.merged({"blood_marks": bad}, true)), "Reject corrupted expiry")


func old_paths() -> void:
	var book := ledger()
	var points := PackedVector3Array([Vector3(3, 1, 2), Vector3(4, 1, 5)])
	for i in 3:
		book.tracks.append({"item": row(H.HOG, 137 + i), "at": points[1], "points": points,
			"left": [29., 0., 8.][i], "wear": .2, "progress": .3 if i == 2 else 1., "ready": i != 2})
	var old := book.snapshot(book.slots)
	old.erase("blood_marks")
	check(book.valid(old), "Pre-update ledger is valid")
	var copy := Trade.new()
	copy.restore(old, [])
	var marks := copy.blood.marks
	check(marks.size() == 4, "Expired paths stay gone")
	check(marks[0].left == 180. and marks[2].left == 360., "Preserve a half-faded path and active contacts")
	check(copy.tracks[0].points.is_empty() and copy.tracks[2].points.size() == 1,
		"Keep only the last live contact for spacing")
	copy.blood.age(DRY, 15.)
	var next := copy.snapshot(copy.slots)
	check(copy.valid(next), "Migrated save passes validation")
	copy.restore(next, [])
	check(copy.blood.marks.size() == 4 and copy.blood.marks[0].left == 165.,
		"A second Continue does not renew or duplicate the old path")


func health() -> void:
	var ordinary := {"progress": .8, "item": {"kind": H.HOG}}
	var orb := {"progress": .8, "item": {"kind": H.HOG}}
	Bleeding.begin(ordinary, 0., 0.)
	Bleeding.begin(orb, 0., 0., 1.)
	check(is_equal_approx(ordinary.loss_rate * 2., orb.loss_rate), "Only normal bleeding is halved")
	check(ordinary.health == orb.health and ordinary.left == 12., "Independent duration and direct change")
	Bleeding.advance(ordinary, 5.)
	ordinary = bytes_to_var(var_to_bytes(ordinary))
	check(ordinary.left == 7. and Bleeding.valid(ordinary), "Continue keeps the shortened countdown")
	var initial: float = orb.health
	Bleeding.advance(orb, orb.left * .5)
	check(orb.health > 0. and orb.health < initial, "Gradual change before collapse")
	var resumed: Dictionary = bytes_to_var(var_to_bytes(orb))
	Bleeding.advance(resumed, resumed.left)
	check(resumed.health == 0. and resumed.left == 0., "Health can reach zero after Continue")
	Bleeding.advance(ordinary, ordinary.left + 1.)
	var remaining: float = ordinary.health
	Bleeding.advance(ordinary, 120.)
	check(remaining > 0. and ordinary.health == remaining, "Normal bleeding stops with HP left")
	var close := {"progress": .99, "item": {"kind": H.HOG}}
	Bleeding.begin(close, 0., 0.)
	check(close.left < 12., "HP may still run out before the recovery window closes")
	Bleeding.advance(close, 13.)
	check(close.health == 0., "A lethal loss cannot be reversed")
	var mixed := {"progress": .1, "item": {"kind": H.HOG}}
	Bleeding.begin(mixed, 0., 0.)
	Bleeding.advance(mixed, 1.)
	mixed.progress = .2
	Bleeding.begin(mixed, .1, 0., 2.)
	Bleeding.advance(mixed, 1.)
	mixed = bytes_to_var(var_to_bytes(mixed))
	var left: float = mixed.left
	var rate: float = mixed.loss_rate
	var hp: float = mixed.health
	check(left > 12. and mixed.orb_active and Bleeding.valid(mixed), "Orb overrides normal timer across Continue")
	mixed.progress = .25
	Bleeding.begin(mixed, .2, 0.)
	check(is_equal_approx(mixed.health, hp - .05) and mixed.left == left and mixed.loss_rate == rate,
		"An ordinary event cannot erase, refresh or stack a live orb")
	# Older timed saves did not identify the color. Preserve the existing
	# rate and remaining time instead of applying the new cap in midwalk.
	var unlabelled := {"progress": .2, "health": .75, "left": 26., "loss_rate": .01}
	check(Bleeding.valid(unlabelled), "Previous timed state remains valid")
	Bleeding.advance(unlabelled, 3.)
	check(unlabelled.left == 23. and is_equal_approx(unlabelled.health, .72), "Keep an earlier timed effect")
	for score in [.3, .7]:
		var legacy := {"progress": score, "left": 7.}
		Bleeding.advance(legacy, 6.)
		check(legacy.health > 0. and legacy.left == 1., "Preserve the old countdown")
		Bleeding.advance(legacy, 1.)
		check((legacy.health > 0.) == (score < .57), "Preserve the old outcome")
	for bad in [{"health": INF}, {"health": -.1}, {"loss_rate": -1.}, {"loss_rate": NAN}, {"orb_active": 1}]:
		check(not Bleeding.valid(ordinary.merged(bad, true)), "Reject invalid health data")


func pressure() -> void:
	var pool := Marks.new()
	for i in Marks.LIMIT + 17:
		pool.deposit(Vector3(i, 1, 5), Vector3.RIGHT, false, .7, i)
	check(pool.marks.size() == Marks.LIMIT and pool.marks.front().seed == 17, "Delete the oldest first")
	var packed := pool.snapshot()
	check(Marks.valid(packed), "Full history survives saving")
	print("Full mark history ", pool.marks.size(), " contacts, ", var_to_bytes(packed).size(), " bytes")
	packed.append_array(packed.slice(0, 2))
	check(not Marks.valid(packed), "Reject excess marks")
	pool.age(DRY, 360.)
	check(pool.marks.is_empty(), "All expired slots released")
