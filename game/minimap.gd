extends Control
## One north-up atlas for the field map and inventory. Scroll the cached
## canvas through a clipped window, keeping the local zoom near the original
## trail scale even at the far ends of the basin.

const SIDE := 188.0
const HALF := SIDE / 2.0
const METRES := 2304.0
const LOCAL := 288.0
const ATLAS := 256
const ZOOM := METRES / LOCAL
const INK := Color("07192a")
const BRASS := Color("d3b785")
const PAPER := Color("fff0bc")

var _player: Node3D
var _map: ImageTexture
var _trails: Array[PackedVector2Array] = []
var _river := PackedVector2Array()
var _shores: Array[PackedVector2Array] = []
var _paper := Node2D.new()
var _rim := Node2D.new()
var _center := Vector2.ZERO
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
	var paths: Array[PackedVector2Array] = [world.route, world.extension, world.frontier]
	paths.append_array(world.expeditions)
	for path in paths:
		var line := PackedVector2Array()
		for point in path:
			line.append(_overview(point))
		_trails.append(line)
	# A river ten metres wide can fall between adjacent atlas samples.
	# Draw its centreline continuously at both scales.
	for z in range(-1004, 1005, 3):
		_river.append(_overview(Vector2(world.river_x(z), z)))
	# Record shorelines independently of the lower resolution relief tint.
	# Each spoke finds the waterline of one shallow, irregular pool.
	for p: Vector2 in world.country.POOLS:
		var shore := PackedVector2Array()
		for i in 24:
			var dir := Vector2.from_angle(i * TAU / 24.)
			var lo := 0.
			var hi := 18.
			for j in 6:
				var mid := (lo + hi) * 0.5
				var q := p + dir * mid
				if world.height_at(q.x, q.y) < 0.:
					lo = mid
				else:
					hi = mid
			shore.append(_overview(p + dir * lo))
		shore.append(shore[0])
		_shores.append(shore)
	var window := Control.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.clip_contents = true
	window.position = Vector2(4, 4)
	window.size = size - window.position * 2
	add_child(window)
	window.add_child(_paper)
	_paper.draw.connect(_draw_paper)
	# Tint the mapped footprint of a shower, including one the player
	# can't yet see. The marker remains clear above the weather.
	add_child(_cloud)
	_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloud.size = size
	_cloud.hide()
	add_child(_rim)
	_rim.draw.connect(_draw_rim)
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
	# Near a boundary let the marker move away from centre so most of
	# the display remains useful, without ever clipping the arrow.
	_center = Vector2(p.x, p.z).clampf(-930.0, 930.0)
	_paper.position = Vector2.ONE * (HALF - 4.) - _overview(_center) * ZOOM
	_marker.position = _project(Vector2(p.x, p.z))
	_marker.rotation = -_player.rotation.y
	_caption.text = (
		"%s  ·  %02d:%02d" % [_clock.date_text(), int(_clock.hour), int(_clock.hour * 60) % 60]
	)
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.2
		_update_rain()


func _update_rain() -> void:
	_cloud.visible = _weather.rain_rate > 0.025
	if not _cloud.visible:
		return
	var center: Vector2 = _weather.cell_center - _center
	var next := Vector4(
		roundf(center.x * 0.5),
		roundf(center.y * 0.5),
		_weather.cell_radius,
		roundf(_weather.rain_rate * 20)
	)
	if next == _last_rain:
		return
	_last_rain = next
	const GRID := 48
	var pixels := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	for y in range(2, GRID - 2):
		for x in range(2, GRID - 2):
			var p := _center + (Vector2(x + 0.5, y + 0.5) / GRID - Vector2.ONE * 0.5) * LOCAL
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
	return Vector2(HALF, HALF) + (p - _center) * (SIDE / LOCAL)


func _overview(p: Vector2) -> Vector2:
	return Vector2(HALF, HALF) + p * (SIDE / METRES)


func _terrain(world) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = world.SEED
	noise.frequency = 0.061
	noise.fractal_octaves = 3
	var image := Image.create(ATLAS, ATLAS, false, Image.FORMAT_RGBA8)
	for j in image.get_height():
		var z := (j + 0.5 - ATLAS * 0.5) * (METRES / ATLAS)
		var river: float = world.river_x(z)
		for i in image.get_width():
			var x := (i + 0.5 - ATLAS * 0.5) * (METRES / ATLAS)
			if maxf(absf(x), absf(z)) > 1002.:
				image.set_pixel(i, j, Color("0a242edb"))
				continue
			var h: float = world.height_at(x, z)
			var canopy := noise.get_noise_2d(x, z)
			var tone := 0.16 + 0.22 * floorf(canopy * 3.0) + minf(h, 12.0) * 0.055
			var pigment := Color("103032").lerp(Color("397463"), clampf(tone, 0, 1))
			if h > 2.8 and fmod(h, 2.0) < 0.42:
				pigment = pigment.lightened(0.09)
			if absf(x - river) > 8. and h < 0.0 and world.surface_at(Vector3(x, h, z)) == "water":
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


func _draw_paper() -> void:
	draw_atlas(_paper, true)


func draw_atlas(target: CanvasItem, local: bool) -> void:
	var scale_factor := ZOOM if local else 1.
	var atlas := Transform2D.IDENTITY.scaled(Vector2.ONE * scale_factor)
	target.draw_texture_rect(_map, Rect2(Vector2.ZERO, size * scale_factor), false)
	if local:
		var corner := atlas * _overview(Vector2(-1000, -1000))
		target.draw_rect(Rect2(corner, size * scale_factor - 2. * corner), BRASS, false, 1.)
	# Exaggerate the width of waterways and tracks in the overview.
	var river := atlas * _river
	target.draw_polyline(river, INK, 9. if local else 2.75, true)
	target.draw_polyline(river, Color("5fdace"), 6.8 if local else 1.5, true)
	if local:
		target.draw_polyline(river, Color("1c90a4"), 4.6, true)
	for path in _shores:
		var shore := atlas * path
		if local:
			target.draw_colored_polygon(shore.slice(0, -1), Color("208c9e"))
			target.draw_polyline(shore, Color("5fdace"), 1., true)
		else:
			target.draw_circle(shore[0] - Vector2.RIGHT, 1.35, Color("5fdace"), true, -1., true)
	for line in _trails:
		target.draw_polyline(atlas * line, Color("071625ce"), 3.8 if local else 2.4, true)
	for line in _trails:
		target.draw_polyline(atlas * line, Color("f2c485"), 1.75 if local else 1.2, true)


func _draw_rim() -> void:
	_rim.draw_polyline(_frame(2.5), INK, 6.0, true)
	_rim.draw_polyline(_frame(2.5), BRASS, 1.25, true)
	_rim.draw_circle(Vector2(18, 22), 13., Color("041726b0"), true, -1, true)
	_rim.draw_string(
		ThemeDB.fallback_font, Vector2(14, 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER
	)
	_rim.draw_colored_polygon(
		[Vector2(18, 21), Vector2(22, 32), Vector2(18, 29), Vector2(14, 32)], PAPER
	)
	var a := Vector2(12, 173)
	var b := a + Vector2(50. * SIDE / LOCAL, 0.)
	var ruler := PackedVector2Array([a + Vector2.UP * 4., a, b, b + Vector2.UP * 4.])
	_rim.draw_rect(Rect2(7, 153, 44, 26), Color("041726aa"))
	_rim.draw_polyline(ruler, PAPER, 1.5, true)
	_rim.draw_string(
		ThemeDB.fallback_font,
		Vector2(12, 167),
		"50 m",
		HORIZONTAL_ALIGNMENT_CENTER,
		b.x - a.x,
		11,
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
