extends Node3D
## One atmospheric state, independent of the held or cycling time of day.
## x cloud cover, y rain rate, z wind speed, w suspended mist
const PRESETS := {
	5: Vector4(0.0, 0.0, 1.0, 0.0),
	6: Vector4(0.86, 0.0, 1.15, 0.08),
	7: Vector4(0.78, 0.25, 1.35, 0.16),
	8: Vector4(0.94, 0.76, 1.85, 0.30),
	9: Vector4(1.0, 1.0, 3.0, 0.50),
	0: Vector4(0.42, 0.0, 0.68, 0.91)
}
const WIND_MODES := [1.0, 0.35, 1.7]

var preset := 5
var cover := 0.0
var rain := 0.0
var wind := 1.0
var mist := 0.0
var flash := 0.0
var wetness := 0.0
var drips := 0.0
var muted := false
var lightning := false
var wind_mode := 0

var _forest: Node3D
var _elapsed := 10.0
var _start: Vector4 = PRESETS[5]
var _canopy_wind := 1.0
var _next_strike := 5.5
var _thunder_delay := -1.0
var _rainfield := preload("res://environment/precipitation.gd").new()
var _ambience := preload("res://environment/ambience.gd").new()


func setup(world: Node3D, camera: Camera3D) -> void:
	_forest = world
	add_child(_ambience)
	_ambience.setup(world, camera)
	add_child(_rainfield)
	_rainfield.setup(camera)


func select_preset(k: int) -> void:
	if not PRESETS.has(k):
		return
	_start = Vector4(cover, rain, wind, mist)
	_elapsed = 0.0
	preset = k
	_next_strike = 5.5


func toggle_wind() -> void:
	wind_mode = (wind_mode + 1) % WIND_MODES.size()


func toggle_lightning() -> void:
	lightning = not lightning
	flash = 0.0


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)


func enable_sound() -> void:
	_ambience.start()


func footstep(pos: Vector3, surface: String) -> void:
	_ambience.step(pos, surface)


func _process(delta: float) -> void:
	if not _forest:
		return
	_elapsed += delta
	var target: Vector4 = PRESETS[preset]
	cover = lerpf(_start.x, target.x, smoothstep(0.0, 3.5, _elapsed))
	mist = lerpf(_start.w, target.w, smoothstep(0.0, 6.0, _elapsed))
	var target_wind := clampf(target.z * WIND_MODES[wind_mode], 0.3, 3.0)
	# Hearing the gust leads the visible motion, followed by fine drops.
	_canopy_wind = move_toward(_canopy_wind, target_wind, 2.6 * delta)
	if _elapsed > 0.45:
		wind = move_toward(wind, target_wind, 0.84 * delta)
	var delay := 1.65 if target.y > _start.y else 0.0
	rain = lerpf(_start.y, target.y, smoothstep(delay, delay + 2.9, _elapsed))
	var drying: float = (0.004 + _forest.sun_level * 0.020) * (1.0 - 0.65 * cover)
	# Post-rain can be selected directly, even from a completely dry forest.
	var soak := maxf(rain, 1.0 if preset == 0 and _elapsed < 6.0 else 0.0)
	wetness = clampf(wetness + (soak * 0.23 - drying) * delta, 0.0, 1.0)
	drips = move_toward(drips, minf(1.0, soak * 2.0), delta * (0.032 if soak < 0.1 else 0.27))
	_storm(delta)
	_rainfield.set_intensity(rain, drips, wind)
	_ambience.mix(_canopy_wind, rain, drips)


func _storm(delta: float) -> void:
	flash = move_toward(flash, 0.0, delta * 1.2)
	if _thunder_delay > 0.0:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_ambience.thunder()
	if preset == 9:
		_next_strike -= delta
		if _next_strike <= 0.0:
			_next_strike += 16.8
			_thunder_delay = 2.3
			if lightning:
				flash = 0.24
