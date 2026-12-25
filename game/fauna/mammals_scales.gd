extends "res://fauna/pangolin.gd"
const Sizes := preload("res://fauna/mammals_scale.gd")


## The arboreal pangolin has a long, tapering prehensile tail, pale exposed
## underside and small three-pointed scales. The last links curl below a limb.
func build(id: String):
	super.build(id)
	scale = Vector3(.355, .397, .416)
	_distance /= scale.z
	ell(_body, Vector3(0, .195, .016), Vector3(.164, .093, .232), Color("ffe1aa"))
	tube(
		_neck,
		[Vector3(0, -.048, .021), Vector3(0, -.086, -.068), Vector3(0, -.055, -.125)],
		[.064, .048, .03],
		BONE
	)
	_tail.scale.z *= 1.41


func _plate(p: MeshInstance3D, at: Vector3, n: Vector3, t: Vector3, w: float, l: float, salt: int):
	super._plate(p, at, n, t, w, l, salt)
	var k := at + t * l * .464 + n * l * .208
	var tip := at + t * l + n * l * .184
	for s: float in [-1., 1.]:
		var side := s * n.cross(t).normalized() * w
		var base := at + side + t * l * .493 + n * .002
		tri(
			p,
			k,
			base,
			tip + side * .58 - t * l * .104,
			Color("e8ab65") if salt % 3 else Color("ffcd82")
		)


func stage_traits(id: String) -> Vector4:
	if juvenile:
		_face.scale *= Vector3(1.154, 1.068, .893)
		_tail.scale.z *= .81
	return Sizes.coat(self, id, Appearance.Coat.HIDE)


func animate(time: float, phase: float, motion: float, alert: float, flight: float):
	super.animate(time * 1.227, phase, motion, alert, flight)
	var grip: float = (1. - motion) * (1. - _tuck)
	for i in _links.size():
		_links[i].rotation.x = lerpf(
			-.291 if i == 0 else .018, .094 if i == 0 else .115 if i < 4 else -.713, grip
		)
		_links[i].rotation.y += .25 * grip * sin(i * .45 + 1.)
