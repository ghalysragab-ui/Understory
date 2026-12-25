extends Node3D
## Foreground illustrations in relief. One surface per finish, with a few
## broad facets and fine painted accents like the folds in the forest leaves.

const INK := Color("16172f")
const HIDE := Color("693133")
const STEEL := Color("35405a")
const BRASS := Color("e9973f")
const FLAX := Color("ffdda0")
const WOOD := [Color("b95026"), Color("106663"), Color("df7829")]
const GRAIN := [Color("f09542"), Color("45c1a2"), Color("ffc957")]
const ENAMEL := [Color("1c9394"), Color("c8562f"), Color("8b3345")]

var _camera: Camera3D
var _body
var _piece := MeshInstance3D.new()
var _grip: MeshInstance3D
var _holding := false
var _material := ShaderMaterial.new()
var _cache := {}
var _showing := Vector2i(-1, -1)
var _paint: SurfaceTool
var _wood: Color
var _grain: Color
var _enamel: Color
var _phase := 0.
var _pulse := 0.
var _focus := 0.
var _energy := 0.
var _sway := Vector2.ZERO
var _lean := 0.
var _lift := 0.
var _turn := Vector2.ZERO
var _previous_view := Vector3.ZERO


func setup(world) -> void:
	_camera = world.player.camera
	if "body" in world.player:
		_body = world.player.body
	_material.shader = preload("res://gear_art.gdshader")
	_piece.material_override = _material
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader projects the painted vertices into the space by the eye.
	_piece.custom_aabb = AABB(Vector3(-.25, -.25, -.25), Vector3.ONE * .5)
	add_child(_piece)
	show_gear(0, 0)


func _exit_tree() -> void:
	_hold(false)


func _hold(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	if not _grip:
		_grip = MeshInstance3D.new()
		_grip.mesh = preload("res://grip_art.gd").new().build()
		_grip.material_override = _material
		_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grip.custom_aabb = _piece.custom_aabb
		add_child(_grip)
	_grip.visible = on
	_material.set_shader_parameter("carry_height", 35. if on else 0.)
	# The normal animated arm still casts a shadow. Leave visibility for
	# hauling to manage independently, including on the frame of a switch.
	if is_instance_valid(_body):
		for name in ["arm", "forearm", "hand"]:
			_body._parts[1][name].cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			)
	_sway = Vector2.ZERO
	_lean = 0.


func show_gear(index: int, finish: int) -> void:
	finish = clampi(finish, 0, WOOD.size() - 1)
	var key := Vector2i(index, finish)
	if key == _showing:
		return
	_showing = key
	_hold(index in [1, 2, 3, 4, 10, 11])
	_pulse = 0.
	set_focus(0., -1.)
	visible = _holding
	set_process(visible)
	if not visible:
		return
	if not _cache.has(key):
		_wood = WOOD[finish]
		_grain = GRAIN[finish]
		_enamel = ENAMEL[finish]
		_paint = SurfaceTool.new()
		_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
		if index == 10:
			_copperwing()
		elif index == 11:
			_nightjar()
		elif index == 4:
			_stormdrum()
		elif index == 3:
			_longview()
		else:
			_bow(index == 2)
		if index in [3, 4]:
			# Woven guard joining the collar to the glove.
			_stroke([Vector3(302, 209, 18), Vector3(297, 240, 19), Vector3(286, 295, 16),
				Vector3(279, 324, 16)], 9., HIDE, _grain)
			_stripe(Vector2(260,318), Vector2(298,326), 6., 12., BRASS)
			_lozenge(Vector2(279,326), Vector2(1,9), 9., 15., _enamel)
			for i in 4:
				_stripe(Vector2(276, 241+i*14), Vector2(312, 245+i*14), 3., 12., BRASS if i == 0 else HIDE)
		_cache[key] = _paint.commit()
		_paint = null
	_piece.mesh = _cache[key]
	_lift = .32
	_previous_view = -_camera.global_basis.z
	_turn = Vector2.ZERO
	_process(0.)


func pulse() -> void:
	if visible:
		_pulse = 1.


func set_focus(zoom: float, charge: float) -> void:
	_focus = smoothstep(0., 1., zoom)
	_energy = smoothstep(0., 1., charge)


func _process(delta: float) -> void:
	_pulse = maxf(0., _pulse - 4. * delta)
	_phase = fmod(_phase + delta * .96, TAU)
	global_transform = _camera.get_camera_transform()
	var lower := smoothstep(.6, 1.45, -_camera.rotation.x)
	var breath := Vector2(2.5 * sin(_phase), 3. * sin(2. * _phase))
	var drift := breath * (1. - .72 * _focus) + Vector2(168., 39.) * lower
	var roll := 0.
	if _holding:
		# Follow the same alternating foot plants as the free arm and
		# wristwatch. Filter the transitions to and from a resting pose.
		var sway := Vector2.ZERO
		var lean := 0.
		if is_instance_valid(_body) and _body.visible and _body._walking:
			var run: float = _body._run
			var phase: float = (_body._phase + _body._moving) * PI
			var swing := sin(phase)
			sway = Vector2((6. + 9. * run) * swing,
				17. * run + (4. + 6. * run) * cos(2. * phase))
			lean = (.025 + .04 * run) * swing + .09 * run
		var easing := 1. - exp(-17. * delta)
		_sway = _sway.lerp(sway, easing)
		_lean = lerpf(_lean, lean, easing)
		var still := 1. - .8 * _focus
		drift = (breath + _sway) * still + Vector2(-68., -62.) * lower
		roll = (_lean + .009 * sin(_phase)) * still + lower * .17
	# The wrist follows changes in view with a short damped delay.
	if delta > 0.:
		var view := -_camera.global_basis.z
		var change := _camera.global_basis.inverse() * (view - _previous_view)
		_previous_view = view
		var goal := Vector2(-change.x, change.y).limit_length(.065) * 260.
		_turn = _turn.lerp(goal, 1. - exp(-13. * delta))
	_lift = maxf(0., _lift - delta)
	var lift := _lift / .32
	var settle := lift * lift * (2.7 * lift - 1.7)
	drift += _turn * (1. - .86 * _focus) + Vector2(47., 132.) * settle
	roll += .18 * settle + .0016 * _turn.x
	# Make room around the active emblem and ease into a still pose.
	drift += Vector2(46., 22.) * _focus + Vector2(-7., -12.) * _energy
	drift.y += 7. * sin(PI * _pulse)
	_material.set_shader_parameter("drift", drift)
	_material.set_shader_parameter("roll", roll)
	_material.set_shader_parameter("lower", lower)


func _face(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	_paint.set_color(colour)
	_paint.add_vertex(a)
	_paint.add_vertex(b)
	_paint.add_vertex(c)


# Each brush stroke follows a variable-width spine. The shallow ridges carry
# a streak of reflected light on one edge and deep ink on the other.
func _stroke(path: Array, depth: float, colour: Color, highlight: Color) -> void:
	const EDGES := [-1., -.84, -.58, .09, .71, 1.]
	const RISE := [0., .9, 1.5, 1.9, 1.1, 0.]
	var paint := [INK, highlight, colour, colour.lerp(INK, .42), INK]
	var last := PackedVector3Array()
	for i in path.size():
		var p: Vector3 = path[i]
		var delta: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var across := Vector3(-delta.y, delta.x, 0.).normalized() * p.z
		var ring := PackedVector3Array()
		for j in EDGES.size():
			ring.append(Vector3(p.x, p.y, depth + RISE[j]) + across * EDGES[j])
			if i and j:
				_face(last[j - 1], last[j], ring[j], paint[j - 1])
				_face(last[j - 1], ring[j], ring[j - 1], paint[j - 1])
		last = ring


func _stripe(start: Vector2, end: Vector2, width: float, depth: float, colour: Color) -> void:
	_stroke(
		[Vector3(start.x, start.y, width), Vector3(end.x, end.y, width)],
		depth, colour, colour.lightened(.35)
	)


func _lozenge(at: Vector2, axis: Vector2, width: float, depth: float, colour: Color) -> void:
	var side := axis.orthogonal().normalized() * width
	var c := Vector3(at.x, at.y, depth)
	var along := Vector3(axis.x, axis.y, 0.)
	var wide := Vector3(side.x, side.y, 0.)
	var top := c + Vector3.BACK * 1.5
	_face(c + along, c + wide, top, colour.lightened(.4))
	_face(c + wide, c - along, top, colour)
	_face(c - along, c - wide, top, colour.darkened(.4))
	_face(c - wide, c + along, top, colour.lerp(INK, .65))


func _bow(ridge: bool) -> void:
	var tip := Vector2(451, -59) if ridge else Vector2(466, -35)
	_stripe(tip, Vector2(563, 550), 1.8, 0., FLAX)
	if ridge:
		_stroke([
			Vector3(451, -59, 3), Vector3(435, -19, 13), Vector3(390, 20, 18),
			Vector3(374, 47, 15), Vector3(364, 95, 10), Vector3(330, 142, 12),
			Vector3(307, 185, 20)
		], 2., _enamel, BRASS)
		_stroke([
			Vector3(421, -34, 1), Vector3(402, -2, 9), Vector3(365, 21, 17),
			Vector3(325, 43, 12), Vector3(297, 76, 17), Vector3(288, 120, 22),
			Vector3(305, 173, 18), Vector3(301, 218, 25), Vector3(286, 304, 21),
			Vector3(319, 348, 27), Vector3(403, 408, 12),
			Vector3(439, 454, 17), Vector3(492, 525, 12)
		], 4., _wood, _grain)
		_stripe(Vector2(285, 120), Vector2(350, 51), 4., 5., BRASS)
		for i in 4:
			_lozenge(Vector2(289 + i * 4, 119 + i * 13), Vector2(3, 10), 8., 7., BRASS)
		_lozenge(Vector2(368, 21), Vector2(19, -12), 11., 7., _enamel)
	else:
		_stroke([
			Vector3(466, -35, 2), Vector3(450, -14, 8), Vector3(421, 2, 10),
			Vector3(380, 20, 11), Vector3(344, 47, 13), Vector3(314, 82, 14),
			Vector3(295, 120, 16), Vector3(291, 155, 16), Vector3(300, 186, 19),
			Vector3(302, 224, 17), Vector3(286, 305, 17), Vector3(284, 338, 18),
			Vector3(300, 384, 16), Vector3(341, 445, 13),
			Vector3(410, 500, 11), Vector3(467, 524, 10)
		], 3., _wood, _grain)
		for i in 4:
			_stripe(Vector2(315 - 3 * i, 65 + i * 5), Vector2(338 - 3 * i, 82 + i * 5),
				3.6, 6., BRASS if i % 3 == 0 else _enamel)
		for i in 3:
			_lozenge(Vector2(301 + i * 3, 106 - i * 7), Vector2(2, -5), 2., 6., FLAX)
	# Broad, overlapping bands with a line of warm stitching.
	for i in 9:
		var p := Vector2(300 - 2 * i, 221 + 12 * i)
		_stripe(p - Vector2(22, -3), p + Vector2(22, -3), 8., 7. + .32 * i, HIDE)
		_stripe(p - Vector2(18, 0), p - Vector2(10, 1), 1.4, 10. + .32 * i, BRASS)
	for p: Vector2 in [Vector2(301, 215), Vector2(283, 327)]:
		_stripe(p - Vector2(24, 2), p + Vector2(24, 2), 7., 12., BRASS)
	_stripe(Vector2(300, 163), Vector2(301, 211), 23., 8., _enamel)
	_lozenge(Vector2(302, 181), Vector2(2, 29), 17., 10., BRASS)
	_lozenge(Vector2(302, 181), Vector2(1, 19), 11., 12., INK)
	_lozenge(Vector2(302, 181), Vector2(0, 11), 6., 14., _enamel)
	_lozenge(Vector2(302, 175), Vector2(0, 3), 2., 16., FLAX)
	# A long diagonal with a folded leaf silhouette and two painted vanes.
	var a := Vector2(128, 107)
	var d := Vector2(.9, .48)
	var n := d.orthogonal()
	_stripe(a + d * 16, a + d * 740, 6., 41., _grain)
	_lozenge(a + d * 15, d * 30, 12., 44., STEEL.lightened(.48))
	for i in 4:
		var p := a + d * (41 + 5 * i)
		_stripe(p - n * 7, p + n * 7, 3., 44., BRASS if i == 0 else HIDE)
	for i in 6:
		var p := a + d * (347 + 12 * i)
		for signum: float in [-1., 1.]:
			var s := n * signum
			_stripe(p + s * 4, p + s * 23 + d * 22, 5., 44. + .32 * i, FLAX if i == 2 else _enamel)


func _longview() -> void:
	_stroke([
		Vector3(144, 107, 11), Vector3(222, 154, 13), Vector3(332, 216, 16),
		Vector3(399, 263, 19)
	], 1., STEEL, Color("85a6ae"))
	_stroke([
		Vector3(229, 173, 13), Vector3(279, 208, 24), Vector3(345, 249, 33),
		Vector3(397, 295, 46), Vector3(448, 310, 39), Vector3(504, 352, 55),
		Vector3(592, 442, 70)
	], 4., _wood, _grain)
	_stroke([
		Vector3(276, 187, 10), Vector3(317, 205, 19), Vector3(364, 231, 20),
		Vector3(421, 258, 26), Vector3(485, 301, 28), Vector3(548, 352, 24)
	], 7., STEEL, Color("8893a0"))
	for i in 3:
		var p := Vector2(268 + 10 * i, 198 + 6 * i)
		_stripe(p - Vector2(12, -22), p + Vector2(12, -22), 6., 10., BRASS if i == 1 else HIDE)
	_stroke([
		Vector3(284, 140, 26), Vector3(320, 160, 27), Vector3(356, 185, 21),
		Vector3(407, 211, 26), Vector3(470, 242, 39), Vector3(490, 251, 38)
	], 10., _enamel, _enamel.lightened(.4))
	for p: Vector2 in [Vector2(310, 154), Vector2(417, 216)]:
		_stripe(p - Vector2(14, -26), p + Vector2(14, -26), 7., 12., BRASS)
	var centre := Vector3(490, 251, 14)
	for j in 4:
		var size: float = [44., 40., 33., 25.][j]
		var ink: Color = [INK, BRASS, INK, Color("257783")][j]
		for i in 12:
			var a := Vector2.from_angle(i * TAU / 12.)
			var b := a.rotated(TAU / 12.)
			var c := centre + Vector3.BACK * (2. * j)
			var left := Vector3(a.x * .76, a.y, 0.).rotated(Vector3.BACK, .43)
			var right := Vector3(b.x * .76, b.y, 0.).rotated(Vector3.BACK, .43)
			_face(c + left * size, c + right * size, c + Vector3.BACK, ink.lerp(INK, .42 + .42 * left.y))
	_lozenge(Vector2(485, 238), Vector2(7, 0), 4., 22., FLAX)
	_lozenge(Vector2(478, 244), Vector2(0, 3), 2., 22., FLAX)
	_lozenge(Vector2(493, 262), Vector2(8, -6), 3., 22., _enamel)
	for i in 5:
		var p := Vector2(356 + 16 * i, 266 + 11 * i)
		_lozenge(p, Vector2(12, 9), 8., 12., BRASS)
		_lozenge(p, Vector2(7, 5), 4., 14., _enamel)


func _stormdrum() -> void:
	# Strong square shoulders, a stepped profile and a hammerhead cloud motif.
	_stroke([
		Vector3(191, 121, 29), Vector3(239, 154, 34), Vector3(297, 180, 43),
		Vector3(347, 214, 44), Vector3(409, 248, 54)
	], 1., STEEL, Color("8ba6ad"))
	for i in 3:
		var p := Vector2(213 + i * 14, 136 + i * 8)
		_stripe(p - Vector2(19, -28), p + Vector2(19, -28), 6., 4., BRASS if i != 1 else HIDE)
	_stroke([
		Vector3(243, 174, 30), Vector3(281, 194, 42), Vector3(352, 241, 57),
		Vector3(378, 265, 63), Vector3(426, 279, 50), Vector3(485, 310, 52),
		Vector3(571, 404, 70)
	], 6., _wood, _grain)
	_stroke([
		Vector3(259, 148, 13), Vector3(312, 161, 21), Vector3(358, 186, 22),
		Vector3(411, 203, 35), Vector3(453, 227, 26), Vector3(528, 320, 28),
		Vector3(572, 381, 30)
	], 8., _enamel, _enamel.lightened(.35))
	_stripe(Vector2(319, 199), Vector2(487, 275), 9., 10., BRASS)
	for i in 3:
		var p := Vector2(462 + i * 16, 303 + i * 11)
		_stripe(p - Vector2(26, -49), p + Vector2(26, -49), 9., 12., HIDE if i else BRASS)
	_lozenge(Vector2(379, 244), Vector2(91, 36), 64., 14., BRASS)
	_lozenge(Vector2(379, 244), Vector2(78, 31), 54., 16., _enamel)
	_lozenge(Vector2(379, 244), Vector2(69, 27), 45., 18., STEEL)
	# The two halves of a lightning flash meet at the gold spine.
	var a := Vector3(342, 218, 20)
	var b := Vector3(398, 229, 20)
	var c := Vector3(383, 248, 21)
	var d := Vector3(417, 268, 20)
	var e := Vector3(360, 257, 20)
	var f := Vector3(375, 238, 21)
	_face(a, b, f, FLAX)
	_face(b, c, f, BRASS)
	_face(c, e, f, FLAX)
	_face(c, d, e, BRASS)
	for side: float in [-1., 1.]:
		_lozenge(Vector2(379, 244) + Vector2(37, 0) * side, Vector2(4, -7), 4., 20., _grain)


func _copperwing() -> void:
	# The fluted crest takes its colours from the Ituri's copper leaf flush.
	var tip := Vector2(410, -56)
	_stripe(tip, Vector2(489, 478), 1.7, 0., FLAX)
	_stroke([Vector3(410,-56,5), Vector3(375,-30,10), Vector3(332,6,22),
		Vector3(293,52,18), Vector3(275,110,25), Vector3(303,194,24),
		Vector3(300,241,19), Vector3(289,292,18), Vector3(348,389,23),
		Vector3(492,481,9)], 4., _wood, _grain)
	for i in 5:
		var p := Vector2(275,128) + Vector2(i*8,-i*17)
		var d := Vector2(-82 + i*21, -58 - i*9)
		_lozenge(p + d*.5, d*.56, 19., 7. + i*2, BRASS)
		_lozenge(p + d*.48, d*.45, 15., 9. + i*2, _enamel if i%2 else _wood)
		_stripe(p, p + d*.74, 1.3, 12. + i*2, FLAX)
	_stroke([Vector3(357,25,4), Vector3(337,75,8), Vector3(291,125,18),
		Vector3(317,174,8), Vector3(299,228,14)], 19., _enamel, _grain)
	for i in 5:
		_lozenge(Vector2(287+i*3,141+i*13), Vector2(0,10), 10., 22., BRASS)
		_lozenge(Vector2(287+i*3,141+i*13), Vector2(0,6), 6., 24., _enamel)
	for i in 8:
		var p := Vector2(302-2*i,217+13*i)
		_stripe(p+Vector2(-23,4),p+Vector2(23,-4),7.,10.,BRASS if i%4 == 0 else HIDE)
	_stripe(Vector2(131,111),Vector2(524,289),3.7,39.,_grain)
	_lozenge(Vector2(146,117),Vector2(25,11),12.,40.,BRASS)
	_lozenge(Vector2(146,117),Vector2(15,6),6.,42.,_enamel)


func _nightjar() -> void:
	# A nightjar's swept wings, a half moon and two rows of pearl spots.
	_stroke([Vector3(156,139,15), Vector3(246,152,32), Vector3(306,181,56),
		Vector3(376,209,45), Vector3(472,274,54), Vector3(548,365,62)],
		3., _wood, _grain)
	_stroke([Vector3(301,173,26), Vector3(298,234,19), Vector3(286,312,16)],
		6., HIDE, _grain)
	for i in 5:
		var base := Vector2(260+26*i,168+8*i)
		var d := Vector2(-126.+i*13.,-78.-i*15.)
		_lozenge(base + d*.5, d*.6, 26., 7.+i*2., BRASS)
		_lozenge(base + d*.5, d*.54, 23., 9.+i*2., _enamel if i%2 else STEEL)
		_stripe(base + d*.17, base + d*.9, 1.6, 12.+i*2., _grain)
		for j in 3:
			_lozenge(base + d*(.46+j*.1)+Vector2(12,-7), Vector2(2,-3), 3., 13.+i*2., FLAX)
	_stroke([Vector3(132,159,4), Vector3(207,187,11), Vector3(286,199,23),
		Vector3(347,221,25), Vector3(460,287,9)], 17., STEEL, _enamel)
	var at := Vector2(339,179)
	for i in 12:
		var ray := Vector2.from_angle(i * TAU / 12.)
		_lozenge(at + ray*32., ray*25., 10., 22., BRASS if i%2 else _grain)
	_lozenge(at, Vector2(36,11), 32., 25., INK)
	_lozenge(at, Vector2(23,8), 20., 27., _enamel)
	_lozenge(at, Vector2(9,3), 7., 30., FLAX)
