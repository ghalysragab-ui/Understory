extends Control
## A north-up field map. Terrain and paths are drawn once. Walking and
## turning only affect the local transform of the small direction marker.

const SIDE := 188.0
const HALF := SIDE / 2.0
const METRES := 448.0
const INK := Color("07192a")
const BRASS := Color("d3b785")
const PAPER := Color("fff0bc")

var _player: Node3D
var _map: ImageTexture
var _trails: Array[PackedVector2Array] = []
var _marker := Node2D.new()
var _caption := Label.new()
var _clock
var _weather
var _cloud := TextureRect.new()
var _last_rain := Vector4.ZERO
var _refresh := 0.0


func setup(world) -> void:
	_player = world.player
	_clock = world.clock
	_weather = world.weather
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(SIDE, SIDE)
	_map = _terrain(world)
	for path in [world.route, world.extension, world.frontier]:
		var line := PackedVector2Array()
		for point in path:
			line.append(_project(point))
		_trails.append(line)
	# Tint the mapped footprint of a shower, including one the player
	# can't yet see. The marker remains clear above the weather.
	add_child(_cloud)
	_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloud.size = size
	_cloud.hide()
	add_child(_marker)
	add_child(_caption)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.position = Vector2(0, SIDE + 4)
	_caption.size = Vector2(SIDE, 24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_constant_override("outline_size", 4)
	_caption.add_theme_color_override("font_outline_color", INK)
	_caption.add_theme_color_override("font_color", PAPER)
	_caption.add_theme_font_size_override("font_size", 14)
	_marker.draw.connect(_draw_player)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_process(0)
	queue_redraw()


func _fit() -> void:
	# canvas_items uses virtual coordinates. Maintain legibility in a small
	# browser window without obscuring the view on a large display.
	var screen_scale := maxf(get_viewport().get_screen_transform().get_scale().x, 0.01)
	var factor := clampf(0.72 + 0.28 / screen_scale, 0.82, 1.30)
	scale = Vector2.ONE * factor
	var margin := 18.0 * factor
	position = Vector2(get_viewport_rect().size.x - SIDE * factor - margin, margin)
	_marker.scale = Vector2.ONE * clampf(1.0 / (factor * screen_scale), 0.88, 1.16)


func _process(delta: float) -> void:
	if not _player:
		return
	var p := _player.position
	_marker.position = _project(Vector2(p.x, p.z))
	_marker.rotation = -_player.rotation.y
	_caption.text = "%s  ·  %02d:%02d" % [_clock.date_text(), int(_clock.hour), int(_clock.hour * 60) % 60]
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.2
		_update_rain()


func _update_rain() -> void:
	_cloud.visible = _weather.rain_rate > 0.025
	if not _cloud.visible:
		return
	var center: Vector2 = _weather.cell_center
	var next := Vector4(
		roundf(center.x * 0.5), roundf(center.y * 0.5), _weather.cell_radius, roundf(_weather.rain_rate * 20)
	)
	if next == _last_rain:
		return
	_last_rain = next
	const GRID := 48
	var pixels := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	for y in range(2, GRID - 2):
		for x in range(2, GRID - 2):
			var p := (Vector2(x + 0.5, y + 0.5) / GRID - Vector2.ONE * 0.5) * METRES
			var rain: float = _weather.rain_at(p)
			if rain > 0.01:
				var pigment := Color("94dbff")
				pigment.a = sqrt(rain) * (0.65 if (x + y * 2) % 6 == 0 else 0.33)
				pixels.set_pixel(x, y, pigment)
	if _cloud.texture:
		_cloud.texture.update(pixels)
	else:
		_cloud.texture = ImageTexture.create_from_image(pixels)


func _project(p: Vector2) -> Vector2:
	return Vector2(HALF, HALF) + p * (SIDE / METRES)


func _terrain(world) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = world.SEED
	noise.frequency = 0.061
	noise.fractal_octaves = 3
	var image := Image.create(int(SIDE), int(SIDE), false, Image.FORMAT_RGBA8)
	for j in image.get_height():
		var z := (j + 0.5 - HALF) * (METRES / SIDE)
		var river: float = world.river_x(z)
		var width: float = world.half_width(z)
		for i in image.get_width():
			var x := (i + 0.5 - HALF) * (METRES / SIDE)
			var edge := minf(minf(i, SIDE - i - 1), minf(j, SIDE - j - 1))
			if edge < 2 or minf(i, SIDE - i - 1) + minf(j, SIDE - j - 1) < 11:
				continue
			var h: float = world.height_at(x, z)
			var canopy := noise.get_noise_2d(x, z)
			var tone := 0.16 + 0.22 * floorf(canopy * 3.0) + minf(h, 12.0) * 0.055
			var pigment := Color("103032").lerp(Color("397463"), clampf(tone, 0, 1))
			if h > 2.8 and fmod(h, 2.0) < 0.42:
				pigment = pigment.lightened(0.09)
			var bank := absf(x - river) - width
			if bank < 2.6:
				var channel := Color("1998a8").lerp(Color("62ded1"), smoothstep(-3.6, 0, bank))
				pigment = INK.lerp(pigment, smoothstep(0.9, 2.6, bank))
				pigment = channel.lerp(pigment, smoothstep(-0.9, 0.9, bank))
			elif h < 0.0 and world.surface_at(Vector3(x, h, z)) == "water":
				pigment = Color("30949b")
			elif Vector2(x, z).distance_to(world.BAI) < 16:
				pigment = Color("996b49")
			elif Vector2(x, z).distance_to(world.DOME) < 19:
				pigment = Color("656474").lightened(0.18 * canopy)
			elif Vector2(x, z).distance_to(world.THICKET) < 18:
				pigment = Color("417642")
			pigment.a = 0.91
			image.set_pixel(i, j, pigment)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _frame(pad: float) -> PackedVector2Array:
	var a := pad
	var b := SIDE - a
	var c := 10.0 + a * 0.4
	var d := SIDE - c
	return PackedVector2Array(
		[
			Vector2(c, a),
			Vector2(d, a),
			Vector2(b, c),
			Vector2(b, d),
			Vector2(d, b),
			Vector2(c, b),
			Vector2(a, d),
			Vector2(a, c),
			Vector2(c, a)
		]
	)


func _draw() -> void:
	if not _map:
		return
	draw_texture(_map, Vector2.ZERO)
	for line in _trails:
		draw_polyline(line, Color("071625ce"), 3.8, true)
	for line in _trails:
		draw_polyline(line, Color("f2c485"), 1.7, true)
	draw_polyline(_frame(2.5), INK, 6.0, true)
	draw_polyline(_frame(2.5), BRASS, 1.25, true)
	# A compact north mark leaves the upper ford unobscured.
	var north := Vector2(18, 18)
	draw_string(ThemeDB.fallback_font, Vector2(14, 19), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
	draw_colored_polygon(
		[north + Vector2(0, 3), north + Vector2(4, 14), north + Vector2(0, 11), north + Vector2(-4, 14)],
		PAPER
	)


func _draw_player() -> void:
	var points := PackedVector2Array(
		[Vector2(0, -9.5), Vector2(6.5, 6.5), Vector2(0, 4), Vector2(-6.5, 6.5), Vector2(0, -9.5)]
	)
	_marker.draw_circle(Vector2.ZERO, 9, Color("021c2cbd"), true, -1, true)
	_marker.draw_polyline(points, INK, 4.0, true)
	_marker.draw_colored_polygon(points.slice(0, 4), Color("ff714e"))
	_marker.draw_polyline(points, Color("fff8df"), 1.55, true)
