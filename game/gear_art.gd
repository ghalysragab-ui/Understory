extends Node3D
## Foreground illustrations in relief. One surface per finish, with a few
## broad facets and fine painted accents like the folds in the forest leaves.

const INK := Color("16172f")
const HIDE := Color("693133")
const STEEL := Color("35405a")
const BRASS := Color("e9973f")
const FLAX := Color("ffdda0")
const Trade := preload("res://trade.gd")
const Finishes := Trade.Finishes

const IRON := [Color("101523"), Color("313d4e"), Color("8c9ba2"), Color("465468"),
	Color("232b3c"), Color("191c2a"), Color("0d1120")]
const SILVER := [Color("141923"), Color("727881"), Color("e7dcc9"), Color("a7b3b9"),
	Color("6a757e"), Color("414650"), Color("151827")]
const WALNUT := [Color("924528"), Color("524238"), Color("b5672c")]
const PIN := [Color("c59a5e"), Color("639e8a"), Color("dfa94e")]
const BANDS := [0., .055, .19, .29, .46, .66, .91, 1.]
const WOOD_BANDS := [0., .035, .105, .18, .54, .82, .955, 1.]

var _camera: Camera3D
var _body
var _piece := MeshInstance3D.new()
var _grip: MeshInstance3D
var _poses := {}
var _holding := false
var _shortwing := false
var _material := ShaderMaterial.new()
var _cache := {}
var _showing := Vector2i(-1, -1)
var _paint: SurfaceTool
var _wood: Color
var _grain: Color
var _enamel: Color
var _rise := .5
var _start := 40.
var _timber: Color
var _pin: Color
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


func cradle_pose() -> bool:
	return not _shortwing and Trade.archetype(_showing.x) in [3, 4, 11]


func show_gear(index: int, finish: int, shortwing := false) -> void:
	finish = clampi(finish, 0, Finishes.NAMES.size() - 1)
	shortwing = shortwing and index == Trade.LONGVIEW
	var key := Vector2i(index, finish)
	if key == _showing and shortwing == _shortwing:
		return
	_showing = key
	_shortwing = shortwing
	var mesh_key := Vector3i(index, finish, int(shortwing))
	_hold(index in Trade.GEAR)
	_pulse = 0.
	set_focus(0., -1.)
	visible = _holding
	set_process(visible)
	if not visible:
		return
	var style := Trade.archetype(index)
	var cradle := cradle_pose()
	var signature := index in Finishes.SIGNATURES
	var palette := Finishes.signature(index) if signature and finish == 0 else Finishes.colors(finish)
	# Apply the finish on cache hits too. The illustration and the sleeve
	# share a material, but only the illustration takes the new colours.
	_material.set_shader_parameter("finish_id", finish)
	if finish >= 3:
		_material.set_shader_parameter("upright", not cradle)
		for i in 3:
			var c := palette[i]
			_material.set_shader_parameter(["base_dye", "foil", "enamel"][i], Vector3(c.r, c.g, c.b))
	if not _poses.has(cradle):
		_poses[cradle] = preload("res://grip_art.gd").new().build(cradle)
	_grip.mesh = _poses[cradle]
	if not _cache.has(mesh_key):
		_wood = palette[0]
		_grain = palette[1]
		_enamel = palette[2]
		_paint = SurfaceTool.new()
		_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
		_paint.set_uv(Vector2.ZERO)
		var classic := finish < 3 and not (signature and finish == 0)
		_timber = WALNUT[finish] if classic else _wood
		_pin = PIN[finish] if classic else _grain
		match style:
			3:
				if shortwing:
					_shortwing_art()
				else:
					_longview()
			4:
				_lowland()
			10:
				_copperwood()
			11:
				_nightjar()
			_:
				_bow(style == 2)
		if signature:
			_crest(index, style, cradle)
		_cache[mesh_key] = _paint.commit()
		_paint = null
	_piece.mesh = _cache[mesh_key]
	_lift = .32
	_previous_view = -_camera.global_basis.z
	_turn = Vector2.ZERO
	_process(0.)


# Each atlas design keeps its enamel motif across workshop finishes.
# Place it on the painted surface in the same coordinates as the silhouette.
func _crest(index: int, style: int, cradle: bool) -> void:
	var dye := Finishes.signature(index)
	var center := _at(398., 12. if style == 4 else -2.) if cradle else Vector2(301., 116.)
	if style == 10:
		center = Vector2(268., 119.)
	var angle := atan(_rise) if cradle else -1.30
	var axis := Vector2.from_angle(angle)
	var side := axis.orthogonal()
	# Two rows of gilt stitches frame the central stone.
	for s in [-1., 1.]:
		var tip: Vector2 = center + axis * 40. * s
		if not cradle:
			tip = center + axis * 24. * s
		_lozenge((center + tip) * .5, (tip - center) * .56, 5., 20., INK)
		_lozenge((center + tip) * .5, (tip - center) * .49, 2.8, 22., dye[1])
	# A short painted border: woven reeds, mist, lily petals, sparks,
	# feathers, leaves, cloud curls, seeds, a pearl vine, stones and stars.
	var anchor := _at(271., 0.) if cradle else Vector2(348., 42.)
	if style == 10:
		anchor = Vector2(310., 45.)
	if style == 2:
		anchor = Vector2(312., 59.)
	var tangent := axis if cradle else Vector2(.68, -.734)
	var normal := tangent.orthogonal()
	var count := 5 if index in [20, 21, 24, 27, 28, 30] else 3
	for i in count:
		var off := i - .5 * (count - 1)
		var p := anchor + tangent * off * (14. if cradle else 10.)
		var size := 1. - absf(off) * .14
		var fill: Color = dye[1] if i % 2 == 0 else dye[2]
		match index:
			20, 21, 24:
				var slant := .36 if index == 20 else (-.65 if index == 24 else -.15)
				var reach := normal + tangent * slant
				var r := size * (16. if index == 21 else 22.)
				_lozenge(p, reach * r, 6., 13., INK)
				_lozenge(p, reach * (r - 2.), 4.5, 15., fill)
				_stripe(p, p - reach * (r - 3.), 1.1, 17., dye[0])
			22, 23, 25, 30:
				var r := (34. if index in [23, 30] else 25.) * size
				var tip := (tangent * off * .35 - normal) * r
				if index in [22, 25]:
					tip = -tip
				_lozenge(p + tip * .45, tip * .65, 9., 13., INK)
				_lozenge(p + tip * .45, tip * .57, 7., 15., fill)
				_lozenge(p + tip * .28, tip * .32, 3., 17., dye[0])
			26, 27, 28, 29:
				var r := (12. if index in [26, 29] else 7.) * size
				p += normal * (8. if index == 27 else -8.)
				_oval(p, r + 2., r + 2., 13., INK, dye[1])
				_oval(p, r, r, 15., dye[0], fill)
				_lozenge(p, normal * r * .76, r * .42, 17., fill)
			31:
				_lozenge(p, normal * 26. * size, 5., 13., INK)
				_lozenge(p, normal * 24. * size, 3., 15., dye[1])
				_lozenge(p, tangent * 11., 4., 17., dye[2])
				_lozenge(p, normal * 7., 2.5, 19., FLAX)
	var order := index - Trade.FIRST_UNLOCK
	var petals := 3 + order % 6
	var turn := PI / petals if order >= 6 else 0.
	_oval(center, 14., 14., 24., INK, dye[1])
	_oval(center, 12., 12., 25., dye[0].darkened(.45), INK)
	for i in petals:
		var a := TAU * i / petals + turn
		var ray := axis * cos(a) + side * sin(a)
		_lozenge(center + ray * 8., ray * (6. if order >= 6 else 4.), 2.4, 27., dye[1])
	_oval(center, 5., 5., 29., INK, dye[1])
	_lozenge(center, axis * 4.7, 3.6, 30., dye[2])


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
	if _showing.x in Trade.ZOOM_OPTIONS:
		# Leave the new circular view free of foreground artwork.
		drift += Vector2(188.,280.) * smoothstep(.32,.96,_focus)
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


# The sporting collection is painted in the same eye-space as the bows.
# A row gives screen x and the two edges of a strip relative to its sloping
# centre line. Per-facet shading and UVs follow that contour into every bend.
func _at(x: float, offset: float) -> Vector2:
	return Vector2(x, _start + x * _rise + offset)


func _panel(rows: Array, z: float, shades: Array, stops := BANDS, timber := false) -> void:
	var previous := PackedVector3Array()
	for row: Vector3 in rows:
		var ring := PackedVector3Array()
		for i in stops.size():
			var t: float = stops[i]
			var p := _at(row.x, lerpf(row.y, row.z, t))
			# Round the profile and let the cut edges recede slightly.
			var curve := sin(t * PI)
			ring.append(Vector3(p.x - t * (row.z - row.y) * .18, p.y, z + curve))
			if previous.is_empty() or i == 0:
				continue
			_paint.set_color(shades[i - 1])
			for j in [0, 1, 2, 0, 2, 3]:
				var k: int = i if j == 1 or j == 2 else i - 1
				_paint.set_uv(Vector2(.16 if timber else .33, stops[k]))
				_paint.add_vertex(previous[k] if j < 2 else ring[k])
		previous = ring
	_paint.set_uv(Vector2.ZERO)


func _stock(rows: Array, z: float) -> void:
	_panel(rows, z, [INK, _timber.lightened(.18), _timber.lightened(.34),
		_timber, _timber.lerp(HIDE, .48), _timber.lerp(INK, .56), INK], WOOD_BANDS, true)


# Circular end motifs, pressed studs and the curved reflection in the glass.
func _oval(at: Vector2, a: float, b: float, z: float, c: Color, light: Color) -> void:
	var centre := Vector3(at.x, at.y, z)
	var axis := Vector2(1., _rise).normalized()
	var up := axis.orthogonal()
	var previous := Vector3.ZERO
	for i in 25:
		var angle := i * TAU / 24.
		var p := axis * (a * cos(angle)) + up * (b * sin(angle))
		var point := centre + Vector3(p.x, p.y, 0.)
		if i:
			_face(previous, point, centre + Vector3.BACK * .24, c.lerp(light, .5 + .5 * sin(angle)))
		previous = point


func _stud(x: float, y: float, size: float, z: float) -> void:
	var p := _at(x, y)
	_oval(p, size*.91, size, z, INK, HIDE)
	_oval(p, size*.62, size*.68, z+.5,_pin.darkened(.41),_pin.lightened(.46))


# Shortwing uses the upright hand and the same eight workshop palettes.
# A fan of inlaid feathers and a little sun disk sit above the cuff.
func _shortwing_art() -> void:
	_rise = .49
	_start = 24.
	var gilt := [INK, BRASS, FLAX, _grain, _pin, HIDE, INK]
	var enamel := [INK, _enamel, _enamel.lightened(.55), _enamel, _enamel.darkened(.2), STEEL, INK]
	_stock([Vector3(268, 39, 61), Vector3(282, 25, 154), Vector3(296, 24, 156),
		Vector3(330, 12, 146), Vector3(341, 16, 135), Vector3(343, 23, 43)], 1.)
	_panel([Vector3(283, 139, 156), Vector3(329, 131, 147), Vector3(342, 128, 138)], 3., IRON)
	_stripe(_at(284, 149), _at(338, 135), 2., 5., _pin)
	_stroke([Vector3(215, 146, 6), Vector3(216, 173, 7), Vector3(224, 190, 7),
		Vector3(240, 205, 6), Vector3(272, 221, 6), Vector3(285, 220, 7)], 2., STEEL, _pin)
	_panel([Vector3(157, 0, 19), Vector3(167, -6, 24), Vector3(265, -12, 28),
		Vector3(274, -15, 49), Vector3(328, -16, 39), Vector3(356, -15, 20),
		Vector3(360, -11, 3)], 5., IRON)
	_panel([Vector3(151, -25, 1), Vector3(161, -35, 7), Vector3(298, -42, 8),
		Vector3(339, -42, 7), Vector3(358, -33, 1)], 7., IRON)
	_panel([Vector3(156, -25, -2), Vector3(164, -31, 2), Vector3(313, -34, 4),
		Vector3(332, -32, 4), Vector3(349, -24, -2)], 9., enamel)
	_stock([Vector3(165, -19, -9), Vector3(175, -23, -4), Vector3(288, -26, -1),
		Vector3(298, -18, -7)], 11.)
	_stripe(_at(167, -16), _at(256, -17), 1.6, 13., _grain)
	for i in 4:
		var p := _at(235. + 14. * i, -14.)
		_lozenge(p, Vector2(-11, 6), 4., 15., INK)
		_lozenge(p, Vector2(-10, 5), 2.6, 16., _grain)
	for x in [176, 184, 192]:
		_lozenge(_at(x, 13), Vector2(3, -5), 2., 9., _grain)
	_panel([Vector3(293, -39, 9), Vector3(301, -41, 11)], 14., gilt)
	_oval(_at(333, -12), 25., 29., 15., INK, STEEL)
	_oval(_at(333, -12), 23., 27., 16., STEEL, INK)
	_oval(_at(333, -12), 19., 22., 17., _pin, _grain)
	_oval(_at(333, -12), 17., 20., 18., INK, _enamel.darkened(.36))
	var center := _at(333, -12)
	for i in 6:
		var ray := Vector2.from_angle(i * TAU / 6. - .1)
		_lozenge(center + ray * 9., ray * 6., 2.8, 19., _grain)
	_oval(center, 5., 6., 20., _enamel, FLAX)
	_stud(303, 24, 5., 10.)


func _longview() -> void:
	_rise = .51
	_start = 38.
	_panel([Vector3(108, -7, 8), Vector3(119, -8, 9), Vector3(349, -14, 16)], 1., IRON)
	_panel([Vector3(110, -8, 10), Vector3(115, -9, 10)], 3., IRON)
	_stock([Vector3(220, 15, 18), Vector3(228, 9, 31), Vector3(252, 8, 39),
		Vector3(340, 7, 60), Vector3(405, 9, 61), Vector3(454, 23, 69),
		Vector3(499, 14, 101), Vector3(553, 0, 125), Vector3(691, -12, 164)], 4.)
	_panel([Vector3(228, 9, 31), Vector3(236, 8, 35)], 6., IRON)
	_panel([Vector3(328, -13, 11), Vector3(343, -19, 17), Vector3(410, -21, 19),
		Vector3(440, -14, 18), Vector3(453, -9, 14), Vector3(460, 3, 13)], 7., IRON)
	_stud(396, 35, 5., 8.)
	# Small strips of hand-pressed leather give a dark waist to the wood.
	_panel([Vector3(466, 40, 43), Vector3(496, 27, 72), Vector3(561, 17, 97),
		Vector3(579, 40, 65), Vector3(580, 46, 55)], 7., [INK, HIDE,_timber],
		[0., .045, .945, 1.], true)
	for x in [326, 410]:
		_panel([Vector3(x, -54, -8), Vector3(x+15, -54, -8)], 9., IRON)
	# Graphite silhouette with a deep blue painted sky inside the ellipse.
	_panel([Vector3(267, -82, -29), Vector3(292, -84, -28), Vector3(335, -74, -38),
		Vector3(398, -76, -36), Vector3(435, -85, -27), Vector3(468, -88, -24)], 11., IRON)
	for x in [271, 303, 399, 444, 453]:
		var w := 31. if x in [271, 444, 453] else 23.
		_panel([Vector3(x, -56-w, -56+w), Vector3(x+5, -56-w, -56+w)], 13., IRON)
	var p := _at(462, -56)
	_oval(p, 28., 34., 15., INK, Color("757d87"))
	_oval(p, 24., 31., 16., Color("465160"), INK)
	_oval(p, 20., 26., 17., INK, Color("101827"))
	_oval(p, 17., 22., 18., Color("101931"), Color("477583"))
	_oval(p+Vector2(-1., 4.), 14., 16., 19., INK, Color("21394d"))
	_oval(p+Vector2(-2., -16.), 6., 1.6, 20., Color("799aa2"), Color("ead09d"))
	_oval(p+Vector2(-10., -12.), 1.5, 1.8, 20., Color("62898e"), FLAX)


func _lowland() -> void:
	_rise = .54
	_start = 31.
	# Two parallel, tapering blue-black brushstrokes are the dominant shape.
	_panel([Vector3(158, -23, 0), Vector3(353, -34, 1), Vector3(421, -38, 2)], 1., IRON)
	_panel([Vector3(139, -3, 22), Vector3(349, -5, 34), Vector3(402, -5, 37)], 3., IRON)
	_panel([Vector3(151, -6, 0), Vector3(397, -11, -1)], 5., IRON)
	_stud(158, -7, 3.2, 7.)
	_stock([Vector3(226, 25, 30), Vector3(236, 17, 41), Vector3(259, 12, 52),
		Vector3(312, 11, 63), Vector3(356, 11, 62), Vector3(368, 20, 49)], 5.)
	_stock([Vector3(425, -12, 51), Vector3(452, -17, 65), Vector3(490, 4, 76),
		Vector3(530, 7, 98), Vector3(569, -5, 127), Vector3(710, -15, 164)], 6.)
	_panel([Vector3(357, -26, 25), Vector3(371, -35, 56), Vector3(420, -37, 64),
		Vector3(446, -33, 49), Vector3(457, -17, 36), Vector3(473, -13, 22),
		Vector3(479, 0, 8)], 8., SILVER)
	_panel([Vector3(356, -32, -6), Vector3(385, -39, -10), Vector3(422, -38, -10),
		Vector3(445, -30, -12), Vector3(452, -17, -15)], 10., IRON)
	# Pressed cartouche cut into the pewter-coloured field.
	_panel([Vector3(371, 8, 15), Vector3(380, 0, 30), Vector3(425, -3, 33),
		Vector3(438, 3, 16), Vector3(441, 7, 9)], 10., [STEEL, Color("aba18d"), Color("595962")],
		[0., .085, .91, 1.])
	for x in [378, 424]:
		_stud(x, 13, 4., 12.)
	for i in 3:
		_lozenge(_at(392+i*9, 13), Vector2(4, 2), 5.5, 12.,_pin)
	_panel([Vector3(482, 25, 29), Vector3(512, 17, 62), Vector3(572, 10, 73),
		Vector3(598, 28, 42)], 9., [INK, HIDE,_timber], [0., .055, .935, 1.], true)


func _nightjar() -> void:
	_rise = .47
	_start = 49.
	_timber = _timber.lightened(.09)
	_panel([Vector3(127, -10, 13), Vector3(256, -13, 16), Vector3(393, -17, 20)], 1., SILVER)
	_panel([Vector3(129, -10, 15), Vector3(146, -12, 15)], 3., IRON)
	_stock([Vector3(191, 12, 14), Vector3(202, 5, 26), Vector3(245, 5, 34),
		Vector3(340, 5, 55), Vector3(402, 7, 54), Vector3(428, 19, 53),
		Vector3(474, 21, 82), Vector3(523, 4, 114), Vector3(570, -12, 138), Vector3(695, -14, 165)], 4.)
	_panel([Vector3(201, 4, 26), Vector3(210, 4, 28)], 6., IRON)
	_panel([Vector3(302, -13, 15), Vector3(323, -25, 17), Vector3(389, -27, 21),
		Vector3(422, -27, 29), Vector3(448, -17, 24), Vector3(472, 8, 25),
		Vector3(482, 14, 19)], 7., IRON)
	_panel([Vector3(316, -11, 0), Vector3(349, -23, 12), Vector3(397, -24, 13),
		Vector3(408, -15, 5), Vector3(408, -11, 1)], 9., SILVER)
	_panel([Vector3(280, -12, -7), Vector3(291, -27, -8), Vector3(309, -26, -10),
		Vector3(316, -15, -11)], 9., IRON)
	_stud(412, 0, 6., 11.)
	_stud(368, 30, 4.5, 11.)
	_panel([Vector3(465, 41, 46), Vector3(495, 28, 70), Vector3(549, 19, 82),
		Vector3(564, 28, 38)], 8., [INK, HIDE,_timber], [0., .05, .93, 1.], true)
	_stud(527, 49, 7., 11.)


func _copperwood() -> void:
	# Carved timber with a single contrasting lamination along the curved edge.
	var tip := Vector2(415, -60)
	_stripe(tip, Vector2(492, 512), 1.6, 0., FLAX)
	var limb := [Vector3(415, -60, 4), Vector3(399, -26, 7), Vector3(359, 6, 10),
		Vector3(307, 45, 13), Vector3(274, 88, 14), Vector3(266, 124, 15),
		Vector3(273, 161, 17), Vector3(297, 197, 21), Vector3(301, 224, 21),
		Vector3(289, 302, 18), Vector3(313, 351, 25), Vector3(374, 390, 18),
		Vector3(454, 464, 11), Vector3(492, 512, 5)]
	_stroke(limb, 4.,_timber,_timber.lightened(.32))
	for i in limb.size():
		limb[i].z *= .22
	_stroke(limb, 6.,_timber.lightened(.19),_pin)
	for i in 3:
		var p := Vector2(300-i*6, 50+i*7)
		_stripe(p+Vector2(-12, -8), p+Vector2(12, 8), 3., 8.,_pin if i==1 else HIDE)
	for i in 10:
		var p := Vector2(301-1.5*i, 214+12*i)
		_stripe(p+Vector2(-21, 4), p+Vector2(21, -4), 7., 9.+i*.28, HIDE if i%9 else _pin)
	_stripe(Vector2(133, 106), Vector2(625, 371), 4.6, 39.,_timber)
	_lozenge(Vector2(145, 112), Vector2(21, 11), 10., 41., STEEL.lightened(.46))
	for i in 3:
		var p := Vector2(166+i*6, 124+i*3)
		_stripe(p+Vector2(3, -6), p+Vector2(-3, 6), 3., 43.,_pin)
