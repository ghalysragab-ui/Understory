extends Node3D
## Supply poses share the carried equipment's lit hand and camera space.
const Trade := preload("res://trade.gd")
const Grip := preload("res://grip_art.gd")
const Clothes := preload("res://player_mesh.gd")
const GUARD_TIME := 2.4
const MEDICINE_TIME := 1.
const INK := Color("14172e")
const DARK := Color("352039")
const AMBER := Color("ee9d40")
const PALE := Color("ffe8a3")
const JADE := Color("168478")
const MINT := Color("6bffc8")
const SEA := Color("13364c")
const RUST := Color("a14527")
const ECRU := Color("fff1d8")

var _camera: Camera3D
var _body
var _held
var _time := 0.
var _duration := 0.
var _uniform := ShaderMaterial.new()
var _hand: MeshInstance3D
var _prop: MeshInstance3D
var _stock := {}
var _paint: SurfaceTool
var _vest: MeshInstance3D
var _wrists: Array[MeshInstance3D] = []
var _bracers := false
var _cuff: MeshInstance3D
var _held_cuff: MeshInstance3D
var _patterns := {}
var _arm: Array[Node3D] = []


func setup(world, held_art = null) -> void:
	_camera = world.player.camera
	_body = world.player.body
	_held = held_art
	_uniform.shader = preload("res://gear_art.gdshader")
	hide()
	set_process(false)


func _surface(parent: Node3D, dye: ShaderMaterial) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = dye
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-.25, -.25, -.25), Vector3.ONE * .5)
	parent.add_child(m)
	return m


func wear(vest: bool, bracers: bool) -> void:
	if vest and not _vest:
		_vest = Clothes.new().attach(_body._torso, "vest")
	if _vest:
		_vest.visible = vest
	if bracers and _wrists.is_empty():
		var clothes := Clothes.new()
		for i in 2:
			var piece := clothes.attach(_body._parts[i].forearm, "bracer", -1. if i == 0 else 1.)
			piece.name = "Bracer"
			_wrists.append(piece)
		_cuff = _surface(self, _uniform)
		_patterns[false] = Grip.new().build_bracer()
		_cuff.mesh = _patterns[false]
		if _held:
			_held_cuff = _surface(_held, _held._material)
			_patterns[true] = Grip.new().build_bracer(true)
	_bracers = bracers
	if _cuff:
		_cuff.visible = bracers
		for piece in _wrists:
			piece.visible = bracers
		if _held_cuff:
			_held_cuff.visible = bracers
			_match_sleeve()
	set_process(busy() or _bracers)


func _match_sleeve() -> void:
	if not _bracers:
		return
	# A child mesh does not inherit its parent’s shadows-only setting.
	_wrists[1].cast_shadow = _body._parts[1].forearm.cast_shadow
	if _held_cuff:
		var pose: bool = Trade.archetype(_held._showing.x) in [3, 4, 11]
		if _held_cuff.mesh != _patterns[pose]:
			_held_cuff.mesh = _patterns[pose]


func show_guard() -> void:
	_start(GUARD_TIME)


func show_medicine() -> void:
	_start(MEDICINE_TIME)


func _start(duration: float) -> void:
	if not _hand:
		_hand = _surface(self, _uniform)
		_hand.mesh = Grip.new().build(false, 192.)
		_prop = _surface(self, _uniform)
	if not _stock.has(duration):
		_paint = SurfaceTool.new()
		_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
		_paint.set_uv(Vector2.ZERO)
		if duration == GUARD_TIME:
			_briar()
		else:
			_pouch()
		_paint.index()
		_stock[duration] = _paint.commit()
		_paint = null
	_prop.mesh = _stock[duration]
	for part in ["arm", "forearm", "hand"]:
		var limb: Node3D = _body._parts[1][part]
		if limb.visible:
			_arm.append(limb)
			limb.hide()
	_duration = duration
	_time = 0.
	show()
	set_process(true)
	_process(0.)


func stop() -> void:
	for limb in _arm:
		if is_instance_valid(limb):
			limb.show()
	_arm.clear()
	hide()
	set_process(_bracers)
	_duration = 0.


func _exit_tree() -> void:
	stop()


func busy() -> bool:
	return _duration > 0.


func _process(dt: float) -> void:
	_match_sleeve()
	if not busy():
		return
	_time += dt
	if _time >= _duration:
		stop()
		return
	global_transform = _camera.get_camera_transform()
	var guard := _duration == GUARD_TIME
	var up := smoothstep(0., .22, _time)
	var lower := 1. - smoothstep(0., .27, _duration - _time)
	var lift := up - lower
	var reach := smoothstep(.12, .55, _time)
	var inhale := sin(_time * 4.)
	var anchor := Vector2(-38., -69.) if guard else Vector2(-109., -87.)
	var drift := Vector2(126., 425. if guard else 214.).lerp(anchor, lift)
	var roll := lerpf(.44, -.26 if guard else -.13, lift)
	if guard:
		drift += Vector2(-19., 12.) * reach + Vector2(4., 3.) * inhale
		roll += .08 * reach + .023 * inhale
	else:
		# Turn the pouch toward the chest, then settle the wrist.
		var turn := sin(smoothstep(.13, .84, _time) * PI)
		drift += Vector2(-48., -24.) * turn
		roll += .24 * turn
	if _body._walking:
		var phase: float = (_body._phase + _body._moving) * PI
		drift += Vector2(4. * sin(phase), 6. * cos(2. * phase))
	var down := smoothstep(.6, 1.45, -_camera.rotation.x)
	_uniform.set_shader_parameter("drift", drift + Vector2(30., -6.) * down)
	_uniform.set_shader_parameter("roll", roll + down * .13)
	_uniform.set_shader_parameter("lower", down)


# Ordered relief polygons from broad, dark profiles to shallow, lit accents.
func _face(points: PackedVector2Array, z: float, pigment: Color) -> void:
	_paint.set_color(pigment)
	for i in Geometry2D.triangulate_polygon(points):
		_paint.add_vertex(Vector3(points[i].x, points[i].y, z))


func _line(a: Vector2, b: Vector2, width: float, z: float, pigment: Color) -> void:
	var w := a.direction_to(b).orthogonal() * width * .5
	_face([a + w, b + w, b - w, a - w], z, pigment)


func _badge(at: Vector2, radius: float, z: float, pigment: Color) -> void:
	var edge := PackedVector2Array()
	for i in 12:
		edge.append(at + Vector2.from_angle(i * TAU / 12.) * radius)
	_face(edge, z, pigment)


func _briar() -> void:
	# A leaf silhouette with an iridescent ridge and fine fern inlay.
	var tip := Vector2(238, -96)
	_face([tip, Vector2(264, -72), Vector2(294, -32), Vector2(318, 33),
		Vector2(331, 109), Vector2(324, 191), Vector2(269, 191),
		Vector2(269, 133), Vector2(264, 70), Vector2(254, -6)], 6., INK)
	_face([Vector2(242, -89), Vector2(287, -23), Vector2(308, 40),
		Vector2(320, 112), Vector2(315, 186), Vector2(272, 186),
		Vector2(272, 134), Vector2(266, 68), Vector2(256, -6)], 7., SEA)
	_face([Vector2(242, -89), Vector2(289, -25), Vector2(314, 35),
		Vector2(327, 109), Vector2(321, 185), Vector2(304, 185),
		Vector2(308, 105), Vector2(297, 45), Vector2(282, -12)], 8., Color("9ab4cc"))
	_face([Vector2(242, -89), Vector2(262, -70), Vector2(291, -31),
		Vector2(314, 35), Vector2(327, 109), Vector2(321, 185),
		Vector2(315, 177), Vector2(321, 104), Vector2(308, 36),
		Vector2(287, -28)], 9., ECRU)
	_face([Vector2(263, -33), Vector2(286, 16), Vector2(299, 61),
		Vector2(304, 98), Vector2(299, 159), Vector2(287, 174),
		Vector2(293, 96), Vector2(279, 21)], 8., Color("6ca6bd"))
	_face([Vector2(272, 137), Vector2(300, 87), Vector2(297, 165),
		Vector2(277, 185), Vector2(273, 185)], 9., Color("665a98"))
	_face([Vector2(264, 27), Vector2(311, 25), Vector2(319, 54), Vector2(270, 100)], 9.2, Color("77cac2"))
	_face([Vector2(268, 48), Vector2(309, 26), Vector2(313, 39), Vector2(270, 76)], 9.4, Color("b8e5db"))
	for i in 7:
		var p := Vector2(284 + .2 * i - .58 * i * i, 153 - i * 20)
		var color := MINT.lerp(SEA, i * .085)
		_face([p, p + Vector2(9, -18), p + Vector2(8, -6)], 10., color)
		_face([p - Vector2(3, 6), p - Vector2(8, 15), p - Vector2(3, 11)], 10., PALE)
	# Ochre wood and cord below the raised knuckles.
	_line(Vector2(295, 181), Vector2(296, 330), 43, 8., INK)
	_line(Vector2(295, 190), Vector2(296, 330), 36, 9., RUST)
	for i in 8:
		_line(Vector2(278, 194 + 17*i), Vector2(313, 205 + 17*i), 11., 10., DARK)
		_line(Vector2(278, 192 + 17*i), Vector2(313, 203 + 17*i), 2., 11., AMBER)
	_face([Vector2(231, 171), Vector2(268, 184), Vector2(351, 178),
		Vector2(340, 196), Vector2(262, 205), Vector2(238, 193)], 12., INK)
	_face([Vector2(237, 177), Vector2(268, 186), Vector2(347, 181),
		Vector2(338, 192), Vector2(265, 201), Vector2(242, 191)], 13., AMBER)
	_line(Vector2(270, 188), Vector2(342, 183), 3., 14., PALE)
	_badge(Vector2(295, 191), 17., 15., DARK)
	_badge(Vector2(295, 191), 14., 16., AMBER)
	_badge(Vector2(295, 191), 9., 17., SEA)
	_face([Vector2(295, 182), Vector2(302, 190), Vector2(295, 195), Vector2(289, 192)], 18., MINT)
	_badge(Vector2(297, 329), 23., 10., DARK)
	_badge(Vector2(297, 329), 19., 11., AMBER)
	_badge(Vector2(297, 329), 13., 12., JADE)
	_badge(Vector2(294, 325), 5., 13., PALE)


func _pouch() -> void:
	# Waxed canvas with a folded flap, embroidered borders and a leaf clasp.
	_line(Vector2(225, 231), Vector2(297, 195), 15., 6., DARK)
	_line(Vector2(225, 229), Vector2(297, 193), 6., 7., AMBER)
	_line(Vector2(294, 187), Vector2(297, 331), 21., 8., DARK)
	_line(Vector2(294, 187), Vector2(297, 331), 13., 9., RUST)
	_line(Vector2(228, 310), Vector2(298, 330), 16., 8., DARK)
	_line(Vector2(228, 308), Vector2(298, 328), 7., 9., AMBER)
	_face([Vector2(34, 164), Vector2(209, 160), Vector2(248, 189),
		Vector2(254, 319), Vector2(246, 347), Vector2(31, 354),
		Vector2(9, 329), Vector2(10, 186)], 7., INK)
	_face([Vector2(11, 217), Vector2(37, 207), Vector2(234, 202), Vector2(245, 339),
		Vector2(37, 348), Vector2(17, 327)], 8., SEA)
	_face([Vector2(26, 232), Vector2(229, 210), Vector2(236, 334),
		Vector2(49, 342), Vector2(31, 321)], 9., JADE)
	_face([Vector2(51, 326), Vector2(72, 270), Vector2(88, 325),
		Vector2(200, 309), Vector2(234, 271), Vector2(235, 333),
		Vector2(49, 338)], 10., Color("2d655c"))
	_face([Vector2(16, 190), Vector2(34, 169), Vector2(207, 166),
		Vector2(238, 190), Vector2(233, 261), Vector2(210, 272),
		Vector2(43, 277), Vector2(24, 268)], 11., SEA)
	_face([Vector2(18, 192), Vector2(42, 171), Vector2(205, 169),
		Vector2(236, 187), Vector2(226, 238), Vector2(208, 249),
		Vector2(43, 258), Vector2(21, 245)], 12., Color("36aa92"))
	_line(Vector2(31, 189), Vector2(212, 182), 5., 13., MINT)
	for i in 15:
		_line(Vector2(47 + i * 11, 243 - i*.32), Vector2(53 + i * 11, 243 - i*.32), 2., 13., PALE)
	for x in [51., 197.]:
		_line(Vector2(x, 178), Vector2(x + 9., 340), 22., 14., DARK)
		_line(Vector2(x, 178), Vector2(x + 9., 338), 15., 15., RUST)
		_line(Vector2(x - 3, 178), Vector2(x + 6., 340), 2., 16., AMBER)
		_badge(Vector2(x + 4., 251), 12., 17., AMBER)
		_badge(Vector2(x + 4., 251), 7., 18., DARK)
		_badge(Vector2(x + 3., 248), 4., 19., PALE)
	var p := Vector2(127, 236)
	_badge(p + Vector2(0, 3), 48., 16., INK)
	_badge(p, 45., 17., PALE)
	_badge(p, 40., 18., SEA)
	_line(p - Vector2(24, 0), p + Vector2(24, 0), 18., 19., MINT)
	_line(p - Vector2(0, 24), p + Vector2(0, 24), 18., 20., MINT)
	_line(p - Vector2(7, 22), p + Vector2(-7, 20), 3., 21., ECRU)
