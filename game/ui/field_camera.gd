extends "res://ui/field_panel.gd"
## The viewfinder uses the walker's real camera. The only framebuffer
## readback is the instant the player presses the shutter.
const Album := preload("res://fieldwork.gd")
const LENSES := Album.LENSES
var session
var album: Album
var raised := false
var _fov := 67.
var _lens := 0
var _delay := 0.
var _show_task := false
var _shutter := false
var _image: ImageTexture
var _feedback := ""
var _hold := 0.
var _subject := ""
var _bearing := INF
var last_print := -1
var _job := Album.FREE
var _hint := ""
var _preview_time := 0.
var _river := Trade.River.new()


func setup(owner_session) -> void:
	session = owner_session
	album = session.saves.album
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	set_process_input(false)
	hide()


func toggle() -> void:
	if raised:
		lower()
		return
	if session.haul.busy() or session._using_supply or session.world.player.flying:
		session.panel.notice("Stand on foot with your hands free to use the camera")
		return
	session._cancel_focus()
	raised = true
	_delay = 0.
	_fov = session.world.player.camera.fov
	_lens = 0
	session.encounter.art.show_gear(0, 0)
	session.world.player.body.hide()
	_preview_time = 0.
	_hold = 0.
	_image = null
	last_print = -1
	set_process_input(true)
	session.panel.queue_redraw()
	queue_redraw()


func lower() -> void:
	if not raised:
		return
	raised = false
	_shutter = false
	_hold = 0.
	_image = null
	session.world.player.camera.fov = _fov
	session.world.player.body.visible = not session.world.player.flying
	session.encounter.refresh()
	set_process_input(false)
	session.panel.queue_redraw()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
				get_viewport().set_input_as_handled()


func zoom(step: int) -> void:
	_lens = clampi(_lens + step, 0, album.lens_limit())
	session.world.player.camera.fov = rad_to_deg(2. * atan(tan(deg_to_rad(_fov * .5)) / LENSES[_lens]))
	_preview_time = 0.
	queue_redraw()


func snap() -> void:
	if raised and _delay <= 0.:
		_shutter = true


func _position() -> Vector2:
	var p: Vector3 = session.world.player.position
	return Vector2(p.x, p.z)


func _frame() -> void:
	var world = session.world
	var player = world.player
	var clock = world.clock
	var species := -1
	var river := -1
	_subject = ""
	var animal = session.encounter.target(1., true)
	if animal:
		species = animal.kind
		_subject = Album.H.NAMES[species]
	else:
		var giant = _river._visible_giant(player.camera, world.river_life.active)
		if giant:
			river = Trade.River.HIPPO if giant.hippo else Trade.River.NILE
		else:
			river = world.shoals.observe(player.camera)
		if river >= 0:
			_subject = Trade.River.NAMES[river]
	_job = album.match_frame(clock.day, _position(), clock.hour, world.weather.rain,
		player.camera.position.y <= player.LOW + .06, species, river == Trade.River.HIPPO, LENSES[_lens], river)


func invalidate() -> void:
	_preview_time = 0.
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	var elapsed := dt / Engine.time_scale
	_delay = maxf(0., _delay - elapsed)
	var covered: bool = session._modal != null or session.panel.trading or session.world.inventory.visible
	var runs = session.ledger.runs
	var atlas = session.ledger.get("atlas")
	var photo_task: bool = album.pinned >= 0 and (not atlas or atlas.active < 0)
	var task: bool = not covered and (photo_task or runs.current >= 0) and session.world.minimap.visible and not session.encounter.aiming
	if _show_task != task:
		_show_task = task
		queue_redraw()
	if covered or (not raised and not task):
		return
	if _hold > 0.:
		_hold = maxf(0., _hold - elapsed)
		if _hold == 0.:
			_image = null
			queue_redraw()
	_preview_time -= elapsed
	if _preview_time > 0. and not _shutter:
		return
	_preview_time = .12 if raised else .25
	var world = session.world
	var here := _position()
	var day: int = world.clock.day
	var next := album.hint(album.pinned, day, here, world.clock.hour, world.weather.rain, LENSES[_lens])
	var arrow := INF
	var site = album.waypoint(day)
	if not raised and runs.current >= 0:
		site = runs.SITES[runs.current]
		var label: String = runs.NAMES[runs.current]
		if not session.ledger.pushing and not session.haul.near_cart():
			label = "Wheelbarrow"
			var cart: Vector3 = session.ledger.cart_at
			site = Vector2(cart.x, cart.z)
		next = "%s   ·   %d m" % [label, ceili(here.distance_to(site))]
		if session._at_destination():
			next = "F  Deliver here"
			site = null
	elif album.pending(album.pinned):
		if session.nearby():
			next = "Enter to stow" if raised else "F  File photos"
		else:
			var desk: Vector3 = session.Desk.CENTRE
			site = Vector2(desk.x, desk.z)
			next = "Trading desk   ·   %d m" % ceili(here.distance_to(site))
	elif album.pinned == Album.POD and site != null:
		# Reed Pool is a lead, not a restriction on where a hippo counts.
		if here.distance_to(site) > 34.:
			next = "Reed Pool   ·   %d m" % ceili(here.distance_to(site))
		else:
			site = null
	elif album.at_site(album.pinned, day, here):
		site = null
	if site != null:
		var delta: Vector2 = site - here
		arrow = snappedf(atan2(delta.x, -delta.y) + world.player.rotation.y, TAU / 32.)
	if next != _hint or arrow != _bearing or raised:
		_bearing = arrow
		_hint = next
		queue_redraw()
	if raised:
		_frame()
		if _shutter:
			_shutter = false
			_expose()


func _expose() -> void:
	var viewport := get_viewport()
	if DisplayServer.get_name() == "headless":
		return
	var clock = session.world.clock
	var day: int = clock.day
	var hour: float = clock.hour
	var id := _job
	var caption := _subject
	var mask := viewport.canvas_cull_mask
	_delay = .48
	# Don't toggle player preferences or save a hidden map. Omit the whole
	# canvas for one frame, including HUD, goggles and the viewfinder itself.
	viewport.canvas_cull_mask = 0
	await RenderingServer.frame_post_draw
	viewport.canvas_cull_mask = mask
	var jpeg := Album.develop(viewport.get_texture().get_image(), id)
	if jpeg.is_empty():
		_feedback = "Photo unavailable"
		_hold = 2.
		queue_redraw()
		return
	album.keep(id, day, hour, caption, jpeg)
	last_print = id
	_image = album.texture(id)
	_feedback = "Free frame saved" if id == Album.FREE else Album.TITLES[id] + "   ·   Return to the desk"
	if not session.save():
		_feedback = "Photo in memory only   ·   Storage full"
	_hold = 2.5
	_preview_time = 0.
	queue_redraw()


func _draw() -> void:
	if not session or not session.active or session._modal or session.panel.trading or session.world.inventory.visible:
		return
	if raised:
		_viewfinder()
	elif _show_task:
		_task()


func _task() -> void:
	var m = session.world.minimap
	var id := album.pinned
	var hauling: bool = session.ledger.runs.current >= 0
	if not hauling and id < 0:
		return
	var at: Vector2 = m.position + m.scale * Vector2(0, 244)
	draw_set_transform(at, 0., m.scale)
	_panel(Rect2(-12, 0, 202, 77), Color("06192be6"), Color("ac9068"), 8.)
	var caption: String = "Supply run" if hauling else Album.TITLES[id]
	if not hauling and album.pending(id):
		caption = "Print ready   +%d cr" % album.due()
	_text(Vector2(-5, 21), caption, 15, GOLD, 188)
	if _bearing == INF:
		_text(Vector2(-5, 43), _hint, 14, PAPER, 188)
	else:
		var span := minf(166., ThemeDB.fallback_font.get_string_size(_hint, 0, -1, 14).x)
		_compass(Vector2(79. - span * .5, 38.), AQUA if hauling else GOLD)
		_text(Vector2(99. - span * .5, 43), _hint, 14, PAPER, span)
	var tip := "Z  Cart    F  Deliver" if hauling else "Enter  Camera    I then F  Jobs"
	if not hauling and album.pending(id):
		tip = "R  Return to camp" if not session.nearby() else "I then F  Album"
	_text(Vector2(-5, 64), tip, 13, AQUA, 188)


# Use geometry for the bearing. The Web fallback font lacks arrow glyphs.
func _compass(at: Vector2, tint: Color) -> void:
	var front := Vector2.UP.rotated(_bearing)
	var side := front.orthogonal()
	draw_colored_polygon([at + front * 8., at - front * 6. + side * 5., at - front * 3.,
		at - front * 6. - side * 5.], tint)


func _viewfinder() -> void:
	var center := size * .5
	var bounds := Vector2(Album.SIZE)
	bounds *= minf(size.x / bounds.x, size.y / bounds.y)
	var corner := center - bounds * .5
	var backdrop := Color("041620d9")
	for rect in [Rect2(0, 0, size.x, corner.y), Rect2(0, size.y - corner.y, size.x, corner.y),
			Rect2(0, corner.y, corner.x, bounds.y), Rect2(size.x - corner.x, corner.y, corner.x, bounds.y)]:
		draw_rect(rect, backdrop)
	var color := AQUA if _job != Album.FREE else PAPER
	for sign_x in [-1., 1.]:
		for sign_y in [-1., 1.]:
			var p: Vector2 = center + (bounds * .5 - Vector2.ONE * 24.) * Vector2(sign_x, sign_y)
			var edges := PackedVector2Array([p - Vector2(sign_x * 45., 0.), p, p - Vector2(0., sign_y * 45.)])
			draw_polyline(edges, INK, 5., true)
			draw_polyline(edges, color, 2., true)
			var a := center + Vector2(sign_x * 42., sign_y * 34.)
			var notch := PackedVector2Array([a - Vector2(sign_x * 12., 0.), a, a - Vector2(0., sign_y * 12.)])
			draw_polyline(notch, INK, 4., true)
			draw_polyline(notch, color, 2., true)
	draw_circle(center, 2.5, INK)
	draw_circle(center, 1.5, color)
	var top := center - Vector2(0., bounds.y * .5 - 51.)
	if _hold > 0.:
		_strip(top, _feedback, GOLD)
		if _image:
			var box := Rect2(top + Vector2(-104, 32), Vector2(208, 117))
			draw_rect(box.grow(5), PAPER)
			draw_texture_rect(_image, box, false)
	else:
		var job: String = "Ready   ·   " + Album.TITLES[_job] if _job != Album.FREE else _hint
		if _job == Album.FREE and album.pinned >= Album.DAWN and album.available(album.pinned, session.world.clock.day) and album.used(_subject):
			job = "Already in this set   ·   Find a different species"
		_strip(top, "ITURI     /     %.1f×     ·     %s" % [LENSES[_lens], job], color, _job == Album.FREE and _bearing != INF)
	if _subject:
		_strip(center + Vector2(0, 76), _subject, AQUA)
	var action := "Click  Photo      Scroll or arrows  Zoom      F  Fieldwork      Enter  Stow"
	_strip(center + Vector2(0, bounds.y * .5 - 51.), action, PAPER)


func _strip(at: Vector2, label: String, tint: Color, compass := false) -> void:
	var pad := 22. if compass else 0.
	var width := ThemeDB.fallback_font.get_string_size(label, 0, -1, 17).x + 36. + pad
	_panel(Rect2(at - Vector2(width * .5, 21.), Vector2(width, 42.)), Color("061926e0"), BRASS)
	if compass:
		_compass(at + Vector2(-width * .5 + 24., 0.), GOLD)
	_text(at + Vector2(-width * .5 + pad, 6), label, 17, tint, width - pad)
