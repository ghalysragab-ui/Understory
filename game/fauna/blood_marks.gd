extends RefCounted
## A ground mark is independent of the animal, the active encounter and
## the eventual field record. Only the mark's own location can weather it.
const LIFETIME := 360.
const LIMIT := 4096
var marks: Array = []


func deposit(at: Vector3, direction: Vector3, minor: bool, trace: float, seed_id: int, remaining := LIFETIME) -> Dictionary:
	var boards := absf(at.x) < 2.25 and absf(at.z - 31.25) < 3.25
	if boards:
		at.y = .56
	elif at.y <= .017:
		return {}
	var variation := .82 + .24 * sin(37. * seed_id)
	var radius := (.034 if minor else .071) * variation * (.74 + clampf(trace, .12, 1.))
	var forward := Vector3(direction.x, 0., direction.z).normalized()
	if marks.size() >= LIMIT:
		marks.pop_front()
	marks.append({"at": at, "direction": forward if forward != Vector3.ZERO else Vector3.FORWARD,
		"radius": radius, "minor": minor, "seed": seed_id, "left": remaining})
	return marks.back()


func age(weather, dt: float) -> void:
	# Compact in place. A rain cell can wash away a newer mark first.
	var kept := 0
	for i in marks.size():
		var m: Dictionary = marks[i]
		var rain: float = weather.rain_at(Vector2(m.at.x, m.at.z)) if weather is Node else weather.rain
		m.left -= dt * (1. + clampf(rain, 0., 1.))
		if m.left > 0.:
			if kept != i:
				marks[kept] = m
			kept += 1
	marks.resize(kept)


# Two vectors per mark. Omit the renderer's cached transforms. A negative
# radius denotes a small mark, direction is horizontal in world space.
func snapshot() -> PackedVector4Array:
	var data := PackedVector4Array()
	data.resize(marks.size() * 2)
	for i in marks.size():
		var m: Dictionary = marks[i]
		data[i * 2] = Vector4(m.at.x, m.at.y, m.at.z, m.left)
		data[i * 2 + 1] = Vector4(m.direction.x, m.direction.z, -m.radius if m.minor else m.radius, m.seed)
	return data


static func valid(data) -> bool:
	if not data is PackedVector4Array or data.size() > LIMIT * 2 or data.size() % 2:
		return false
	for i in range(0, data.size(), 2):
		var p: Vector4 = data[i]
		var d: Vector4 = data[i + 1]
		if not p.is_finite() or not d.is_finite() or p.w <= 0. or p.w > LIFETIME:
			return false
		if absf(p.x) > 6100. or absf(p.z) > 6100. or absf(p.y) > 1000.:
			return false
		if absf(d.z) > .15 or is_zero_approx(d.z) or not is_equal_approx(Vector2(d.x, d.y).length_squared(), 1.):
			return false
		if d.w < 0. or d.w > 65535. or d.w != floorf(d.w):
			return false
	return true


func restore(data: PackedVector4Array) -> void:
	marks.clear()
	for i in range(0, data.size(), 2):
		var p := data[i]
		var d := data[i + 1]
		marks.append({"at": Vector3(p.x, p.y, p.z), "direction": Vector3(d.x, 0., d.y),
			"radius": absf(d.z), "minor": d.z < 0., "seed": int(d.w), "left": p.w})


func import_legacy(tracks: Array) -> void:
	# Before individual timers the save only knew how much of the entire
	# path's 58 seconds remained. Import that fraction exactly once.
	for t in tracks:
		var left := LIFETIME * clampf(t.left / 58., 0., 1.) if t.ready else LIFETIME
		if left > 0.:
			for i in t.points.size():
				var heading: Vector3 = t.points[i] - t.points[i - 1] if i else Vector3.FORWARD
				deposit(t.points[i], heading, t.progress < .57, t.get("trace", .5), t.item.kind + i, left)
		if t.ready:
			t.points.clear()
			t.left = 0.
		elif not t.points.is_empty():
			t.points = PackedVector3Array([t.points[-1]])
			t.drip = 2.4 if t.progress < .57 else 1.2
