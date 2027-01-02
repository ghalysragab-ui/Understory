extends RefCounted
## Visual motion only. The field record stays at the surface above the
## swimmer so saving, streaming and the pickup marker never accumulate drift.
const River := preload("res://fauna/river_notes.gd")
const H := preload("res://fauna/habitats.gd")
var _at: Vector3
var _heading: Basis
var _half: float
var _phase: float
var _elapsed := 0.
var _rise := 0.
var _depth := 0.
var _pitch := 0.
var _roll := 0.


static func is_fish(kind: int) -> bool:
	return kind in H.FISH or (kind >= River.BASE and kind < River.BASE + River.HIPPO)


func _init(trail: Dictionary, size: Vector3) -> void:
	_at = trail.at
	_heading = Basis(Vector3.UP, trail.get("yaw", 0.))
	_half = size.y * .5
	_phase = fposmod(_at.z * 1.9 + _at.x * .87, TAU)


# Shoals use instanced meshes. Start the side-lying specimen upright at
# the swimmer's depth and roll around its own centre as it surfaces.
func rise_from(y: float, pitch: float, individual: int) -> void:
	_depth = minf(0., y)
	_pitch = pitch
	_roll = 1.47 if individual & 1 else -1.47
	_rise = clampf(.42 - _depth * 1.35, .48, 2.1)


func advance(dt: float) -> Transform3D:
	_elapsed += dt
	var left := 1. - smoothstep(0., _rise, _elapsed) if _rise > 0. else 0.
	var wave := sin(_phase + _elapsed * 2.45)
	var swell := cos(_phase * .59 + _elapsed * 1.54)
	# Limit the heave to a fraction of the thickness, even for juveniles.
	var lift := minf(.012, _half * .22) * (.7 * wave + .3 * swell)
	var center := _at + Vector3.UP * lerpf(lift - .06 * _half, _depth, left)
	var tilt := lerpf(.026 * swell, _pitch, left)
	var roll := lerpf(.082 * wave, _roll, left)
	var frame := _heading * Basis.from_euler(Vector3(tilt, 0., roll))
	return Transform3D(frame, center - frame.y * _half)
