extends Control
## One north-up atlas for the field map and inventory. Scroll the cached
## canvas through a clipped window, keeping the local zoom near the original
## trail scale even at the far ends of the basin.

const SIDE := 188.0
const HALF := SIDE / 2.0
const Country = preload("res://forest/country.gd")
const METRES := Country.LIMIT * 2.304
const START_Z := int(Country.LIMIT) + 4
const LOCAL := 288.0
# The local drawing scrolls for up to 63 m before a redraw. Keep room for
# a landmark's outer rim and antialiasing beyond the full window at any zoom.
const SCROLL := 63.
const PAPER_MARGIN := LOCAL * .5 + SCROLL + 24.
const ATLAS := 256
const ZOOM := METRES / LOCAL
const INK := Color("07192a")
const BRASS := Color("d3b785")
const PAPER := Color("fff0bc")
const CAMP := preload("res://walker.gd").START
const JADE := Color("75f4d1")
const GOLD := Color("ffca51")
const MAX_NOTES := 32
const MAX_LABEL := 28
enum { HOME, CART, FIELD, FLAG, PHOTO, POST, TRAIL, PATROL }
# Supplied by the walk. These transient markers are never saved as player notes.
var patrol_cars: Array = []
var album
var notes: Array = []

var ledger:
	set(value):
		ledger = value
		_pins.queue_redraw()
var _world
var _stops := {}
var _detail_map: ImageTexture
var _noise := FastNoiseLite.new()
var _tile := Vector2.INF
var _player: Node3D
var _nearby := Label.new()
var _map: ImageTexture
var _trails: Array[PackedVector2Array] = []
var _river := PackedVector2Array()
var _shores: Array[PackedVector2Array] = []
var _paper := Node2D.new()
var _freight := Node2D.new()
var _mapped_run := -1
var _pins := Node2D.new()
var _rim := Node2D.new()
var _center := Vector2.ZERO
var _marker := Node2D.new()
var _caption := Label.new()
var _clock
var _weather
var _cloud := TextureRect.new()
var _last_rain := Vector4.ZERO
var _refresh := 0.0


static func clean_label(label: String) -> String:
	var text := ""
	for i in label.length():
		var code := label.unicode_at(i)
		if code >= 32 and (code < 127 or code > 159):
			text += label[i]
	return text.strip_edges().left(MAX_LABEL).strip_edges()


func setup(world) -> void:
	_player = world.player
	_clock = world.clock
	_weather = world.weather
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(SIDE, SIDE)
	_world = world
	for route in preload("res://atlas.gd").STOPS:
		for stop in route:
			_stops[stop[0]] = stop[1]
	_noise.seed = world.SEED
	_noise.frequency = .061
	_noise.fractal_octaves = 3
	_map = _terrain(world, ATLAS, METRES, Vector2.ZERO)
	var paths: Array[PackedVector2Array] = [world.route, world.extension, world.frontier]
	paths.append_array(world.expeditions)
	for path in paths:
		var line := PackedVector2Array()
		for point in path:
			line.append(_overview(point))
		_trails.append(line)
	# A river ten metres wide can fall between adjacent atlas samples.
	# Draw its centreline continuously at both scales.
	for z in range(-START_Z, START_Z + 2, 3):
		_river.append(_overview(Vector2(world.river_x(z), z)))
	# Record shorelines independently of the lower resolution relief tint.
	# Each spoke finds the waterline of one shallow, irregular pool.
	for p: Vector2 in world.country.POOLS:
		var shore := PackedVector2Array()
		var large := p in [Country.LILY, Country.ISLANDS]
		var spokes := 64 if large else 24
		for i in spokes:
			var dir := Vector2.from_angle(i * TAU / spokes)
			var lo := 0.
			var hi := 58. if large else 18.
			for j in 6:
				var mid := (lo + hi) * 0.5
				var q := p + dir * mid
				if (
					world.height_at(q.x, q.y) < 0.
					or (p == Country.ISLANDS and world.country.pool_radius(q) < 9.)
				):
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
	# Scroll with the existing atlas and clip even if the cart is left far away.
	_paper.add_child(_freight)
	_freight.draw.connect(_draw_run)
	# Tint the mapped footprint of a shower, including one the player
	# can't yet see. The marker remains clear above the weather.
	add_child(_cloud)
	_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloud.size = size
	_cloud.hide()
	add_child(_pins)
	_pins.draw.connect(_draw_pins.bind(_pins, true))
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
	add_child(_nearby)
	_nearby.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nearby.position = Vector2(0, SIDE + 27.)
	_nearby.size = Vector2(SIDE, 21.)
	_nearby.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nearby.add_theme_font_size_override("font_size", 13)
	_nearby.add_theme_constant_override("outline_size", 4)
	_nearby.add_theme_color_override("font_outline_color", INK)
	_nearby.add_theme_color_override("font_color", PAPER)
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
	_center = Vector2(p.x, p.z).clampf(-Country.LIMIT + 70., Country.LIMIT - 70.)
	# Cache a detailed 432 m square for the local canvas instead of
	# rebuilding the relief tint for all 144 km² at this resolution.
	if _center.distance_squared_to(_tile) > SCROLL * SCROLL:
		_tile = (_center / 9.).round() * 9.
		_detail_map = _terrain(_world, 48, 432., _tile)
		_paper.queue_redraw()
	_paper.position = Vector2.ONE * (HALF - 4.) - _overview(_center) * ZOOM
	var active_run: int = ledger.runs.current if ledger else -1
	if active_run != _mapped_run:
		_mapped_run = active_run
		_freight.queue_redraw()
	_marker.position = _project(Vector2(p.x, p.z))
	_marker.rotation = -_player.rotation.y
	_caption.text = (
		"%s  ·  %02d:%02d" % [_clock.date_text(), int(_clock.hour), int(_clock.hour * 60) % 60]
	)
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.2
		_update_rain()
		_pins.queue_redraw()
		var here := Vector2(p.x, p.z)
		_nearby.text = "Camp" if here.distance_to(Vector2(CAMP.x, CAMP.z)) < 9. else ""
		if _nearby.text.is_empty():
			var nearest := 19.
			for stop: String in _stops:
				var distance := here.distance_to(_stops[stop])
				if distance < nearest:
					_nearby.text = stop
					nearest = distance
		for region: String in Country.REGIONS:
			if here.distance_squared_to(Country.REGIONS[region]) < 135. * 135.:
				_nearby.text = region
				break
		for title: String in Country.LANDMARKS:
			var d := here.distance_to(Country.LANDMARKS[title])
			if d < 120.:
				_nearby.text = title if d < 9. else "%s  ·  %d m" % [title, roundi(d)]
				break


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


func _terrain(world, dim: int, span: float, origin: Vector2) -> ImageTexture:
	var image := Image.create(dim, dim, false, Image.FORMAT_RGBA8)
	for j in image.get_height():
		var z := origin.y + (j + .5 - dim * .5) * (span / dim)
		var river: float = world.river_x(z)
		for i in image.get_width():
			var x := origin.x + (i + .5 - dim * .5) * (span / dim)
			if maxf(absf(x), absf(z)) > Country.LIMIT + 2.:
				image.set_pixel(i, j, Color("0a242edb"))
				continue
			var h: float = world.height_at(x, z)
			var canopy := _noise.get_noise_2d(x, z)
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


func _on_paper(point: Vector2) -> bool:
	var offset := (point - _tile).abs()
	return maxf(offset.x, offset.y) <= PAPER_MARGIN


func draw_atlas(target: CanvasItem, local: bool) -> void:
	var scale_factor := ZOOM if local else 1.
	var atlas := Transform2D.IDENTITY.scaled(Vector2.ONE * scale_factor)
	if not local:
		target.draw_texture_rect(_map, Rect2(Vector2.ZERO, size), false)
	else:
		var bounds := Rect2(
			atlas * _overview(_tile - Vector2.ONE * 216.), Vector2.ONE * (SIDE * 432. / LOCAL)
		)
		target.draw_texture_rect(_detail_map, bounds, false)
		if maxf(absf(_tile.x), absf(_tile.y)) >= Country.LIMIT - PAPER_MARGIN:
			var corner := atlas * _overview(-Vector2.ONE * Country.LIMIT)
			target.draw_rect(Rect2(corner, size * scale_factor - 2. * corner), BRASS, false, 1.)
	# Exaggerate the width of waterways and tracks in the overview.
	_draw_river(target, atlas, local)
	for path in _shores:
		var shore := atlas * path
		if local and shore[0].distance_to(atlas * _overview(_tile)) > 259.:
			continue
		if local:
			target.draw_colored_polygon(shore.slice(0, -1), Color("208c9e"))
			target.draw_polyline(shore, Color("5fdace"), 1., true)
		else:
			target.draw_circle(shore[0] - Vector2.RIGHT, 1.35, Color("5fdace"), true, -1., true)
	if local:
		# Show the three wooded knolls inside Palm Islands.
		for d in [Vector2(-10, 4), Vector2(13, -3), Vector2(-24, -9)]:
			if not _on_paper(Country.ISLANDS + d):
				continue
			target.draw_circle(
				atlas * _overview(Country.ISLANDS + d), 2.36, Color("638663"), true, -1., true
			)
	var roads := _local_lines() if local else _trails
	for line in roads:
		target.draw_polyline(atlas * line, Color("071625ce"), 3.8 if local else 1.62, true)
	for line in roads:
		target.draw_polyline(atlas * line, Color("f2c485"), 1.75 if local else .89, true)
	for point: Vector2 in Country.LANDMARKS.values():
		if local and not _on_paper(point):
			continue
		var pos := atlas * _overview(point)
		var r := 5.6 if local else 2.2
		target.draw_circle(pos, r + 1., INK, true, -1., true)
		target.draw_circle(pos, r, PAPER, true, -1., true)
		target.draw_circle(pos, r * .53, Color("b24c29"), true, -1., true)
	if not local:
		_draw_pins(target, false)


func _draw_river(target: CanvasItem, atlas: Transform2D, local: bool):
	var start := 0
	var river: PackedVector2Array
	if local:
		var middle := roundi((_tile.y + START_Z) / 3.)
		start = maxi(0, middle - 78)
		# Transform only the section on this sheet, retaining its end caps.
		river = atlas * _river.slice(start, mini(middle + 79, _river.size()))
	else:
		river = atlas * _river
	target.draw_polyline(river, INK, 9. if local else 2.75, true)
	target.draw_polyline(river, Color("5fdace"), 6.8 if local else 1.5, true)
	if local:
		# At walking scale use the real bank widths, including the pools.
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in river.size():
			var z := (i + start) * 3 - START_Z
			var radius: Vector2 = Vector2.RIGHT * _world.half_width(z) * SIDE / LOCAL
			left.append(river[i] - radius)
			right.append(river[i] + radius)
		target.draw_polyline(left, Color("5fdace"), 1.4, true)
		target.draw_polyline(right, Color("5fdace"), 1.4, true)
		right.reverse()
		target.draw_colored_polygon(left + right, Color("1c90a4"))


func _map_point(p: Vector3, local: bool) -> Vector2:
	var xz := Vector2(p.x, p.z)
	return _project(xz) if local else _overview(xz)


# Keep the point on the bearing from the walker, including near a boundary
# where the arrow is no longer in the middle of the map.
func _edge(origin: Vector2, destination: Vector2) -> Vector2:
	var d := destination - origin
	var t := 1.
	for i in 2:
		if not is_zero_approx(d[i]):
			var bound := 18. if d[i] < 0. else SIDE - 18.
			t = minf(t, (bound - origin[i]) / d[i])
	return origin + d * t


# Prefer the true location. Offset colliding badges and draw a thin leader
# to their point, leaving the heading, compass and scale unobstructed.
func _slot(p: Vector2, kind: int, local: bool, occupied: Array[Vector2]) -> Vector2:
	var pad := 18. if local else 12.
	var origin := p.clampf(pad, SIDE - pad)
	for i in 17:
		var q := origin
		if i:
			var a: float = [-2.35, -.79, .79, 2.35, -PI * .5, PI * .5, PI, 0.][kind] + (i - 1) * TAU / 8.
			q += Vector2.from_angle(a) * (22. if i <= 8 else 41.)
			q = q.clampf(pad, SIDE - pad)
		if q.x < 39. and q.y < 42. or (local and q.x < 60. and q.y > 144.):
			continue
		var free := true
		for other in occupied:
			if q.distance_squared_to(other) < (21. * 21. if local else 17. * 17.):
				free = false
				break
		if free:
			return q
	return origin


func _places(local: bool) -> Array[Dictionary]:
	var player := _map_point(_player.position, local)
	var occupied: Array[Vector2] = [player]
	var places: Array[Dictionary] = []
	var bounds := Rect2(10., 10., SIDE - 20., SIDE - 20.)
	var fixed := [CAMP]
	if ledger and not ledger.pushing:
		fixed.append(ledger.cart_at)
	for kind in fixed.size():
		var p := _map_point(fixed[kind], local)
		var distant := local and not bounds.has_point(p)
		var at := _slot(_edge(player, p) if distant else p, kind, local, occupied)
		places.append({"kind": kind, "point": p, "at": at, "distant": distant})
		occupied.append(at)
	for car in patrol_cars:
		var p := _map_point(car.position, local)
		var distant := local and not bounds.has_point(p)
		var at := _slot(_edge(player, p) if distant else p, PATROL, local, occupied)
		places.append({"kind": PATROL, "point": p, "at": at, "distant": distant})
		occupied.append(at)
	if not ledger:
		return places
	if ledger.runs.current >= 0:
		var site: Vector2 = ledger.runs.SITES[ledger.runs.current]
		var point := _map_point(Vector3(site.x, 0., site.y), local)
		var distant := local and not bounds.has_point(point)
		var mark := _slot(_edge(player, point) if distant else point, POST, local, occupied)
		places.append({"kind": POST, "point": point, "at": mark, "distant": distant})
		occupied.append(mark)
	elif ledger.atlas.active >= 0:
		var site: Vector2 = ledger.atlas.current()[1]
		var point := _map_point(Vector3(site.x, 0., site.y), local)
		var distant := local and not bounds.has_point(point)
		var mark := _slot(_edge(player, point) if distant else point, TRAIL, local, occupied)
		places.append({"kind": TRAIL, "point": point, "at": mark, "distant": distant})
		occupied.append(mark)
	elif album:
		var site = album.waypoint(_clock.day)
		if site != null:
			var point := _map_point(Vector3(site.x, 0., site.y), local)
			var distant := local and not bounds.has_point(point)
			var mark := _slot(_edge(player, point) if distant else point, PHOTO, local, occupied)
			places.append({"kind": PHOTO, "point": point, "at": mark, "distant": distant})
			occupied.append(mark)
	# Show a small cross only on the local map. A muted cross means
	# today's refill has already been taken.
	if local:
		for i in ledger.runs.SITES.size():
			if not ledger.runs.stocked(i):
				continue
			var point: Vector2 = _project(ledger.runs.SITES[i])
			if not bounds.has_point(point):
				continue
			var mark := _slot(point, POST, true, occupied)
			places.append({"kind": POST, "point": point, "at": mark, "distant": false,
				"refill": ledger.runs.last_visit[i] < _clock.day})
			occupied.append(mark)
	if ledger.flag != null:
		var point := _map_point(ledger.flag, local)
		var distant := local and not bounds.has_point(point)
		var mark := _slot(_edge(player, point) if distant else point, FLAG, local, occupied)
		places.append({"kind": FLAG, "point": point, "at": mark, "distant": distant})
		occupied.append(mark)
	# One diamond per small patch. Do not scan residents or re-bake terrain.
	var patches := {}
	for t in ledger.tracks:
		if not t.ready or t.get("loaded", false) or ledger.dragging == t.item.id or ledger.falling.has(t.item.id):
			continue
		var p := _map_point(t.at, local)
		if not bounds.has_point(p):
			continue
		var key := Vector2i((p / 11.).round())
		if patches.has(key):
			patches[key].multiple = true
			continue
		var pin := {"kind": FIELD, "point": p, "at": _slot(p, FIELD, local, occupied),
			"distant": false, "multiple": false}
		places.append(pin)
		patches[key] = pin
	return places


func _draw_run() -> void:
	if _mapped_run < 0:
		return
	var route: PackedVector2Array = ledger.runs.route(_world)
	for i in route.size():
		route[i] = _overview(route[i]) * ZOOM
	_freight.draw_polyline(route, INK, 4., true)
	_freight.draw_polyline(route, JADE, 2.5, true)


func _draw_pins(c: CanvasItem, local: bool) -> void:
	for note in notes:
		var p := _map_point(Vector3(note.x, 0., note.z), local)
		if not Rect2(6., 12., SIDE - 12., SIDE - 18.).has_point(p):
			continue
		var dot := p + Vector2.UP * 6.
		var rose := Color("ff94ad")
		c.draw_line(dot, p, INK, 5., true)
		c.draw_line(dot, p, rose, 2., true)
		c.draw_circle(dot, 5., INK, true, -1., true)
		c.draw_circle(dot, 3.6, rose, true, -1., true)
		c.draw_circle(dot, 1.5, INK, true, -1., true)
	var places := _places(local)
	for pin in places:
		if not pin.distant and pin.at.distance_squared_to(pin.point) > 16.:
			c.draw_line(pin.point, pin.at, INK, 3., true)
			c.draw_line(pin.point, pin.at, BRASS, 1., true)
	for pin in places:
		var at: Vector2 = pin.at
		if pin.kind == FIELD:
			if pin.multiple:
				_diamond(c, at + Vector2(4, -2))
			_diamond(c, at)
			continue
		var tint := GOLD if pin.kind in [PHOTO, PATROL] else (JADE if pin.kind in [CART, POST] else PAPER)
		if pin.kind == TRAIL:
			tint = Color("ffa87f")
		if pin.has("refill"):
			var cross := JADE if pin.refill else Color("a4a698")
			c.draw_circle(at, 7., INK, true, -1, true)
			c.draw_rect(Rect2(at - Vector2(1.5, 5), Vector2(3, 10)), cross)
			c.draw_rect(Rect2(at - Vector2(5, 1.5), Vector2(10, 3)), cross)
			continue
		if pin.distant:
			var out := _map_point(_player.position, true).direction_to(pin.point)
			var side := out.orthogonal() * 6.
			c.draw_colored_polygon([at + out * 14., at + side, at - side], INK)
			c.draw_colored_polygon([at + out * 13., at + side * .8, at - side * .8], tint)
		if pin.kind == PATROL:
			draw_patrol_car(c, at)
			continue
		c.draw_circle(at, 8., INK, true, -1, true)
		c.draw_circle(at, 8., tint, false, 1., true)
		if pin.kind == TRAIL:
			c.draw_colored_polygon([at + Vector2(-6,4), at + Vector2(0,-6), at + Vector2(6,4)], tint)
			c.draw_circle(at + Vector2(0,1), 1.5, INK)
		elif pin.kind == POST:
			c.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), JADE)
			c.draw_rect(Rect2(at - Vector2(1, 5), Vector2(2, 10)), INK)
			c.draw_rect(Rect2(at - Vector2(5, 2), Vector2(10, 2)), INK)
		elif pin.kind == PHOTO:
			c.draw_rect(Rect2(at + Vector2(-5, -3), Vector2(10, 7)), GOLD)
			c.draw_rect(Rect2(at + Vector2(-3, -5), Vector2(4, 3)), GOLD)
			c.draw_circle(at, 2.35, INK, true, -1, true)
		elif pin.kind == FLAG:
			c.draw_line(at + Vector2(-3, -5), at + Vector2(-3, 5), PAPER, 1.5, true)
			c.draw_colored_polygon([at + Vector2(-3, -5), at + Vector2(6, -2), at + Vector2(-3, 1)], Color("ff855f"))
		elif pin.kind == HOME:
			c.draw_rect(Rect2(at + Vector2(-4, -1), Vector2(8, 5)), PAPER)
			c.draw_rect(Rect2(at + Vector2(-1, 1), Vector2(2, 3)), INK)
			c.draw_colored_polygon([at + Vector2(-6, 0), at + Vector2(0, -5), at + Vector2(6, 0)], GOLD)
		else:
			c.draw_colored_polygon([at + Vector2(-5, -3), at + Vector2(3, -3),
				at + Vector2(2, 1), at + Vector2(-3, 1)], JADE)
			c.draw_line(at + Vector2(1, 1), at + Vector2(6, -2), JADE, 1.6, true)
			c.draw_line(at + Vector2(1, 1), at + Vector2(3, 4), JADE, 1.5, true)
			c.draw_circle(at + Vector2(-3, 3), 1.8, PAPER, true, -1., true)


# A front-facing car inside a shield. Share the silhouette at all three scales.
static func draw_patrol_car(c: CanvasItem, at: Vector2, factor := 1.) -> void:
	var shield := PackedVector2Array()
	for offset: Vector2 in [Vector2(0,-9), Vector2(8,-7), Vector2(8,1), Vector2(6,6),
			Vector2(0,10), Vector2(-6,6), Vector2(-8,1), Vector2(-8,-7), Vector2(0,-9)]:
		shield.append(at + offset * factor)
	c.draw_polyline(shield, INK, 4. * factor, true)
	c.draw_colored_polygon(shield.slice(0, -1), Color("096043"))
	c.draw_polyline(shield, GOLD, 1.55 * factor, true)
	c.draw_rect(Rect2(at + Vector2(-5,-1) * factor, Vector2(10,4) * factor), PAPER)
	c.draw_polyline([at + Vector2(-4,0)*factor, at + Vector2(-3,-4)*factor,
		at + Vector2(3,-4)*factor, at + Vector2(4,0)*factor], PAPER, 1.5 * factor, true)
	for side in [-1., 1.]:
		c.draw_circle(at + Vector2(3.3 * side, 1.) * factor, factor, INK)
		c.draw_line(at + Vector2(3.5 * side, 2.) * factor, at + Vector2(3.5 * side, 4.) * factor,
			PAPER, 1.8 * factor)


func _diamond(c: CanvasItem, at: Vector2) -> void:
	var d := PackedVector2Array([at + Vector2.UP * 5., at + Vector2.RIGHT * 4.,
		at + Vector2.DOWN * 5., at + Vector2.LEFT * 4., at + Vector2.UP * 5.])
	c.draw_polyline(d, INK, 3.3, true)
	c.draw_colored_polygon(d.slice(0, 4), GOLD)
	c.draw_circle(at, 1.3, INK, true, -1., true)


func _local_lines() -> Array[PackedVector2Array]:
	var clipped: Array[PackedVector2Array] = []
	var extent := Vector2.ONE * (SIDE * 244. / METRES)
	var box := Rect2(_overview(_tile) - extent, extent * 2.)
	for line in _trails:
		var first := -1
		for i in line.size():
			if box.has_point(line[i]):
				if first < 0:
					first = i
			elif first >= 0:
				if i > first + 1:
					clipped.append(line.slice(first, i))
				first = -1
		if first >= 0 and first + 1 < line.size():
			clipped.append(line.slice(first))
	return clipped


func _draw_rim() -> void:
	_rim.draw_polyline(_frame(2.5), INK, 6.0, true)
	_rim.draw_polyline(_frame(2.5), BRASS, 1.25, true)
	_rim.draw_circle(Vector2(18, 22), 13., Color("041726b0"), true, -1, true)
	_rim.draw_string(ThemeDB.fallback_font, Vector2(14, 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
	_rim.draw_colored_polygon([Vector2(18, 21), Vector2(22, 32), Vector2(18, 29), Vector2(14, 32)], PAPER)
	var a := Vector2(12, 173)
	var b := a + Vector2(50. * SIDE / LOCAL, 0.)
	var ruler := PackedVector2Array([a + Vector2.UP * 4., a, b, b + Vector2.UP * 4.])
	_rim.draw_rect(Rect2(7, 153, 44, 26), Color("041726aa"))
	_rim.draw_polyline(ruler, PAPER, 1.5, true)
	_rim.draw_string(
		ThemeDB.fallback_font, Vector2(12, 167), "50 m", HORIZONTAL_ALIGNMENT_CENTER, b.x - a.x, 11, PAPER
	)


func _draw_player() -> void:
	var points := PackedVector2Array(
		[Vector2(0, -9.5), Vector2(6.5, 6.5), Vector2(0, 4), Vector2(-6.5, 6.5), Vector2(0, -9.5)]
	)
	_marker.draw_circle(Vector2.ZERO, 9, Color("021c2cbd"), true, -1, true)
	_marker.draw_polyline(points, INK, 4.0, true)
	_marker.draw_colored_polygon(points.slice(0, 4), Color("ff714e"))
	_marker.draw_polyline(points, Color("fff8df"), 1.55, true)
