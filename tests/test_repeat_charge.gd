extends "test_defence.gd"
## Exercise the same rush at both urgency levels, independent of the
## initial random decision to defend. Only the visitor changes position.
const Walker := preload("res://walker.gd")


func run():
	root.add_child(glade)
	wild.warning.connect(func(kind): calls.append(kind))
	wild.contact.connect(func(_kind, damage): hits.append(damage))
	await physics_frame
	await physics_frame
	for kind in Defence.PROFILE:
		for provoked in [false, true]:
			consecutive(kind, provoked)
	for kind in [H.ELEPHANT, H.GORILLA, H.CHIMP, H.GIANT_HOG, H.HOG]:
		sprint_clear(kind)
		departure(kind)
	await blocked_return()
	late_stomp()
	reset()
	if not failures:
		print("PASS %d land species, repeat dodges, warning, turning, late stomp, single contact, obstacles and departure" % Defence.PROFILE.size())
	quit(int(failures > 0))


func start(kind: int, provoked: bool) -> Animal:
	reset()
	var a := resident(kind, minf(8., Defence.PROFILE[kind].x * .96))
	wild.defence._begin(wild, a, ORIGIN, provoked)
	for frame in 90:
		advance(1)
		if wild.defence.phase == Defence.RUSH:
			break
	check(wild.defence.phase == Defence.RUSH and calls == [kind] and not hits, "First rush " + H.NAMES[kind])
	return a


# Move out of the way at the end of a committed approach. Leave the
# visitor beside or behind the path so the next run requires a turn.
func dodge(a: Animal, behind := false):
	var reach: float = wild.defence._reach
	for frame in 120:
		if a.position.distance_to(glade.player.position) <= reach + .65:
			break
		advance(1)
	check(wild.defence.phase == Defence.RUSH and not hits, "Reach the final strides " + H.NAMES[a.kind])
	var approach := a.position.direction_to(glade.player.position)
	var side := -approach if behind else approach.rotated(Vector3.UP, PI * .5)
	glade.player.position = a.position + side * reach * 1.05
	for frame in 90:
		advance(1)
		if wild.defence.phase not in [Defence.RUSH, Defence.STOMP]:
			break
	check(a.position.distance_to(glade.player.position) < Defence.PROFILE[a.kind].x, "Dodge stays in range " + H.NAMES[a.kind])
	check(not hits and wild.defence.phase not in [Defence.RUSH, Defence.STOMP], "Clean miss " + H.NAMES[a.kind])


func next_rush(a: Animal, number: int) -> bool:
	var display := 0
	var name: String = H.NAMES[a.kind] + " charge " + str(number)
	var max_step: float = 1.5 * H.BURST[a.kind] * a.natural_size * DT + .01
	for frame in 120:
		var before := a.position
		var facing := a.rotation.y
		if wild.defence.phase == Defence.DISPLAY:
			display += 1
		advance(1)
		check(a.position.distance_to(before) <= max_step, "No jump in position " + name)
		check(absf(angle_difference(facing, a.rotation.y)) < PI * .5, "No snap turn " + name)
		if not a.defence or hits:
			break
		if wild.defence.phase == Defence.RUSH:
			var target := a.position.direction_to(glade.player.position)
			check(calls.size() == number and calls[-1] == a.kind and display >= 6, "Fresh visible warning " + name)
			check((-a.basis.z).dot(target) > .84, "Turned toward visitor " + name)
			return true
	check(false, "Expected another rush after a miss " + name)
	return false


func consecutive(kind: int, provoked: bool):
	var a := start(kind, provoked)
	for number in range(2, 5):
		dodge(a, number == 3)
		if not next_rush(a, number):
			return
	# Hold still for the fourth. A successful contact must end the sequence.
	advance(150)
	var damage := int(Defence.PROFILE[kind].w)
	if provoked:
		damage = mini(100, roundi(damage * 1.25))
	check(hits == [damage] and calls.size() == 4 and not a.defence, "One final contact " + H.NAMES[kind])


# Also simulate a moving visitor at the real sprint speed. The player
# brakes after the first rush and stays near the end of the path.
func sprint_clear(kind: int):
	var a := start(kind, true)
	glade.player.velocity = Vector3.RIGHT * Walker.SPRINT
	for frame in 120:
		glade.player.position += glade.player.velocity * DT
		advance(1)
		if wild.defence.phase not in [Defence.RUSH, Defence.STOMP]:
			break
	glade.player.velocity = Vector3.ZERO
	check(not hits and wild.defence.phase not in [Defence.RUSH, Defence.STOMP], "Sprint clear " + H.NAMES[kind])
	if next_rush(a, 2):
		advance(150)
		check(hits.size() == 1 and calls.size() == 2, "Return after a sprint dodge " + H.NAMES[kind])


func departure(kind: int):
	var a := start(kind, true)
	dodge(a)
	var near: Vector3 = glade.player.position
	glade.player.position += Vector3.RIGHT * 45.
	advance(3)
	# Returning to the same spot cannot revive the previous charge.
	glade.player.position = near
	advance(150)
	check(not hits and calls.size() == 1 and not a.defence, "Leaving range ends pursuit " + H.NAMES[kind])


func blocked_return():
	for height in [.25, 4.]:
		var a := start(H.GORILLA, true)
		dodge(a)
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(.4, height, .4)
		wall.add_child(shape)
		glade.add_child(wall)
		wall.position = a.position.lerp(glade.player.position, .5) + Vector3.UP * height * .5
		await physics_frame
		advance(90)
		check(not hits and calls.size() == 1 and not a.defence, "A blocked return cannot start a new warning")
		wall.free()


func late_stomp():
	var a := start(H.ELEPHANT, false)
	for frame in 120:
		advance(1)
		if wild.defence.phase == Defence.STOMP:
			break
	check(wild.defence.phase == Defence.STOMP, "Foot is in the air")
	glade.player.velocity = Vector3.RIGHT * Walker.SPRINT
	for frame in 30:
		if wild.defence.phase != Defence.STOMP:
			break
		glade.player.position += glade.player.velocity * DT
		advance(1)
	glade.player.velocity = Vector3.ZERO
	check(not hits, "The planted foot missed")
	if next_rush(a, 2):
		advance(150)
		check(hits == [100] and calls.size() == 2 and not a.defence, "Second stomp connects exactly once")
