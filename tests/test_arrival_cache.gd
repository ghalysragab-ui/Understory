extends SceneTree
## The lookahead may only prepare mesh resources. Family generation,
## membership and the moment of activation must remain independent.
const Wildlife := preload("res://fauna/wildlife.gd")
const Figure := preload("res://fauna/figure.gd")
const H := preload("res://fauna/habitats.gd")
var failures := 0


class Probe extends Wildlife:
	func _explore(cell: Vector2i):
		if not _index.has(cell):
			_index[cell] = []

	func _settle(site: Site, day: int):
		site.day = day


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures <= 8:
			push_error(label)


func _initialize():
	var wild := Probe.new()
	wild.add_child(wild.voices)
	wild.forest = {}
	wild.population_seed = 61283
	var predictions := 0
	for kind in H.IDS.size():
		for i in 24:
			var site := Wildlife.Site.new()
			site.kind = kind
			site.index = i
			var day := i % 4
			wild._approaching.clear()
			wild._expect_family(site, day, 1.)
			check(site.family.is_empty() and not site.nest, "Prepared a live family")
			var expected := {}
			if H.occupied(kind, i, day, wild.population_seed):
				wild._family(site, wild._family_rng(site, day))
				for member in site.family:
					var key: String = H.IDS[kind] + ("/young" if member.progress < 1. else "")
					expected[key] = 1.
			check(expected == wild._approaching, "Incorrect cohort for " + H.IDS[kind])
			predictions += 1
	wild._known.clear()
	wild._approaching.clear()
	wild._packed_rigs = true
	var herd := Wildlife.Site.new()
	herd.kind = H.HOG
	for i in 100:
		if H.occupied(H.HOG, i, 0, wild.population_seed):
			herd.index = i
			break
	var wake := wild._range(herd.kind, Vector3.ZERO) + Wildlife.WAKE_MARGIN
	herd.anchor = Vector3.RIGHT * (wake + 7.)
	wild._register(herd)
	wild._stream(Vector3.ZERO, 0)
	check(wild._approaching.is_empty(), "Prepared distant site")
	wild._stream(Vector3.RIGHT * 3., 0)
	check(wild._awake.is_empty() and herd.day == -1, "Woke herd early")
	check(wild._approaching.size() == 2, "Missing adult or young rig")
	var packed := ResourceLoader.exists(Figure.baked_path(H.IDS[H.HOG]))
	wild._prepare_arrival()
	check(wild._prepared.size() == int(packed), "Expected at most one resource")
	wild._prepare_arrival()
	check(wild._prepared.size() == 2 * int(packed), "Second age on next tick")
	check(Figure._library.is_empty(), "Unseen herds cannot enter the persistent library")
	wild._stream(Vector3.ZERO, 0)
	check(wild._prepared.is_empty() and wild._approaching.is_empty(), "Leaked resources after turn")
	wild._stream(Vector3.RIGHT * 7.1, 0)
	check(wild._awake == [herd], "Changed wake distance")
	wild.free()
	if not failures:
		print("PASS ", predictions, " family forecasts, one mesh pack per tick and release on turn")
	quit(int(failures > 0))
