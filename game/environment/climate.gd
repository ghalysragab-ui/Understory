extends RefCounted
## The calendar chooses a day's front once. Its progress is a pure function of
## civil time so frame rate, reloads and a paused sky cannot move a shower.
const SEED := 61431
# WorldClim 2.1, 1970–2000 monthly precipitation near Epulu (1.40 N, 28.58 E).
# Millimetres set the seasonal envelope. Individual storms are fictional.
const MONTHLY_MM := [62, 84, 151, 186, 159, 144, 140, 184, 172, 174, 141, 90]

# CRU CL 2.0, 1961–90, same 10-arcminute grid square. A rain day
# at one site and a system touching any part of the forest are distinct.
const WET_DAYS := [8.8, 9.5, 13.5, 16.5, 16.2, 9.3, 9.1, 11.2, 14.9, 16.7, 14.7, 10.9]
const WIND_10M := [1.1, 1.2, 1.3, 1.1, 1.1, 1.1, 1.0, 1.1, 1.1, 1.1, 1.1, 1.0]
const MARGIN := 1415.0  # Half the diagonal of the walkable forest in metres.
# A trace near the rim can contribute less than 0.1 mm in a whole pass.
const WET_RADIUS := 0.948
# Integral of the circular rain profile over a unit square centred on the
# cell, in units of its diameter. See tests/test_climate.gd for gauge checks.
const PROFILE_MEAN := PI * (0.48 + 0.30 * 0.52 * 0.52) / 4.0

var date := -1
var onset := 0.0
var duration := 0.0
var peak := 0.0
var front := false
var background := Vector4.ZERO
var center := Vector2.ZERO
var radius := 0.0
var _rate := 0.0  # core mm/h before pulses and spatial attenuation
var _phase := 0.0
var _midpoint := Vector2.ZERO
var _heading := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


static func season(month: int, fraction: float) -> float:
	# Cross the year boundary smoothly. Each month is centred on its midpoint.
	var t := month - 1.5 + fraction
	var i := floori(t)
	var mm := lerpf(MONTHLY_MM[posmod(i, 12)], MONTHLY_MM[posmod(i + 1, 12)], smoothstep(0, 1, t - i))
	return inverse_lerp(62.0, 186.0, mm)


func plan(clock) -> void:
	if date == clock.day:
		return
	date = clock.day
	# Short wet or dry runs can persist across midnight. Reconstruct the
	# regional weather roll from the date so month skips give the same sky.
	var source_day := date
	while source_day > 0:
		_rng.seed = 539017 + source_day
		if _rng.randf() >= 0.19:
			break
		source_day -= 1
	_rng.seed = SEED + source_day
	var chance := _rng.randf()
	_rng.seed = SEED + date
	_rng.randf()  # Advance past the date's weather roll.
	var index: int = clock.month - 1
	var frequency: float = WET_DAYS[index] / clock.days_in_month()
	radius = 0.0
	center = Vector2.ZERO
	peak = 0.0
	duration = 0.0
	onset = 0.0
	_rate = 0.0

	# Sample the path of a rain feature on a much larger plane. A distant
	# centre can still sweep a corner. The extra track width compensates
	# for those near misses without increasing rain frequency at a gauge.
	var window := _rng.randf()
	var start := _rng.randf()
	var size := clampf(exp(_rng.randfn(log(3100.0), 0.90)), 425.0, 24000.0)
	var half_track := size + MARGIN
	# A narrow cell can miss most of the larger map even on a rainy day.
	# Cap the lateral offset before the implied daily probability exceeds one.
	var across := minf(half_track, size * WET_RADIUS / frequency)
	if chance >= frequency * across / (size * WET_RADIUS):
		return
	radius = size
	_heading = Vector2.from_angle(_rng.randf_range(-PI, PI))
	_midpoint = _heading.orthogonal() * _rng.randf_range(-across, across)
	_phase = _rng.randf_range(0.0, TAU)
	# Storm motion aloft is faster than the wind under the canopy. Larger
	# systems persist longer. The moving core can pulse several times.
	var speed := _rng.randf_range(2.6, 7.4)
	duration = clampf(2.0 * half_track / (3600.0 * speed), 0.3, 5.5)
	if window < 0.22:
		onset = lerpf(0.1, 11.5, start)
	elif window < 0.85:
		onset = lerpf(12.0, 17.7, start)
	else:
		onset = lerpf(17.7, 23.99 - duration, start)

	# Expected liquid depth per wet day. Correct for radial falloff,
	# variable travel time and the fraction of tracks that miss the site.
	var depth: float = MONTHLY_MM[index] / WET_DAYS[index]
	var spread := 0.58
	depth *= exp(_rng.randfn(-0.5 * spread * spread, spread))
	_rate = depth * WET_RADIUS * (half_track / radius) / (PROFILE_MEAN * duration)
	peak = _intensity(_rate)


static func _intensity(mm_hour: float) -> float:
	# Soft saturation keeps extreme showers within the particle budget.
	return 1.0 - exp(-mm_hour / 30.0)


static func footprint(distance_ratio: float) -> float:
	return 1.0 - smoothstep(0.48, 1.0, distance_ratio)


func position_at(phase: float) -> Vector2:
	return _midpoint + _heading * (radius + MARGIN) * (phase * 2.0 - 1.0)


func core_rate(phase: float) -> float:
	if phase <= 0.0 or phase >= 1.0:
		return 0.0
	var pulses := 1.0 + 0.42 * sin(phase * TAU * 2.0 + _phase) + 0.26 * sin(phase * TAU * 4.6 - _phase)
	return _rate * pulses


func mm_per_hour(p: Vector2, phase: float) -> float:
	if radius <= 0.0:
		return 0.0
	return core_rate(phase) * footprint(p.distance_to(position_at(phase)) / radius)


func sample(clock, humidity: float) -> Vector4:
	plan(clock)
	var hour: float = clock.hour
	var sun := smoothstep(6, 14, hour) * (1.0 - smoothstep(15, 19, hour))
	var dawn := smoothstep(2, 5.75, hour) * (1.0 - smoothstep(5.75, 9.2, hour))
	var t: float = date * 24.0 + hour
	var clouds := 0.5 + 0.32 * sin(t * 0.62) + 0.18 * sin(t * 1.63)
	var cover := clampf(humidity * 0.26 + clouds * (0.22 + 0.40 * humidity) + sun * 0.10 - 0.07, 0.0, 0.83)
	var mist := dawn * (0.09 + 0.30 * humidity)
	var prevailing: float = (0.75 + 0.37 * sun + 0.20 * clouds) * WIND_10M[clock.month - 1] / 1.1
	front = false
	background = Vector4(cover, 0.0, prevailing, mist)
	if peak == 0.0:
		return background

	var elapsed := hour - onset
	front = elapsed >= -0.25 and elapsed < duration
	var buildup := smoothstep(-0.90, 0.05, elapsed) * (1.0 - smoothstep(0.0, 1.2, elapsed - duration))
	var squall := smoothstep(-0.32, 0.12, elapsed) * (1.0 - smoothstep(-0.15, 0.43, elapsed - duration))
	var phase := elapsed / duration
	center = position_at(clampf(phase, -0.25, 1.25))
	var rain := _intensity(core_rate(phase))
	var clearing := smoothstep(0.68, 1.0, phase) * (1.0 - smoothstep(0.0, 1.45, elapsed - duration))
	cover = lerpf(cover, 0.76 + peak * 0.24, buildup)
	prevailing += (0.34 + 1.55 * peak) * squall
	mist += 0.38 * rain + (0.19 + humidity * 0.40) * clearing
	return Vector4(cover, rain, prevailing, mist)
