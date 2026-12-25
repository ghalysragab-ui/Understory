extends Node3D
## Residents initiate sounds. The mixer only handles events from nearby
## animals, including companions that can answer while another is calling.
const Animal := preload("res://fauna/animal.gd")
const H := preload("res://fauna/habitats.gd")
# Metres to silence and alarm trims in dB, in H.IDS order.
const REACH := [
	5.8, 6.0, 7.2, 12.0, 15.0, 24.0, 8.5, 23.0, 14.0, 12.0,
	6., 6.3, 22., 16., 17., 14., 23., 18., 17., 16.,
	13., 11., 17., 16., 10., 9., 11., 16., 9., 26.,
	15.5, 19., 8., 10.5, 13.5, 13., 25., 18.5, 23.5, 21.,
	16.116, 9.952, 7.997, 8.411, 24.667, 23.678, 21.608, 23.54, 22.827, 13.218,
	17.657, 22.965, 9.078, 9.998, 9.009, 8.641, 7.905, 7.698, 7.146, 7.721,
	5.536, 5.398, 5.444, 5.352, 5.973, 5.398, 6.042, 6.617, 5.835, 5.582,
	5.651, 5.49, 5.559, 5.835, 5.766, 6.341, 5.306, 6.088, 5.789, 5.812,
	6.663, 6.134, 15.472, 13.77, 19.06, 15.61, 17.91, 14.69, 26.0, 22.74,
	26.0, 24.12, 18.37, 7.215, 5.858, 5.582, 7.238, 5.559, 5.651, 10.389,
	9.285, 6.387, 8.963, 6.479, 9.676, 5.053, 5.352, 5.214, 15.076, 15.053,
	15.053, 15.03, 15.076, 15.053, 15.076, 15.283, 15.375, 15.122, 6.916, 6.732,
	6.387, 6.801, 24.
]
const LEVEL := [
	-11., -14., -12., -13., -11., -10., -10., -10., -9., -10.,
	-11., -10., -12., -11., -11., -10., -10., -9., -10., -10.,
	-11., -10., -10., -10., -11., -12., -11., -10., -12., -9.,
	-11., -12., -11., -12., -10., -10., -11., -12., -10., -10.,
	-12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0,
	-12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0,
	-15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -12.0, -12.0, -12.0,
	-12.0, -12.0, -12.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0,
	-15.0, -15.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0, -12.0,
	-12.0, -12.0, -12.0, -15.0, -15.0, -15.0, -12.0, -12.0, -12.0, -12.0,
	-15.0, -15.0, -12.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0,
	-15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0, -15.0,
	-15.0, -15.0, -10.
]
# These clips depict a bite, nibble or water contact. Save them for
# the matching behaviour, even when the animal is searching for food.
const FEEDING := [
	H.MOUSE, H.SQUIRREL, H.PORCUPINE, H.DUIKER, H.GRASS_MOUSE, H.WATER_RAT, H.YELLOW_BACK, H.BONGO, H.OKAPI,
	H.BLUE_DUIKER, H.CHEVROTAIN, H.SITATUNGA, H.CIVET, H.MONGOOSE, H.PANGOLIN, H.ELEPHANT,
	H.CANE_RAT, H.BLACK_FRONT, H.BAY, H.LHOEST
]
var calm: Array[AudioStreamWAV] = []
var alarms: Array[AudioStreamWAV] = []
var replies: Dictionary[int, AudioStreamWAV] = {}
var _pool: Array[Voice] = []
var _listening := false
var _events: Array[Caller] = []
var _quiet_gap := 0.


class Caller:
	var animal: Animal
	var next_alarm := 0.
	var next_calm := 0.


class Voice:
	extends AudioStreamPlayer3D
	var animal: Animal
	var alarm := false
	var delay := 0.
	var started := false
	var level := 0.
	var screen := 1.
	var probe_in := 0.

	func release():
		stop()
		animal = null
		started = false


func _ready():
	for k in H.IDS.size():
		var folder := "birds" if k in H.BIRDS else "mammals"
		if k >= H.WHITE_BELLY:
			folder = "basin"
		var path := "res://fauna/audio/%s/%s" % [folder, H.IDS[k]]
		calm.append(load(path + ".wav"))
		alarms.append(load(path + "_alarm.wav"))
		if k in [H.GUINEAFOWL, H.HOG]:
			replies[k] = load(path + "_reply.wav")
	# Two parties can sound an alarm and answer at the same time.
	# Each voice pans independently. Range is applied once, in _gain.
	for i in 4:
		var voice := Voice.new()
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.panning_strength = 0.88
		voice.max_db = -7.
		add_child(voice)
		_pool.append(voice)


func start():
	_listening = true


func track(animal: Animal):
	var caller := Caller.new()
	caller.animal = animal
	animal.state_changed.connect(_changed.bind(caller))
	if animal.kind in FEEDING:
		animal.feeding_started.connect(_on_bite.bind(caller))


func _on_bite(caller: Caller):
	if _listening and caller.animal._age >= caller.next_calm:
		_events.append(caller)


func _changed(previous: int, state: int, caller: Caller):
	if not _listening:
		return
	var animal := caller.animal
	# Shrews make their escape sound in the leaves as they actually move.
	# Other residents sound the alarm on noticing danger, before bolting.
	var alarm := Animal.FLEE if animal.kind == H.SHREW else Animal.WATCH
	if state == Animal.FORAGE and animal.kind not in FEEDING and animal._age >= caller.next_calm:
		_events.append(caller)
	elif (
		(state == alarm or (state == Animal.FLEE and previous != Animal.WATCH))
		and animal._age >= caller.next_alarm
	):
		_events.append(caller)


func _gain(animal: Animal, eye: Vector3, alarm: bool) -> float:
	var reach: float = REACH[animal.kind] * (1.0 if alarm else 0.83)
	return 1.0 - smoothstep(1.6, reach, animal._ear().distance_to(eye))


func _cue(caller: Caller, eye: Vector3):
	var animal := caller.animal
	if not is_instance_valid(animal) or animal.dead or not animal.is_visible_in_tree():
		return
	var alarm := animal.state in [Animal.WATCH, Animal.FLEE]
	var quiet_state := Animal.REST if animal.kind in FEEDING else Animal.FORAGE
	if not alarm and (animal.state != quiet_state or _quiet_gap > 0.):
		return
	if _gain(animal, eye, alarm) < 0.10:
		return
	var slot: Voice
	var companion_count := 0
	var soft: Voice
	for voice in _pool:
		if not is_instance_valid(voice.animal):
			slot = voice
		elif voice.animal == animal:
			if voice.alarm or not alarm:
				return
			soft = voice
		elif not voice.alarm:
			if not soft:
				soft = voice
		elif voice.animal in animal.group:
			companion_count += 1
	# A single footstep can startle six birds. Allow one answer without
	# filling the entire mixer with copies of the same call.
	if alarm and companion_count >= 2:
		if soft and soft.animal == animal:
			soft.release()
		return
	# On alarm, cut off this resident's feeding sound even if its personal
	# quiet interval has just begun. Don't steal another animal's alarm.
	if alarm and soft and (not slot or soft.animal == animal):
		slot = soft
	if not slot:
		return
	slot.release()
	slot.animal = animal
	slot.alarm = alarm
	var k := animal.kind
	slot.level = LEVEL[k] - (1.9 * companion_count if alarm else 5.0)
	slot.probe_in = 0.
	slot.delay = 0.
	if alarm:
		caller.next_alarm = animal._age + 3.6 * animal.temper
		slot.stream = replies[k] if companion_count == 1 and replies.has(k) else alarms[k]
		# Direct footsteps may startle a whole group in the same tick.
		# A different take and reaction delay keep the answers distinct.
		if companion_count:
			var wait := 0.61 if k in [H.GUINEAFOWL, H.PLUMED] else 0.28
			slot.delay = wait / animal.temper
	else:
		caller.next_calm = animal._age + 14.0 * animal.temper
		_quiet_gap = 2.4
		slot.stream = calm[k]
	slot.pitch_scale = clampf((1.0 - 0.023 * companion_count) / animal.natural_size, 0.92, 1.07)


func _follow(voice: Voice, eye: Vector3, delta: float):
	var animal := voice.animal
	if (
		not is_instance_valid(animal)
		or animal.dead
		or not animal.is_visible_in_tree()
		or (voice.started and not voice.playing)
	):
		voice.release()
		return
	var gain := _gain(animal, eye, voice.alarm)
	if gain <= 0.001:
		voice.release()
		return
	voice.delay -= delta
	if voice.delay > 0.:
		return
	voice.global_position = animal._ear()
	voice.probe_in -= delta
	if voice.probe_in <= 0.:
		voice.screen = 0.42 if animal._occluded(voice.global_position, eye) else 1.0
		voice.probe_in = 0.13
	var db := voice.level + linear_to_db(gain * voice.screen)
	if not voice.started:
		voice.volume_db = db
		voice.play()
		voice.started = true
	else:
		voice.volume_db = move_toward(voice.volume_db, db, delta * 64.)


func mix(eye: Vector3, delta: float):
	if not _listening:
		return
	_quiet_gap = maxf(0., _quiet_gap - delta)
	var muted := AudioServer.is_bus_mute(0)
	if not muted:
		for caller in _events:
			_cue(caller, eye)
	_events.clear()
	for voice in _pool:
		if voice.animal == null and not voice.started:
			continue
		if muted:
			voice.release()
		else:
			_follow(voice, eye, delta)
