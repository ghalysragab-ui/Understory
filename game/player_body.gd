extends Node3D
## World-space sole anchors remain planted until toe-off. An upright sprint includes
## a short airborne phase. The same pose drives the meshes and the forest.
const Meshes := preload("res://player_mesh.gd")
const ANKLE := Vector3(0, 0.084, 0.059)
const STANCE := 0.123
const WALK_STEP := 0.86  # Just under three footfalls per second at 2.55 m/s.
var joints := PackedVector3Array()
var foot_forward := Vector3.FORWARD
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _parts := [{}, {}]
var _tilt := [0.0, 0.0]
var _support := PackedVector3Array([Vector3.UP, Vector3.UP])
var _moving := 0
var _phase := 0.0
var _start: Vector3
var _walking := false
var _first := true
var _air := false
var _run := 0.0
var _breath := 0.0
var _clock
var _hour_hand: MeshInstance3D
var _minute_hand: MeshInstance3D
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	var meshes := Meshes.new()
	_torso = meshes.attach(self, "torso")
	_head = meshes.attach(self, "head")
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for i in 2:
		for part in ["thigh", "shin", "foot", "arm", "forearm", "hand"]:
			_parts[i][part] = meshes.attach(self, part, _side(i))
	# Keep the watch face and its two pivots in the same forearm space.
	var dial := Node3D.new()
	_parts[0].forearm.add_child(dial)
	dial.scale.y = 1. / Meshes.ARM_LENGTH
	dial.position = (Meshes.WATCH_CENTER + Vector3.FORWARD * 0.012) * dial.scale
	_hour_hand = meshes.attach(dial, "hour")
	_minute_hand = meshes.attach(dial, "minute")
	_minute_hand.position.z = -0.001
	var world := get_parent().get_parent()
	if world and "clock" in world:
		_clock = world.clock
	_ray.collision_mask = 1
	joints.resize(8)


func reset() -> void:
	rotation.y = 0.0
	_moving = 0
	_walking = false
	_air = false
	_phase = 0.0
	_run = 0.0
	for i in 2:
		joints[i] = _rest(i)
		_tilt[i] = 0.0
		_support[i] = Vector3.UP
	_pose(0.0)


func _side(i: int) -> float:
	return -1.0 if i == 0 else 1.0


func _rest(i: int) -> Vector3:
	return to_global(Vector3(_side(i) * STANCE, 0, -0.088))


func _ground(p: Vector3, foot := -1, blend := 1.) -> Vector3:
	_ray.from = p + Vector3.UP * 0.41
	_ray.to = p - Vector3.UP * 0.45
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	var landed: bool = not hit.is_empty() and hit.normal.y > 0.56
	if foot >= 0:
		var up: Vector3 = hit.normal if landed else Vector3.UP
		# Follow slopes while limiting the ankle on a sharp root ridge.
		if up.y < .91:
			up = Vector3.UP.slerp(up, .42 / Vector3.UP.angle_to(up))
		_support[foot] = _support[foot].lerp(up, blend).normalized()
	if landed:
		return hit.position
	return p


# Returns the index of the foot that just took the weight, or -1.
func advance(
	delta: float, travel: Vector3, grounded: bool, lowered: float, sprint: bool, crouched := false
) -> int:
	if global_position.distance_squared_to(joints[6]) > 2.25:
		reset()
	var contact := -1
	travel.y = 0
	_breath = fmod(_breath + delta * (2.08 + 1.7 * _run), TAU)
	# A low run has a shorter arm pump and never breaks ground contact.
	# Use the gait, not the delayed eye height, to time sprint contacts.
	var brisk := sprint and not crouched
	var effort := 0.
	if sprint and travel.length_squared() > 1.8 * delta * delta:
		effort = 1. if brisk else .45
	_run = move_toward(_run, effort, delta * 8.0)
	# Turn the hips into a diagonal or side step while the view keeps its
	# bearing. Backpedalling uses the same gait in reverse.
	var local: Vector3 = get_parent().global_basis.inverse() * travel
	var angle := 0.0
	if travel.length_squared() >= 0.000001:
		if local.z > 0.001:
			local = -local
		angle = clampf(atan2(-local.x, -local.z), -PI * 0.5, PI * 0.5)
	rotation.y = rotate_toward(rotation.y, angle, delta * 7.2)
	if not grounded:
		_walking = false
		_air = true
		for i in 2:
			var target := _rest(i) + global_basis * Vector3(0, 0.1, _side(i) * 0.12)
			joints[i] = (joints[i] + travel).lerp(target, minf(1.0, delta * 16.0))
			joints[i].y = maxf(joints[i].y, global_position.y + 0.034)
			_tilt[i] = -0.22
			_support[i] = Vector3.UP
	elif _air or travel.length_squared() < 0.000001:
		# Finish a partial step softly. Never leave a foot hanging in the air.
		for i in 2:
			var rest := _ground(_rest(i), i, minf(1., 15. * delta))
			joints[i] = rest if _air else joints[i].move_toward(rest, delta * 2.05)
			_tilt[i] = move_toward(_tilt[i], 0.0, 3.0 * delta)
		_walking = false
		_air = false
	else:
		var dir := travel.normalized()
		var lateral := dir.dot(get_parent().global_basis.x)
		var stride := lerpf(WALK_STEP, .45, lowered)
		if sprint:
			stride = 1.39 if brisk else .62
		# At speed a shorter ground-contact time puts the heel down under
		# the body, then lifts the trailing foot before the next impact.
		var stance := 0.56 if brisk else 1.0
		if not _walking:
			if absf(lateral) > 0.6:
				_moving = 1 if lateral > 0 else 0
			_start = joints[_moving]
			_first = true
			_phase = 0.0
			_walking = true
		_phase += travel.length() / (stride * (0.5 if _first else 1.0))
		var t := minf(_phase, 1.0)
		var reach := stance * 0.5 + (1.0 - t) * (0.5 if _first else 1.0)
		var goal := _ground(_rest(_moving) + dir * stride * reach, _moving,
			smoothstep(.31, 1., t))
		var lift := sin(PI * t)
		joints[_moving] = _start.lerp(goal, smoothstep(0.0, 1.0, t))
		joints[_moving].y += lift * (0.13 if brisk else 0.101) * (1.0 - 0.38 * lowered)
		if brisk and t > stance:
			var other := 1 - _moving
			var push := smoothstep(stance, 1.0, t)
			var target := _rest(other) - dir * 0.43 + Vector3.UP * 0.208
			joints[other] = joints[other].lerp(target, push)
			_tilt[other] = -0.69 * push
		# A high toe clears a root partway through the stride even if the
		# intended heel strike lies on the lower ground on its far side.
		var mid := joints[_moving]
		mid.y = global_position.y
		var ledge := _ground(mid + dir * 0.078)
		if ledge.y > minf(goal.y, _start.y) + 0.045:
			joints[_moving].y = maxf(joints[_moving].y, ledge.y + 0.06 * lift)
		if t >= 1.:
			joints[_moving] = goal
		_tilt[_moving] = -0.31 * sin(TAU * t) * lift - _run * 0.69 * (1. - smoothstep(0., 0.69, t))
		if _phase >= 1.0:
			contact = _moving
			_moving = 1 - _moving
			_start = joints[_moving]
			_phase -= 1.0
			_first = false
	_pose(lowered)
	if contact >= 0:
		foot_forward = -_parts[contact].foot.global_basis.z
	return contact


# Equal-length two-link inverse kinematics. The bend pole distinguishes
# a knee from an elbow and keeps the silhouette stable on uneven ground.
func _bend(a: Vector3, b: Vector3, pole: Vector3, length: float) -> Vector3:
	var axis := a.direction_to(b)
	var h := sqrt(maxf(0.0, length * length - a.distance_squared_to(b) * 0.25))
	return (a + b) * 0.5 + pole.slide(axis).normalized() * h


func _span(mesh: Node3D, low: Vector3, high: Vector3) -> void:
	var up := high - low
	var right := Vector3.RIGHT.slide(up.normalized()).normalized()
	mesh.transform = Transform3D(Basis(right, up, right.cross(up).normalized()), low)


func _pose(crouch: float) -> void:
	var hour: float = _clock.hour if _clock else 10.15
	_hour_hand.rotation.z = hour * TAU / 12.
	_minute_hand.rotation.z = fmod(hour, 1.) * TAU
	var feet := [to_local(joints[0]), to_local(joints[1])]
	var split := clampf((feet[0].z - feet[1].z) * 0.5, -0.43, 0.43)
	var dip := 0.36 * split * split + 0.046 * _run * sin(PI * _phase)
	# Leave space for the trailing knee during the longer low stride.
	var low_run := crouch * _run
	var height := 0.936 - 0.498 * crouch - dip + .05 * low_run
	var pelvis := Vector3(-0.016 * split, height, 0.014 + 0.167 * crouch)
	var lean := -0.54 * crouch - 0.19 * _run + 0.006 * sin(_breath)
	var spine := Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, -0.31 * split)
	_torso.transform = Transform3D(spine, pelvis)
	_head.position = pelvis + spine * Vector3(0, 0.684, -0.035)
	joints[6] = to_global(pelvis)
	joints[7] = to_global(pelvis + spine.y * 0.43)
	for i in 2:
		var s := _side(i)
		var parts: Dictionary = _parts[i]
		var sole := Basis(Vector3.UP, -s * 0.095) * Basis(Vector3.RIGHT, _tilt[i])
		if _support[i].y < .99999:
			var surface := (global_basis.inverse() * _support[i]).normalized()
			sole = Basis(Quaternion(Vector3.UP, surface)) * sole
		parts.foot.transform = Transform3D(sole, feet[i])
		var ankle: Vector3 = feet[i] + sole * ANKLE
		var hip := pelvis + Vector3(s * 0.091, 0, 0)
		# Dropping from a full sprint can leave the rear boot well behind
		# the hips. Open that knee out until the foot catches up.
		var trail := smoothstep(.12, .29, ankle.z - hip.z) * crouch
		var pole := Vector3(s * (0.14 + 0.19 * crouch + .72 * trail), 0, -1)
		var knee := _bend(hip, ankle, pole, 0.432)
		_span(parts.thigh, knee, hip)
		_span(parts.shin, ankle, knee)
		joints[2 + i] = to_global(knee)

		var shoulder := pelvis + spine * Vector3(s * 0.206, 0.493, 0)
		var swing := s * split
		var breathe := 0.007 * sin(_breath + s * 0.6)
		# In a sprint the elbows stay bent and the hands pump toward the
		# sternum. Crouching opens the arms to brush the plants aside.
		var pump := _run * clampf(-swing * 2.55, -1., 1.)
		var wrist := (
			shoulder
			+ Vector3(
				s * (0.07 + 0.091 * crouch - 0.087 * maxf(0., pump)),
				-0.526 + 0.22 * crouch + 0.19 * _run + pump * 0.146,
				-0.167 + swing * (0.69 - 0.28 * crouch) - 0.204 * crouch + breathe
			)
		)
		# Tuck the arms back in as the crouched walk quickens.
		wrist += Vector3(0., -.13, .19) * low_run
		wrist.y += (swing * swing * 0.78 - swing * 0.105) * (1. - _run * 0.72)
		var elbow := _bend(shoulder, wrist, Vector3(s * 0.32, 0, 1), 0.308)
		_span(parts.arm, elbow, shoulder)
		_span(parts.forearm, wrist, elbow)
		var tilt := 0.48 - 0.72 * swing + 0.69 * crouch + 0.87 * _run + 0.27 * pump
		var hand := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.DOWN, s * (0.05 + 0.38 * crouch))
		hand = hand * Basis(Vector3.BACK, -s * 0.11)
		parts.hand.transform = Transform3D(hand, wrist)
		joints[4 + i] = to_global(wrist + hand * Vector3.DOWN * 0.085)
