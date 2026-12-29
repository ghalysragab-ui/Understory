extends SceneTree
## Compare the exact activation order with a full scan, including homes
## just outside the current radius that can enter it without a rebuild.
const Wildlife := preload("res://fauna/wildlife.gd")
const H := preload("res://fauna/habitats.gd")
var failures := 0
var checks := 0


class Probe:
	extends Wildlife

	func _settle(_site: Site, _day: int):
		# Keep the population fixed so every pass tests the same sites.
		pass


func _initialize():
	for x in [0., 5932., -5932.]:
		test_walk(Vector3(x, 0., 0.))
	if not failures:
		print("PASS ", checks, " territory scans, all species, edges, return, midnight and reload")
	quit(1 if failures else 0)


func test_walk(at: Vector3):
	var wild := Probe.new()
	wild.add_child(wild.voices)
	wild.forest = {}
	var along := Vector3.LEFT if at.x < 0. else Vector3.RIGHT
	for kind in H.IDS.size():
		var reach := wild._range(kind, at) + 4.
		var offsets := [-.001, 0., .001, 15.999, 16., 16.001, 29.]
		for i in offsets.size():
			var site := Wildlife.Site.new()
			site.kind = kind
			site.index = i
			site.anchor = at + along * (reach + offsets[i])
			if i == 0:
				site.last_seen = 3
				site.remembered.append(at - along * (reach + 9.))
			elif i == 6:
				site.last_seen = 3
				site.remembered.append(site.anchor)
				site.remembered.append(at)
			wild._register(site)
	compare(wild, at, 3)
	# Pond generation can add to an earlier cell during the same stream.
	var extra := Wildlife.Site.new()
	extra.kind = H.HOG
	extra.index = 7
	extra.anchor = at
	wild._register(extra)
	compare(wild, at, 3)
	for step in [1., 2.99, 3., 3.01, 8., 15.99, 16., 16.01, 29., 58., 2., 0.]:
		compare(wild, at + along * step, 3)
	compare(wild, at, 4)
	compare(wild, at + Vector3.UP * 60., 4)
	compare(wild, at, 4)
	if at == Vector3.ZERO:
		var snapshot := wild.save_state()
		snapshot.seed = 12345
		wild.restore_state(snapshot)
		if wild.population_seed != snapshot.seed:
			failures += 1
			push_error("Failed to load the test population")
		compare(wild, at, 4)
	wild.free()


func compare(wild: Probe, eye: Vector3, day: int):
	for key: Vector2i in wild._index:
		var expected: Array[Wildlife.Site] = []
		for site: Wildlife.Site in wild._index[key]:
			var radius := wild._range(site.kind, eye) + 4.
			var near := eye.distance_to(site.anchor) <= radius
			if site.last_seen == day and not site.remembered.is_empty():
				var distance := INF
				for point in site.remembered:
					distance = minf(distance, eye.distance_to(point))
				near = distance <= radius or (near and distance < radius + 9.)
			if near:
				expected.append(site)
		wild._wake_near(wild._near_sites(key, eye), eye, day)
		checks += 1
		if expected != wild._awake:
			failures += 1
			push_error("Changed wake order at %s in cell %s on day %d" % [eye, key, day])
		wild._awake.clear()
