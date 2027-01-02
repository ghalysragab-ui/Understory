extends "res://fauna/figure.gd"
## Original field uniforms and four reusable character rigs. All positions in
## metres from the ground or the seated hip. Local -Z is forward.
## The patrol owns update timing.
enum Posture { WALKING, SEATED, RESTING }
const SIDES := [-1., 1.]
const PINE := Color("254a3f")
const FOREST := Color("364838")
const LEAF := Color("697e45")
const SEAM := Color("a5b469")
const CUFF := Color("394d35")
const GLOVE := Color("232538")
const SUEDE := Color("414456")
const DRILL := Color("52643b")
const STRAP := Color("ad874b")
const LEATHER := Color("69402b")
const INK := Color("17152a")
const BOOT := Color("302332")
const HAIR := Color("1d1320")
const GOLD := Color("ffbd48")
const MINT := Color("68edc4")
const RADIO := Color("117064")
const LENGTH := .422
const FLINCH_TIME := .42
const LENS := Vector3(0., -.577, -.071)
const SKINS := [Color("8b4831"), Color("a55a38"), Color("723a30"), Color("965034")]
var _body: MeshInstance3D
var _head: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _wrists: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _shins: Array[MeshInstance3D] = []
var _boots: Array[MeshInstance3D] = []
var _tracker: MeshInstance3D
var _pack: MeshInstance3D
var _shadow: MeshInstance3D
var _signal: StandardMaterial3D
var _posture := Posture.WALKING
var _seat := -1
var _last_time := -1.
var _step := 0.
var _lift := 0.
var _counter_age := FLINCH_TIME
var tagged := false:
	set(value):
		tagged = value
		if _signal:
			_signal.albedo_color = Color("ffffdd") if tagged else GOLD


func setup(variant: int) -> void:
	var style := posmod(variant, 4)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://forest/ranger_art.gdshader")
	_material.set_shader_parameter("dye", sin(variant * 3.71))
	_key = "ranger_%d" % style
	_meshes = _library.get(_key, [])
	var make := _meshes.is_empty()
	_body = part(self, Vector3.ZERO)
	_head = part(_body, Vector3(0., .555, -.025))
	if make:
		_uniform(style)
		_portrait(style)
	for s: float in SIDES:
		_arms.append(part(_body, Vector3(s * .213, .456, 0.)))
		_wrists.append(part(_arms.back(), Vector3.DOWN * .302))
		_legs.append(part(self, Vector3(s * .099, 0., 0.)))
		_shins.append(part(_legs.back(), Vector3.DOWN * LENGTH))
		_boots.append(part(_shins.back(), Vector3.DOWN * LENGTH))
		if make:
			_sleeve(_arms.back(), _wrists.back(), s)
			_trousers(_legs.back(), _shins.back(), _boots.back(), s)
	# Stow these with the car without replacing a joint or the uniform.
	_pack = part(_body, Vector3.ZERO)
	_tracker = part(_wrists[1], Vector3.ZERO)
	if make:
		_daypack(_pack, style)
		_scanner(_tracker)
		bake()
	# The tracker has a separate light so highlighting one ranger does not
	# alter another instance's shared geometry.
	var lamp := MeshInstance3D.new()
	_tracker.add_child(lamp)
	lamp.position = LENS
	var glass := SphereMesh.new()
	glass.radial_segments = 12
	glass.rings = 4
	glass.radius = .027
	glass.height = .014
	_signal = StandardMaterial3D.new()
	_signal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_signal.albedo_color = Color("ffffdd") if tagged else GOLD
	glass.material = _signal
	lamp.mesh = glass
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://fauna/shadow.gdshader")
	plane.size = Vector2(.84, .99)
	plane.material = ink
	_shadow.mesh = plane
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position.y = .012
	add_child(_shadow)
	var build_width := (.953 if style % 2 else 1.046) + .034 * sin(variant * 1.82)
	scale = Vector3(build_width, .986 + .035 * cos(variant * 1.64), build_width)
	_head.scale.x = 1. / sqrt(build_width)
	pose(0., 0., false, 0.)
	_last_time = -1.


func beacon_position() -> Vector3:
	return _tracker.to_global(LENS)


# A seat is anchored at the hips. Reset all rotations that can carry over
# from a stride. The driver reaches forward and the others rest their hands.
func pose_seated(place: int) -> void:
	place = posmod(place, 4)
	if _posture == Posture.SEATED and _seat == place:
		return
	_posture = Posture.SEATED
	_seat = place
	_tracker.hide()
	_pack.hide()
	_shadow.hide()
	_body.transform = Transform3D.IDENTITY
	_head.rotation = Vector3(0., [0., -.45, .74, -.66][place], 0.)
	for i in 2:
		_legs[i].position.y = 0.
		_legs[i].rotation.x = PI * .5
		_shins[i].rotation.x = -PI * .5
		_boots[i].rotation.x = 0.
		_arms[i].rotation = Vector3.RIGHT * (.61 if place == 0 else .15)
		_wrists[i].rotation = Vector3(1.27 if place == 0 else 1.22, 0., 0. if place == 0 else -SIDES[i] * .24)


# Sit on the ground, leaning over bent knees. Each ankle returns to the
# same height despite the two different knee angles.
func pose_defeated() -> void:
	if _posture == Posture.RESTING:
		return
	_posture = Posture.RESTING
	_tracker.hide()
	_pack.show()
	_shadow.show()
	_shadow.position.z = -.29
	_shadow.scale.z = 1.44
	var hip := .106
	_body.position = Vector3.UP * hip
	_body.rotation = Vector3(-.20, 0., 0.)
	_head.rotation = Vector3(-.26, .09, .05)
	for i in 2:
		var thigh := PI * .5 + (.4 if i == 0 else .27)
		var shin := acos((hip - .10) / LENGTH - cos(thigh))
		_legs[i].position.y = hip
		_legs[i].rotation.x = thigh
		_shins[i].rotation.x = shin - thigh
		_boots[i].rotation.x = 1.17 - shin
		var arm := 1.04 if i == 0 else .89
		_arms[i].rotation = Vector3(arm - _body.rotation.x, 0., -SIDES[i] * .18)
		_wrists[i].rotation = Vector3(1.24 - arm, 0., -SIDES[i] * .14)


func recoil_from_counter() -> void:
	# Repeated events during recovery should never stack rotation offsets.
	if _counter_age >= FLINCH_TIME:
		_counter_age = 0.


func pose(elapsed: float, speed: float, alert: bool, phase: float) -> void:
	if _posture != Posture.WALKING:
		_posture = Posture.WALKING
		_tracker.show()
		_pack.show()
		_shadow.show()
		_shadow.position.z = 0.
		_shadow.scale.z = 1.
		_last_time = -1.
		_counter_age = FLINCH_TIME
	# Integrate cadence so accelerating never snaps between parts of a gait.
	var dt := clampf(elapsed - _last_time, 0., .25)
	var moving := smoothstep(0., 1.05, speed)
	var run := smoothstep(1.75, 4.8, speed)
	# During contact the sole should track the ground at the rig's speed.
	var half_stride := (.286 + .082 * run) * moving
	var contact := PI * (.5 - .175 * run)
	if _last_time < 0. or elapsed < _last_time:
		_step = phase
		_lift = float(alert)
	else:
		_step = fposmod(_step + dt * speed * contact / maxf(.12, half_stride * scale.z), TAU)
		_lift = move_toward(_lift, float(alert), dt * 4.8)
	var flinch := 0.
	if elapsed < _last_time:
		_counter_age = FLINCH_TIME
	if _counter_age < FLINCH_TIME:
		if _last_time >= 0.:
			_counter_age += elapsed - _last_time
		flinch = smoothstep(0., .084, _counter_age) * (1. - smoothstep(.084, FLINCH_TIME, _counter_age))
	_last_time = elapsed
	var reach := smoothstep(0., 1., _lift)
	var t := elapsed + phase
	var sway := cos(_step) * moving
	var breath := sin(2.42 * t)
	var hip := .923 + breath * .002 - moving * (.037 + run * .04)
	hip += lerpf(-.026, .016, run) * cos(2. * _step) * moving
	# Lower the hip before solving the legs to keep planted feet grounded.
	hip -= .044 * flinch
	_body.position = Vector3(-.021 * sway, hip, 0.)
	_body.rotation = Vector3(-.027 - .19 * run + .01 * breath, -.15 * sway, .034 * sway)
	_head.rotation = Vector3(-_body.rotation.x + .04 * sin(2.1 * t),
		-_body.rotation.y + .36 * (1. - reach) * sin(.91 * t), -.021 * sway)
	if flinch > 0.:
		_body.rotation += Vector3(.19, -.085, .046) * flinch
		_head.rotation.x -= .105 * flinch
	for i in 2:
		var s: float = SIDES[i]
		var arc := _step + i * PI
		# Prescribe an ankle path with a planted stance, then solve the two
		# equal-length leg links. A higher heel lift follows a fast stride.
		var cycle := fposmod(arc + PI * .5 + contact, TAU)
		var swing := maxf(0., cycle - 2. * contact) * PI / (TAU - 2. * contact)
		var stroke := cos(swing) if swing > 0. else (cycle / contact - 1.)
		var z := half_stride * stroke
		var raised := (.134 + run * .206) * sin(swing) * moving
		var drop := hip - .093 - raised
		var flex := acos(clampf(Vector2(z, drop).length() / (2. * LENGTH), 0., 1.))
		var pitch := atan2(-z, drop) + flex
		_legs[i].position.y = hip
		_legs[i].rotation.x = pitch
		_shins[i].rotation.x = -2. * flex
		_boots[i].rotation.x = -pitch + 2. * flex - raised * (1.7 + 1.37 * cos(arc))
		var pump := cos(arc) * moving
		var arm := (.43 + .35 * run) * pump - .18 - .35 * run
		var elbow := .315 + 1.01 * run + .15 * moving
		if i == 1:
			# Bring the signal light level while the free arm keeps swinging.
			arm = lerpf(arm, .43 + .03 * pump, reach)
			elbow = lerpf(elbow, PI * .5 - arm - _body.rotation.x, reach)
		_arms[i].rotation = Vector3(arm - .13 * flinch, -_body.rotation.y * reach,
			s * (.103 + run * .052 + .17 * flinch))
		_wrists[i].rotation = Vector3.RIGHT * (elbow + .21 * flinch)


# Small solid flaps, buckles and pouches share the garment's mesh.
func _box(part_mesh: MeshInstance3D, at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY):
	var axes := [turn.x * size.x * .5, turn.y * size.y * .5, turn.z * size.z * .5]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var v: Vector3 = axes[(i + 2) % 3]
		for s: float in SIDES:
			var p: Vector3 = at + axes[i] * s
			tri(part_mesh, p - u - v*s, p + u - v*s, p + u + v*s, color)
			tri(part_mesh, p - u - v*s, p + u + v*s, p - u + v*s, color)


# A river-green badge with a split gold leaf, original to this forest.
func _badge(p: MeshInstance3D, at: Vector3, toward: Vector3, r: float):
	var tangent := toward.cross(Vector3.UP)
	# Stitch the edge into the sleeve so the patch remains attached in profile.
	var curve := .30 if absf(toward.x) > .9 else 0.
	var piece: Piece = _draft[p]
	for ring in 2:
		var first := piece.points.size()
		var tint := GOLD if ring == 0 else PINE
		var radius := r * (1. if ring == 0 else .86)
		var centre := at + toward * (.003 + .0014 * ring)
		piece.vertex(centre + toward * .001, toward, tint)
		for i in 12:
			var uv := Vector2.from_angle(i * TAU / 12.) * radius
			var corner := centre + tangent * uv.x + Vector3.UP * uv.y * 1.15
			piece.vertex(corner - toward * (curve * uv.x * uv.x / r), toward, tint)
			piece.indices.append_array([first, first + 1 + i, first + 1 + (i+1) % 12])
	at += toward * .006
	for s: float in SIDES:
		fleck(p, at + tangent * s * r * .24, toward,
			Vector2(r * .18, r * .59), GOLD if s > 0 else MINT, s * .5, 0.)


func _uniform(style: int):
	var p := _body
	tube(p, [Vector3(0., -.09, 0.), Vector3.ZERO, Vector3.UP*.082],
		[Vector2(.127,.092), Vector2(.186,.139), Vector2(.178,.13)], DRILL, 16)
	tube(p, [Vector3.UP*.082, Vector3.UP*.24,
		Vector3.UP*.396, Vector3.UP*.465, Vector3.UP*.52, Vector3.UP*.528], [
		Vector2(.178,.13), Vector2(.16,.12),
		Vector2(.191,.149), Vector2(.223,.114), Vector2(.136,.099), Vector2(.068,.074)], LEAF, 16)
	# Belt, brass tongue, radio pouch and folded map case.
	tube(p, [Vector3.UP*.05, Vector3.UP*.112], [Vector2(.19,.146),Vector2(.182,.139)], BOOT, 16)
	_box(p, Vector3(0.,.081,-.145), Vector3(.071,.042,.01), GOLD)
	_box(p, Vector3(0.,.081,-.153), Vector3(.049,.025,.006), LEATHER)
	for s: float in SIDES:
		var hip := Vector3(s * .137, .071, -.103)
		var turn := Basis(Vector3.UP, -.62 * s)
		_box(p, hip, Vector3(.088,.115,.061), PINE, turn)
		_box(p, hip - turn.z * .031 + Vector3.UP * .026, Vector3(.09,.044,.019), DRILL, turn)
		fleck(p, hip - turn.z * .042 + Vector3.UP * .014, -turn.z, Vector2.ONE * .008, GOLD)
		# Pleated chest pocket and flap.
		var pocket := Vector3(.076 * s,.344,-.135)
		turn = Basis(Vector3.UP, -.22 * s)
		_box(p, pocket, Vector3(.09,.09,.023), DRILL, turn)
		_box(p, pocket - turn.z * .014, Vector3(.024,.084,.006), LEAF, turn)
		_box(p, pocket - turn.z * .018 + Vector3.UP * .028, Vector3(.094,.03,.011), SEAM, turn)
		fleck(p, pocket - turn.z * .025 + Vector3.UP * .027, -turn.z, Vector2.ONE*.006, GOLD)
		# Collar and epaulets.
		tri(p, Vector3(s * .071,.525,-.09), Vector3(0.,.436,-.149),
			Vector3(s * .113,.446,-.128), PINE)
		tri(p, Vector3(s * .071,.528,-.094), Vector3(s*.012,.449,-.144),
			Vector3(s * .107,.455,-.133), SEAM)
		_box(p, Vector3(s*.161,.503,0.), Vector3(.137,.024,.093), FOREST, Basis(Vector3.BACK,-s*.19))
		var a := Vector3(.128 * s, .227, -.092)
		var b := Vector3(.15 * s, .429, -.101)
		var c := Vector3(.135 * s, .52, -.051)
		var d := Vector3(.121 * s, .515, .081)
		var e := Vector3(.122 * s, .36, .164)
		var lower := Vector3(.169*s,.158,.026)
		tube(p, [lower, a, b, c, d, e], [Vector2(.019,.012), Vector2(.025,.013), Vector2(.025,.016), Vector2(.026,.012),
			Vector2(.026,.014), Vector2(.026,.017)], STRAP)
		_box(p, b + Vector3(0.,-.02,-.012), Vector3(.052,.034,.022), BOOT)
		_box(p, b + Vector3(0.,-.02,-.024), Vector3(.035,.02,.006), GOLD)
	for i in 5:
		fleck(p, Vector3(0., .161+.064*i, -.123-.007*i), Vector3.FORWARD, Vector2.ONE*.006, BOOT)
	tube(p, [Vector3.UP*.49, Vector3(0., .605, -.025)], [.068,.061], SKINS[style], 12)


func _daypack(p: MeshInstance3D, style: int):
	# Fitted canvas daypack with top roll and webbing.
	var pack := Vector3(0.,.306,.162)
	_box(p, pack, Vector3(.295,.346,.139), PINE)
	_box(p, pack + Vector3(0.,-.03,.077), Vector3(.229,.208,.07), DRILL)
	_box(p, pack + Vector3(0.,.052,.108), Vector3(.253,.07,.035), LEAF)
	_badge(p, pack + Vector3(0.,-.04,.114), Vector3.BACK, .038)
	tube(p, [pack+Vector3(-.178,.163,.036),pack+Vector3(.178,.163,.036)], [.065,.065], STRAP, 12)
	for s: float in SIDES:
		_box(p, pack + Vector3(.084*s,.028,.126), Vector3(.028,.297,.013), LEATHER)
		_box(p, pack + Vector3(.084*s,.009,.134), Vector3(.038,.034,.008), GOLD)
		_box(p, pack + Vector3(.084*s,.009,.139), Vector3(.023,.022,.006), LEATHER)
		tube(p, [pack+Vector3(.079*s,.163,.036),pack+Vector3(.11*s,.163,.036)], [.068,.068], BOOT, 12)
	if style % 2:
		_box(p, Vector3(-.115,.385,.245), Vector3(.063,.12,.064), INK)
		tube(p, [Vector3(-.117,.43,.244), Vector3(-.128,.613,.244)], [.007,.004], INK)


func _portrait(style: int):
	var p := _head
	var skin: Color = SKINS[style]
	var shade := skin.darkened(.34)
	var lips := skin.lerp(Color("b33642"), .31)
	var rounded := style % 2 == 1
	var brow := .136 if rounded else .13
	# A shaped jaw, cheekbones and temple contour, then a short hairline.
	tube(p, [Vector3(0.,.007,-.042), Vector3(0.,.029,-.026), Vector3(0.,.074,-.009),
		Vector3(0.,.105,0.), Vector3(0.,.166,0.), Vector3(0.,.211,.003), Vector3(0.,.23,.004)],
		[Vector2(.036,.05), Vector2(.063 if rounded else .071,.074), Vector2(.089,.096),
		Vector2(.097,.105), Vector2(.093,.109), Vector2(.079,.092), Vector2(.047,.06)], skin, 16)
	ell(p, Vector3(0.,.141,.039), Vector3(.098,.108,.086), HAIR)
	if rounded:
		ell(p, Vector3(0.,.126,.119), Vector3(.059,.046,.059), HAIR)
	for s: float in SIDES:
		ell(p, Vector3(s*.092,.092,0.), Vector3(.018,.033,.018), skin, Vector3.ZERO, 7, 5)
		fleck(p, Vector3(s*.104,.095,-.009), Vector3(s,0.,-.65), Vector2(.01,.018), shade)
		var look := Vector3(s*.25, 0., -.97)
		var eye := Vector3(s*.037,.111,-.098)
		fleck(p, eye, look, Vector2(.021,.011), INK)
		fleck(p, eye+look*.002+Vector3.DOWN*.001, look, Vector2(.018,.008), Color("ffebc8"))
		fleck(p, eye+look*.004, look, Vector2(.009,.009), HAIR)
		fleck(p, eye+look*.007+Vector3(.002,.003,0.), look, Vector2.ONE*.0025, Color.WHITE)
		tube(p, [Vector3(s*.013,brow,-.106), Vector3(s*.041,.139,-.101), Vector3(s*.066,.134,-.077)],
			[.0035 if rounded else .0055,.006,.002], HAIR, 5)
		ell(p, Vector3(s*.011,.078,-.107), Vector3(.01,.009,.011), skin, Vector3.ZERO, 7, 5)
		fleck(p, Vector3(s*.01,.074,-.117), Vector3.FORWARD, Vector2(.004,.0025), shade)
		if style == 2:
			tube(p,[Vector3(0.,.061,-.106),Vector3(s*.018,.059,-.104),Vector3(s*.028,.047,-.096)],
				[.003,.006,.002], HAIR,6)
		if style == 0:
			tube(p,[Vector3(s*.073,.071,-.069),Vector3(s*.048,.026,-.086),Vector3(0.,.019,-.095)],
				[.004,.016,.017], HAIR)
	ell(p, Vector3(0.,.092,-.106), Vector3(.012,.026,.015), skin.lightened(.055), Vector3(.23,0.,0.))
	fleck(p, Vector3(0.,.045,-.105), Vector3.FORWARD, Vector2(.021,.008), lips)
	tube(p,[Vector3(-.025,.05,-.099),Vector3(0.,.049,-.11),Vector3(.025,.05,-.099)],[.001,.002,.001],shade,5)
	if style < 2:
		# Soft sloped beret with a dark welt.
		ell(p, Vector3(.019,.207,-.009), Vector3(.129,.062,.13), PINE, Vector3(.045,0.,-.22), 16)
		tube(p, [Vector3.UP*.162, Vector3.UP*.177],[Vector2(.102,.115),Vector2(.106,.119)], HAIR, 16)
		_badge(p, Vector3(-.016,.206,-.135), Vector3.FORWARD, .024)
	else:
		tube(p, [Vector3.UP*.16, Vector3.UP*.225, Vector3.UP*.254, Vector3.UP*.26],
			[Vector2(.107,.12),Vector2(.102,.114),Vector2(.074,.079),Vector2(.03,.044)], DRILL, 16)
		ell(p, Vector3(0., .161,-.102), Vector3(.113,.012,.091), PINE, Vector3(-.075,0.,0.), 16, 5)
		_badge(p, Vector3(0.,.206,-.117), Vector3.FORWARD, .026)


func _sleeve(arm: MeshInstance3D, wrist: MeshInstance3D, s: float):
	# Overlapping hems keep the elbow covered throughout the arm swing.
	var down := Vector3.DOWN
	tube(arm, [Vector3.UP*.049, Vector3.ZERO, down*.11, down*.202, down*.252,
		down*.273, down*.288, down*.311, down*.338],
		[.042,.078,.077,.071,.066,.072,.064,.061,.051], LEAF, 12)
	_badge(arm, Vector3(s*.076,-.103,-.009), Vector3(s,0.,-.11), .047)
	ell(arm, Vector3(0.,-.294,.039), Vector3(.056,.071,.034), DRILL, Vector3.ZERO, 8, 5)
	# Soft folds in the fabric gather first at the elbow and then at the cuff.
	tube(wrist, [Vector3.UP*.042, Vector3.UP*.012, down*.042, down*.057,
		down*.081, down*.141, down*.159, down*.174, down*.196, down*.213],
		[.047,.066,.063,.067,.06,.053,.057,.05,.055,.043], LEAF, 12)
	tube(wrist, [down*.197, down*.205, down*.237], [.05,.051,.045], CUFF, 10)
	tube(wrist, [down*.205, down*.21], [.052,.051], SEAM, 10)
	var out := Vector3.RIGHT * s
	fleck(wrist, out*.049 + down*.222, out, Vector2.ONE*.007, GOLD)
	# Full-finger work gloves with a ribbed wrist, thumb and knuckle pads.
	tube(wrist, [down*.226, down*.246, down*.272], [.041,.043,.037], GLOVE, 10)
	tube(wrist, [down*.241, down*.253], [.044,.043], SUEDE, 10)
	if s < 0.:
		fleck(wrist, out*.043 + down*.245, out, Vector2.ONE*.019, GOLD)
		fleck(wrist, out*.046 + down*.245, out, Vector2.ONE*.015, INK)
	ell(wrist, down*.291, Vector3(.037,.056,.046), GLOVE, Vector3.ZERO, 10, 6)
	ell(wrist, out*.029 + down*.289, Vector3(.01,.024,.034), SUEDE, Vector3.ZERO, 8, 4)
	for i in 4:
		var z := -.033 + i*.022
		tube(wrist, [Vector3(s*.012,-.303,z), Vector3(s*.008,-.329,z),
			Vector3(-s*.013,-.345,z), Vector3(-s*.029,-.347,z+.002)],
			[.015,.013,.012,.009], GLOVE, 7)
		ell(wrist, Vector3(s*.022,-.318,z), Vector3(.01,.013,.009), SUEDE, Vector3.ZERO, 6, 4)
	ell(wrist, Vector3(-s*.026,-.292,-.035), Vector3(.019,.04,.019), GLOVE, Vector3(.2,0.,0.), 7, 5)


func _trousers(thigh: MeshInstance3D, shin: MeshInstance3D, boot: MeshInstance3D, s: float):
	tube(thigh, [Vector3.UP*.016, Vector3.DOWN*.13, Vector3.DOWN*.288, Vector3.DOWN*.385, Vector3.DOWN*.449],
		[Vector2(.096,.115),Vector2(.104,.112),Vector2(.087,.094),Vector2(.076,.085),Vector2(.062,.056)],
		DRILL, 12)
	var pouch := Vector3(s*.092,-.215,.009)
	_box(thigh,pouch,Vector3(.038,.158,.152),FOREST)
	_box(thigh,pouch + Vector3(s*.016,.052,0.),Vector3(.029,.054,.159),LEAF)
	fleck(thigh, pouch + Vector3(s*.035,.05,0.), Vector3.RIGHT*s, Vector2.ONE*.009, BOOT)
	tube(shin, [Vector3.UP*.049, Vector3.DOWN*.02, Vector3.DOWN*.1, Vector3.DOWN*.207, Vector3.DOWN*.253],
		[.069, .08, .078, .064, .067], DRILL, 12)
	tube(shin, [Vector3.DOWN*.229, Vector3.DOWN*.247, Vector3.DOWN*.266], [.065,.075,.07], LEAF)
	tube(shin, [Vector3.DOWN*.25, Vector3.DOWN*.392, Vector3.DOWN*.438], [.071,.055,.065], BOOT, 10)
	tube(shin, [Vector3.DOWN*.269, Vector3.DOWN*.285], [.072,.071], LEATHER)
	for k in 3:
		var y := -.304 - .032*k
		var z := -.062 + .004*k
		tube(shin, [Vector3(-.032,y,z),Vector3(0.,y-.012,z-.006),Vector3(.032,y,z)],
			[.003,.006,.003],STRAP,5)
	# Ankle, raised toe, contrasting welt and rubber sole.
	ell(boot,Vector3(0.,-.019,-.035),Vector3(.066,.071,.107),BOOT)
	ell(boot,Vector3(0.,-.046,-.111),Vector3(.072,.043,.096),BOOT)
	for i in 2:
		var y := -.061 - .017*i
		var tint := LEATHER if i == 0 else INK
		tube(boot, [Vector3(0.,y,-.205),Vector3(0.,y,-.173),Vector3(0.,y,-.099),
			Vector3(0.,y,.044),Vector3(0.,y,.069)],
			[Vector2(.037,.011),Vector2(.074,.016),Vector2(.075,.016),
			Vector2(.065,.016),Vector2(.055,.013)], tint)


func _scanner(p: MeshInstance3D):
	const CORAL := Color("e36137")
	const HONEY := Color("ff9850")
	# A wood and enamel signal lamp. The luminous disc is a separate mesh.
	var centre := Vector3(0.,-.339,-.071)
	_box(p, centre, Vector3(.093,.271,.103), BOOT)
	ell(p, centre + Vector3.UP*.124, Vector3(.05,.075,.063), CORAL)
	ell(p, centre + Vector3.DOWN*.113, Vector3(.052,.063,.059), CORAL)
	tube(p, [centre + Vector3.DOWN*.135, centre + Vector3.DOWN*.221], [.041,.033], RADIO, 12)
	tube(p, [LENS + Vector3.UP*.026, LENS + Vector3.UP*.008], [.05,.053], INK, 16)
	tube(p, [LENS + Vector3.UP*.009, LENS], [.054,.052], MINT, 16)
	tube(p, [LENS, LENS + Vector3.DOWN*.002], [.044,.029], PINE, 16)
	for s: float in SIDES:
		var x := .048*s
		_box(p, centre + Vector3(x,0.,-.023),Vector3(.009,.16,.013), MINT)
		fleck(p, centre + Vector3(x,-.033,.004), Vector3.RIGHT*s, Vector2.ONE*.023, GOLD)
		fleck(p, centre + Vector3(x*1.07,-.033,.004), Vector3.RIGHT*s, Vector2.ONE*.016, RADIO)
		for k in 3:
			_box(p,centre + Vector3(x,.018+.019*k,.009),Vector3(.007,.008,.043), HONEY)
	tube(p,[centre+Vector3(0.,-.068,.04),centre+Vector3(0.,-.065,.119),centre+Vector3(0.,-.039,.163)],
		[.037,.032,.026], INK, 8)
	tube(p,[centre+Vector3(0.,.023,.033),centre+Vector3(0.,.038,.126)], [.022,.023], CORAL)
