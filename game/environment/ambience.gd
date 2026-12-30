extends Node3D
## The river replaces the canopy at the water's edge. Rain replaces both.
## WAV playback also works on the single-threaded Web export.
const STEPS := {
	"sand": preload("res://environment/audio/sand.wav"),
	"wet_litter": preload("res://environment/audio/wet_litter.wav"),
	"soil": preload("res://environment/audio/soil.wav"),
	"water": preload("res://environment/audio/water.wav"),
	"boards": preload("res://environment/audio/boards.wav"),
	"litter": preload("res://environment/audio/litter.wav"),
}
const STEP_DB := -12.5
var _world: Node3D
var _camera: Camera3D
var _river := AudioStreamPlayer3D.new()
var _drips := AudioStreamPlayer3D.new()
var _brush := AudioStreamPlayer3D.new()
var _canopy := AudioStreamPlayer.new()
var _shower := AudioStreamPlayer.new()
var _thunder := AudioStreamPlayer.new()
var _steps: Array[AudioStreamPlayer3D] = []
var _step_index := 0
var _playing := false
var _last_eye := Vector3.INF
var _river_weight := 0.0
var _water_gain := 0.105
var _brush_wait := 0.0


func setup(world: Node3D, camera: Camera3D) -> void:
	_world = world
	_camera = camera
	_canopy.stream = preload("res://environment/audio/canopy.wav")
	_shower.stream = preload("res://environment/audio/shower.wav")
	_thunder.stream = preload("res://environment/audio/thunder.wav")
	_river.stream = preload("res://environment/audio/river.wav")
	_drips.stream = preload("res://environment/audio/drips.wav")
	_brush.stream = preload("res://environment/audio/brush.wav")
	# Measure distance to the near bank below. Applying standard point-source
	# attenuation as well makes the river surge when crouching or wading.
	_river.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_river.panning_strength = 0.46
	_river.max_db = -18.0
	_drips.unit_size = 2.0
	_drips.max_db = -21.0
	_brush.unit_size = 1.0
	_brush.volume_db = -21.0
	_brush.max_db = -21.0
	_thunder.volume_db = -11.0
	for node in [_canopy, _shower, _river, _drips]:
		node.volume_db = -80.0
		add_child(node)
	add_child(_brush)
	add_child(_thunder)
	for i in 2:
		var foot := AudioStreamPlayer3D.new()
		foot.unit_size = 1.65
		foot.volume_db = STEP_DB
		foot.max_db = STEP_DB
		add_child(foot)
		_steps.append(foot)


func start() -> void:
	_playing = true


func _place_sources(eye: Vector3) -> void:
	# Find the nearest part of a bend, then crossfade over the next five
	# metres inland. Keep the source stable during small camera movement.
	var nearest := INF
	var previous := Vector3(_world.river_x(eye.z - 8.0), 0, eye.z - 8.0)
	var channel := previous
	for i in range(-3, 5):
		var z := eye.z + 2.0 * i
		var point := Vector3(_world.river_x(z), 0, z)
		var closest := Geometry3D.get_closest_point_to_segment(eye, previous, point)
		var d := eye.distance_squared_to(closest)
		if d < nearest:
			nearest = d
			channel = closest
		previous = point
	var horizontal := Vector2(eye.x - channel.x, eye.z - channel.z).length()
	var bank_distance: float = horizontal - _world.half_width(channel.z)
	_river_weight = 1.0 - smoothstep(1.8, 6.8, bank_distance)
	# Quiet island pools, a brighter rush at the cascade. Reuse the same
	# voice so overlapping bodies of water never raise the mix together.
	var pool: Vector2 = _world.MARSH
	var point := Vector2(eye.x, eye.z)
	var flood := 1.0 - smoothstep(5.0, 14.0, _world.marsh_distance(point.x, point.y))
	for pond in [_world.BAI, _world.FEN]:
		var influence := 1.0 - smoothstep(4.0, 18.0, point.distance_to(pond))
		if influence > flood:
			flood = influence
			pool = pond
	if "country" in _world:
		var country = _world.country
		var radius: float = country.pool_radius(point)
		var influence := 1. - smoothstep(7., 17., radius)
		if influence > flood:
			flood = influence
			# Keep the near shore in earshot on wide lily pools.
			var center: Vector2 = country.pools[country._key(point)]
			pool = point + (center - point).limit_length(7.)
	var falls := Vector2(_world.fall_bank + 1.2, _world.Cascade.FALL_Z)
	var cascade := 1.0 - smoothstep(2.0, 12.0, point.distance_to(falls))
	_water_gain = 0.105 + cascade * 0.020
	if flood > _river_weight:
		_river_weight = flood
		channel = Vector3(pool.x, 0, pool.y)
		_water_gain = 0.065
	elif cascade > 0.0:
		_river_weight = maxf(_river_weight, cascade)
		channel = channel.lerp(Vector3(falls.x, 1.0, falls.y), cascade)
	_river.global_position = channel
	if _last_eye == Vector3.INF or _drips.global_position.distance_squared_to(eye) > 30.0:
		_drips.global_position = eye + Vector3(-1.8, 1.6, 1.0)
	_last_eye = eye


func _fade(player, target: float, delta: float) -> void:
	# Stop inactive loops completely. Keep the same phase across small changes
	# to wind, light or camera direction, including pointer recapture.
	if not player.playing and target <= 0.0001:
		return
	var gain := move_toward(db_to_linear(player.volume_db), target, 0.19 * delta)
	if gain <= 0.0001:
		player.stop()
		player.volume_db = -80.0
		return
	player.volume_db = linear_to_db(gain)
	if not player.playing:
		player.play()


func mix(wind: float, rain: float, drips: float, delta: float) -> void:
	if not _playing:
		return
	_brush_wait = maxf(0.0, _brush_wait - delta)
	if _camera.global_position.distance_squared_to(_last_eye) > 0.01:
		_place_sources(_camera.global_position)
	var shower := smoothstep(0.0, 0.22, rain)
	# Equal-power fades avoid a dip halfway across a bank or shower front.
	# Retain the quiet canopy in a lull and give strong gusts less headroom.
	var dry := sqrt(1.0 - shower)
	var air := 0.067 + 0.023 * minf(wind, 2.0)
	_fade(_river, dry * sqrt(_river_weight) * _water_gain, delta)
	_fade(_canopy, dry * sqrt(1.0 - _river_weight) * air, delta)
	_fade(_shower, sqrt(shower) * (0.074 + 0.099 * rain), delta)
	_fade(_drips, (1.0 - smoothstep(0.0, 0.06, rain)) * drips * 0.084, delta)


func thunder() -> void:
	if _playing:
		_thunder.play()


func step(pos: Vector3, surface: String, gain := 1.) -> void:
	if not _playing:
		return
	var foot := _steps[_step_index]
	_step_index = 1 - _step_index
	foot.stream = STEPS.get(surface, STEPS.soil)
	foot.global_position = pos
	# A lowered ear is closer to the boots. Cap the near-field gain as
	# well, so the quieter cadence stays audible below a normal stride.
	foot.volume_db = STEP_DB - 8. * (1. - minf(gain, 1.))
	foot.max_db = foot.volume_db
	# Keep the two footfalls subtly distinct without choosing random sounds.
	foot.pitch_scale = 0.99 if _step_index == 0 else 1.015
	foot.play()


func brush_contact(at: Vector3) -> void:
	if not _playing or _brush_wait > 0.0:
		return
	_brush.global_position = at
	_brush.play()
	_brush_wait = 1.6
