extends "res://forest/expansion.gd"

var clock = preload("res://environment/forest_clock.gd").new()
var player = preload("res://walker.gd").new()
var palette = preload("res://environment/palette.gd").new()
var weather = preload("res://environment/weather.gd").new()
var litter = preload("res://forest/litter.gd").new()
var sun_level := 0.0
var stats := Label.new()


func _ready():
	make_basin()
	stream_ground(player.START)
	populate()
	add_child(litter)
	litter.setup(self)
	var landing = preload("res://forest/landing.gd").new()
	add_child(landing)
	landing.setup(self)
	add_child(player)
	add_child(palette)
	add_child(weather)
	weather.setup(self, player.camera)
	water.set_shader_parameter("stones", stones)
	player.listen.connect(weather.enable_sound)
	player.step.connect(_step)
	player.command.connect(_command)
	add_child(stats)
	stats.position = Vector2(20, 16)
	stats.add_theme_constant_override("outline_size", 5)
	stats.hide()
	_process(0)


func _step(at: Vector3):
	var kind := surface_at(at)
	var foot: Vector3 = at + player.basis.x * (0.14 * player.step_side)
	if kind == "water":
		step_ring(at)
	elif kind != "boards":
		litter.footfall(foot, player.velocity)
	weather.footstep(foot, kind)


func _command(key: int):
	match key:
		KEY_1, KEY_2, KEY_3, KEY_4:
			clock.select_preset(key - KEY_0)
		KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			weather.select_preset(key - KEY_0)
		KEY_T:
			clock.toggle_cycle()
		KEY_Q:
			palette.quality(not palette.high)
		KEY_M:
			weather.toggle_mute()
		KEY_L:
			weather.toggle_lightning()
		KEY_G:
			weather.toggle_wind()
		KEY_H:
			stats.visible = not stats.visible


func _physics_process(_delta):
	stream_ground(player.position)


func _process(delta):
	clock.advance(delta)
	palette.apply(clock, player.camera.global_position, weather)
	sun_level = palette.level
	flow(delta)
	litter.advance(delta)
	if stats.visible:
		stats.text = (
			"%02d:%02d   %s   %d FPS   %d draws\nWind %.2f   Rain %.2f   Wet %.2f"
			% [
				int(clock.hour),
				int(clock.hour * 60) % 60,
				"High" if palette.high else "Low",
				Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				weather.wind,
				weather.rain,
				weather.wetness
			]
		)
