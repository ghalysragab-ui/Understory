extends "res://ui/field_panel.gd"
signal dismissed
signal changed
const Atlas := preload("res://atlas.gd")
const Paint := preload("res://gear_finishes.gd")
const FONT := preload("res://ui/Cinzel.ttf")
const PAGE := Vector2(960, 608)
const CHAPTERS := ceili(Atlas.CAP / 10.)
const CLOSE := Rect2(896, 18, 42, 42)
const TRAILS := Rect2(544, 18, 148, 42)
const LEVELS := Rect2(701, 18, 164, 42)
const APPLY := Rect2(690, 529, 222, 48)
const RULE := Color("35646c")
const SEA := Color("123743")
const PEACH := Color("ffa87f")
enum { EXIT = 10, ROUTES, REWARDS, ACTION, CHAPTER }
var book: Trade
var atlas: Atlas
var clock
var current := 0
var levels := false
var spread := 0
var _origin := Vector2.ZERO
var _zoom := 1.
var _hover := -1
var _day := -1
var _paid := 0


func _ready() -> void:
	hide()
	set_process_input(false)
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 100
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	var density := maxf(.1, get_viewport().get_screen_transform().get_scale().x)
	_zoom = maxf(.01, minf(clampf(1. / density, 1., 2.),
		minf((size.x - 32.) / PAGE.x, (size.y - 32.) / PAGE.y)))
	_origin = ((size - PAGE * _zoom) * .5).round()
	queue_redraw()


func open(ledger: Trade, forest_clock) -> void:
	book = ledger
	atlas = book.atlas
	clock = forest_clock
	_day = clock.day
	_paid = 0
	levels = false
	_hover = -1
	spread = floori((book.level() - 1) / 10.)
	current = maxi(0, atlas.active)
	if atlas.active < 0:
		for i in Atlas.ROUTES.size():
			if not atlas.done(i) and atlas.eligible(i, _day):
				current = i
				break
	mouse_default_cursor_shape = CURSOR_ARROW
	show()
	set_process_input(true)
	set_process(true)
	_fit()


func _process(_dt: float) -> void:
	if _day != clock.day:
		_day = clock.day
		queue_redraw()


func _close() -> void:
	hide()
	set_process_input(false)
	set_process(false)
	dismissed.emit()


func _row(i: int) -> Rect2:
	return Rect2(24, 132 + 54*i, 307, 48)


func _chapter(i: int) -> Rect2:
	var pitch := 560. / CHAPTERS
	return Rect2(373 + i*pitch, 110, pitch - 6., 36)


func _hit(p: Vector2) -> int:
	if CLOSE.has_point(p): return EXIT
	if TRAILS.has_point(p): return ROUTES
	if LEVELS.has_point(p): return REWARDS
	if APPLY.has_point(p): return ACTION
	if levels:
		for i in CHAPTERS:
			if _chapter(i).has_point(p):
				return CHAPTER + i
	else:
		for i in Atlas.ROUTES.size():
			if _row(i).has_point(p):
				return i
	return -1


func _activate(id: int) -> void:
	match id:
		EXIT:
			_close()
			return
		ROUTES, REWARDS:
			levels = id == REWARDS
		ACTION:
			if levels:
				var amount := book.claim_levels()
				if amount:
					_paid = amount
					changed.emit()
			elif atlas.select(-1 if current == atlas.active else current, clock.day):
				changed.emit()
				if atlas.active >= 0:
					_close()
					return
		_:
			if id >= CHAPTER:
				spread = id - CHAPTER
			elif id >= 0 and id < Atlas.ROUTES.size():
				current = id
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed:
		var k: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			var direction := -1 if k in [KEY_UP, KEY_LEFT] else 1
			if levels:
				spread = posmod(spread + direction, CHAPTERS)
			else:
				current = posmod(current + direction, Atlas.ROUTES.size())
			_hover = -1
			queue_redraw()
		elif not event.echo:
			match k:
				KEY_TAB: _activate(ROUTES if levels else REWARDS)
				KEY_ENTER, KEY_KP_ENTER: _activate(ACTION)
				KEY_ESCAPE, KEY_F1, KEY_A: _close()
	elif event is InputEventMouse:
		var id := _hit((event.position - _origin) / _zoom)
		if id != _hover:
			_hover = id
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if id >= 0 else CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_activate(id)


func _button(rect: Rect2, id: int, label: String, lit := false, enabled := true) -> void:
	var hot := _hover == id and enabled
	var ink := INK if lit else (PAPER if enabled else MUTED)
	_panel(rect, (GOLD if hot else AQUA) if lit else (Color("245160") if hot else INK),
		GOLD if hot else (AQUA if lit else RULE), 6., 1.4 if hot else 1.)
	_text(rect.position + Vector2(0, rect.size.y*.5+5.5), label, 16, ink, rect.size.x)


func _draw() -> void:
	if not visible or not atlas:
		return
	draw_rect(Rect2(Vector2.ZERO,size), Color("020d1bc7"))
	draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	var frame := Rect2(Vector2.ZERO, PAGE)
	_panel(frame.grow(7), Color("03101dbd"), Color.TRANSPARENT, 22)
	_panel(frame, Color("092233"), BRASS, 17., 1.6)
	_panel(Rect2(2, 2, 956, 74), SEA, Color.TRANSPARENT, 15)
	var c := Vector2(55,39)
	draw_arc(c, 23., 0., TAU, 64, BRASS, 1.4, true)
	for i in 8:
		var axis := Vector2.UP.rotated(i * TAU/8.)
		draw_line(c + axis*18., c + axis*22., BRASS, 1.5, true)
	var dir := Vector2.UP.rotated(.51)
	for sign_x in [1,-1]:
		draw_colored_polygon([c + sign_x*dir*18., c + dir.orthogonal()*6.,
			c - dir.orthogonal()*6.], GOLD if sign_x == 1 else AQUA)
	draw_circle(c, 3., INK, true, -1., true)
	draw_string(FONT, Vector2(92,51), "Field atlas", 0, -1, 31, PAPER)
	var lv := book.level()
	_text(Vector2(326,34), "LEVEL %d    /    %d XP" % [lv, book.xp], 14, BRASS)
	_text(Vector2(326,56), Atlas.TITLES[Atlas.rank(lv)], 17, AQUA)
	_button(TRAILS, ROUTES, "Trails   %d / 8" % atlas.count(), not levels)
	var pay := atlas.due(lv)
	_button(LEVELS, REWARDS, "Levels   +%d cr" % pay if pay else "Levels   %d / %d" % [lv, Atlas.CAP], levels)
	_button(CLOSE, EXIT, "X")
	if levels:
		_levels(lv, pay)
	else:
		_trails()


func _trails() -> void:
	_text(Vector2(27,113), "ITURI    /    WALKING ROUTES", 15, BRASS)
	for i in Atlas.ROUTES.size():
		var rect := _row(i)
		var selected := i == current
		var unlocked: bool = atlas.count() >= Atlas.REQUIRED[i]
		_panel(rect, Color("184849") if selected else INK,
			GOLD if _hover == i else (AQUA if selected else RULE), 6., 1.6 if selected else 1.)
		var a := rect.position + Vector2(14,30)
		_text(a, "%02d" % (i+1), 14, GOLD if selected else BRASS)
		_text(a + Vector2(34,0), Atlas.ROUTES[i], 16, PAPER if unlocked else MUTED)
		var state := "%d / %d" % [atlas.step[i], Atlas.STOPS[i].size()]
		if not unlocked:
			state = "Locked"
		elif atlas.active == i:
			state = "On trail"
		elif atlas.done(i) and atlas.step[i] == 0:
			state = "Done"
		_text(a + Vector2(213,0), state, 13, PEACH if atlas.active == i else (AQUA if atlas.done(i) else MUTED), 66)
	_text(Vector2(25,588), "Arrows   Select      Tab   Levels      Esc   Close", 14, MUTED)
	_panel(Rect2(351,94,585,502), INK, RULE, 10)
	_panorama(current)
	draw_string(FONT, Vector2(375,278), Atlas.ROUTES[current], 0, -1, 28, PAPER)
	var pay := atlas.reward(current, Atlas.PAY)
	var xp := atlas.reward(current, Atlas.XP)
	_text(Vector2(699,276), "+%d XP    /    %d cr" % [xp,pay], 16, GOLD, 219)
	_text(Vector2(376,307), Atlas.DESCRIPTION[current], 16, MUTED)
	var stops: Array = Atlas.STOPS[current]
	draw_line(Vector2(395,347), Vector2(395,347 + 40*(stops.size()-1)), RULE, 2., true)
	for j in stops.size():
		var at := Vector2(395,347 + j*40)
		var color := AQUA if j < atlas.step[current] else (PEACH if j == atlas.step[current] else MUTED)
		draw_circle(at, 13, SEA, true, -1, true)
		draw_arc(at, 13, 0., TAU, 36, color, 1.3, true)
		_text(at + Vector2(-13,5), str(j+1), 14, color, 26)
		_text(at + Vector2(27,6), stops[j][0], 17, PAPER)
		var action: int = stops[j][2]
		_text(at + Vector2(249,5), "Recorded" if j < atlas.step[current] else Atlas.ACTION[action], 15, color)
		_text(at + Vector2(456,5), "%s m" % str(stops[j][3]).trim_suffix(".0"), 14, MUTED, 54)
	draw_line(Vector2(375,504), Vector2(912,504), RULE)
	var caption := "Pause trail" if current == atlas.active else ("Resume trail" if atlas.step[current] else "Start trail")
	var hint := "Follow the coral marker."
	var tip := "Stand still inside each radius."
	if atlas.count() < Atlas.REQUIRED[current]:
		hint = "Finish %d different trails to open." % Atlas.REQUIRED[current]
		tip = "Choose any unlocked route."
		caption = "Locked"
	elif atlas.last_day[current] >= _day:
		hint = "Walk completed today."
		tip = "Return on the next forest day."
		caption = "Completed"
	elif book.runs.current >= 0:
		hint = "Supply run in progress."
		tip = "The trail resumes after delivery."
	elif atlas.done(current):
		hint = "Repeat walk   /   40% reward"
		tip = "Once per forest day."
	elif current == atlas.active:
		hint = "On trail   /   Progress saved"
		tip = "Pause to switch back to photo jobs."
	_text(Vector2(377,546), hint, 16, AQUA)
	_text(Vector2(377,571), tip, 15, MUTED)
	var allowed := atlas.eligible(current, _day) or current == atlas.active
	_button(APPLY, ACTION, "Enter    " + caption if allowed else caption, allowed, allowed)


func _levels(lv: int, due: int) -> void:
	_panel(Rect2(24,96,309,485), INK, RULE, 10)
	_text(Vector2(43,131), "EXPEDITION RANK   /   %02d" % (Atlas.rank(lv)+1), 14, BRASS)
	draw_string(FONT, Vector2(43,175), Atlas.TITLES[Atlas.rank(lv)], 0, -1, 25, PAPER)
	var threshold := book.next_xp()
	var previous := Trade._threshold(lv-1)
	var ratio := float(book.xp - previous) / (threshold - previous) if threshold else 1.
	draw_rect(Rect2(45,199,267,8), SEA)
	draw_rect(Rect2(45,199,267*ratio,8), AQUA)
	_text(Vector2(45,235), "%d XP to level %d" % [threshold - book.xp, lv + 1] if threshold else "Highest level reached", 16, AQUA)
	for i in Atlas.RANKS.size():
		var at := Vector2(46,263 + i*22)
		var color := GOLD if i == Atlas.rank(lv) else (AQUA if lv >= Atlas.RANKS[i] else MUTED)
		_text(at, "%02d" % Atlas.RANKS[i], 14, color)
		_text(at + Vector2(43,0), Atlas.TITLES[i], 16, color)
	_text(Vector2(43,563), "Tab   Trails          Esc   Close", 15, MUTED)
	for i in CHAPTERS:
		_button(_chapter(i), CHAPTER+i, "%d–%d" % [i*10+1,mini(i*10+10, Atlas.CAP)], i == spread)
	var rows := mini(10, Atlas.CAP - spread*10)
	for i in rows:
		var n := spread*10+i+1
		var y := 179 + 33*i
		var color := AQUA if n <= lv else MUTED
		if n == lv or i%2 == 0:
			draw_rect(Rect2(373,y-22,554,31), Color("184849") if n == lv else INK)
		var status := "Claimed" if n <= atlas.claimed else ("Ready" if n <= lv else "Locked")
		_text(Vector2(385,y), "Lv %d" % n, 15, GOLD if n == lv else color)
		_text(Vector2(451,y), "%d XP" % Trade._threshold(n-1), 14, color)
		var label := "Field credit"
		if n <= Trade.CARRY_CAP:
			label = "%d kg capacity" % Trade.carry_kg(n)
		if n in Atlas.POCKETS:
			label = "+2 bag slots"
		var paint := Paint.LEVELS.find(n)
		if paint >= 3:
			label = Paint.NAMES[paint] + " finish"
			for j in 3:
				draw_circle(Vector2(545+8*j,y-5), 4., Paint.SWATCHES[paint][j], true, -1., true)
		var gear := Trade.unlock_at(n)
		if gear > 0:
			_badge(gear, Vector2(554,y-5), .48)
			label = Trade.NAMES[gear]
			if n <= Trade.CARRY_CAP:
				_text(Vector2(677,y), "%d kg" % Trade.carry_kg(n), 13, color, 58)
		_text(Vector2(574,y), label, 15, GOLD if gear > 0 else (PAPER if n <= lv else MUTED))
		_text(Vector2(735,y), "%d cr" % Atlas.grant(n) if n > 1 else "Start", 15, GOLD, 73)
		_text(Vector2(821,y), status if n > 1 else "Base", 14, color, 93)
	if rows <= 5:
		# The final chapter leaves room for the print of the last trail.
		draw_set_transform(_origin + Vector2(6, 251) * _zoom, 0., Vector2.ONE * _zoom)
		_panorama(Atlas.ROUTES.size() - 1)
		draw_set_transform(_origin, 0., Vector2.ONE * _zoom)
	draw_line(Vector2(373,507), Vector2(927,507), RULE)
	_text(Vector2(375,547), "Balance    %d cr" % book.credits, 17, GOLD)
	_text(Vector2(375,572), "+%d cr collected" % _paid if _paid else "New gear unlocks at the trading desk.", 15, AQUA)
	_button(APPLY, ACTION, "Claim all     +%d cr" % due if due else "All credits claimed", due > 0, due > 0)


func _panorama(id: int) -> void:
	# A small screen print. Each trail has its own sun position and palette.
	var night := id in [2,5,6]
	var sky: Color = [Color("bc6460"),Color("407aa1"),Color("382c72"),Color("934464"),
		Color("176f75"),Color("12396c"),Color("502e73"),Color("be6358")][id]
	var glow := Color("5fbac9") if night else Color("ffcf84")
	var origin := Vector2(367,109)
	for j in 30:
		draw_rect(Rect2(origin+Vector2(0,4*j),Vector2(553,4.5)), sky.lerp(glow,j/24.))
	var sun := origin + Vector2(186 + 27*id,47)
	for i in 5:
		draw_circle(sun, 45 - i*5, Color(glow,.11), true, -1., true)
	draw_circle(sun,22, Color("cdfcf0") if night else PAPER, true,-1.,true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 308 + id
	for i in 31:
		var p := origin+Vector2(rng.randf_range(5,548),rng.randf_range(6,50))
		if night:
			draw_circle(p, rng.randf_range(.5,1.45), GOLD)
		else:
			draw_line(p, p + Vector2(minf(920-p.x, rng.randf_range(8,58)),0), Color(PAPER,.19),1.5,true)
	for layer in 3:
		var ink: Color = [sky.lerp(SEA,.35), Color("20535e"), Color("0d3540")][layer]
		var ridge := PackedVector2Array([origin + Vector2(0,94)])
		for i in range(80):
			var x := i * 7.
			var y := 56. + 12*layer + sin(i*.19 + id + layer*3)*10. + sin(i*.53)*4.
			var p := origin + Vector2(x,y)
			ridge.append(p)
			if i > 1 and i < 78:
				draw_circle(p, rng.randf_range(5.,10.), ink, true,-1.,true)
		ridge.append(origin + Vector2(553,94))
		draw_colored_polygon(ridge, ink)
	draw_rect(Rect2(origin+Vector2(0,93),Vector2(553,27)),Color("2c7882"))
	for i in 52:
		var p := Vector2(sun.x + rng.randf_range(-46,46),origin.y + rng.randf_range(94,119))
		draw_line(p,p+Vector2(rng.randf_range(4,26),0),Color(glow,rng.randf_range(.2,.9)),1.3,true)
	for side in [-1,1]:
		var base := origin+Vector2(0 if side == 1 else 553,120)
		var width := rng.randf_range(104,171)
		draw_colored_polygon([base,base+Vector2(0,-54),base+Vector2(width*.46*side,-23),base+Vector2(width*side,-15),base+Vector2(width*side*1.48,0)], INK)
		for i in 9:
			var foot := base+Vector2(side*(15+i*13),-21)
			var crown := foot + Vector2(rng.randf_range(-7.,7.),-rng.randf_range(30,68)+i*2.)
			draw_line(foot,crown,INK,3.,true)
			for j in 6:
				var branch := Vector2.from_angle(j*PI/5.-PI)*rng.randf_range(10,17)
				draw_colored_polygon([crown,crown+branch*.6+Vector2(0,-5),crown+branch+Vector2(0,3),crown+branch*.4+Vector2(0,2)],INK)
