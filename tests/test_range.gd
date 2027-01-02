extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tests/test_range.gd
## Fixed seeds compare layouts and hearing in the same physical terrain.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Wildlife := preload("res://fauna/wildlife.gd")
const SEED := 61283
var world
var player
var wild: Wildlife
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures < 12:
			push_error(label)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	player._input(event)


func run() -> void:
	world = load("res://walk.tscn").instantiate()
	wild = world.wildlife
	wild.population_seed = SEED
	root.add_child(world)
	player = world.player
	wild.set_physics_process(false)
	world.clock.set_hour(12.)
	world.weather.set_process(false)
	world.weather.rain = 0.
	world.weather.breeze.strength = 0.
	await physics_frame
	await physics_frame
	wild._stream(player.position, world.clock.day)
	check(not wild.active.is_empty(), "No starting residents")
	check(wild.guests.is_empty(), "No staged residents in a fresh game")
	var previous := living()
	check_layout()
	for animal in wild.active:
		var p := Vector2(animal.position.x, animal.position.z)
		check(p.distance_to(Vector2(0., 31.)) >= 12., "Animal inside landing buffer")
		if not animal.branches:
			check(animal._acceptable(animal.position), "Initial habitat unsafe")
			check(not animal._blocked(animal.position), "Initial animal overlaps solid")
	test_hearing()
	var initial_sites := {}
	for site in wild._awake:
		if site.residents.is_empty():
			continue
		if site.residents[0].branches:
			continue
		initial_sites[site] = []
		for animal in site.residents:
			# Use a distinctive hunger value so a fresh spawn at the
			# same location cannot satisfy a continuity check.
			animal._hunger = 0.12 + float(animal.rank_in_party) * 0.04
			initial_sites[site].append([animal.position, animal.young, animal.size, animal._hunger])
	var distant := 0
	for direction in [Vector2.ONE, Vector2(-1., 1.), -Vector2.ONE, Vector2(1., -1.)]:
		await visit_corner(direction)
		previous = await stream(previous)
		distant += previous.size()
	check(distant > 0, "No live animal in any distant corner")
	# A remote stretch of the trail north of the eastern pond exercises
	# ordinary, full-radius streaming away from the map boundaries.
	player.set_flight(true)
	player.position = Vector3(686., 32., -734.)
	await land(Vector2(686., -734.))
	previous = await stream(previous)
	check(not previous.is_empty(), "No resident near the distant pond")
	check_scuff()
	check(wild.get_child_count() < 80, "Old bodies still live in forest")
	player.recover()
	world.stream_ground(player.position)
	await physics_frame
	var returned := await stream(previous)
	check(not returned.is_empty(), "No returning residents")
	check(
		world.outlying.is_empty() and world.litter.patches.is_empty(), "Outlying stands retained on return"
	)
	for site in initial_sites:
		var before: Array = initial_sites[site]
		check(site.residents.size() == before.size(), "Changed family size after same-day return")
		for i in mini(before.size(), site.residents.size()):
			var saved: Array = before[i]
			var a = site.residents[i]
			check(a.position.distance_to(saved[0]) < 0.02, "Ground resident moved during unload")
			check(a.young == saved[1] and a.size == saved[2], "Changed age or body on return")
			check(a._hunger == saved[3], "Reset feeding history on return")
			if i > 0:
				check(
					a.leader == site.residents[0] and a.party == a.leader.party, "Lost companions on return"
				)
	check_surface()
	check_pursuit()
	if failures == 0:
		print("PASS safe random layouts, hearing, cached terrain, extended pursuit range, alarm continuity, corner landings and return")
	quit(1 if failures else 0)


func check_layout() -> void:
	var original := PackedVector3Array()
	for site in wild.sites:
		original.append(site.anchor)
	for value in [SEED, SEED + 1]:
		var other := Wildlife.new()
		other.forest = world
		other.population_seed = value
		other._layout()
		var comparison := PackedVector3Array()
		for site in other.sites:
			check(Vector2(site.anchor.x, site.anchor.z - 31.).length() >= 18., "Site inside landing buffer")
			comparison.append(site.anchor)
		check((original == comparison) == (value == SEED), "Seed does not control site layout")
		other.voices.free()
		other.free()


func living() -> Array[int]:
	var ids: Array[int] = []
	for animal in wild.active:
		check(animal.is_inside_tree() and animal.rig.is_visible_in_tree(), "Missing live rig")
		check(animal.position.distance_to(player.position) <= 58.1, "Distant active animal")
		ids.append(animal.get_instance_id())
	print("Live rigs ", ids.size(), " at ", player.position)
	return ids


# Find dry unobstructed footfall positions. Use a live resident, its own
# hearing sensitivity, actual key events and the normal footfall dispatcher.
# No visual scans or scent samples occur between the four trials.
func test_hearing() -> void:
	var listener: Animal
	var points := PackedVector3Array()
	for animal in wild.active:
		if animal.branches or animal.kind in H.BANK:
			continue
		points.clear()
		var radius: float = wild.STEP_GAIN.soil * H.HEAR[animal.kind] * animal.temper
		for fraction in [0.12, 0.45, 0.78, 1.45]:
			for i in 32:
				var offset := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 32.) * radius * float(fraction)
				var p := animal._floor(animal.position + offset)
				if world.surface_at(p) != "soil" or animal._occluded(animal._ear(), p + Vector3.UP * 0.18):
					continue
				if animal.position.distance_to(p) < radius * fraction * 1.24:
					points.append(p)
					break
		if points.size() == 4:
			listener = animal
			break
	if not listener:
		check(false, "No controlled hearing site")
		return
	for gait in 4:
		player.clear_keys()
		key(KEY_W)
		if gait < 2:
			key(KEY_C)
		if gait in [1, 3]:
			key(KEY_SHIFT)
		var heard := 0
		for i in points.size():
			listener._rest()
			listener.awareness.clear()
			wild.footfall(points[i], "soil")
			# A quiet step has a smaller urgent range. A single low sprint
			# at 45% of walking range and a walk at 78% prompt a glance.
			var glance := listener.awareness.pausing(listener)
			var noticed := listener.state == Animal.WATCH or glance
			var weak := (gait == 1 and i == 1) or (gait == 2 and i == 2)
			check(glance == weak, "Unexpected weak footfall at gait %d, band %d" % [gait, i])
			heard += int(noticed)
			check(noticed == (i <= gait), "Gait %s at distance band %s" % [gait, i])
		print(H.IDS[listener.kind], " heard ", heard, " of 4 steps at gain ", player.noise_gain())
	player.clear_keys()


func visit_corner(direction: Vector2) -> void:
	player.set_flight(true)
	player.camera.rotation.x = 0.
	player.position = Vector3(direction.x * 5998., 32., direction.y * 5998.)
	key(KEY_D if direction.x > 0. else KEY_A)
	key(KEY_S if direction.y > 0. else KEY_W)
	key(KEY_SHIFT)
	player._physics_process(0.25)
	var corner := direction * 6000.
	check(Vector2(player.position.x, player.position.z) == corner, "Flight clamp")
	player.clear_keys()
	await land(corner)


func land(destination: Vector2) -> void:
	world.stream_ground(player.position)
	await physics_frame
	check(not world.outlying.is_empty(), "No stand streamed")
	player.set_flight(false)
	for i in 18:
		await physics_frame
	check(player.is_on_floor(), "Unsupported after landing")
	check(
		Vector2(player.position.x, player.position.z).distance_to(destination) < 7., "Sent back to landing"
	)
	check(world.ground.size() < 60, "Terrain tile count unbounded")


func stream(before: Array[int]) -> Array[int]:
	wild._physics_process(1. / 30.)
	await process_frame
	await process_frame
	for id in before:
		check(not is_instance_id_valid(id), "Travel retained distant rig")
	return living()


func check_scuff():
	var litter = world.litter
	for patch in litter.patches.values():
		for pos: Vector2 in patch._centers:
			var foot: Vector3 = patch._on_ground(pos, 0.)
			if foot.distance_to(player.position) > 30.:
				continue
			check(litter.density_at(pos) > 0., "Missing food signal in remote litter")
			litter.footfall(foot, Vector3.FORWARD * player.WALK)
			if not patch._airborne.is_empty():
				litter.advance(0.7)
				check(patch._airborne.is_empty(), "Remote leaf never settled")
				print("Loose leaf at ", foot)
				return
	check(false, "No contact on distant trail")


func check_surface():
	check(world._samples.size() == world.ground.size(), "Samples outlasted a ground tile")
	var actor := Animal.new()
	actor.forest = world  # Reference calculation without the cached tile path.
	for key in world.ground:
		check(world._samples.has(key), "Missing loaded tile samples")
		var corner: Vector2 = Vector2(key) * world.TILE
		for offset in [Vector2.ZERO, Vector2(.36, .07), Vector2(11.51, 8.93), Vector2(23.85, 23.99)]:
			var p: Vector2 = corner + offset
			var q := Vector3(p.x, 7., p.y)
			check(world.surface_point(q) == actor._floor(q), "Cached ground changed at %s" % q)
	var outside := Vector3(-681.21, 0., 777.74)
	check(world.surface_point(outside) == actor._floor(outside), "Unloaded ground changed")
	actor.free()


func check_pursuit():
	var a: Animal
	for candidate in wild.active:
		# Independent adults can have an empty social group. The site is
		# what unloads and returns, so it must have exactly one resident.
		if not candidate.branches and not candidate.swimmer and wild._homes[candidate].residents.size() == 1:
			a = candidate
			break
	if not a:
		check(false, "Missing solitary ground animal for alarm test")
		return
	var start := a.position
	var site := wild._homes[a]
	var identity := a.life
	var day: int = world.clock.day
	a._notice(start + Vector3.RIGHT, false, true)
	var memory := a._memory
	var threat := a._threat
	wild._stream(start + Vector3.RIGHT * 76., day)
	check(a in wild.active and a.visible, "Encounter vanished at 76 metres")
	wild._stream(start + Vector3.RIGHT * 112., day)
	check(not a.visible and a in site.residents and a not in wild.active, "Missing dormant buffer")
	wild._seconds += .6
	wild._stream(start, day)
	check(a in wild.active and is_equal_approx(a._memory, memory - .6), "Alarm lost while dormant")
	a.tracked = true
	wild._stream(start + Vector3.RIGHT * 165., day)
	check(a in site.residents and a.visible and a in wild.active, "Active bleeding beyond the sleep radius")
	check(not a.is_queued_for_deletion(), "No pending disappearance")
	a.tracked = false
	wild._stream(start + Vector3.RIGHT * 128., day)
	check(site.residents.is_empty() and a.is_queued_for_deletion(), "Unbounded retention")
	wild._seconds += .6
	wild._stream(start, day)
	check(site.residents.size() == 1, "Lost resident after return")
	if site.residents.is_empty():
		return
	var back := site.residents[0]
	check(back.life == identity and back != a, "Wrong individual after unloading")
	check(back._threat == threat and back.state == Animal.WATCH, "Forgot pursuit across unloading")
	check(is_equal_approx(back._memory, memory - 1.2), "Changed alarm duration after return")
	wild._stream(start + Vector3.RIGHT * 112., day)
	wild._seconds += memory * 2.
	wild._stream(start, day)
	check(back.state == Animal.REST and back._memory == 0., "Alarm persisted indefinitely")
