extends MeshInstance3D
## A cedar award rail above the cabinet. The eight sockets follow
## atlas order. A completed walk adds its own enamel and raised brass design.
const Atlas := preload("res://atlas.gd")
const Lodge := preload("res://forest/lodge.gd")
var hung := -1


func _ready() -> void:
	var cabin := get_parent() as Lodge
	if cabin:
		cabin.tier_changed.connect(_raise_rail)
		_raise_rail(cabin.tier)


func _raise_rail(tier: int) -> void:
	position.y = [0., .29, .48][tier - 1]


func refresh(atlas: Atlas) -> void:
	if hung == atlas.cleared:
		return
	if hung == -1:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://forest/lodge.gdshader")
		paint.set_shader_parameter("ink", preload("res://forest/ink.png"))
		paint.set_shader_parameter("centre", Lodge.CENTRE)
		material_override = paint
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 14.
	hung = atlas.cleared
	var art := Carving.new()
	art.rail()
	for i in Atlas.ROUTES.size():
		art.medal(i, atlas.done(i))
	mesh = art.finish()


class Carving:
	extends "res://forest/lodge_art.gd"
	const ORIGIN := Vector3(0., 2.756, -1.895)
	const ENAMEL := [Color("c04624"), Color("145d92"), Color("753777"), Color("91452a"),
		Color("117258"), Color("116685"), Color("274783"), Color("843553")]
	const IVORY := Color("ffea9d")
	const INLAY := Color("72f4ce")
	var _centre := Vector3.ZERO

	func rail() -> void:
		# Rest on the taller centre cornice and two feet over the lower cases.
		_box(ORIGIN, Vector3(4.23, .47, .133), CEDAR, WOOD)
		_box(ORIGIN + Vector3.BACK * .072, Vector3(4.15, .426, .024), TEAL)
		for side in SIDES:
			var lip := ORIGIN + Vector3(0., side * .226, .051)
			_box(lip, Vector3(4.23, .045, .118), OAK, WOOD)
			_box(lip + Vector3.BACK * .060, Vector3(4.23, .014, .012), GOLD, BRASS)
			for i in 2:
				var base := ORIGIN + Vector3(side * (1.34 + .58 * i), -.327, 0.)
				_box(base, Vector3(.16, .209, .133), OAK, WOOD)
				_box(base + Vector3.DOWN * .072, Vector3(.21, .046, .182), GOLD, BRASS)
				_box(base + Vector3.BACK * .072, Vector3(.063, .063, .018), RIM, WOOD, DIAMOND)
			var end := ORIGIN + Vector3(side * 2.086, 0., .077)
			_box(end, Vector3(.108, .509, .086), INK)
			for h in [-.205, .205]:
				_box(end + Vector3.UP * h, Vector3(.13, .032, .102), GOLD, BRASS)
			_box(end + Vector3.BACK * .051, Vector3(.071, .071, .024), GOLD, BRASS, DIAMOND)
		for i in 7:
			var pin := ORIGIN + Vector3((i - 3) * .5, 0., .089)
			_box(pin, Vector3(.049, .049, .019), GOLD, BRASS, DIAMOND)
			_box(pin + Vector3.BACK * .01, Vector3(.025, .025, .013), RUBY, 0, DIAMOND)

	func medal(i: int, earned: bool) -> void:
		var base := ORIGIN + Vector3(.5 * (i - 3.5), 0., .085)
		_tube(base, base + Vector3.BACK * .013, .207, .199, RIM, WOOD, 24)
		_tube(base + Vector3.BACK * .013, base + Vector3.BACK * .014, .199, .001, INK, 0, 24)
		if not earned:
			# A bronze lozenge marks the empty recess.
			_box(base + Vector3.BACK * .018, Vector3(.089, .089, .01), OAK, 0, DIAMOND)
			_box(base + Vector3.BACK * .026, Vector3(.033, .033, .01), RIM, 0, DIAMOND)
			return
		var rim := base + Vector3.BACK * .05
		_tube(base, rim, .177, .191, RIM, WOOD, 24)
		_tube(rim, rim + Vector3.BACK * .01, .191, .169, GOLD, BRASS, 24)
		_tube(rim + Vector3.BACK * .01, rim + Vector3.BACK * .013, .169, .001, ENAMEL[i], 0, 24)
		_centre = rim + Vector3.BACK * .018
		_emblem(i)

	# Coordinates are centimetres on the face of the die. Build each
	# inlay once along with the woodwork, with no per-icon texture or draw.
	func _stamp(points: PackedVector2Array, tint := IVORY, raised := false) -> void:
		for idx in Geometry2D.triangulate_polygon(points):
			var p := points[idx]
			_st.set_normal(Vector3.BACK)
			_st.set_color(tint)
			_st.set_uv2(Vector2(BRASS, 0))
			_st.set_uv(Vector2.ZERO)
			_st.add_vertex(_centre + Vector3(p.x * .01, p.y * .01, .003 if raised else 0.))

	func _emblem(i: int) -> void:
		match i:
			0: # Copper loop, a folded leaf with a cut vein
				_stamp([Vector2(-8,-7), Vector2(-7,1), Vector2(-2,7), Vector2(10,10),
					Vector2(8,0), Vector2(4,-6), Vector2(-4,-8), Vector2(5,5), Vector2(-10,-10)])
			1: # Rain on stone
				_stamp([Vector2(0,13), Vector2(7,1), Vector2(7,-4), Vector2(4,-8),
					Vector2(0,-9), Vector2(-4,-8), Vector2(-7,-4), Vector2(-7,1)])
				_stamp([Vector2(-4,1), Vector2(-2,-4), Vector2(2,-6), Vector2(-3,-6),
					Vector2(-5,-3)], TEAL, true)
			2: # Night lilies
				for a in [-1.1, -.56, 0., .56, 1.1]:
					var tip := Vector2.UP.rotated(a) * -16.
					var p := Vector2(0,-6)
					var edge := tip.orthogonal() * .18
					_stamp([p, p + tip * .65 - edge, p + tip, p + tip * .65 + edge])
				_stamp([Vector2(-11,-8), Vector2(11,-8), Vector2(0,-11)], INLAY)
			3: # The high ledge
				_stamp([Vector2(-14,-6), Vector2(-5,10), Vector2(0,2), Vector2(6,9),
					Vector2(14,-6), Vector2(5,-6), Vector2(-5,4), Vector2(-10,-6)])
			4: # Raffia marsh
				_stamp([Vector2(-4,-11), Vector2(-1,4), Vector2(1,4), Vector2(0,-11)])
				for side in SIDES:
					for h in [0, 1]:
						_stamp([Vector2(0,4), Vector2(side * 5, 6 + 5*h), Vector2(side * 10, 3 + 5*h),
							Vector2(side * 12, -4 + 10*h), Vector2(side * 6, 2 + 6*h)])
			5: # Reed passage
				_stamp([Vector2(-13,0), Vector2(-4,7), Vector2(3,6), Vector2(7,2),
					Vector2(13,7), Vector2(13,-7), Vector2(7,-2), Vector2(3,-6), Vector2(-4,-7)])
				_stamp([Vector2(-8,2), Vector2(-6,4), Vector2(-4,2), Vector2(-6,0)], INK, true)
			6: # Western basin
				for y in [-7, 0, 7]:
					_stamp([Vector2(-11,y), Vector2(-5,y+3), Vector2(5,y-1), Vector2(11,y+2),
						Vector2(5,y-4), Vector2(-5,y)], INLAY if y else IVORY)
			7: # Crown traverse
				_stamp([Vector2(-12,7), Vector2(-5,1), Vector2(0,11), Vector2(5,1),
					Vector2(12,7), Vector2(9,-6), Vector2(-9,-6)])
				_stamp([Vector2(-9,-8), Vector2(9,-8), Vector2(7,-11), Vector2(-7,-11)])
