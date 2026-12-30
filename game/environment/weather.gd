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
const GRID := 768
const CELL := 16.0
const HISTORY := 1024
const REACH := 10  # 160 m around the observer, past the last visible mesh.


class RainStep:
	var center: Vector2
	var radius: float
	var rain: float
	var dt: float
	var evaporation: float
	var count := 1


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
var _samples: Array[RainStep] = []
var _seen := PackedInt32Array()
var _step := 0
var _run := 0
var _evaporated := 0.
var _origin_cell := Vector2i(-1, -1)
var _dirty := false
var _grid_delta := 0.0
var _next_strike := 5.5
var _thunder_delay := -1.0
var _rainfield := preload("res://environment/precipitation.gd").new()
var _ambience := preload("res://environment/ambience.gd").new()


func setup(world: Node3D, camera: Camera3D) -> void:
	_forest = world
	_camera = camera
	_samples.resize(HISTORY)
	for i in HISTORY:
		_samples[i] = RainStep.new()
	_seen.resize(GRID * GRID)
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


func footstep(pos: Vector3, surface: String, gain := 1.) -> void:
	_ambience.step(pos, surface, gain)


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
	# Include remote probes from wildlife even outside the render window.
	if _damp:
		var q := (p / CELL + Vector2.ONE * (0.5 * GRID - 0.5)).clampf(0, GRID - 1.001)
		var i := floori(q.y) * GRID + floori(q.x)
		_integrate(i)
		_integrate(i + 1)
		_integrate(i + GRID)
		_integrate(i + GRID + 1)
	return _read(_water, p)


func _water_image() -> Image:
	return Image.create_from_data(GRID, GRID, false, Image.FORMAT_R8, _water_bytes)


func _background() -> Vector4:
	return _climate.background if automatic else Vector4(0.16 + 0.19 * moisture, 0, 0.85, 0)


# Keep the original 16 m samples and 4 Hz cadence without simulating 144 km²
# per tick. Replay missing rain steps when a sample enters view. Long-absent
# patches reconstruct from the most recent 256+ seconds of weather.
func _integrate(k: int) -> void:
	var first := _seen[k]
	if first == _step:
		return
	var water := _water[k]
	var runoff := _drainage[k]
	if first < _step - HISTORY:
		first = _step - HISTORY
		water = 0.
		runoff = 0.
	@warning_ignore("integer_division")
	var p := (Vector2(k % GRID, k / GRID) - Vector2.ONE * (.5 * GRID - .5)) * CELL
	var index := first
	while index < _step:
		var tick := _samples[index % HISTORY]
		index += tick.count
		var rate := tick.rain
		if tick.radius > 0.:
			rate *= Climate.footprint(p.distance_to(tick.center) / tick.radius)
		water = clampf(water + rate * .23 * tick.dt - tick.evaporation, 0., 1.)
		runoff = move_toward(runoff, minf(1., rate * 2.), (.032 if rate < .1 else .27) * tick.dt)
	_seen[k] = _step
	_water[k] = water
	_drainage[k] = runoff
	var value := roundi(water * 255.)
	if value != _water_bytes[k]:
		_water_bytes[k] = value
		_dirty = true


func _soak_ground(delta: float) -> void:
	var post := not automatic and preset == 0 and _elapsed <= 6.0
	if not _damp and rain_rate == 0.0 and not post:
		return
	_grid_delta += delta
	var cell := Vector2i((_eye() / CELL + Vector2.ONE * (.5 * GRID)).floor())
	if _grid_delta >= .25:
		_record(_grid_delta, post)
		_grid_delta = 0.
	elif cell == _origin_cell:
		return
	_origin_cell = cell
	for j in range(maxi(0, cell.y - REACH), mini(GRID, cell.y + REACH + 1)):
		for i in range(maxi(0, cell.x - REACH), mini(GRID, cell.x + REACH + 1)):
			_integrate(j * GRID + i)
	if _dirty:
		wetness_map.update(_water_image())
		_dirty = false


func _record(dt: float, post: bool) -> void:
	# Evaporation depends on regional sky, independent of the observer.
	var sun := maxf(0.0, sin((_forest.clock.hour - 6.0) * TAU / 24.0))
	var drying := (0.004 + sun * 0.020) * (1.0 - 0.32 * moisture)
	var sky := _background().x if cell_radius > 0 else cover
	drying *= 1.0 - 0.65 * sky
	if not automatic_temp:
		drying *= pow(2.0, (temperature - 24.0) / 10.0)
	var tick := _samples[_step % HISTORY]
	tick.dt = dt
	tick.evaporation = drying * dt
	tick.rain = 1. if post else rain_rate
	tick.radius = cell_radius if tick.rain > 0. and not post else 0.
	tick.center = cell_center
	tick.count = 1
	# A long dry interval or a held front has a constant target. Let cold
	# samples take up to 64 steps at once. Keep every intermediate tick for
	# observers who are already within the run. In wet weather combine
	# only equal drying rates, so saturation is still integrated exactly.
	var lead := _samples[_run % HISTORY]
	if (
		_step > _run
		and lead.count < 64
		and lead.rain == tick.rain
		and (
			tick.rain == 0.
			or (
				lead.center == tick.center
				and lead.radius == tick.radius
				and is_equal_approx(lead.evaporation / lead.dt, drying)
			)
		)
	):
		lead.count += 1
		lead.dt += dt
		lead.evaporation += tick.evaporation
	else:
		_run = _step
	_step += 1
	_damp = true
	_evaporated = 0. if tick.rain > 0. else _evaporated + minf(.032, drying) * dt
	if _evaporated >= 1.:
		# The wettest possible soil and canopy sample have both dried out.
		_step = 0
		_seen.fill(0)
		_water.fill(0.)
		_drainage.fill(0.)
		_water_bytes.fill(0)
		_dirty = true
		_damp = false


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
