extends MultiMeshInstance3D
## One batch of short-lived droplets. A water footfall sends the spray
## forwards and outwards. The vertical component returns under gravity.
const LIMIT := 48
const GRAVITY := 9.81
var _drops: Array[Drop] = []
var _phase := 0.

class Drop:
	var origin: Vector3
	var speed: Vector3
	var radius: float
	var age := 0.


func _init():
	name = "FootSpray"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bead := SphereMesh.new()
	bead.radius = 1.
	bead.height = 2.
	bead.radial_segments = 5
	bead.rings = 2
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://environment/foot_spray.gdshader")
	bead.material = glaze
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bead
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0
	hide()


func splash(at: Vector3, motion: Vector3, power: float) -> void:
	var drift := Vector3(motion.x, 0., motion.z).limit_length(6.) * .19
	var count := roundi(5. + 16. * power)
	for i in count:
		# A golden-angle fan with a different arc for each stride.
		_phase = fposmod(_phase + 2.399963, TAU)
		var fan := Vector3(cos(_phase), 0., sin(_phase))
		var drop := Drop.new()
		var size := .5 + .5 * sin(i * 8.13 + _phase)
		drop.radius = (.004 + .009 * size) * (.68 + .48 * power)
		drop.origin = Vector3(at.x, 0., at.z) + fan * .054
		drop.speed = drift + fan * (.55 + .97 * power + .34 * cos(i * 3.13))
		drop.speed.y = (.67 + 1.86 * power) * (.72 + .28 * sin(i * 2.7 + _phase))
		if _drops.size() == LIMIT:
			_drops.pop_front()
		_drops.append(drop)
	show()
	advance(0.)


func advance(delta: float) -> void:
	if _drops.is_empty():
		return
	var count := 0
	for i in range(_drops.size() - 1, -1, -1):
		var drop := _drops[i]
		drop.age += delta
		var t := drop.age
		var at := drop.origin + drop.speed * t - Vector3.UP * (.5 * GRAVITY * t * t)
		if at.y < 0.:
			_drops.remove_at(i)
			continue
		var velocity := drop.speed - Vector3.UP * GRAVITY * t
		var length := 1. + .57 * velocity.length()
		var axis := Basis(Quaternion(Vector3.UP, velocity.normalized()))
		var shape := Vector3(1., length, 1.) * (drop.radius / pow(length, 1. / 3.))
		multimesh.set_instance_transform(count, Transform3D(axis.scaled_local(shape), at))
		count += 1
	multimesh.visible_instance_count = count
	visible = count > 0
