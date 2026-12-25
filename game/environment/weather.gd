extends Node3D
## Calendar-driven fronts. Gusts, wet ground and canopy drainage continue when held.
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

const Climate = preload("res://environment/climate.gd")
const GRID := 128
const CELL := 16.0
const MAP_AREA := Rect2i(0, 0, GRID, GRID)

var automatic := true
var month := 1
var moisture := 0.0
var breeze := preload("res://environment/breeze.gd").new()
var cell_center := Vector2.ZERO
var cell_radius := 0.0  # Zero means forest-wide.
var rain_rate := 0.0
var wetness_map: ImageTexture
var preset := 5
var cover := 0.0
var rain := 0.0
var wind := 1.0
var automatic_temp := true
var temperature := 24.0
var _mist := 0.0
var mist: float:
	get:
		if automatic_temp:
			return _mist
		# Cool air encourages condensation. Heat disperses existing mist.
		var cool := 1.0 - smoothstep(14., 24., temperature)
		var hot := smoothstep(24., 38., temperature)
		return lerpf(_mist, 0.84, cool * 0.78) * (1.0 - 0.82 * hot)
var flash := 0.0
var wetness := 0.0
var drips := 0.0
var muted := false
var lightning := false
var wind_mode := 0

var _forest: Node3D
var _elapsed := 10.0
var _start: Vector4 = PRESETS[5]
var _camera: Camera3D
var _climate := Climate.new()
var _forecast: Vector4 = PRESETS[5]
var _incoming := false
var _passing := false
var _origin := Vector2.ZERO
var _track := Vector2.RIGHT
var _water := PackedFloat32Array()
var _drainage := PackedFloat32Array()
var _water_bytes := PackedByteArray()
var _damp := false
var _uniform := true
var _wet_area := Rect2i()
var _grid_delta := 0.0
var _next_strike := 5.5
var _thunder_delay := -1.0
var _rainfield := preload("res://environment/precipitation.gd").new()
var _ambience := preload("res://environment/ambience.gd").new()


func setup(world: Node3D, camera: Camera3D) -> void:
	_forest = world
	_camera = camera
	_water.resize(GRID * GRID)
	_drainage.resize(GRID * GRID)
	_water_bytes.resize(GRID * GRID)
	wetness_map = ImageTexture.create_from_image(_water_image())
	add_child(breeze)
	breeze.setup(camera)
	add_child(_ambience)
	_ambience.setup(world, camera)
	add_child(_rainfield)
	_rainfield.setup(camera)
	_update_temperature()


func refresh_forecast() -> void:
	# An explicit edit resamples the same date even with the clock held.
	# Keep any manual sky on hour changes, but resume seasonal weather on a month edit.
	if month != _forest.clock.month and not automatic:
		toggle_auto()
	_climate.date = -1
	_conditions(_forest.clock, _eye(), 0.0)
	_update_temperature()


func set_temperature(c: float) -> void:
	automatic_temp = false
	temperature = clampf(c, 14.0, 38.0)


func auto_temperature() -> void:
	automatic_temp = true
	_update_temperature()


func _update_temperature() -> void:
	if not automatic_temp or not _forest:
		return
	# Approximate shaded air temperature in °C. The low comes near dawn,
	# the high in mid-afternoon. Wetter months have a narrower range.
	var hour := wrapf(_forest.clock.hour, 5.5, 29.5)
	var warmth := smoothstep(5.5, 14.5, hour) * (1.0 - smoothstep(14.5, 29.5, hour))
	temperature = lerpf(19. + moisture, 30. - 1.8 * moisture, warmth)
	temperature -= 2.2 * warmth * cover + (0.7 + 2.1 * warmth) * rain


func select_preset(k: int) -> void:
	if not PRESETS.has(k):
		return
	automatic = false
	_passing = false
	_incoming = false
	_start = Vector4(cover, rain, wind, _mist)
	_forecast = PRESETS[k]
	if _forecast.y > 0.0 or rain_rate == 0.0:
		cell_radius = 0.0
		rain_rate = rain
	else:
		# A clearing local cell must not wet the rest of the map on the way out.
		_start.y = rain_rate
	_elapsed = 0.0
	preset = k
	_next_strike = 5.5
	if _forecast.y > rain:
		breeze.front()


func toggle_auto() -> void:
	automatic = not automatic
	_passing = false
	if automatic:
		_climate.date = -1  # Re-sample even if the clock is held.
	else:
		# Keep the current conditions until a manual preset or a restart.
		_forecast.y = rain_rate
		_start = _forecast
		_elapsed = 10.0


func local_shower() -> void:
	# A review preset. Its moving centre stays in the world when the player leaves.
	select_preset(8)
	_passing = true
	_origin = _eye()
	_track = breeze.direction
	cell_radius = 52.0
	cell_center = _origin - _track * 24.0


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


func brush_contact(at: Vector3) -> void:
	_ambience.brush_contact(at)


func _eye() -> Vector2:
	return Vector2(_camera.global_position.x, _camera.global_position.z)


func rain_at(p: Vector2) -> float:
	if cell_radius <= 0.0:
		return rain_rate
	return rain_rate * Climate.footprint(p.distance_to(cell_center) / cell_radius)


func _read(field: PackedFloat32Array, p: Vector2) -> float:
	var grid_pos := (p / CELL + Vector2.ONE * (0.5 * GRID - 0.5)).clampf(0, GRID - 1.001)
	var i := floori(grid_pos.y) * GRID + floori(grid_pos.x)
	var f := grid_pos - grid_pos.floor()
	var a := lerpf(field[i], field[i + 1], f.x)
	var b := lerpf(field[i + GRID], field[i + GRID + 1], f.x)
	return lerpf(a, b, f.y)


func wetness_at(p: Vector2) -> float:
	return _read(_water, p)


func _water_image() -> Image:
	return Image.create_from_data(GRID, GRID, false, Image.FORMAT_R8, _water_bytes)


func _background() -> Vector4:
	return _climate.background if automatic else Vector4(0.16 + 0.19 * moisture, 0, 0.85, 0)


func _soak_ground(delta: float) -> void:
	# Sample the full 2 km basin at 4 Hz, even where mesh tiles are unloaded.
	# UV = world.xz / (GRID * CELL) + 0.5. Keep floats to resolve slow drying.
	var post := not automatic and preset == 0 and _elapsed <= 6.0
	if not _damp and rain_rate == 0.0 and not post:
		return
	_grid_delta += delta
	if _grid_delta < 0.25:
		return
	var dt := _grid_delta
	_grid_delta = 0.0
	# At this latitude the sun is above the horizon for about twelve hours.
	# Moving the camera under a cloud must not slow evaporation across the basin.
	var sun := maxf(0.0, sin((_forest.clock.hour - 6.0) * TAU / 24.0))
	var drying := (0.004 + sun * 0.020) * (1.0 - 0.32 * moisture)
	var sky := _background().x if cell_radius > 0 else cover
	drying *= 1.0 - 0.65 * sky
	if not automatic_temp:
		drying *= pow(2.0, (temperature - 24.0) / 10.0)
	# The initial map and a completely dried map are uniform. A global
	# shower can then integrate one cell and fill the same full-resolution
	# packed buffers. Quantise only the final texture, never the simulation.
	var localized := cell_radius > 0. and rain_rate > 0. and not post
	if localized and _uniform:
		# Even a moving front can put every sample inside its flat core.
		var farthest := cell_center.abs() + Vector2.ONE * ((GRID - 1) * CELL * .5)
		localized = farthest.length() / cell_radius > .48
	var rate := 1. if post else rain_rate
	if _uniform and not localized:
		_water.fill(clampf(_water[0] + (rate * .23 - drying) * dt, 0., 1.))
		_drainage.fill(move_toward(_drainage[0], minf(1., rate * 2.), (.032 if rate < .1 else .27) * dt))
		_damp = _water[0] > 0. or _drainage[0] > 0.
		_wet_area = MAP_AREA if _damp else Rect2i()
		var value := roundi(_water[0] * 255)
		if value != _water_bytes[0]:
			_water_bytes.fill(value)
			wetness_map.update(_water_image())
		return

	# The moving front and all previously damp cells still evolve offscreen.
	# Only cells that started dry and cannot be reached are skipped.
	var center := 0.5 * GRID - 0.5
	if localized:
		var origin := cell_center / CELL + Vector2.ONE * center
		var radius := Vector2.ONE * (cell_radius / CELL)
		var lo := Vector2i((origin - radius).floor())
		var hi := Vector2i((origin + radius).ceil()) + Vector2i.ONE
		var area := MAP_AREA.intersection(Rect2i(lo, hi - lo))
		if area.has_area():
			_wet_area = _wet_area.merge(area) if _damp else area
		elif not _damp:
			return
	elif rate > 0.:
		_wet_area = MAP_AREA
	_damp = false
	var changed := false
	for j in range(_wet_area.position.y, _wet_area.end.y):
		var z := (j - center) * CELL
		for i in range(_wet_area.position.x, _wet_area.end.x):
			var k := j * GRID + i
			var soak := rate
			if localized:
				var p := Vector2((i - center) * CELL, z)
				soak *= Climate.footprint(p.distance_to(cell_center) / cell_radius)
			if soak == 0. and _water[k] == 0. and _drainage[k] == 0.:
				continue
			_water[k] = clampf(_water[k] + (soak * .23 - drying) * dt, 0., 1.)
			var speed := .032 if soak < .1 else .27
			_drainage[k] = move_toward(_drainage[k], minf(1., soak * 2.), speed * dt)
			var value := roundi(_water[k] * 255)
			changed = changed or _water_bytes[k] != value
			_water_bytes[k] = value
			_damp = _damp or _water[k] > 0. or _drainage[k] > 0.
	_uniform = not _damp
	if changed:
		wetness_map.update(_water_image())


func _conditions(clock, eye: Vector2, delta: float) -> void:
	month = clock.month
	moisture = Climate.season(month, clock.month_fraction)
	if automatic:
		if clock.cycling or _climate.date != clock.day:
			_forecast = _climate.sample(clock, moisture)
			# When returning to a dry forecast, let the old shower fade where
			# it was. Expanding a fading patch into a global front wets dry ground.
			if _forecast.y > 0.0 or rain_rate == 0.0:
				cell_center = _climate.center
				cell_radius = _climate.radius
		var approaching := (
			_climate.front and (cell_radius == 0 or eye.distance_to(cell_center) < cell_radius + 15)
		)
		if approaching and not _incoming:
			breeze.front()
			_next_strike = 5.5
		_incoming = approaching
		rain_rate = move_toward(rain_rate, _forecast.y, delta * 0.32)
	else:
		if _passing:
			cell_center = _origin + _track * (_elapsed * 2.1 - 24.0)
			if _elapsed > 54.0:
				toggle_auto()
				return
		var delay := 1.65 if _forecast.y > _start.y else 0.0
		rain_rate = lerpf(_start.y, _forecast.y, smoothstep(delay, delay + 2.9, _elapsed))
		if _passing:
			rain_rate *= 1.0 - smoothstep(42.0, 54.0, _elapsed)
		elif rain_rate == 0.0:
			cell_radius = 0.0

	rain = rain_at(eye)
	var local := _forecast
	if cell_radius > 0.0:
		var distance := eye.distance_to(cell_center)
		var edge := 1.0 - smoothstep(0.55 * cell_radius, 1.4 * cell_radius, distance)
		local = _background().lerp(local, edge)
	if automatic:
		cover = move_toward(cover, local.x, 0.29 * delta)
		_mist = move_toward(_mist, local.w, 0.18 * delta)
		preset = 6 if cover > 0.64 else 5
		if rain > 0.0:
			preset = 9 if rain > 0.74 else (8 if rain > 0.42 else 7)
	else:
		cover = lerpf(_start.x, local.x, smoothstep(0.0, 3.5, _elapsed))
		_mist = lerpf(_start.w, local.w, smoothstep(0.0, 6.0, _elapsed))
	if automatic or _elapsed > 0.45:
		var target := clampf(local.z * WIND_MODES[wind_mode], 0.3, 3.0)
		wind = move_toward(wind, target, 0.84 * delta)


func _process(delta: float) -> void:
	if not _forest:
		return
	_elapsed += delta
	var eye := _eye()
	_conditions(_forest.clock, eye, delta)
	_update_temperature()
	breeze.advance(delta, wind, _forest.clock.hour, month)
	_soak_ground(delta)
	wetness = wetness_at(eye)
	drips = _read(_drainage, eye)
	_storm(delta)
	var nearby := cell_radius == 0 or eye.distance_to(cell_center) < cell_radius + 15.0
	var cell := Vector3(cell_center.x, cell_center.y, cell_radius)
	_rainfield.set_intensity(rain_rate if nearby else 0.0, drips, breeze.strength, breeze.direction, cell)
	_ambience.mix(breeze.strength, rain, drips, delta)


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
