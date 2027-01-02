extends RefCounted
## The ledger owns the drifting surface point. Bobbing and the initial
## ascent affect only the mesh, never the marker, save or pickup position.
const River := preload("res://fauna/river_notes.gd")
const H := preload("res://fauna/habitats.gd")
const Lodge := preload("res://forest/lodge.gd")
const Country := preload("res://forest/country.gd")
# Match the drift of the footstep rings in current.gdshader.
const CURRENT := .18
const BACKWATER := .015
var _trail: Dictionary
var _from: Vector3
var _to: Vector3
var _fraction := 1.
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
	_trail = trail
	_to = trail.at
	_heading = Basis(Vector3.UP, trail.get("yaw", 0.))
	_half = size.y * .5
	_phase = fposmod(_to.z * 1.9 + _to.x * .87, TAU)


# Shoals use instanced meshes. Start the side-lying specimen upright at
# the swimmer's depth and roll around its own centre as it surfaces.
func rise_from(y: float, pitch: float, individual: int) -> void:
	_depth = minf(0., y)
	_pitch = pitch
	_roll = 1.47 if individual & 1 else -1.47
	_rise = clampf(.42 - _depth * 1.35, .48, 2.1)


func rising() -> bool:
	return _elapsed < _rise


static func _open(world, p: Vector3) -> bool:
	if p.z >= Country.LIMIT - .5 or world.height_at(p.x, p.z) > -.028:
		return false
	# Reuse the silhouettes that interrupt the visible current at camp.
	if absf(p.z - 8.) < 35.:
		if Lodge.on_boards(Vector3(p.x, Lodge.CENTRE.y, p.z)):
			return false
		for stone: Vector3 in world.stones:
			if stone.z > 0. and Vector2(p.x - stone.x, p.z - stone.y).length_squared() < (stone.z + .24) ** 2:
				return false
	return true


# A one-second stretch of current. Follow the same lane through bends and
# narrowing channels. The shallows run slower and the dock diverts water
# toward the open channel on its eastern side.
static func downstream(world, at: Vector3) -> Vector3:
	var width: float = world.half_width(at.z)
	var lane: float = (at.x - world.river_x(at.z)) / width
	var speed := BACKWATER
	var slope := 0.
	if absf(lane) <= 1.:
		speed = CURRENT * (1. - .62 * smoothstep(.38, 1., absf(lane)))
		slope = world.river_x(at.z + 1.) + lane * world.half_width(at.z + 1.) - at.x
		var upstream := Lodge.CENTRE.z - at.z
		if upstream > -3.8 and upstream < 10.:
			var passage := Lodge.CENTRE.x + 3.65
			slope = maxf(slope, (passage - at.x) / maxf(.75, upstream - 4.))
	var flow := Vector3(slope, 0., 1.).normalized()
	# Slide around a stone or the end of a sandbar. If water is too
	# shallow in every direction, settle against the edge.
	var side := -1. if lane > 0. else 1.
	for turn in [0., .64, -.64, 1.21, -1.21, 1.56, -1.56]:
		var direction := flow.rotated(Vector3.UP, turn * side)
		if direction.z < 0.:
			continue
		var target := at + direction * speed
		target.y = 0.
		if _open(world, target) and _open(world, target + direction * .25):
			return target
	return at


func advance(dt: float, world) -> Transform3D:
	var start := maxf(_elapsed, _rise)
	_elapsed += dt
	if _elapsed > start:
		# Interpolate short stretches to avoid per-frame terrain queries
		# and losing tiny displacements to float precision far from camp.
		_fraction += _elapsed - start
		while _fraction >= 1.:
			_fraction -= 1.
			_from = _to
			_to = downstream(world, _from)
		_trail.at = _from.lerp(_to, _fraction)
	var left := 1. - smoothstep(0., _rise, _elapsed) if _rise > 0. else 0.
	var wave := sin(_phase + _elapsed * 2.45)
	var swell := cos(_phase * .59 + _elapsed * 1.54)
	# Limit the heave to a fraction of the thickness, even for juveniles.
	var lift := minf(.012, _half * .22) * (.7 * wave + .3 * swell)
	var center: Vector3 = _trail.at + Vector3.UP * lerpf(lift - .06 * _half, _depth, left)
	var tilt := lerpf(.026 * swell, _pitch, left)
	var roll := lerpf(.082 * wave, _roll, left)
	var frame := _heading * Basis.from_euler(Vector3(tilt, 0., roll))
	return Transform3D(frame, center - frame.y * _half)
