extends "res://forest/expansion.gd"

var clock = preload("res://environment/forest_clock.gd").new()
var player = preload("res://walker.gd").new()
var palette = preload("res://environment/palette.gd").new()
var weather = preload("res://environment/weather.gd").new()
var wildlife := preload("res://fauna/wildlife.gd").new()
var river_life := preload("res://fauna/river_life.gd").new()
var shoals := preload("res://fauna/shoals.gd").new()
var river_sky := preload("res://environment/river_banks.gd").new()
const Litter = preload("res://forest/litter.gd")
var litter := Litter.new()
var forest_lights := preload("res://forest/glade_lights.gd").new()
var sun_level := 0.0
var last_surface := ""
var stats := Label.new()
var minimap := preload("res://minimap.gd").new()
var developer := preload("res://developer.gd").new()
var inventory := preload("res://inventory.gd").new()


func _ready():
	make_basin()
	stream_ground(player.START)
	populate()
	add_child(litter)
	litter.setup(self)
	var landing = preload("res://forest/landing.gd").new()
	add_child(landing)
	landing.setup(self)
	add_child(forest_lights)
	forest_lights.setup(self)
	add_child(player)
	add_child(palette)
	add_child(weather)
	clock.toggle_cycle()
	weather.setup(self, player.camera)
	add_child(river_sky)
	river_sky.setup(self)
	for mat in [ground_mat, wood, litter.mat]:
		mat.set_shader_parameter("rain_trace", weather.wetness_map)
	for mat in flora.materials:
		mat.set_shader_parameter("rain_trace", weather.wetness_map)
	water.set_shader_parameter("stones", stones)
	player.listen.connect(weather.enable_sound)
	player.step.connect(_step)
	player.command.connect(_command)
	add_child(minimap)
	minimap.setup(self)
	add_child(wildlife)
	wildlife.setup(self)
	add_child(river_life)
	river_life.setup(self)
	add_child(shoals)
	shoals.setup(self)
	add_child(stats)
	stats.position = Vector2(20, 16)
	stats.add_theme_constant_override("outline_size", 5)
	stats.hide()
	add_child(developer)
	developer.setup(self)
	add_child(inventory)
	inventory.setup(player, minimap)
	_process(0)


func _add_stand(key: Vector2i, parent: Node3D):
	super._add_stand(key, parent)
	var layer := Litter.new()
	parent.add_child(layer)
	layer.scatter(self, key, litter.mat)
	litter.patches[key] = layer


func _remove_stand(key: Vector2i):
	super._remove_stand(key)
	litter.patches.erase(key)


func _step(at: Vector3):
	var kind := surface_at(at)
	if kind == "water":
		step_ring(at, player.velocity)
	else:
		var damp: float = weather.wetness_at(Vector2(at.x, at.z))
		if kind == "sand" and at.y < 0.165:
			damp = maxf(damp, 0.65)
		if litter.footfall(at, player.velocity, player.body.foot_forward, damp):
			kind = "wet_litter" if damp > 0.24 else "litter"
	last_surface = kind
	weather.footstep(at, kind, player.noise_gain())
	wildlife.footfall(at, kind)


func _command(key: int):
	# Standalone forest previews keep direct access to the climate keys.
	if inventory.expedition and key >= KEY_1 and key <= KEY_6 and not player.keys.has(KEY_SHIFT):
		inventory.expedition.hotbar.select(key - KEY_1)
		return
	match key:
		KEY_1, KEY_2, KEY_3, KEY_4:
			clock.select_preset(key - KEY_0)
		KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			weather.select_preset(key - KEY_0)
		KEY_T:
			clock.toggle_cycle()
		KEY_Y:
			clock.next_month()
			if not weather.automatic:
				weather.toggle_auto()
		KEY_V:
			weather.toggle_auto()
		KEY_J:
			weather.local_shower()
		KEY_Q:
			palette.quality(not palette.high)
		KEY_F4:
			weather.toggle_mute()
		KEY_L:
			weather.toggle_lightning()
		KEY_G:
			weather.toggle_wind()
		KEY_F:
			if not inventory.expedition:
				developer.set_flight(not player.flying)
		KEY_F3:
			developer.set_flight(not player.flying)
		KEY_I:
			inventory.open()
		KEY_N:
			minimap.visible = not minimap.visible
		KEY_H:
			stats.visible = not stats.visible


func _physics_process(_delta):
	stream_ground(player.position)
	forest_lights.update_patches(player.position)


func _process(delta):
	clock.advance(delta)
	palette.apply(clock, player.camera.global_position, weather)
	sun_level = palette.level
	flow(delta)
	litter.advance(delta)
	if (
		flora.interact(delta, PackedVector3Array() if player.flying else player.body.joints)
		and not player.flying
		and player.get_real_velocity().length_squared() > 0.01
	):
		weather.brush_contact(player.body.joints[6])
	if stats.visible:
		stats.text = (
			"%02d:%02d   %s   %d FPS   %d draws\nWind %.2f   Rain %.2f   Wet %.2f"
			% [
				int(clock.hour),
				int(clock.hour * 60) % 60,
				("High" if palette.high else "Low") + (" · Auto" if weather.automatic else " · Manual"),
				Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				weather.breeze.strength,
				weather.rain,
				weather.wetness
			]
		)
