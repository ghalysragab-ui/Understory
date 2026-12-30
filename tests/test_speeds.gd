extends SceneTree
## Compare real movement on a clear, level run with the player's speed.
## This intentionally excludes reaction delay, navigation and sighting chance.
const H := preload("res://fauna/habitats.gd")
const Animal := preload("res://fauna/animal.gd")
const Walker := preload("res://walker.gd")
const DT := 1. / 60.
var failures := 0


class Course:
	extends Node3D

	func height_at(_x: float, _z: float) -> float:
		return 0.3


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1


func run():
	var field := Course.new()
	root.add_child(field)
	await physics_frame
	var faster_than_walk := 0
	var faster_than_sprint := 0
	var tables := [
		H.PACE, H.BURST, H.STRIDE, H.EXTENSION, H.ACCEL, H.TURN, H.ENDURANCE,
		H.RECOVER, H.ESCAPE, H.RECHECK, H.RETURN_PACE, H.WARN_RANGE, H.SIGHT,
		H.HEAR, H.SCENT, H.DELAY, H.HEIGHT, H.WIDTH, H.PERIOD, Animal.Crossing.RISE
	]
	for table in tables:
		check(table.size() == H.IDS.size(), "Incomplete population profile")
	for k in H.IDS.size():
		var a := Animal.new()
		field.add_child(a)
		a.forest = field
		a.kind = k
		var id: String = H.IDS[k]
		a.position = Vector3(10., 0.3, 0.)
		a._target = a.position + Vector3.FORWARD * 50.
		a.state = Animal.FLEE
		a._wait = H.ENDURANCE[k]
		a._budget = H.BURST[k] * a._wait * 0.82
		if k in H.CANOPY or k in H.WADERS or k == H.SQUIRREL:
			a._departure = a.position
			a._target = a.position + Vector3.FORWARD * (2.1 if k == H.SQUIRREL else 18.)
			a._arc = 0.001
		var fastest := 0.
		for i in ceili(a._wait / DT):
			var previous := a.position
			var speed := a.speed
			a._travel(DT)
			a._wait -= DT
			var measured := previous.distance_to(a.position) / DT
			fastest = maxf(fastest, measured)
			check(measured <= speed + H.ACCEL[k] * DT + 0.002, "Acceleration overshoot " + id)
			if a.state != Animal.FLEE:
				break
		check(absf(fastest - H.BURST[k]) < 0.002, "Incorrect escape speed " + id)
		if k in [H.PANGOLIN, H.SHREW]:
			check(fastest * 1.04 < Walker.WALK, "Outpaces walk on a clear course " + id)
		elif k < H.WHITE_BELLY:
			check(fastest * 0.94 > Walker.WALK, "Walk overtakes smallest individual " + id)
		check(H.RETURN_PACE[k] <= H.PACE[k] and H.PACE[k] < Walker.WALK, "Forage pace " + id)
		if fastest > Walker.WALK:
			faster_than_walk += 1
		if fastest > Walker.SPRINT:
			faster_than_sprint += 1
		a.free()
	check(faster_than_sprint >= 25, "Too few residents can outrun a sprint")
	if not failures:
		print("PASS %d speed profiles, %d faster than walk, %d faster than sprint on a clear route"
			% [H.IDS.size(), faster_than_walk, faster_than_sprint])
	quit(1 if failures else 0)
