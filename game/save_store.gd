extends RefCounted
## Two alternating generations. A failed write or damaged newest record leaves
## the last good expedition available. Only plain Variants cross this boundary.
const Caps := preload("res://forest/caps.gd")
const Album := preload("res://fieldwork.gd")
const Minimap := preload("res://minimap.gd")
var album := Album.new()
const VERSION := 1
const SLOTS := 3
var selected := 0
const LIMIT := 8 * 1024 * 1024
const PREFIX := "understory.ituri."
const CLOCK := [
	"hour", "day", "month", "day_of_month", "year", "cycling", "elapsed_days",
	"_start", "_distance", "_elapsed"
]
const SKY := [
	"automatic", "preset", "automatic_temp", "temperature", "lightning", "wind_mode",
	"cover", "rain_rate", "wind", "_mist", "cell_center", "cell_radius", "_start",
	"_elapsed", "_forecast", "_passing", "_origin", "_track"
]

var revision := 0
var memory_only := false
var memory := {}
var damaged := false
var _web


func _init() -> void:
	if not OS.has_feature("web"):
		return
	# Browser storage is synchronous, including during pagehide. Waiting for
	# the engine's next IndexedDB filesystem sync can lose a final trade.
	JavaScriptBridge.eval("""
		window.understorySaves = {
			read(key) {
				try { return localStorage.getItem(key) || ""; }
				catch (_) { return ""; }
			},
			write(key, value) {
				try { localStorage.setItem(key, value); return true; }
				catch (_) { return false; }
			}
		};
	""", true)
	_web = JavaScriptBridge.get_interface("understorySaves")


func _read(slot: int) -> String:
	slot += selected * 2
	var key := PREFIX + str(slot)
	if memory_only:
		return memory.get(slot, "")
	if OS.has_feature("web"):
		return _web.read(key) if _web else ""
	var path := "user://" + key
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_as_text() if file and file.get_length() <= LIMIT else ""


func _write(slot: int, text: String) -> bool:
	slot += selected * 2
	var key := PREFIX + str(slot)
	if memory_only:
		memory[slot] = text
		return true
	if OS.has_feature("web"):
		return _web != null and _web.write(key, text)
	var file := FileAccess.open("user://" + key, FileAccess.WRITE)
	if not file:
		return false
	var stored := file.store_string(text)
	file.flush()
	var ok := stored and file.get_error() == OK
	file.close()
	return ok


# The first pair retains the original keys. Each walk has its own
# generation counter, backup and corruption status.
var summaries := []


func read_title(world, ledger) -> Dictionary:
	summaries.clear()
	var best := -1.
	var recent := 0
	for i in SLOTS:
		selected = i
		var entry := latest(world, ledger)
		if entry.is_empty():
			summaries.append("Damaged" if damaged else "Empty")
			continue
		summaries.append("Day %d" % (entry.clock.day + 1))
		var stamp: float = entry.get("saved_at", 0.)
		if stamp > best:
			best = stamp
			recent = i
	return choose(recent, world, ledger)


func choose(index: int, world, ledger) -> Dictionary:
	selected = clampi(index, 0, SLOTS - 1)
	return latest(world, ledger)


func latest(world, ledger) -> Dictionary:
	var result := {}
	damaged = false
	revision = 0
	for slot in 2:
		var text := _read(slot)
		if text.is_empty():
			continue
		var data := _decode(text)
		if not _valid(data, world, ledger):
			damaged = true
		elif data.revision > revision:
			result = data
			revision = data.revision
	return result


func _decode(text: String) -> Dictionary:
	if text.length() < 66 or text.length() > LIMIT:
		return {}
	var body := text.substr(64)
	if body.sha256_text() != text.left(64):
		return {}
	var packed := Marshalls.base64_to_raw(body)
	var bytes := packed.decompress_dynamic(LIMIT, FileAccess.COMPRESSION_DEFLATE)
	var value = bytes_to_var(bytes)
	return value if value is Dictionary else {}


func save(world, ledger, pull = null, park := {}) -> bool:
	if not _valid_notes(world.minimap.notes):
		return false
	var player = world.player
	var data := {
		"version": VERSION, "revision": revision + 1,
		"saved_at": Time.get_unix_time_from_system(),
		"position": player.position, "yaw": player.rotation.y,
		"health": player.health.points, "stun": player.health.stun,
		"caps": player.caps.snapshot(),
		"pitch": player.camera.rotation.x, "eye": player.camera.position.y,
		"flying": player.flying, "developer": world.developer.enabled,
		"motion": player.step_motion, "map": world.minimap.visible,
		"notes": world.minimap.notes,
		"muted": world.weather.muted, "high": world.palette.high,
		"clock": _fields(world.clock, CLOCK), "sky": _fields(world.weather, SKY),
		"wildlife": world.wildlife.save_state(),
		"album": album.snapshot(),
		"trade": ledger.snapshot(world.inventory.slots)
	}
	if not park.is_empty():
		data.park = park
	# A completed escape must survive closing the tab during the recoil.
	# Otherwise retain the camp checkpoint, never the underwater pose.
	if pull and pull.outcome > 0:
		pull.checkpoint(data)
		data.stun = player.health.STUN
	elif pull:
		data.position = player.START
		data.health = player.health.CAMP_HP
		data.stun = 0.
		data.eye = player.EYE
		data.pitch = deg_to_rad(-7.5)
		data.yaw = 0.
		data.flying = false
	var bytes := var_to_bytes(data)
	if bytes.size() > LIMIT:
		return false
	var body := Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	if body.length() + 64 > LIMIT or not _write((revision + 1) % 2, body.sha256_text() + body):
		return false
	revision += 1
	return true


func _fields(source, names: Array) -> Dictionary:
	var result := {}
	for field in names:
		result[field] = source.get(field)
	return result


func _matches(data, source, names: Array) -> bool:
	if not data is Dictionary:
		return false
	for field in names:
		var value = data.get(field)
		if typeof(value) != typeof(source.get(field)):
			return false
		if value is float and not is_finite(value):
			return false
		if (value is Vector2 or value is Vector4) and not value.is_finite():
			return false
	return true


func _valid_notes(notes) -> bool:
	if not notes is Array or notes.size() > Minimap.MAX_NOTES:
		return false
	for note in notes:
		if not note is Dictionary or note.size() != 3:
			return false
		for axis in ["x", "z"]:
			var value = note.get(axis)
			if not value is float or not is_finite(value) or absf(value) > Minimap.Country.LIMIT:
				return false
		var label = note.get("label")
		if not label is String or label.length() > Minimap.MAX_LABEL or label != Minimap.clean_label(label):
			return false
	return true


func _valid(data: Dictionary, world, ledger) -> bool:
	if data.get("version") != VERSION or not data.get("revision") is int or data.revision < 1:
		return false
	if data.has("park") and not preload("res://forest/park_watch.gd").valid(data.park):
		return false
	if data.has("album") and not Album.valid(data.album):
		return false
	if not _valid_notes(data.get("notes", [])):
		return false
	var stun = data.get("stun", 0.)
	if not stun is float or not is_finite(stun) or stun < 0. or stun > world.player.health.STUN:
		return false
	var health = data.get("health", world.player.health.MAX_HP)
	if not health is int or health < 1 or health > world.player.health.MAX_HP:
		return false
	for field in ["flying", "developer", "motion", "map", "muted", "high"]:
		if not data.get(field) is bool:
			return false
	for field in ["yaw", "pitch", "eye"]:
		if not data.get(field) is float or not is_finite(data[field]):
			return false
	if not data.get("position") is Vector3 or not data.position.is_finite():
		return false
	var p: Vector3 = data.position
	var rides: Dictionary = data.get("park", {}).get("rides", {})
	if rides.get("active", -1) >= 0:
		if data.flying or not data.get("trade") is Dictionary or data.trade.get("pushing", false) or data.trade.get("dragging", "") != "":
			return false
		if p.distance_squared_to(rides.cars[rides.active].at) > 4.:
			return false
	if maxf(absf(p.x), absf(p.z)) > world.player.FLIGHT_EDGE + 1. or p.y < -4. or p.y > 62.:
		return false
	if not _matches(data.get("clock"), world.clock, CLOCK) or not _matches(data.get("sky"), world.weather, SKY):
		return false
	var stamp = data.get("saved_at", 0.)
	if not stamp is float or not is_finite(stamp):
		return false
	var c: Dictionary = data.clock
	if data.has("caps") and not Caps.valid(data.caps, c.elapsed_days):
		return false
	if c.month < 1 or c.month > 12 or c.year < 1 or c.day_of_month < 1 or c.day_of_month > 31:
		return false
	if c.hour < 0 or c.hour >= 24 or c.elapsed_days < 0 or data.sky.wind_mode not in [0, 1, 2]:
		return false
	return (data.get("trade") is Dictionary and ledger.valid(data.trade)
		and data.get("wildlife") is Dictionary and world.wildlife.valid_state(data.wildlife))


func restore(data: Dictionary, world, ledger) -> void:
	var player = world.player
	for field in CLOCK:
		world.clock.set(field, data.clock[field])
	for field in SKY:
		world.weather.set(field, data.sky[field])
	world.weather.muted = data.muted
	world.palette.quality(data.high)
	world.minimap.visible = data.map
	# Keep live UI references, with independent records for each walk.
	world.minimap.notes.assign(data.get("notes", []).duplicate(true))
	world.developer.set_enabled(data.developer)
	player.health.restore(data.get("health", player.health.MAX_HP), data.get("stun", 0.))
	player.caps.restore(data.get("caps", {}), world.clock.elapsed_days)
	player.position = data.position
	# An older riverbed may now be a sandbar or dry bank.
	if not data.flying and absf(player.position.z) > world.CORE_RIVER:
		var bed: float = world.surface_point(player.position).y
		if player.position.y < bed - .05:
			player.position.y = bed + .05
	player.rotation.y = data.yaw
	player.camera.rotation.x = clampf(data.pitch, -1.53, 1.53)
	player.step_motion = data.motion
	player.set_height(clampf(data.eye, player.LOW, player.EYE))
	player.set_flight(data.flying and data.developer)
	player.body.reset()
	world.stream_ground(player.position)
	world.forest_lights.sync_harvest(player.caps.picked)
	world.wildlife.restore_state(data.wildlife)
	ledger.restore(data.trade, world.inventory.slots)
	album.restore(data.get("album", {}))
	world.weather._process(0.)
	world._process(0.)
