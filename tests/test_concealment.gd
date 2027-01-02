extends "test_brush.gd"
## Real foliage batches at local and streamed positions. Heights are from
## the player, with observer positions expressed in global coordinates.
const Walker := preload("res://walker.gd")


func _initialize() -> void:
	var plants := Flora.new()
	var grass := Vector3(-5., 3., 10.)
	var bush := Vector3(0., 1.7, 0.)
	var low := Vector3(7., 1., -5.)
	plants.plant(Flora.PLUME, grass, 1., 0.)
	plants.plant(Flora.COFFEE, bush, 2. / 3., 0.)
	for i in 12:
		plants.plant(Flora.ROSETTE, low + Vector3.RIGHT * i * .09, 1., i)
	plants.finish()
	var ahead := Vector3.RIGHT * 9. + Vector3.UP
	var crouched := plants.concealment(bush, Walker.LOW, bush + ahead)
	var standing := plants.concealment(bush, Walker.EYE, bush + ahead)
	var hidden := plants.concealment(grass, Walker.LOW, grass + ahead)
	check(hidden > .85 and hidden <= 1., "Tall grass screens a crouching walker")
	check(crouched > .85 and standing > .1 and standing < .3, "Waist-high bush leaves head visible")
	check(plants.concealment(low, Walker.LOW, low + ahead) < .05, "Low plants remain low")
	var near := bush + Vector3.LEFT * 1.1
	check(plants.concealment(near, Walker.LOW, near - ahead) == 0., "Brush behind walker")
	check(plants.concealment(near, Walker.LOW, near + Vector3.RIGHT * .6) == 0., "Brush behind observer")
	check(plants.concealment(near, Walker.LOW, near + ahead) > .85, "Brush across sightline")
	check(plants.concealment(near, Walker.LOW, near + ahead + Vector3.UP * 6.) < .1, "Visible from above")
	check(plants.concealment(near, Walker.LOW, near) == 0., "Coincident observer")
	check(plants.concealment(near + Vector3.UP * 3., Walker.LOW, near + ahead) == 0., "Above canopy")
	var patch := Flora.new()
	var border := Vector3(23.82, .5, -48.1)
	patch.plant(Flora.COFFEE, border + Vector3.RIGHT, 1., 0.)
	patch.finish(plants)
	plants.patches[Vector2i(1, -3)] = patch
	check(plants.concealment(border, Walker.LOW, border + ahead) > .85, "Cross streamed seam")
	plants.patches.clear()
	patch.free()
	check(plants.concealment(border, Walker.LOW, border + ahead) == 0., "Patch unloaded")
	plants.free()
	if not failed:
		print("PASS foliage concealment, grass %.2f, bush %.2f low / %.2f upright" % [hidden, crouched, standing])
	quit(int(failed))
