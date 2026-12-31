extends SceneTree
## Pure album rules and image handling. Run alongside test_camera.gd.
const Album := preload("res://fieldwork.gd")
var book := Album.new()
var failures := 0
var photo: PackedByteArray


func _initialize() -> void:
	check_image()
	check_assignments()
	check_calendar()
	check_validation()
	check_folio()
	check_light_sets()
	if not failures:
		print("PASS twelve commissions, ten light sets, daily routes, payments, clock edits, image crop and storage limits")
	quit(int(failures > 0))


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func check_image() -> void:
	var empty := Image.new()
	check(Album.develop(empty).is_empty(), "Empty image rejected")
	for dim in [Vector2i(1280, 540), Vector2i(960, 1080), Vector2i(320, 180)]:
		var frame := Image.create(dim.x, dim.y, false, Image.FORMAT_RGBA8)
		frame.fill(Color.RED)
		var crop: Vector2i = Album.SIZE * 2 if dim.x >= 960 else dim
		frame.fill_rect(Rect2i((dim - crop) / 2, crop), Color.BLUE)
		photo = Album.develop(frame)
		check(photo.size() <= Album.MAX_BYTES and photo.size() > 500, "JPEG within save budget")
		var recovered := Image.new()
		check(recovered.load_jpg_from_buffer(photo) == OK and recovered.get_size() == Album.SIZE, "Standard print")
		check(recovered.get_pixel(1, 1).b > .94 and recovered.get_pixel(478, 268).r < .05, "Central crop")
	var data := PackedByteArray()
	data.resize(480 * 270 * 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17552
	for i in data.size():
		data[i] = rng.randi() % 256
	var noisy := Album.develop(Image.create_from_data(480, 270, false, Image.FORMAT_RGB8, data))
	check(noisy.size() > 0 and noisy.size() <= Album.MAX_BYTES, "High-entropy photo fits")


func check_assignments() -> void:
	var hall: Vector2 = book.place(Album.HALL, 0)
	var gap: Vector2 = book.place(Album.RAIN, 0)
	var pond: Vector2 = book.place(Album.POND, 0)
	var blank := Vector2.ZERO
	var bird: int = Album.H.BIRDS[0]
	check(Album.LENSES[book.lens_limit()] == 3.5, "Starter lens")
	check(book.waypoint(0) == hall, "Starts with first walk")
	check(book.match_frame(0, blank, 18., 0., true, -1, false) == Album.FREE, "Empty frame")
	check(book.match_frame(0, hall, 18., 0., true, bird, false) == Album.HALL, "Pin gets priority")
	check(book.match_frame(0, blank, 18., 0., false, 9, false) == Album.FREE, "Standing portrait")
	check(book.match_frame(0, blank, 18., 0., true, 9, false) == Album.PORTRAIT, "Crouched portrait")
	check(book.match_frame(0, gap, 8., .079, false, -1, false) == Album.FREE, "Dry gap")
	check(book.match_frame(0, gap, 8., .3, false, -1, false) == Album.RAIN, "Local rain")
	check(book.match_frame(0, blank, 8., .3, false, bird, false) == Album.BIRD, "Any bird")
	for hour in [5., 18., 19.99]:
		check(book.match_frame(0, pond, hour, 0., false, -1, false) == Album.FREE, "Day at pond")
	for hour in [20., 23.99, 0., 4.99]:
		check(book.match_frame(0, pond, hour, 0., false, -1, false) == Album.POND, "Night at pond")
	check(book.match_frame(0, blank, 5., 0., false, -1, true) == Album.POD, "Hippo outside home range")
	check(book.match_frame(0, book.place(Album.POD, 0), 4., 0., false, -1, false) == Album.FREE,
		"Empty pool never counts as a hippo")
	book.keep(Album.FREE, 0, 1., "First", photo)
	book.keep(Album.FREE, 0, 3., "Last", photo)
	check(book.prints[Album.FREE].subject == "Last" and book.due() == 0, "Free roll never pays")
	book.keep(Album.HALL, 0, 1., "First", photo)
	book.keep(Album.HALL, 0, 3., "Last", photo)
	check(book.prints[Album.HALL].subject == "First" and book.due() == 30, "Protect unpaid photo")
	check(book.submit(0) == 30 and book.pinned == Album.PORTRAIT and book.count() == 1, "Pay and advance")
	check(book.match_frame(0, hall, 1., 0., false, -1, false) == Album.FREE, "Can't repeat")
	book.pinned = -1
	var rest := 0
	for id in range(1, Album.ROUTE):
		book.keep(id, 1, 23., "Print", photo)
		rest += Album.FEES[id]
		if id == 2:
			check(book.lens_limit() == 3, "Pending prints leave zoom unchanged")
			check(book.submit(1) == rest and Album.LENSES[book.lens_limit()] == 4.5, "First lens upgrade")
			rest = 0
	check(book.submit(2) == rest and book.count() == 6 and book.pinned == -1, "Pay together, keep hidden")
	check(Album.LENSES[book.lens_limit()] == 6., "Final lens")
	check(book.rank() == "Ituri naturalist" and book.submit(2) == 0, "Master rank, no double payout")


func check_calendar() -> void:
	for day in range(3, 3 + Album.STOPS.size()):
		var place: Vector2 = book.place(Album.ROUTE, day)
		check(book.match_frame(day, place, 4., 0., false, -1, false) == Album.ROUTE, "Daily site")
		book.keep(Album.ROUTE, day, 23., "Late", photo)
		check(book.pending(Album.ROUTE) and not book.available(Album.ROUTE, day + 1), "Unpaid after midnight")
		check(book.submit(day + 1) == Album.FEES[Album.ROUTE], "Pay after midnight")
		check(book.available(Album.ROUTE, day + 1) and not book.available(Album.ROUTE, day), "Next day open")
	check(not book.available(Album.ROUTE, 0), "Rolling calendar back cannot duplicate fees")


func check_validation() -> void:
	var saved := book.snapshot()
	check(Album.valid(saved), "Complete record")
	var second := Album.new()
	second.restore(saved)
	check(second.count() == 6 and second.due() == 0 and second.prints.size() == 8, "Restore")
	second.restore({})
	check(second.prints.is_empty() and second.pinned == Album.HALL and second.paid_day == -1, "Previous save")
	for key in saved:
		var bad := saved.duplicate(true)
		bad.erase(key)
		check(not Album.valid(bad), "Missing " + key)
	for key in ["jpeg", "day", "minute", "subject"]:
		var bad := saved.duplicate(true)
		bad.prints[0][key] = false
		check(not Album.valid(bad), "Invalid " + key)
	var corrupt := saved.duplicate(true)
	corrupt.prints[0].jpeg[0] = 0
	check(not Album.valid(corrupt), "Bad JPEG")
	corrupt = saved.duplicate(true)
	corrupt.prints.erase(3)
	check(not Album.valid(corrupt), "Absent paid print")
	corrupt = saved.duplicate(true)
	corrupt.prints[3].jpeg.resize(Album.MAX_BYTES + 1)
	check(not Album.valid(corrupt), "Oversize image rejected")


func check_folio() -> void:
	var old := book.snapshot().duplicate(true)
	var new_book := Album.new()
	new_book.keep(Album.RIDGE, 1, 5., "", photo)
	check(new_book.prints.is_empty(), "Locked folio cannot be exposed")
	for id in 3:
		new_book.keep(id, 1, 5., "", photo)
	check(not new_book.available(Album.RIDGE, 0), "Filing is required")
	check(new_book.due_xp() == 120, "First three photo awards")
	new_book.submit(1)
	check(new_book.available(Album.RIDGE, 0) and not new_book.unlocked(Album.DAWN), "Folio before sets")
	book.restore(old)
	check(book.count() == 6 and book.sets == 0 and book.unlocked(Album.STARS), "Older album unlocks light sets")
	book.pinned = Album.RIDGE
	var ridge: Vector2 = book.waypoint(0)
	var ground := Vector2.ZERO
	var h := Album.H
	check(book.match_frame(0, ridge, 6., 0., false, -1, false) == Album.RIDGE, "Dawn panorama")
	check(book.match_frame(0, ridge, 6., 0., false, -1, false, 3.5) == Album.FREE, "Wrong framing")
	check(book.match_frame(0, ridge, 8., 0., false, -1, false) == Album.FREE, "Dawn ends at 08")
	check(book.match_frame(0, ground, 6., 0., false, -1, false) == Album.FREE, "Wrong ridge")
	check(book.match_frame(0, ground, 9., 0., false, h.EPULU, false) == Album.SHOAL, "Forest fish")
	for fish in 3:
		check(book.match_frame(0, ground, 9., 0., false, -1, false, 1., fish) == Album.SHOAL, "River fish")
	check(book.match_frame(0, ground, 9., 0., false, h.GORILLA, false, 2.4) == Album.FREE, "Zoom too short")
	check(book.match_frame(0, ground, 9., 0., false, h.GORILLA, false, 3.5) == Album.FAMILY, "Portrait zoom")
	check(book.match_frame(0, ground, 9., .12, false, -1, false) == Album.FREE, "Rain alone is insufficient")
	check(book.match_frame(0, ground, 9., .12, false, -1, true) == Album.SHOWER, "Rain by the river")
	check(book.match_frame(0, ground, 9., 0., false, h.MOUSE, false, 4.5) == Album.TINY, "Small subject")
	check(book.match_frame(0, ground, 9., 0., false, h.HOG, false, 6.) == Album.FREE, "Large subject")
	check(book.match_frame(0, ground, 21., 0., true, h.HOG, false) == Album.NIGHT, "Low night portrait")
	for id in range(Album.RIDGE, Album.DAWN):
		book.keep(id, 11, 6., "", photo)
		if id == Album.FAMILY:
			check(book.submit(11) == 265 and Album.LENSES[book.lens_limit()] == 8., "Unlock 8×")
	check(book.submit(11) == 310 and Album.LENSES[book.lens_limit()] == 10., "Unlock 10×")
	check(book.paid == 63 and book.count() == 12 and Album.valid(book.snapshot()), "Unchanged cabinet")
	var compact := Album.develop(Image.create(480, 270, false, Image.FORMAT_RGB8), Album.TINY)
	check(compact.size() <= Album.FOLIO_BYTES, "New image budget")


func check_light_sets() -> void:
	var hours := [6.25, 12.5, 18.25, 22.]
	var subjects := [Album.H.HORNBILL, Album.H.HOG, Album.H.MOUSE, Album.H.CHIMP]
	for cycle in 10:
		for i in 4:
			var id := Album.DAWN + i
			var who: int = subjects[(i + cycle) % 4]
			var subject: String = Album.H.NAMES[who]
			book.pinned = id
			check(book.match_frame(11, Vector2.ZERO, hours[i], 0., false, who, false) == id, "Correct light")
			book.keep(id, 11, hours[i], subject, photo)
			check(book.pending(id) and not book.available(id, 12), "Still pending after midnight")
			if not i:
				check(book.submit(11) == 35, "Submit one at a time")
				check(book.match_frame(11, Vector2.ZERO, hours[1], 0., false, who, false) == Album.FREE,
					"Filed animal cannot also fill the next slot")
				book.keep(Album.NOON, 11, hours[1], subject, photo)
				check(book.light_count() == 1, "No duplicate species in a set")
			var saved := book.snapshot()
			check(Album.valid(saved), "Partial portfolio accepted")
			book.restore(saved)
		check(book.due() == 185 and book.due_xp() == 110, "Set bonus paid once")
		check(book.submit(12) == 185 and book.sets == cycle + 1, "Counter for filed sets")
		check(book.previous_set(Album.DAWN) and book.texture(Album.DAWN) != null, "Previous image retained until replaced")
		check(not book.due_xp() and not book.submit(12), "No repeat XP or credits")
		check(book.prints.size() == Album.END and Album.valid(book.snapshot()), "Saved frames stay bounded")
	for field in ["series", "filed", "subject", "minute"]:
		var data := book.snapshot().duplicate(true)
		data.prints[Album.DAWN][field] = null
		check(not Album.valid(data), "Malformed light print rejected " + field)
	var bad_set := book.snapshot().duplicate(true)
	bad_set.sets += 1
	check(not Album.valid(bad_set), "Missing set history")
