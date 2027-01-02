extends Node3D
## A small pool of animated rings and a soft electronic chirp.
const DURATION := .28
var _fx: Array[Node3D] = []
var _pings: Array[AudioStreamPlayer3D] = []
var _t := [0., 0., 0.]
var _origin := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _source := [null, null, null]
var _index := 0


func _sound() -> AudioStreamWAV:
	var tone := AudioStreamWAV.new()
	tone.mix_rate = 22050
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(6600)
	for i in 3300:
		var t := i / 22050.
		var phase := TAU * (720. - 2210.*t)*t
		var gain := smoothstep(0., .003, t) * exp(-26.*t) * (1.-smoothstep(.1, .145, t))
		samples.encode_s16(i*2, roundi(17000.*gain*(sin(phase) + .32*sin(phase*2.))))
	tone.data = samples
	return tone


func _init_pool() -> void:
	var sound := _sound()
	var halo := TorusMesh.new()
	halo.inner_radius = .064
	halo.outer_radius = .075
	halo.rings = 14
	halo.ring_segments = 6
	var core := SphereMesh.new()
	core.radial_segments = 8
	core.rings = 4
	core.radius = .024
	core.height = .048
	for shape in [core, halo]:
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color("fff4bf") if shape == core else Color("53ffe790")
		if shape == halo:
			ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shape.material = ink
	for i in _t.size():
		var point := Node3D.new()
		add_child(point)
		point.hide()
		_fx.append(point)
		for shape in [halo, core]:
			var m := MeshInstance3D.new()
			m.mesh = shape
			m.rotation.x = PI/2.
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			point.add_child(m)
		var ping := AudioStreamPlayer3D.new()
		ping.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		ping.volume_db = -24.
		ping.pitch_scale = 1. + .074*i
		ping.stream = sound
		add_child(ping)
		_pings.append(ping)


func start(art) -> void:
	if _fx.is_empty():
		_init_pool()
	var i := _index
	_index = (_index+1) % _t.size()
	_origin[i] = art.beacon_position()
	_source[i] = art
	art.tagged = true
	_fx[i].position = _origin[i]
	_fx[i].show()
	_t[i] = DURATION
	_pings[i].position = _origin[i]
	_pings[i].play()


func clear() -> void:
	for i in _fx.size():
		_fx[i].hide()
		_pings[i].stop()
		_t[i] = 0.
		if is_instance_valid(_source[i]):
			_source[i].tagged = false
		_source[i] = null


func animate(dt: float, end: Vector3) -> bool:
	var finished := false
	for i in _fx.size():
		if _t[i] <= 0.:
			continue
		_t[i] -= dt
		if _t[i] < DURATION-.075 and _source[i] != null:
			if is_instance_valid(_source[i]):
				_source[i].tagged = false
			_source[i] = null
		var node := _fx[i]
		if _t[i] <= 0.:
			node.hide()
			finished = true
		else:
			var f: float = 1. - _t[i]/DURATION
			node.position = _origin[i].lerp(end, f)
			node.position.y += .23*sin(f*PI)
			if node.position.distance_squared_to(end) > .0001:
				var aim := node.position.direction_to(end)
				node.basis = Basis.looking_at(aim, Vector3.RIGHT if absf(aim.y) > .998 else Vector3.UP)
			node.scale = Vector3.ONE * (.46 + sin(f * PI)*.49)
	return finished
