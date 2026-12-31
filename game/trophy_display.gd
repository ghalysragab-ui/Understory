extends Node3D
## A shelf miniature uses the original resident's joints, pigments and markings.
## Local -Z faces the viewer. The bottom of the foot sits at shelf height.
const RiverArt := preload("res://fauna/river_specimen_art.gd")
const Animal := preload("res://fauna/animal.gd")
const H := Animal.H
const Appearance := Animal.Appearance
const Yields := preload("res://fauna/yields.gd")
const Desk := preload("res://forest/trading_desk.gd")
const Lodge := preload("res://forest/lodge.gd")
const TOP := .165
const INLAY := [Color("5dd4b2"), Color("ff8950"), Color("ae92ff"), Color("b3f8ff")]
const FACE := Basis(Vector3.RIGHT, .23) * Basis(Vector3.UP, PI)
const PLAQUE := Vector3(0, .084, -.306)


func setup(record: Dictionary, _world) -> void:
	var individual := String(record.id).get_slice("/", 1).to_int()
	var tier := Appearance.morph(individual)
	var base := SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pedestal(base, INLAY[tier], record.quality)
	if record.get("part", -1) >= 0:
		_keepsake(base, INLAY[tier], record)
	else:
		_specimen(base, record.kind, individual, tier, record.young)
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://forest/lodge.gdshader")
	wood.set_shader_parameter("centre", Lodge.CENTRE)
	wood.set_shader_parameter("ink", preload("res://forest/ink.png"))
	_mesh("Plinth", base, wood)
	_inscribe("Inscription", record.name, PLAQUE + FACE.z * .01, .475)


func _specimen(base: SurfaceTool, species: int, individual: int, tier: int, young: bool):
	var river := species >= RiverArt.River.BASE
	var rig := RiverArt.figure(species, individual, young, false) if river else Animal.model(
		species, Animal.traits_for(individual), young)
	rig._material.set_shader_parameter("morph", Appearance.TINT[tier])
	rig._material.set_shader_parameter("display_lamp", true)
	var bat := species in H.BATS
	var fish := species in H.FISH or (river and species - RiverArt.River.BASE < RiverArt.River.HIPPO)
	var perched := species in H.CANOPY and not bat
	var yaw := -.23 if bat else -1.34 if fish else -1.16
	if species in [H.LEOPARD, H.GENET, H.LHOEST, H.PANGOLIN] or species in H.PRIMATES:
		yaw = -1.46
	if not river:
		rig.appetite = 0.
		rig.animate(.78 + .28 * rig.traits.x, 1.37, .31 if fish else 0., .43, 1. if bat else 0.)
		if not bat and not fish and species not in H.SNAKES:
			var head: Node3D = rig.get_focus()
			if head:
				head.rotation.y = .26 + .11 * rig.traits.y

	var specimen := SurfaceTool.new()
	specimen.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(specimen, rig, Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO))
	var figure := _mesh("Specimen", specimen, rig._material)
	rig.free()
	# Size each pose by its actual, visible outline. Leave room below a fish
	# or flying bat for its brass support and below a canopy bird for a bough.
	var lift := .19 if bat or fish else .117 if perched else 0.
	var box := figure.mesh.get_aabb()
	var fit := Vector3(.825, .776 - lift, .539) / box.size
	var factor := minf(fit.x, minf(fit.y, fit.z))
	figure.scale = Vector3.ONE * factor
	figure.position = -box.get_center() * factor
	figure.position.y = TOP + lift - box.position.y * factor

	if bat or fish:
		_post(base, Vector3.UP * TOP, Vector3.UP * (TOP + .05), .055, .016, Desk.GOLD, Desk.BRASS)
		_post(base, Vector3.UP * TOP, figure.position, .009, .006, Desk.GOLD, Desk.BRASS)
	elif perched:
		_perch(base, figure.position, yaw)


# Flatten only the joints visible in this pose. Preserve both UV sets for
# the coat shader. No live skeleton, audio, AI or per-frame calls remain.
func _collect(tool: SurfaceTool, node: Node3D, frame: Transform3D) -> void:
	if not node.visible:
		return
	frame *= node.transform
	if node is MeshInstance3D and node.mesh:
		tool.append_from(node.mesh, 0, frame)
	for piece in node.get_children():
		_collect(tool, piece, frame)


func _mesh(title: String, tool: SurfaceTool, material: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = tool.commit()
	model.material_override = material
	model.visibility_range_end = 24.
	add_child(model)
	return model


func _inscribe(node_name: String, title: String, center: Vector3, span: float) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.font = preload("res://ui/Cinzel.ttf")
	label.font_size = 80
	var width := label.font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 80).x
	label.pixel_size = minf(.00065, span / width)
	label.text = title
	label.modulate = Desk.EDGE
	label.outline_size = 0
	label.double_sided = false
	label.basis = FACE
	label.position = center
	label.visibility_range_end = 12.
	add_child(label)


func _keepsake(tool: SurfaceTool, dye: Color, item: Dictionary):
	# A rebated walnut case, enamel pin corners and two brass sight lines.
	var center := Vector3(0, .55, 0)
	var back := center - FACE.z * .056
	var half := FACE.x * .334
	var high := FACE.y * .364
	_panel(tool, back, Vector2(.668, .728), Desk.OAK, Desk.WOOD)
	for s in [-1., 1.]:
		var x: Vector3 = half * s
		var y: Vector3 = high * s
		_quad(tool, back + x - high, back + x + high, center + x + high, center + x - high, Desk.OAK, Desk.WOOD)
		_quad(tool, back + y - half, back + y + half, center + y + half, center + y - half, Desk.OAK, Desk.WOOD)
		_post(tool, Vector3(-.208 * s, TOP, .028), back + x * .62, .021, .021, Desk.GOLD, Desk.BRASS)
	_panel(tool, center, Vector2(.668, .728), Desk.GOLD, Desk.BRASS)
	_panel(tool, center + FACE.z * .003, Vector2(.653, .715), Desk.OAK, Desk.WOOD)
	_panel(tool, center + FACE.z * .006, Vector2(.615, .677), Desk.EDGE, Desk.BRASS)
	_panel(tool, center + FACE.z * .009, Vector2(.609, .67), Desk.TEAL.darkened(.38))
	for s in [-1., 1.]:
		var at: Vector3 = center + FACE.y * s * .25 + FACE.z * .013
		_panel(tool, at, Vector2(.527, .003), Desk.GOLD, Desk.BRASS)
		for side in [-1., 1.]:
			var pin: Vector3 = at + FACE.x * side * .266
			_gem(tool, pin, .013, Desk.EDGE)
			_gem(tool, pin + FACE.z * .001, .009, dye)
	var art := preload("res://fauna/specimen_art.gd").new(item.kind, item.part)
	art.mount(self, tool, center + FACE.z * .018, .217)
	_inscribe("Keepsake", Yields.NAMES[item.part], center + FACE.z * .016 + FACE.y * .291, .44)
	_inscribe("Mark", Yields.label(item.kind, item.part), center + FACE.z * .016 - FACE.y * .29, .55)


func _pedestal(tool: SurfaceTool, dye: Color, grade: int) -> void:
	# Broad foot, inset waist, brass stringing, bevelled lip and moss-green felt.
	var foot := _course(0., .43, .309)
	for row in [
		[.016, .434, .313, Desk.IRON, 0],
		[.024, .434, .313, Desk.GOLD, Desk.BRASS],
		[.038, .414, .293, Desk.RIM, Desk.WOOD],
		[.048, .401, .28, Desk.IRON, 0],
		[.119, .401, .28, Desk.OAK, Desk.WOOD],
		[.127, .413, .292, Desk.IRON, 0],
		[.137, .423, .302, Desk.GOLD, Desk.BRASS],
		[.148, .423, .302, Desk.OAK, Desk.WOOD],
		[.16, .41, .289, Desk.RIM, Desk.WOOD],
		[TOP, .39, .269, dye, 0],
		[TOP, .26, .177, Color("174343"), 0],
		[TOP, .001, .001, Color("102e39"), 0],
	]:
		var rim := _course(row[0], row[1], row[2])
		for i in rim.size():
			_quad(tool, foot[i - 1], foot[i], rim[i], rim[i - 1], row[3], row[4])
		foot = rim
	# A tilted enamel nameplate with a brass rim and paired diamond studs.
	var u := FACE.x * .288
	var v := FACE.y * .0575
	var corners := [u + v, v - u, -u - v, u - v]
	for i in 4:
		var a: Vector3 = PLAQUE + corners[i - 1]
		var b: Vector3 = PLAQUE + corners[i]
		_quad(tool, a, b, b + Vector3.BACK * .05, a + Vector3.BACK * .05, Desk.OAK, Desk.WOOD)
	_panel(tool, PLAQUE, Vector2(.576, .115), Desk.GOLD, Desk.BRASS)
	_panel(tool, PLAQUE + FACE.z * .002, Vector2(.564, .102), Desk.IRON)
	for side: int in [-1, 1]:
		_gem(tool, PLAQUE + FACE.x * side * .265 + FACE.z * .004, .012, dye)
		for i in grade + 1:
			_gem(tool, Vector3(side * (.326 + .022 * (i - grade * .5)), .084, -.282), .01, dye)
		_sprig(tool, Vector3(side * .277, TOP, .124 * side), side)


func _course(height: float, width: float, depth: float) -> PackedVector3Array:
	var cut := depth * .24
	return PackedVector3Array([
		Vector3(-width, height, -depth + cut), Vector3(-width, height, depth - cut),
		Vector3(-width + cut, height, depth), Vector3(width - cut, height, depth),
		Vector3(width, height, depth - cut), Vector3(width, height, -depth + cut),
		Vector3(width - cut, height, -depth), Vector3(-width + cut, height, -depth)
	])


func _panel(tool: SurfaceTool, center: Vector3, size: Vector2, color: Color, part := 0) -> void:
	var u := FACE.x * size.x * .5
	var v := FACE.y * size.y * .5
	_quad(tool, center - u - v, center + u - v, center + u + v, center - u + v, color, part)


func _gem(tool: SurfaceTool, center: Vector3, radius: float, color: Color) -> void:
	var x := FACE.x * radius
	var y := FACE.y * radius * 1.34
	_quad(tool, center + x, center + y, center - x, center - y, color)


func _post(
	tool: SurfaceTool, a: Vector3, b: Vector3, r: float, s: float, tint: Color, part: int,
	sides := 9, axis := Vector3.ZERO
):
	if axis == Vector3.ZERO:
		axis = (b - a).normalized()
	var u := (Vector3.RIGHT if absf(axis.x) < .9 else Vector3.BACK).slide(axis).normalized()
	for i in sides:
		var v := u.rotated(axis, TAU / sides)
		_quad(tool, a + u * r, a + v * r, b + v * s, b + u * s, tint, part)
		u = v


func _perch(tool: SurfaceTool, feet: Vector3, yaw: float):
	var root := Vector3(-.094, TOP, .029)
	var branch := feet - Vector3.UP * .034
	var along := Vector3.RIGHT.rotated(Vector3.UP, yaw) * .187
	_post(tool, root, branch, .063, .032, Desk.OAK, Desk.WOOD)
	_post(tool, branch - along, branch + along, .044, .031, Desk.RIM, Desk.WOOD)
	_post(tool, branch - along, branch - along * 1.01, .044, 0., Desk.GOLD, Desk.WOOD)
	_post(tool, branch + along, branch + along * 1.01, .031, 0., Desk.GOLD, Desk.WOOD)


func _sprig(tool: SurfaceTool, root: Vector3, side: int):
	# Folded leaf blades, each with a raised midrib.
	for i in 6:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, i * 2.38) * side
		var reach := direction * (.079 + .021 * sin(i))
		var arch := Vector3.UP * (.062 + .041 * cos(2.17 * i))
		var tip := root + reach + arch * .85
		var middle := root + reach * .51 + arch
		var edge := direction.cross(Vector3.UP) * .024
		var color := [Color("31865a"), Color("7fa947"), Color("168275")][i % 3] as Color
		for face: int in [-1, 1]:
			var offset := edge * face - Vector3.UP * .01
			_quad(tool, root, middle + offset, tip, middle, color, 0)
			color = color.darkened(.32)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, part := 0):
	tool.set_color(color)
	tool.set_uv2(Vector2(part, 0.))
	tool.set_normal((b - a).cross(d - a).normalized())
	for point in [a, c, b, a, d, c]:
		tool.add_vertex(point)
