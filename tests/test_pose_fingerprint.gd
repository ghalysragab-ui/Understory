extends SceneTree
## Compare two revisions on the same platform with the same Godot version.
## Run against the earlier game first, then pass its fingerprint to the new game.
## godot --headless --path ../earlier/game --script "$PWD/tests/test_pose_fingerprint.gd"
## godot --headless --path game --script ../tests/test_pose_fingerprint.gd -- --expect=NUMBER
## Add --details after -- to compare individual species and ages.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
const FRAMES := 128


func _initialize():
	run.call_deferred()


# Run continuously through the transitions, retaining each rig's internal
# flight, landing and grooming state between frames.
func pose(rig, kind: int, frame: int):
	var time := frame / 19.37
	var stage := frame / 16
	var motion := 0. if stage in [0, 1, 6, 7] else .34 if stage == 2 else .94 if stage == 3 else .721
	var alert := .91 if stage in [3, 4, 6] else 0.
	var arc := float(frame % 16) / 15.
	rig.appetite = .795 if stage in [0, 6] else 0.
	rig.drinking = .79 if stage == 1 else 0.
	rig.steer = 0. if stage == 0 else sin(time)
	rig.climb = cos(time * .769)
	rig.jump_phase = arc if stage == 4 else -1.
	rig.compression = .61 * (1. - sin(time) * .453) if stage == 5 else 0.
	var flight := sin(PI * arc) if kind in H.BIRDS and stage in [4, 5] else 0.
	if rig.has_method("swim"):
		rig.swim(.1 if stage == 1 else 0.)
	if kind in [H.GORILLA, H.CHIMP]:
		rig.defending = .6 if stage == 6 else 0.
		rig.striking = .72 if stage == 6 else 0.
	rig.animate(time, time * 3.7, motion, alert, flight)


func run():
	var args := OS.get_cmdline_user_args()
	var expected := ""
	for arg in args:
		if arg.begins_with("--expect="):
			expected = arg.trim_prefix("--expect=")
	var joints := 0
	var models := []
	for k in H.IDS.size():
		for young in [false, true]:
			var traits := Vector3(.754, -.319, .916) if young else Vector3(-.238, .502, -.423)
			var rig := Animal.model(k, traits, young)
			root.add_child(rig)
			var pieces := rig.find_children("*", "MeshInstance3D", true, false)
			var frames := PackedInt64Array()
			for i in FRAMES:
				pose(rig, k, i)
				var values := []
				for part: MeshInstance3D in pieces:
					if not part.transform.is_finite():
						push_error("Invalid pose for %s at frame %d" % [H.IDS[k], i])
						quit(1)
						return
					values.append(part.transform)
					values.append(part.visible)
				joints += pieces.size()
				frames.append(hash(values))
			rig.free()
			var model := hash(frames)
			models.append(model)
			if "--details" in args:
				print(H.IDS[k], " young " if young else " adult ", model)
	var fingerprint := str(hash(models))
	print("Pose fingerprint ", fingerprint, " / poses ", models.size() * FRAMES, " / joints ", joints)
	if not expected.is_empty() and fingerprint != expected:
		push_error("Pose mismatch, expected " + expected)
		quit(1)
		return
	quit()
