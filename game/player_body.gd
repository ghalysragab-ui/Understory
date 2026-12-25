extends Node3D
## The two sole centres are world-space anchors. Only the swinging foot
## travels during a stride. The same pose drives the meshes and the forest.
const Meshes := preload("res://player_mesh.gd")
const ANKLE := Vector3(0, 0.084, 0.059)
const STANCE := 0.123
var joints := PackedVector3Array()
var foot_forward := Vector3.FORWARD
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _parts := [{}, {}]
var _tilt := [0.0, 0.0]
var _moving := 0
var _phase := 0.0
var _start: Vector3
var _walking := false
var _first := true
var _air := false
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	var meshes := Meshes.new()
	_torso = meshes.attach(self, "torso")
	_head = meshes.attach(self, "head")
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for i in 2:
		for part in ["thigh", "shin", "foot", "arm", "forearm", "hand"]:
			_parts[i][part] = meshes.attach(self, part)
		var thumb := meshes.attach(_parts[i].hand, "thumb")
		thumb.position = Vector3(-_side(i) * 0.018, -0.039, -0.034)
		thumb.rotation.x = 0.09
	_ray.collision_mask = 1
	joints.resize(8)


func reset() -> void:
	rotation.y = 0.0
	_moving = 0
	_walking = false
	_air = false
	_phase = 0.0
	for i in 2:
		joints[i] = _rest(i)
		_tilt[i] = 0.0
	_pose(0.0)


func _side(i: int) -> float:
	return -1.0 if i == 0 else 1.0


func _rest(i: int) -> Vector3:
	return to_global(Vector3(_side(i) * STANCE, 0, -0.088))


func _ground(p: Vector3) -> Vector3:
	_ray.from = p + Vector3.UP * 0.36
	_ray.to = p - Vector3.UP * 0.45
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty() and hit.normal.y > 0.56:
		return hit.position
	return p


# Returns the index of the foot that just took the weight, or -1.
func advance(delta: float, travel: Vector3, grounded: bool, crouch: float, brisk: bool) -> int:
	if global_position.distance_squared_to(joints[6]) > 2.25:
		reset()
	var contact := -1
	travel.y = 0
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
	elif _air or travel.length_squared() < 0.000001:
		# Finish a partial step softly. Never leave a foot hanging in the air.
		for i in 2:
			var rest := _ground(_rest(i))
			joints[i] = rest if _air else joints[i].move_toward(rest, delta * 2.05)
			_tilt[i] = move_toward(_tilt[i], 0.0, 3.0 * delta)
		_walking = false
		_air = false
	else:
		var dir := travel.normalized()
		var lateral := dir.dot(get_parent().global_basis.x)
		var stride := lerpf(0.96 if brisk else 0.69, 0.46, crouch)
		if not _walking:
			if absf(lateral) > 0.6:
				_moving = 1 if lateral > 0 else 0
			_start = joints[_moving]
			_first = true
			_phase = 0.0
			_walking = true
		_phase += travel.length() / (stride * (0.5 if _first else 1.0))
		var t := minf(_phase, 1.0)
		var reach := 0.5 + (1.0 - t) * (0.5 if _first else 1.0)
		var goal := _ground(_rest(_moving) + dir * stride * reach)
		var lift := sin(PI * t)
		joints[_moving] = _start.lerp(goal, smoothstep(0.0, 1.0, t))
		joints[_moving].y += lift * (0.16 if brisk else 0.101) * (1.0 - 0.38 * crouch)
		# A high toe clears a root partway through the stride even if the
		# intended heel strike lies on the lower ground on its far side.
		var mid := joints[_moving]
		mid.y = global_position.y
		var ledge := _ground(mid + dir * 0.078)
		if ledge.y > minf(goal.y, _start.y) + 0.045:
			joints[_moving].y = maxf(joints[_moving].y, ledge.y + 0.06 * lift)
		if t >= 1.:
			joints[_moving] = goal
		_tilt[_moving] = -0.31 * sin(TAU * t) * lift
		if _phase >= 1.0:
			contact = _moving
			_moving = 1 - _moving
			_start = joints[_moving]
			_phase -= 1.0
			_first = false
	_pose(crouch)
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
	var feet := [to_local(joints[0]), to_local(joints[1])]
	var split := clampf((feet[0].z - feet[1].z) * 0.5, -0.43, 0.43)
	var pelvis := Vector3(0, 0.936 - 0.498 * crouch - 0.36 * split * split, 0.014 + 0.167 * crouch)
	var spine := Basis(Vector3.RIGHT, -0.54 * crouch) * Basis(Vector3.UP, -0.31 * split)
	_torso.transform = Transform3D(spine, pelvis)
	_head.position = pelvis + spine * Vector3(0, 0.684, -0.035)
	joints[6] = to_global(pelvis)
	joints[7] = to_global(pelvis + spine.y * 0.43)
	for i in 2:
		var s := _side(i)
		var parts: Dictionary = _parts[i]
		var sole := Basis(Vector3.UP, -s * 0.095) * Basis(Vector3.RIGHT, _tilt[i])
		parts.foot.transform = Transform3D(sole, feet[i])
		var ankle: Vector3 = feet[i] + sole * ANKLE
		var hip := pelvis + Vector3(s * 0.091, 0, 0)
		var knee := _bend(hip, ankle, Vector3(s * (0.14 + 0.19 * crouch), 0, -1), 0.432)
		_span(parts.thigh, knee, hip)
		_span(parts.shin, ankle, knee)
		joints[2 + i] = to_global(knee)

		var shoulder := pelvis + spine * Vector3(s * 0.206, 0.493, 0)
		var swing := s * split
		var wrist := shoulder + Vector3(s * (0.068 + 0.063 * crouch), -0.547, swing * 0.70 - 0.127)
		wrist.y += 0.16 * crouch + swing * swing * 0.86 - swing * 0.135
		wrist.z -= 0.19 * crouch
		var elbow := _bend(shoulder, wrist, Vector3(s * 0.32, 0, 1), 0.308)
		_span(parts.arm, elbow, shoulder)
		_span(parts.forearm, wrist, elbow)
		parts.hand.transform = Transform3D(Basis(Vector3.RIGHT, 0.07 - 0.48 * swing), wrist)
		joints[4 + i] = to_global(wrist + parts.hand.basis * Vector3.DOWN * 0.085)
