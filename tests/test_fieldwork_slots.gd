extends "test_expedition.gd"
## Use isolated memory-backed storage to exercise the same encoded text
## as the browser. Keep both generations of each full photo collection.
const Album := preload("res://fieldwork.gd")


func run() -> void:
	await load_game()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	for i in 6:
		await physics_frame
	var store = session.saves
	var album: Album = store.album
	var ledger: Trade = session.ledger
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	var photo_data := PackedByteArray()
	photo_data.resize(Album.SIZE.x * Album.SIZE.y * 3)
	var evidence := []
	for slot in 3:
		store.choose(slot, world, ledger)
		album.restore({})
		ledger.runs.restore({})
		ledger.runs.current = slot
		# Independent detailed subjects do not compress away as duplicates.
		for i in Album.FREE + 1:
			for offset in photo_data.size():
				photo_data[offset] = rng.randi() % 256
			var frame := Image.create_from_data(Album.SIZE.x, Album.SIZE.y, false, Image.FORMAT_RGB8, photo_data)
			var photo := Album.develop(frame)
			check(not photo.is_empty() and photo.size() <= Album.MAX_BYTES, "JPG fits")
			album.keep(i, 0, 16.5, "Walk %d" % (slot + 1), photo)
			if i == Album.FREE:
				evidence.append(photo)
		if slot != 1:
			album.submit(0)
		for generation in 2:
			ledger.credits = 100 * (slot + 1) + generation
			check(session.save(), "Write generation")
	var total := 0
	for record: String in memory.values():
		total += record.length()
	print("Three full albums and backups occupy ", total, " characters")
	check(memory.size() == 6 and total < 3 * 1024 * 1024, "Starter forest and six full generations")
	# Damage only the newest generation of slot two. The earlier one
	# should still hold the original print and unpaid assignments.
	memory[2] = memory[2].left(1200)
	for slot in [2, 1, 0]:
		var data: Dictionary = store.choose(slot, world, ledger)
		check(not data.is_empty() and store.damaged == (slot == 1), "Respect backup boundary")
		if data.is_empty():
			continue
		check(data.trade.credits == [101, 200, 301][slot] and data.trade.runs.job == slot, "Cart and balance")
		album.restore(data.album)
		check(album.prints.size() == 8 and album.prints[Album.FREE].jpeg == evidence[slot], "Same JPG in this slot")
		check(album.due() == (380 if slot == 1 else 0), "Filed and waiting fees kept separate")
		check(album.texture(Album.FREE) != null, "Print remains readable")
	if not failures:
		print("PASS full albums, three cart destinations, credit separation and recovery")
	quit(int(failures > 0))
