extends MultiMeshInstance3D
## Short-lived droplets discharged near an active animal. A single draw
## batch, independent of the persistent contact marks on the ground.
const CAPACITY := 48
var _drops: Array[Vector4] = []
var _floor_y := PackedFloat32Array()
var _contacts: Array[Dictionary] = []


func _ready() -> void:
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	bead.radius = .5
	bead.height = 1.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("c42432")
	bead.material = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bead
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	set_process(false)


func shed(at: Vector3, ground: float, amount: float, contact: Dictionary, radius: float) -> void:
	if _drops.size() >= CAPACITY or at.y <= ground + .003:
		return
	# The ledger saves the ground contact immediately. In the current view,
	# reveal it only once this particular bead has reached the surface.
	if not contact.is_empty():
		contact.airborne = true
	_contacts.append(contact)
	_drops.append(Vector4(at.x, at.y, at.z, -.18))
	_floor_y.append(ground)
	var width := minf(lerpf(.017, .042, amount), maxf(.005, .66 * radius))
	multimesh.set_instance_transform(_drops.size() - 1,
		Transform3D(Basis.IDENTITY.scaled(Vector3(width, width * 1.62, width)), at))
	multimesh.visible_instance_count = _drops.size()
	set_process(true)


func _process(dt: float) -> void:
	for i in range(_drops.size() - 1, -1, -1):
		var p := _drops[i]
		p.y += p.w * dt - 4.905 * dt * dt
		p.w -= 9.81 * dt
		if p.y <= _floor_y[i]:
			_contacts[i].erase("airborne")
			var last := _drops.size() - 1
			if last != i:
				_contacts[i] = _contacts[last]
				_drops[i] = _drops[last]
				_floor_y[i] = _floor_y[last]
				multimesh.set_instance_transform(i, multimesh.get_instance_transform(last))
			_contacts.pop_back()
			_drops.pop_back()
			_floor_y.resize(last)
		else:
			_drops[i] = p
			var frame := multimesh.get_instance_transform(i)
			frame.origin.y = p.y
			multimesh.set_instance_transform(i, frame)
	multimesh.visible_instance_count = _drops.size()
	if _drops.is_empty():
		set_process(false)
