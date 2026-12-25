extends SceneTree
## Exercise social steering with actual residents and a movable sight barrier.
const Animal := preload("res://fauna/animal.gd")
const Party := preload("res://fauna/party.gd")
const H := preload("res://fauna/habitats.gd")
const Flora := preload("res://forest/flora.gd")
const F := preload("res://fauna/forage.gd")
const FAR := Vector3(400, 3, 400)
var failures := 0


class Grove:
	extends Node3D
	var flora := Flora.new()
	var wildlife := {"foraging": F.new(), "active": []}
	var weather := {"rain": 0.}
	var clock := {"hour": 12., "day": 0}

	func _ready():
		add_child(flora)
		flora.finish()
		add_child(wildlife.foraging)
		wildlife.foraging.setup(self)

	func height_at(_x: float, _z: float) -> float:
		return .4

	func path_distance(_x: float, _z: float) -> float:
		return 8.


var wood := Grove.new()


func _initialize():
	run.call_deferred()


func check(ok: bool, msg: String):
	if not ok:
		failures += 1
		push_error(msg)


func family(k: int) -> Party:
	var party := Party.new()
	var members := []
	for offset in [Vector3.ZERO, Vector3(1., 0., 1.), Vector3(-1., 0., 0.), Vector3.BACK * 2.6]:
		var a := Animal.new()
		wood.add_child(a)
		a.young = members.size() == 3
		var p: Vector3 = Vector3(18., .4, 12.) + offset * Party.SOCIAL[k].z
		check(a.setup(wood, k, p, 23281 + members.size(), 0), "Placement")
		a.position = p
		a.rotation.y = 0.
		a.home = p
		a._target = p
		a._age = 1.
		a._wait = 4.
		members.append(a)
	party.start(members)
	return party


func run():
	root.add_child(wood)
	await physics_frame
	await physics_frame
	check_motion()
	await check_visual_contact()
	check_flanks()
	check_apes()
	check_choices()
	if failures == 0:
		print("PASS guide turns, one escort, vision, expiry, handover, shield side and maturation")
	quit(1 if failures else 0)


func check_motion():
	var p := family(H.CHIMP)
	var guide: Animal = p.members[0]
	var helper: Animal = p.members[1]
	var young: Animal = p.members[-1]
	p.record(guide.position)
	check(guide.mind.inspection > 0., "Guide ignored a separated youngster")
	check(p.separated(helper) and not p.separated(p.members[2]), "Expected one companion to help")
	var start := helper.position
	var traces: Array[Vector4] = []
	for i in 40:
		for a in p.members:
			a.tick(.05, FAR, 0., 1., traces)
	check(absf(guide.rotation.y) > .5, "Guide never turned back")
	check(helper.position.z > start.z + .12, "Helper did not walk back toward the youngster")
	check(young.position.z < young.home.z, "Youngster did not return")
	young.position = guide.position + Vector3.BACK * p.spacing
	guide._age += .7
	p.record(guide.position)
	check(not p._escort and not p.straggler().is_finite(), "Escort continued after reunion")


func check_visual_contact():
	var p := family(H.BONGO)
	var guide: Animal = p.members[0]
	var child: Animal = p.members[-1]
	var known := child.position
	p.record(guide.position)
	check(p.straggler() == known, "No initial sighting")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(15., 5., .15)
	shape.shape = box
	wall.add_child(shape)
	wood.add_child(wall)
	wall.position = child.position + Vector3.FORWARD * 1.5 + Vector3.UP
	await physics_frame
	await physics_frame
	child.position.x += 1.6
	guide._age += .7
	p.record(guide.position)
	check(p.straggler() == known and not p._escort, "Followed a juvenile through solid wood")
	guide._age += 4.
	p.record(guide.position)
	check(not p.straggler().is_finite(), "Old contact never expired")
	wall.free()
	await physics_frame
	p.lose(guide)
	check(p.members[0].leader == null and p.straggler() == child.position, "New guide did not check")
	p.lose(child)
	check(not p._escort and not p.straggler().is_finite(), "Followed a missing youngster")


func check_flanks():
	for k in [H.CHIMP, H.GORILLA, H.ELEPHANT, H.BUFFALO, H.GIANT_HOG, H.HOG]:
		var p := family(k)
		var guide: Animal = p.members[0]
		var child: Animal = p.members[-1]
		guide._threat = guide.position + Vector3.BACK * 4.
		child._threat = guide._threat
		guide.state = Animal.SHELTER
		child.position = guide.position + Vector3.FORWARD * p.spacing * 1.8
		var near := guide.position + Vector3.FORWARD * p.spacing
		var far := guide.position + Vector3.BACK * p.spacing
		check(p.escape_fit(child, near, 1.) > p.escape_fit(child, far, 1.), "Juvenile shelter")
		check(p.escape_fit(guide, near, 1.) > p.escape_fit(guide, far, 1.), "Adult screen")
		check(p.escape_fit(guide, far, 1.) == 0., "Reward for approaching a threat")


func check_apes():
	for k in [H.CHIMP, H.GORILLA]:
		var members := family(k).members
		var rig = members[0].rig
		if k == H.GORILLA:
			check(not members[0].female and rig._mantle.visible, "Missing silverback")
			check(members[1].female and not members[1].rig._mantle.visible, "Adult coat")
			check(members[-1].young and not members[-1].rig._mantle, "Juvenile coat")
		var near := false
		var far := false
		for step in range(25, 72, 2):
			rig.defending = step / 100.
			rig.animate(rig.defending, 0., 0., 1., 0.)
			var left: Vector3 = rig._body.to_local(rig._hooves[0].global_position)
			var right: Vector3 = rig._body.to_local(rig._hooves[1].global_position)
			check(left.x < 0. and right.x > 0., "Hands crossed during display")
			near = near or left.z > right.z + .1
			far = far or right.z > left.z + .1
		check(near and far, "Hands did not alternate")
		rig.defending = 0.
		rig.striking = 1.
		rig.animate(1., 0., 0., 1., 0.)
		var reach: Vector3 = rig.to_local(rig._hooves[1].global_position)
		check(reach.z < -.8 and reach.y > .62, "Missing contact reach")
		rig.striking = 0.
		rig.animate(2., 0., 0., 1., 0.)
		check(rig.to_local(rig._hooves[1].global_position).y < .08, "Hand did not return")


func check_choices():
	var p := family(H.CHIMP)
	var guide: Animal = p.members[0]
	var helper: Animal = p.members[1]
	var child: Animal = p.members[-1]
	helper.mind.purpose = helper.Mind.DRINK
	p.record(guide.position)
	check(p._escort == p.members[2], "Busy helper did not yield to a free adult")
	child.position = guide.position + Vector3.BACK * p.spacing * 1.8
	check(p.separated(child), "Youngster wandered too far")
	var flank := p.rally(child)
	child._hazards = [Vector4(flank.x, flank.y, flank.z, child._age)]
	var alternate := p.rally(child)
	check(alternate.distance_to(flank) > p.spacing, "Unsafe reunion side repeated")
	child.grow(1.)
	guide._age += .7
	p.record(guide.position)
	check(not p._escort and not p.separated(child), "Escort remained after maturity")
