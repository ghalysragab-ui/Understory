extends AudioStreamPlayer3D
## One spatial voice for the whole crossing. Only behaviour changes cue sound.
enum { GRUNT, SNORT, HISS }
const RATE := 16000
static var _clips: Array[AudioStreamWAV] = []
var _world: Node3D
var _caller: Node3D
var _unlocked := false
var _pause := 0.


func setup(world: Node3D):
	_world = world
	world.player.listen.connect(func(): _unlocked = true)
	attenuation_model = ATTENUATION_DISABLED
	panning_strength = .84
	max_db = -11.
	if _clips.is_empty():
		for kind in [GRUNT, SNORT, HISS]:
			_clips.append(_voice(kind))
	set_process(false)


func _audible(actor: Node3D) -> bool:
	return (
		_unlocked
		and not _world.weather.muted
		and not AudioServer.is_bus_mute(0)
		and actor.is_visible_in_tree()
		and _world.player.camera.global_position.distance_to(actor.global_position) < max_distance
	)


func call_voice(actor: Node3D, warning: bool):
	if (
		_pause > 0.
		or playing
		or not is_instance_valid(actor)
		or actor.young
		or (not warning and not actor.hippo)
	):
		return
	max_distance = (29. if warning else 23.) if actor.hippo else 13.
	if not _audible(actor):
		return
	_caller = actor
	stream = _clips[(SNORT if warning else GRUNT) if actor.hippo else HISS]
	pitch_scale = 1. + .055 * sin(actor.get_instance_id() % 107)
	volume_db = -14. if warning else -17.
	_pause = 4.3 if warning else 8.
	global_position = actor.global_position
	play()
	set_process(true)


func _process(delta: float):
	_pause = maxf(0., _pause - delta)
	if playing:
		if is_instance_valid(_caller) and _audible(_caller):
			global_position = _caller.global_position
		else:
			stop()
	elif _pause <= 0.:
		_caller = null
		set_process(false)


# Original mono PCM. Two low, uneven throat pulses for the resting adult,
# a shorter burst of breath on alarm, and only turbulent air for the hiss.
static func _voice(kind: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1019 + kind
	var duration := 1.03 if kind == GRUNT else (.57 if kind == SNORT else .82)
	var count := roundi(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var fast := 0.
	var slow := 0.
	var phase := 0.
	for i in count:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1., 1.)
		fast += .69 * (noise - fast)
		slow += .11 * (noise - slow)
		var air := fast - slow
		var u := t / duration
		var sample := air * .35 * (1. + .19 * sin(31. * t) + .067 * sin(91. * t))
		if kind != HISS:
			var echo := kind == GRUNT and t >= .54
			if kind == GRUNT:
				u = (t - .54) / .49 if echo else t / .54
			var note := 98. if kind == SNORT else (72. if echo else 84.)
			var pitch := note * (1. - .39 * u + .057 * sin(38. * t) + .27 * slow)
			phase += TAU * pitch / RATE
			var rumble := sin(phase) + .52 * sin(2. * phase + .45) + .48 * sin(4. * phase)
			var flutter := (.79 + .21 * sin(phase * .5)) * (1. + .92 * slow)
			var rasp := .39 if kind == SNORT else .145
			sample = (.215 * rumble * flutter + rasp * air + .39 * slow) * (.66 if echo else 1.)
		var envelope := smoothstep(0., .097, u) * (1. - smoothstep(.16, 1., u))
		bytes.encode_s16(2 * i, roundi(clampf(sample * envelope, -.9, .9) * 32767.))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip
