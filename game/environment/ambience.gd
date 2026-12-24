extends Node3D
## WAV sample playback works without a mixing thread on the Web export.
const STEPS := {
	"soil": preload("res://environment/audio/soil.wav"),
	"water": preload("res://environment/audio/water.wav"),
	"boards": preload("res://environment/audio/boards.wav"),
	"litter": preload("res://environment/audio/litter.wav"),
}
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
var _sounds := RandomNumberGenerator.new()


func setup(world: Node3D, camera: Camera3D) -> void:
	_world = world
	_camera = camera
	_sounds.seed = 52398
	_canopy.stream = preload("res://environment/audio/canopy.wav")
	_shower.stream = preload("res://environment/audio/shower.wav")
	_thunder.stream = preload("res://environment/audio/thunder.wav")
	_river.stream = preload("res://environment/audio/river.wav")
	_drips.stream = preload("res://environment/audio/drips.wav")
	_brush.stream = preload("res://environment/audio/brush.wav")
	_river.unit_size = 4.5
	_river.max_distance = 32.0
	_river.max_db = -6.0
	_drips.unit_size = 3.5
	_drips.max_db = -5.0
	# The default ten-metre reference distance amplified incidental leaf
	# noises at ankle range. Bound their gain even when crouched.
	_brush.unit_size = 1.0
	_brush.volume_db = -17.0
	_brush.max_db = -17.0
	_thunder.volume_db = -6.0
	for node in [_canopy, _shower, _thunder, _river, _drips, _brush]:
		add_child(node)
	for i in 2:
		var foot := AudioStreamPlayer3D.new()
		foot.unit_size = 1.65
		foot.volume_db = -12.5
		foot.max_db = -12.5
		add_child(foot)
		_steps.append(foot)


func start() -> void:
	if _playing:
		return
	_playing = true
	mix(1.0, 0.0, 0.0)
	for node in [_canopy, _shower, _river, _drips]:
		node.play()


func mix(wind: float, rain: float, drips: float) -> void:
	if not _playing:
		return
	# Find a nearby stretch of water rather than panning to the horizon on a bend.
	var eye := _camera.global_position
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
	_river.global_position = channel
	_river.volume_db = linear_to_db(0.39 + 0.09 * rain)
	_canopy.volume_db = linear_to_db(0.10 + 0.095 * wind)
	_shower.volume_db = linear_to_db(maxf(0.0001, rain * 0.44))
	_drips.volume_db = linear_to_db(maxf(0.0001, drips * 0.49))
	if _drips.global_position.distance_squared_to(eye) > 30.0:
		_drips.global_position = eye + Vector3(-1.8, 1.6, 1.0)


func thunder() -> void:
	if _playing:
		_thunder.play()


func step(pos: Vector3, surface: String) -> void:
	if not _playing:
		return
	var foot := _steps[_step_index]
	_step_index = 1 - _step_index
	foot.stream = STEPS.get(surface, STEPS.soil)
	foot.global_position = pos
	foot.pitch_scale = _sounds.randf_range(0.89, 1.09)
	foot.play()
	if surface in ["soil", "litter"] and _sounds.randf() < 0.28:
		_brush.global_position = foot.global_position + Vector3(0.24, 0.6, 0.42)
		_brush.pitch_scale = _sounds.randf_range(0.7, 1.03)
		_brush.play()
