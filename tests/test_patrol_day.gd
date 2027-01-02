extends "test_ranger_patrols.gd"
## Exercise the calendar transition without advancing the player's real saves.
const SEED := 1027


class Vehicle extends Node3D:
	func visual(group: int) -> Node3D:
		return self if group == 0 else null


func run() -> void:
	var field := Field.new()
	root.add_child(field)
	var patrols := Patrols.new()
	field.add_child(patrols)
	await physics_frame
	await physics_frame
	poses(patrols, field)
	for count in range(1, Patrols.CREW):
		partial(patrols, field, count)
	delayed(patrols, field)
	whole(patrols, field)
	records(patrols, field)
	if not failures:
		print("PASS individual and full patrol rollover, timed defeat, parked car, Continue and old saves")
	quit(int(failures > 0))


func continued(p: Patrols, field: Field) -> void:
	var saved: Dictionary = bytes_to_var(var_to_bytes(p.snapshot()))
	check(Patrols.valid(saved), "Current patrol snapshot rejected")
	p.configure(field, SEED)
	p.restore(saved)


func poses(p: Patrols, field: Field) -> void:
	p.configure(field, SEED)
	p.arrange_car(HERE, Vector3.FORWARD)
	var car := Vehicle.new()
	field.add_child(car)
	car.position = HERE
	p.sync_riders(car)
	var rider: Node3D = p.members(0)[0].art
	check(is_instance_valid(rider) and rider.visible, "Missing seated rig")
	p.pursue(0)
	p.tick(0., HERE)
	check(p.members(0)[0].art == rider and not p.members(0)[0].mounted, "Dismount replaced rig")
	p.apply_points(0, 0, Patrols.MAX_HP, -1)
	p.tick(DT, HERE)
	var fallen: Dictionary = p.members(0)[0]
	check(fallen.art == rider and fallen.art.visible and not fallen.pursuing, "Defeat replaced rig")
	p.next_day(1)
	p.tick(DT, HERE)
	check(p.members(0)[0].art == rider and p.members(0)[0].hp == Patrols.MAX_HP, "Rollover replaced rig")
	car.free()


func partial(p: Patrols, field: Field, count: int) -> void:
	p.configure(field, SEED)
	p.next_day(0)
	p.arrange(HERE, Vector3.FORWARD)
	var first: Dictionary = p.members(0)[0]
	check(is_instance_valid(first.art), "Missing individual rig")
	var car := p._units[0].at
	for i in count:
		p.apply_points(0, i, Patrols.MAX_HP, -1)
		check(not p.vacant(0), "An occupied vehicle became available")
	p.take_car(0)
	check(not p._units[0].taken, "Occupied car transferred")
	p.apply_points(0, 3, 20., 2)
	check(p.members(0)[0].art == first.art, "An individual rig was replaced mid-encounter")
	check(p.condition(1, 0).hp == Patrols.MAX_HP, "A different patrol lost health")
	var left := p.condition(0, 3).left
	check(p.condition(0, 3).hp == Patrols.MAX_HP - 20. and left > 0., "Missing survivor effect")
	continued(p, field)
	p.next_day(0)
	for i in count:
		check(p.members(0)[i].hp == 0., "Same-day Continue revived a member")
	var survivor: Vector3 = p.members(0)[3].position
	p.next_day(1)
	for i in count:
		check(p.members(0)[i].hp == Patrols.MAX_HP and p.condition(0, i).left == 0.,
			"Missing replacement in partial group of %d" % count)
	check(p._units[0].at.is_equal_approx(car) and p.members(0)[3].position == survivor,
		"Partial replacement relocated the patrol")
	check(p.condition(0, 3).hp == Patrols.MAX_HP - 20. and p.condition(0, 3).left == left,
		"Midnight changed a survivor's HP or timer")
	p.apply_points(0, 0, Patrols.MAX_HP, -1)
	continued(p, field)
	p.next_day(1)
	check(p.members(0)[0].hp == 0., "Repeating a saved date granted a second replacement")


func delayed(p: Patrols, field: Field) -> void:
	p.configure(field, SEED)
	p.arrange(HERE, Vector3.FORWARD)
	for i in 3:
		p.apply_points(0, i, Patrols.MAX_HP, -1)
	p.apply_points(0, 3, Patrols.MAX_HP - 1., -1)
	p.tick(p.condition(0, 3).left * .5, HERE)
	check(p.condition(0, 3).hp > 0. and not p.vacant(0), "Vacant before the last timer expired")
	continued(p, field)
	p.tick(p.condition(0, 3).left + DT, HERE)
	check(p.condition(0, 3).hp == 0. and p.vacant(0), "Timed defeat missed the vehicle transition")
	check(Patrols.valid(p.snapshot()), "Timed defeat invalidated a save")
	p.next_day(1)
	check(not p.vacant(0) and p.members(0)[3].hp == Patrols.MAX_HP, "Unclaimed vehicle did not rejoin the crew")


func whole(p: Patrols, field: Field) -> void:
	p.configure(field, SEED)
	p.next_day(0)
	# Use the real route here so a replacement has the entire road to choose from.
	var parked := p._units[0].at
	p.pursue(0)
	for i in Patrols.CREW:
		p.apply_points(0, i, Patrols.MAX_HP, -1)
		check(p.vacant(0) == (i == Patrols.CREW - 1), "Wrong occupancy after member %d" % i)
	check(p.pursuing == -1 and not p.vacant(1), "Incorrect crew cleared")
	continued(p, field)
	p.tick(90., Vector3(800., .5, 0.))
	p.next_day(0)
	check(p.vacant(0) and p._units[0].at.is_equal_approx(parked) and p._units[0].speed == 0.,
		"Unoccupied car moved or reset without a new day")
	p.take_car(0)
	continued(p, field)
	check(p._units[0].taken and not p.vacant(0), "Vehicle became available twice after Continue")
	p.next_day(1)
	var unit := p._units[0]
	var after := unit.at
	check(not p.vacant(0) and not unit.taken and after.distance_to(parked) >= 30.,
		"Whole group missing its vehicle or still at the old location")
	check(after.is_equal_approx(unit.sample(unit.cursor)) and p._dry(p._ground(after)),
		"Replacement car must start on a dry road")
	for person in p.members(0):
		check(person.mounted and person.hp == Patrols.MAX_HP, "Missing new vehicle occupant")
	continued(p, field)
	p.next_day(1)
	check(p._units[0].at.is_equal_approx(after) and not p.vacant(0), "Replacement changed on Continue")


func records(p: Patrols, field: Field) -> void:
	p.configure(field, SEED)
	var saved := p.snapshot()
	var old := saved.duplicate(true)
	old.erase("day")
	for row in old.groups:
		for key in ["conditions", "fallen", "taken", "road"]:
			row.erase(key)
	check(Patrols.valid(old), "Older patrol records must load")
	p.apply_points(0, 0, Patrols.MAX_HP, -1)
	p.restore(old)
	check(p.condition(0, 0).hp == Patrols.MAX_HP and not p.vacant(0), "Old save inherited a defeat")
	for patch in [{"conditions": []}, {"fallen": []}, {"fallen": PackedVector3Array([HERE])},
			{"taken": 1}, {"taken": true}, {"road": Patrols.COUNT}]:
		var bad := saved.duplicate(true)
		bad.groups[0].merge(patch, true)
		check(not Patrols.valid(bad), "Invalid crew data accepted: %s" % [patch])
	saved.groups[0].conditions[0].hp = NAN
	check(not Patrols.valid(saved), "Nonfinite crew HP accepted")
	var wrong_day := p.snapshot()
	wrong_day.day = "tomorrow"
	check(not Patrols.valid(wrong_day), "Invalid calendar date accepted")
