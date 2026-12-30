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
	if not failures:
		print("PASS six assignments, daily stops, payment, clock edits, image crop and storage limits")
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
