extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_river_families.gd
const Family := preload("res://fauna/river_families.gd")
const River := preload("res://fauna/river_life.gd")
const Notes := preload("res://fauna/river_notes.gd")
const Shoals := Notes.Schools
var errors := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		if errors < 10:
			push_error(label)
		errors += 1


func inheritance(kind: int):
	var dam := Family.founder(kind, 13, true) as Family
	var sire := Family.founder(kind, 82, false) as Family
	var young := Family.brood(dam, sire, 3, 0., 0.) as Family
	young.female = true
	check(Family.brood(young, sire, 0, 0., 0.) == null, "Immature animal cannot breed")
	check(Family.brood(dam, dam, 0, 0., 0.) == null, "Needs a pair")
	var small: Family
	var big: Family
	for scale in [.96, 1.04]:
		dam.adult_scale = scale
		sire.adult_scale = scale
		var child := Family.brood(dam, sire, 3, 0., 0.) as Family
		var previous := 0.
		for i in 101:
			child.advance(Family.GROW[kind] * i / 100.)
			var size := child.adult_scale * child.growth()
			check(size > previous and size <= child.adult_scale, "Adult size is the peak")
			previous = size
		if scale < 1.:
			small = child
		else:
			big = child
	check(big.adult_scale > small.adult_scale, "Parents influence inherited size")
	var almost := Family.brood(dam, sire, 3, 0., .97 * Family.GROW[kind]) as Family
	check(almost.progress < 1. and almost.growth() * almost.adult_scale > small.adult_scale, "Age classes overlap")
	var old := big.individual
	big.advance(big.next_birth)
	check(big.individual != old and big.progress == 0., "Later sibling")
	big.advance(783.21)
	var resumed := Family.brood(dam, sire, 3, 0., 783.21) as Family
	check(big.individual == resumed.individual and big.adult_scale == resumed.adult_scale, "Direct time skip")
	check(big.progress == resumed.progress, "Elapsed days reproduce maturity")


func pods(world):
	var river: River = world.river_life
	var z: float = world.BENDS[0]
	var eye := Vector3(world.river_x(z), 0., z)
	river._stream(eye)
	var dam := river.active[2]
	var bull := river.active[0]
	var calf := river.active[3]
	var line := calf.family
	var previous := line.individual
	check(calf.mother == dam and dam.family.female and not bull.family.female, "Resident parents")
	check(line.mother_id == dam.family.individual and line.father_id == bull.family.individual, "Pod ancestry")
	check(is_equal_approx(line.mother_scale, dam.rig.scale.y) and is_equal_approx(line.father_scale, bull.rig.scale.y), "Visible parent builds")
	var smaller := calf.rig.scale.y
	world.clock.elapsed_days = line.born + .97 * Family.GROW[Family.HIPPO]
	river._stream(eye)
	check(calf.young and calf.rig.scale.y > smaller and calf.rig.scale.y < line.adult_scale, "Live calf growth")
	river._territory(calf.position, true)
	check(calf.state == River.REST, "No aggressive calf")
	world.clock.elapsed_days += 1.
	river._stream(eye)
	check(not calf.young and not calf.mother and not calf.rig.juvenile, "Independent adult")
	check(is_equal_approx(calf.rig.scale.y, line.adult_scale) and line.individual == previous, "Stable adult")
	world.clock.elapsed_days = line.next_birth + .7
	river._stream(eye)
	check(calf.young and calf.mother == dam and line.individual != previous, "Next sibling follows mother")
	river._stream(Vector3(3000., 0., -3000.))
	river._stream(eye)
	var again := river.active[3]
	check(again.family.individual == line.individual and again.family.progress == line.progress, "Rejoin after streaming")
	check(again.family.adult_scale == line.adult_scale, "Still the same build")
	var z2: float = river.crocodiles(world.wildlife.population_seed, world.clock.day).values()[0]
	eye = Vector3(world.river_x(z2), 0., z2)
	river._stream(eye)
	var croc := river.active[0]
	check(not croc.hippo, "Nile crocodile")
	world.clock.elapsed_days = croc.family.next_birth + .2
	river._stream(eye)
	croc.appetite = 1.
	river._cooldown = 0.
	river._territory(croc.position, true)
	river._feed(croc)
	check(croc.young and croc.state == River.REST and croc.rig.scale.y < .6, "Hatchling is harmless")
	check(river.risk_at(croc.position) == 0., "Juveniles do not cause alerts")
	world.clock.elapsed_days += Family.GROW[Family.NILE]
	river._stream(eye)
	check(not croc.young and is_equal_approx(croc.rig.scale.y, croc.family.adult_scale), "Crocodile maturation")


func shoal(world, kind: int):
	var schools := Shoals.new()
	schools._world = world
	var at := Vector3(world.river_x(355.), 0., 355.)
	var key := Vector2i(kind - 1, 25)
	var depth: float = -world.surface_point(at).y
	world.clock.elapsed_days = 0.
	schools._add_school(key, kind, at, depth)
	var group := schools._schools[key]
	check(not group.members.is_empty(), "Open channel has enough depth")
	if group.members.is_empty():
		schools.free()
		return
	var size := group.members.size()
	var f := group.members[0]
	var id := f.family.individual
	var birth := f.family.next_birth
	schools._remove(f)
	schools._grow(group, birth - .001)
	check(f not in group.members, "A captured fish stays gone before the next spawning")
	schools._grow(group, birth)
	check(f in group.members and group.members.size() == size, "Brood fills the vacancy")
	check(id != f.family.individual and f.family.progress == 0., "Fresh fry")
	var notes := Notes.new()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = f.position + Vector3(.02, .06, .12)
	camera.look_at(f.position)
	var pages := {}
	for i in 4:
		notes.watch(camera, schools, [], pages, 3, .12)
	check(pages.has(Notes.IDS[kind]) and pages[Notes.IDS[kind]].young, "Fry journal entry")
	camera.free()
	schools._grow(group, birth + Family.GROW[kind] * .5)
	var half := f.size
	check(half < Shoals.LENGTH[kind] * f.family.adult_scale, "Growing fish")
	var other := Shoals.new()
	other._world = world
	world.clock.elapsed_days = birth + Family.GROW[kind] * .5
	other._add_school(key, kind, at, depth)
	check(other.fish[0].family.individual == f.family.individual and other.fish[0].size == half, "Reloaded fry")
	schools._grow(group, birth + Family.GROW[kind] + .001)
	check(f.size > half and is_equal_approx(f.size, Shoals.LENGTH[kind] * f.family.adult_scale), "Adult fish")
	check(schools._clear(f.position, f.size), "Grown fish fits the channel")
	other.free()
	schools.free()


func run():
	for kind in 5:
		inheritance(kind)
	var world = load("res://walk.tscn").instantiate()
	world.wildlife.population_seed = 61283
	root.add_child(world)
	pods(world)
	for kind in 3:
		shoal(world, kind)
	if not errors:
		print("PASS all five river lineages, growth, paired inheritance, harmless young and returning families")
	quit(1 if errors else 0)
