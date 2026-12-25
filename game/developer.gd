extends Label
## In-session tools only. The calendar and residents use the normal game code.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const LIMIT := 24
var names := [
	"African giant shrew",
	"Jackson’s mouse",
	"Giant pouched rat",
	"Böhm’s bush squirrel",
	"Black guineafowl",
	"Hadada ibis",
	"Brush-tailed porcupine",
	"Casqued hornbill",
	"Peters’ duiker",
	"Red river hog",
	"Striped grass mouse",
	"Gosling’s water rat",
	"Great blue turaco",
	"Congo peafowl",
	"Tiger heron",
	"Yellow-backed duiker",
	"Pel’s fishing owl",
	"Forest buffalo",
	"Bongo",
	"Okapi",
	"Blue duiker",
	"Water chevrotain",
	"Sitatunga",
	"Giant forest hog",
	"African civet",
	"Servaline genet",
	"Marsh mongoose",
	"African golden cat",
	"Giant pangolin",
	"Forest elephant",
	"Plumed guineafowl",
	"Olive ibis",
	"Greater cane rat",
	"Alexander’s cusimanse",
	"Black-fronted duiker",
	"Bay duiker",
	"Black-casqued hornbill",
	"L’Hoest’s monkey",
	"Chimpanzee",
	"Leopard",
	"White-bellied duiker",
	"Giant forest genet",
	"African linsang",
	"White-bellied pangolin",
	"Mantled guereza",
	"Angola colobus",
	"Red-tailed monkey",
	"Blue monkey",
	"De Brazza’s monkey",
	"Owl-faced monkey",
	"Olive baboon",
	"Grey-cheeked mangabey",
	"Central African potto",
	"Hammer-headed bat",
	"Straw-coloured fruit bat",
	"Egyptian fruit bat",
	"Franquet’s epauletted fruit bat",
	"Forest giant squirrel",
	"Red-legged sun squirrel",
	"Derby’s anomalure",
	"Congo white-toothed shrew",
	"Dent’s shrew",
	"Hildegarde’s shrew",
	"Latona shrew",
	"Hero shrew",
	"Chestnut climbing mouse",
	"Congo forest mouse",
	"Thomas’s rope squirrel",
	"Eastern rainforest thicket rat",
	"Lorrain dormouse",
	"Beaded wood mouse",
	"Little wood mouse",
	"Stella wood mouse",
	"Dudu’s brush-furred rat",
	"Yellow-bellied brush-furred rat",
	"Big-eared swamp rat",
	"African pygmy mouse",
	"Rufous-nosed rat",
	"Misonne’s soft-furred mouse",
	"Verschuren’s soft-furred mouse",
	"Black rat",
	"Target rat",
	"White-thighed hornbill",
	"Trumpeter hornbill",
	"Crowned eagle",
	"Palm-nut vulture",
	"African fish eagle",
	"Spot-breasted ibis",
	"Goliath heron",
	"Purple heron",
	"Saddle-billed stork",
	"African woolly-necked stork",
	"African darter",
	"Gaboon viper",
	"Ornate water snake",
	"Angola green snake",
	"Owen’s chameleon",
	"Boulenger’s pygmy chameleon",
	"Striped skink",
	"Nile monitor",
	"African rock python",
	"Jameson’s mamba",
	"Forest hinge-back tortoise",
	"Forest cobra",
	"African softshell turtle",
	"Boulenger’s dwarf clawed frog",
	"Peters’ clawed frog",
	"Congolese clawed frog",
	"Forest puddle frog",
	"Equatorial banana frog",
	"Four-lined banana frog",
	"Smooth banana frog",
	"Lang’s reed frog",
	"Flat-headed reed frog",
	"Ross’s reed frog",
	"Christy’s tree frog",
	"Millson’s tree frog",
	"Variable squeaker",
	"Large-headed Epulu barb",
	"Tail-striped barb",
	"Mawambi barb",
	"Long-dorsal barb"
]
var enabled := false
var world
var flying: bool:
	get:
		return world.player.flying
var cycling: bool:
	get:
		return world.clock.cycling
var hour: float:
	get:
		return world.clock.hour
var month: int:
	get:
		return world.clock.month
var temperature: float:
	get:
		return world.weather.temperature
var automatic_temp: bool:
	get:
		return world.weather.automatic_temp
var count: int:
	get:
		return world.wildlife.guests.size()
var _random := RandomNumberGenerator.new()


func setup(forest):
	world = forest
	_random.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	position += Vector2(22, -50)
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Color("ffe8a5"))
	add_theme_constant_override("outline_size", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	set_process(false)


func _process(_dt):
	visible = enabled and not world.inventory.visible
	if visible:
		var hint := "F  Fly" if not flying else "F  Land    Space  Up    C  Down    Shift  Fast"
		text = "Developer    ·    %.1f °C    ·    %s    ·    I  Tools" % [temperature, hint]


func set_enabled(on: bool):
	if on == enabled:
		return
	if not on:
		set_flight(false)
		clear_spawned()
		auto_temperature()
	enabled = on
	set_process(enabled)
	visible = on and not world.inventory.visible


func set_flight(on: bool):
	if enabled and flying != on:
		world.player.set_flight(on)


func set_month(m: int):
	if enabled:
		world.clock.set_month(m)
		if not world.weather.automatic:
			world.weather.toggle_auto()
		world.weather.refresh_forecast()


func set_hour(h: float):
	if enabled:
		world.clock.set_hour(h)
		world.weather.refresh_forecast()


func set_cycling(on: bool):
	if enabled and cycling != on:
		world.clock.toggle_cycle()


func set_temperature(c: float):
	if enabled:
		world.weather.set_temperature(c)


func auto_temperature():
	if enabled:
		world.weather.auto_temperature()


func clear_spawned():
	if not enabled:
		return
	var animals = world.wildlife
	for guest in animals.guests:
		animals.active.erase(guest)
		guest.queue_free()
	animals.guests.clear()
	animals.clear_remains()


func _room(animal: Animal) -> bool:
	var radius: float = H.WIDTH[animal.kind] * animal.size
	for other in world.wildlife.active:
		var gap: float = radius + H.WIDTH[other.kind] * other.size + 0.17
		if animal.position.distance_squared_to(other.position) < gap * gap:
			return false
	return true


# Soft foliage has no collider. Sample across the body and along the line
# of sight using the same plant cover that residents seek when startled.
func _screening(eye: Vector3, animal: Animal) -> float:
	var at := animal.position
	var chest: Vector3 = at + Vector3.UP * H.HEIGHT[animal.kind] * animal.size * 0.53
	var span: Vector3 = eye.direction_to(chest).cross(Vector3.UP) * H.WIDTH[animal.kind] * animal.size
	var steps := clampi(ceili(eye.distance_to(chest) / 0.38), 2, 32)
	var cover := 0.
	for i in range(1, steps + 1):
		var fraction := float(i) / steps
		var mid := eye.lerp(chest, fraction)
		var ground: Vector3 = world.floor_point(mid.x, mid.z)
		if mid.y > ground.y + 4.:
			continue
		for side in [-1., 0., 1.]:
			cover += world.flora.cover_at(ground + span * side * fraction, mid.y)
	return cover


func spawn(kind: int, juvenile := false) -> String:
	if Party.SOCIAL.has(kind):
		return spawn_party(kind, juvenile)
	return _place(kind, juvenile)


func can_grow() -> bool:
	for a in world.wildlife.guests:
		if a.young:
			return true
	return false


func grow_young() -> String:
	if not enabled:
		return ""
	var changed := 0
	var oldest := 0
	for a in world.wildlife.guests:
		if a.young:
			a.grow(.25)
			changed += 1
			oldest = maxi(oldest, roundi(a.maturity * 100.))
	if changed == 0:
		return "Place young animals first"
	if not can_grow():
		return "Fully grown"
	return "Oldest growing animal  ·  %d%%" % oldest


func _place(kind: int, juvenile: bool) -> String:
	if not enabled or kind < 0 or kind >= names.size():
		return "Select a species"
	if count >= LIMIT:
		return "Clear spawned animals first"
	var player = world.player
	var eye: Vector3 = player.camera.global_position
	var front: Vector3 = -player.basis.z
	var distance := clampf(1.5 + H.HEIGHT[kind] * 3.5, 1.6, 7.)
	if flying:
		distance = clampf(distance + player.position.y * 0.38, 3., 13.)
	# Aim along the current bearing. If a root or trunk obscures that spot,
	# search outward in a fan and face the actual placement on success.
	var animals = world.wildlife
	var best: Animal
	var cost := INF
	for i in 16:
		var angle := (1. if i % 2 else -1.) * ceili(i * 0.5) * 0.31
		var aim: Vector3 = (
			player.position + front.rotated(Vector3.UP, angle) * (distance + i * 0.29)
		)
		var anchor: Vector3 = world.floor_point(aim.x, aim.z)
		var animal := Animal.new()
		animals.add_child(animal)
		animal.staged = true
		animal.young = juvenile
		if not animal.setup(world, kind, anchor, _random.randi(), 0):
			animal.free()
			continue
		var point: Vector3 = animal.position + Vector3.UP * H.HEIGHT[kind] * animal.size * 0.78
		if not _room(animal) or animal._occluded(eye, point):
			animal.free()
			continue
		var obscured := _screening(eye, animal)
		var price := obscured + 0.045 * i
		if price >= cost:
			animal.free()
			continue
		if best:
			best.free()
		best = animal
		cost = price
		if obscured == 0.:
			break
	if not best:
		if kind in H.AQUATIC:
			return "Stand beside water or travel to the river landing"
		return "Move to an open view and retry"
	animals.guests.append(best)
	animals.active.append(best)
	animals.voices.track(best)
	var diff: Vector3 = best.position + Vector3.UP * H.HEIGHT[kind] * best.size * 0.68 - eye
	player.rotation.y = atan2(-diff.x, -diff.z)
	player.camera.rotation.x = clampf(asin(diff.normalized().y), -1.5, 1.5)
	if not best.branches:
		# Present a three-quarter view for the brief initial look.
		best.rotation.y = (
			player.rotation.y
			+ _random.randf_range(1.85, 2.36) * (-1. if _random.randi() % 2 else 1.)
		)
		best._supply = best._suitability(best.position, -best.basis.z)
	return (
		"%s  ·  %s %s"
		% [names[kind], "young" if juvenile else "adult", "female" if best.female else "male"]
	)


func spawn_party(kind: int, include_young := true) -> String:
	if not enabled or not Party.SOCIAL.has(kind):
		return "This species travels alone"
	var minimum := int(Party.SOCIAL[kind].x)
	if LIMIT - count < minimum:
		return "Clear spawned animals first"
	var total := mini(LIMIT - count, Party.count(kind, _random, true))
	var before := count
	var result := _place(kind, false)
	if before == count:
		return result
	var animals = world.wildlife
	var guide: Animal = animals.guests.back()
	var members := [guide]
	for i in range(1, total):
		for attempt in 6:
			var a := Animal.new()
			animals.add_child(a)
			a.staged = true
			a.group = members
			a.young = include_young and i == total - 1
			if (
				not a.setup(world, kind, guide.position, _random.randi(), i)
				or not _room(a)
				or a.position.distance_to(world.player.position) < H.WIDTH[kind] * a.size + 0.9
			):
				a.free()
				continue
			if not a.branches:
				a.rotation.y = guide.rotation.y + _random.randf_range(-0.84, 0.84)
				a._supply = a._suitability(a.position, -a.basis.z)
			members.append(a)
			break
	if members.size() < minimum or (include_young and not members[-1].young):
		animals.guests.erase(guide)
		animals.active.erase(guide)
		for a in members:
			a.queue_free()
		return "No room for the group here"
	Party.new().start(members)
	for a in members.slice(1):
		animals.guests.append(a)
		animals.active.append(a)
		animals.voices.track(a)
	var label := Party.label(kind)
	var adults := members.size() - int(include_young)
	var count_text := "%d adult%s" % [adults, "s" if adults > 1 else ""]
	if include_young:
		count_text += " + 1 young"
	return "%s  ·  %s" % [label, count_text]


func travel(index: int) -> String:
	var points := preload("res://forest/country.gd").LANDMARKS
	if not enabled or index < 0 or index > points.size():
		return ""
	var landing := index == points.size()
	var title: String = "River landing" if landing else points.keys()[index]
	var p: Vector2 = Vector2(0., 31.) if landing else points[title]
	var was_flying := flying
	var player = world.player
	set_flight(true)
	player.clear_keys()
	player.velocity = Vector3.ZERO
	player.position = world.floor_point(p.x, p.y) + Vector3.UP * (6. if was_flying else 1.)
	player.rotation.y = -PI / 2. if title.ends_with("Ford") else 0.
	player.camera.rotation.x = -.22 if was_flying else -.05
	world.stream_ground(player.position)
	if not was_flying:
		if landing:
			player.position = player.START
		set_flight(false)
	world.wildlife._stream(player.position, world.clock.day)
	return "Arrived at " + title
