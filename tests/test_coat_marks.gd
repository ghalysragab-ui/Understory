extends "test_falling_body.gd"
## A visual-only stamp on each in-game model. No encounter or player state.
## Add -- --render on a display at 480x320 or larger for pixel comparisons.
const Paint := preload("res://fauna/coat_mark.gd")
const Encounter := preload("res://encounter.gd")
const Rest := preload("res://fauna/resting_body.gd")
const TOLERANCE := .0001
var lens := Camera3D.new()
var field := preload("test_encounter.gd").Clearing.new()
var fx := Encounter.new()
var render := "--render" in OS.get_cmdline_user_args()


func run() -> void:
	root.add_child(lens)
	lens.near = .001
	lens.fov = 34.
	if render and DisplayServer.get_name() == "headless":
		push_error("Framebuffer comparison requires a display")
		quit(1)
		return
	root.add_child(field)
	field.add_child(fx)
	fx.setup(field, Encounter.Trade.new())
	lens.current = true
	overlap()
	for k in H.IDS.size():
		for young in [false, true]:
			await portrait(k, young)
	check(completed == 2 * H.IDS.size(), "Incomplete model coverage")
	if not failures:
		if render:
			print("Compared %d pairs of clean and painted framebuffers" % completed)
		print("PASS %d animated coats, drop paths, independent copies, saved stamps, falls and resting poses" % completed)
	quit(1 if failures else 0)


# Use a real triangle for each portrait so the centre of the image never
# sits in a gap in a silhouette. Alternate the view between the two ages.
func frame_model(rig: Node3D, side: float) -> void:
	var piece: MeshInstance3D
	var volume := 0.
	for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if part.mesh and part.is_visible_in_tree():
			var box := part.global_transform * part.get_aabb()
			if box.get_volume() > volume:
				piece = part
				volume = box.get_volume()
	frame_piece(piece, side)


func frame_piece(piece: MeshInstance3D, side: float) -> void:
	var vertices := piece.mesh.get_faces()
	var area := 0.
	var centre := Vector3.ZERO
	for i in range(0, vertices.size(), 3):
		var p := vertices[i]
		var q := vertices[i + 1]
		var r := vertices[i + 2]
		var weight := (q - p).cross(r - p).length_squared()
		if weight > area:
			area = weight
			centre = (p + q + r) / 3.
	var at := piece.to_global(centre)
	var extent := (piece.global_transform * piece.get_aabb()).size.length()
	lens.position = at + Vector3(side, .26, -.13) * maxf(.04, 1.25 * extent)
	lens.look_at(at)


# Compare colour near the centre on the same pose. Sampling the actual
# framebuffer catches materials that receive the data but never display it.
func patch() -> Image:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	return frame.get_region(Rect2(frame.get_size() / 2 - Vector2i(8, 8), Vector2i(16, 16)))


func changed(clean: Image, painted: Image) -> bool:
	for y in 16:
		for x in 16:
			var a := clean.get_pixel(x, y)
			var b := painted.get_pixel(x, y)
			if b.r > b.g + .15 and absf(b.r - a.r) + absf(b.g - a.g) + absf(b.b - a.b) > .12:
				return true
	return false


# Open and folded wings are separate meshes. The pigment must switch to
# the visible mesh, then recover its exact position when the pose repeats.
func wings(a: Animal, label: String) -> void:
	a.rotation.y = 0.
	a.rig.animate(8., 1.4, .8, .3, 1.)
	var bird := a.kind in H.BIRDS
	var extended: MeshInstance3D = a.rig._hands[1] if bird else a.rig._hand[1]
	var folded: MeshInstance3D = a.rig._fold[1] if bird else a.rig._cloak[1]
	frame_piece(extended, 1.)
	Paint.apply(a.rig, Paint.stamp(a.rig, lens))
	var open := Paint.origin(a.rig)
	a.rig.animate(8.27, 2.7, 0., 0., 0.)
	var closed := Paint.origin(a.rig)
	var box := folded.global_transform * folded.get_aabb()
	check(folded.is_visible_in_tree() and box.grow(TOLERANCE).has_point(closed), "Folded wing " + label)
	a.rig.animate(8., 1.4, .8, .3, 1.)
	check(Paint.origin(a.rig).distance_to(open) < TOLERANCE, "Reopened wing " + label)
	Paint.clear(a.rig)


# One quick, low drop lands between two falling beads. Check the swap of a
# live MultiMesh slot, including an underwater sample with no lasting stain.
func overlap() -> void:
	var low := {"at": Vector3.ZERO}
	var high := {"at": Vector3.ZERO}
	fx._drops.shed(Vector3.UP * 2., 0., .5, high, .04)
	fx._drops.shed(Vector3.UP * .019, 0., .5, low, .007)
	fx._drops.shed(Vector3.UP, 0., .5, {}, .02)
	fx._drops._process(.1)
	check(not low.has("airborne") and high.has("airborne"), "Landing order")
	check(fx._drops._drops.size() == 2, "Low droplet should land first")
	fx._drops._process(.4)
	check(fx._drops._drops.size() == 1 and high.has("airborne"), "Swapped airborne slot")
	fx._drops._process(.25)
	check(fx._drops._drops.is_empty() and not high.has("airborne"), "Cleanup after landing")


func drop(a: Animal, record: Dictionary, at: Vector3, label: String) -> void:
	var trail := {"item": record, "points": PackedVector3Array(), "progress": .2}
	fx._mark(trail, a, 0.)
	if fx._drops._drops.size() != 1 or fx.book.blood.marks.size() != 1:
		check(false, "Missing drop " + label)
		return
	var p: Vector4 = fx._drops._drops[0]
	check(Vector3(p.x, p.y, p.z).distance_to(at) < TOLERANCE, "Detached drop " + label)
	var impression: Dictionary = fx.book.blood.marks[0]
	check(impression.has("airborne"), "Early contact " + label)
	check(impression.at.distance_to(fx._surface(at)) < TOLERANCE, "Offset impression " + label)
	fx._drops._process(3.)
	check(not impression.has("airborne"), "Unreleased impression " + label)
	fx.book.blood.marks.clear()


func portrait(k: int, young: bool) -> void:
	var label: String = H.IDS[k] + (" young" if young else " adult")
	var flying := (k in H.BIRDS or k in H.BATS) and not young
	var a := actor(k, young, flying)
	root.add_child(a)
	a.position = Vector3(12., 3., -2.)
	frame_model(a.rig, -1. if young else 1.)
	var clean: Image
	if render:
		RenderingServer.global_shader_parameter_set("walker", lens.position)
		clean = await patch()
	var record := snapshot(a)
	record.coat_mark = Paint.stamp(a.rig, lens)
	check(not record.coat_mark.is_empty(), "Empty stamp " + label)
	Paint.apply(a.rig, record.coat_mark)
	if render:
		check(changed(clean, await patch()), "No visible colour change " + label)
	var at := Paint.origin(a.rig)
	check(at.is_finite() and lens.to_local(at).z < 0., "No visible stamp " + label)
	if not at.is_finite():
		a.free()
		return
	var camera_point := lens.to_local(at)
	check(Vector2(camera_point.x, camera_point.y).length() < TOLERANCE, "Off-centre " + label)
	# Find all joints whose bounds can contain the painted point, without
	# reading the saved representation. One must follow it through a new pose.
	var local := {}
	for part: MeshInstance3D in a.rig.find_children("*", "MeshInstance3D", true, false):
		if part.mesh and part.is_visible_in_tree():
			if (part.global_transform * part.get_aabb()).grow(TOLERANCE).has_point(at):
				local[part] = part.to_local(at)
	a.position += Vector3(.82, .1, -.53)
	a.rotation.y = 1.29
	a.rig.animate(7., 5.1, .73, .29, 1. if flying else 0.)
	var moved := Paint.origin(a.rig)
	var follows := false
	for part: MeshInstance3D in local:
		if part.is_visible_in_tree() and part.to_global(local[part]).distance_to(moved) < TOLERANCE:
			follows = true
	check(follows, "Lost animated surface " + label)
	drop(a, record, moved, label)
	var saved: Dictionary = bytes_to_var(var_to_bytes(record))
	var twin := actor(k, young, flying)
	root.add_child(twin)
	twin.transform = a.transform
	twin.rig.animate(7., 5.1, .73, .29, 1. if flying else 0.)
	check(Paint.origin(twin.rig) == Vector3.INF, "Paint leaked to unmarked twin " + label)
	Paint.apply(twin.rig, saved.coat_mark)
	check(Paint.origin(twin.rig).distance_to(moved) < TOLERANCE, "Saved position " + label)
	Paint.clear(a.rig)
	check(Paint.origin(a.rig) == Vector3.INF, "Did not clear " + label)
	check(Paint.origin(twin.rig).distance_to(moved) < TOLERANCE, "Cleared both copies " + label)
	if k in H.BIRDS or k in H.BATS:
		wings(a, label)
	a.free()
	var fall := Fall.new()
	root.add_child(fall)
	fall.begin(twin, Transform3D(Basis(Vector3.RIGHT, .15), Vector3(3., 0., -2.)), saved)
	twin.free()
	check(Paint.origin(fall._rig).distance_to(moved) < TOLERANCE, "Lost first pose " + label)
	fall.advance(fall.impact * .6)
	var falling := Paint.origin(fall._rig)
	check(falling.is_finite() and falling.distance_to(moved) > TOLERANCE, "Midair stamp " + label)
	fall.advance(fall.duration)
	var merged = fall._body.material_override.get_shader_parameter("coat_stamp")
	check(merged is Vector4 and merged.is_finite() and merged.w > 0., "Settled stamp " + label)
	var restored := Rest.new()
	restored.setup(saved)
	var resumed = restored._body.material_override.get_shader_parameter("coat_stamp")
	check(resumed == merged, "Different paint on restored pose " + label)
	restored.free()
	fall.free()
	completed += 1
