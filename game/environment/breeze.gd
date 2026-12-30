extends Node3D
## A sequence of still intervals and moving pockets of air. The calendar
## biases each new gust, but holding the sky never freezes air in motion.

var strength := 0.0
# The visible wave travels with the existing breeze, even between gusts.
var wave_phase := 0.
var direction := Vector2.RIGHT

var _rng := RandomNumberGenerator.new()
var _age := -1.6
var _duration := 4.5
var _peak := 1.2
var _target := 0.0
var _front := false
var _initial := 0.0
var _camera: Camera3D
var _ink := ImmediateMesh.new()
var _white := StandardMaterial3D.new()
var _origin := Vector3.ZERO
var _tracing := false
var _cooldown := 0.0


func _init() -> void:
	_rng.seed = 47531


func setup(camera: Camera3D) -> void:
	_camera = camera
	_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_white.vertex_color_use_as_albedo = true
	_white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strokes := MeshInstance3D.new()
	strokes.mesh = _ink
	strokes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strokes)


# The outflow ahead of a shower interrupts even a long lull.
func front() -> void:
	_front = true
	_initial = strength
	_age = 0.0
	_peak = _rng.randf_range(1.15, 1.45)
	_duration = _rng.randf_range(5.0, 7.0)


func advance(delta: float, prevailing: float, hour: float, month: int) -> void:
	if delta <= 0.0:
		return
	_age += delta
	wave_phase = fmod(wave_phase + delta, 3600.)
	_cooldown -= delta
	if _age >= _duration:
		_front = false
		_initial = 0.0
		# Convective mixing is strongest after midday. Storms shorten the gaps.
		var mixing := 0.5 + 0.5 * cos((hour - 14.0) * TAU / 24.0)
		var squall := smoothstep(1.0, 3.0, prevailing)
		_age = -_rng.randf_range(2.2, 7.0) * lerpf(1.35 - mixing * 0.55, 0.28, squall)
		_duration = _rng.randf_range(3.6, 7.4)
		_peak = _rng.randf_range(0.75, 1.44) * lerpf(0.76 + mixing * 0.33, 1.0, squall)
		# A modest seasonal shift under the much larger canopy eddies.
		var seasonal := 0.42 * cos((month - 1) * TAU / 12.0)
		_target = seasonal + _rng.randf_range(-2.25, 2.25)
	if _age < 0.0:
		# Veer between gusts, keeping each advancing wave coherent even far
		# from the map origin.
		direction = Vector2.from_angle(rotate_toward(direction.angle(), _target, 1.2 * delta))
	var attack := smoothstep(0.0, 1.05, _age)
	var decay := 1.0 - smoothstep(_duration * 0.39, _duration, _age)
	var peak := _peak * prevailing
	if _front:
		peak = maxf(peak, 1.75)
	var pulse := 0.94 + 0.06 * sin(3.2 * _age)
	var target := clampf(lerpf(_initial, peak * pulse, attack) * decay, 0.0, 3.0)
	strength = move_toward(strength, target, delta * 3.2)
	if _camera:
		_trace()


# Two tapered brushstrokes, anchored in world space at launch. Geometry
# occludes them and the player can turn away or walk right through them.
func _trace() -> void:
	var t := (_age - 0.68) / 1.38
	if _tracing:
		_ink.clear_surfaces()
		if t < 0.0 or t >= 1.0:
			_tracing = false
	if t < 0.0 or t >= 1.0:
		return
	if not _tracing:
		if _cooldown > 0.0 or strength < 0.68 or t > 0.3:
			return
		_tracing = true
		_cooldown = 8.0
		var view := _camera.global_basis
		_origin = _camera.global_position - view.z * 4.5 + view.x * sin(_duration * 4.0) * 0.95
		_origin.y += 0.32 * cos(_duration * 3.0)
	var heading := Vector3(direction.x, 0.0, direction.y)
	var fade := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.68, 1.0, t))
	for line in 2:
		_ink.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _white)
		for i in 25:
			var u := i / 24.0
			var along := (t - 0.5) * 4.6 + (u - 0.5) * (1.62 - line * 0.64) - line * 0.42
			var lift := 0.12 * sin(2.7 * along) - line * 0.11
			var point := _origin + heading * along + Vector3.UP * lift
			var width := (0.016 - 0.005 * line) * sin(PI * u)
			_ink.surface_set_color(Color(0.98, 1.0, 0.98, fade * (0.85 - line * 0.19)))
			_ink.surface_add_vertex(point - Vector3.UP * width)
			_ink.surface_add_vertex(point + Vector3.UP * width)
		_ink.surface_end()
