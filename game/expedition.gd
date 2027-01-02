extends Node
## The playable session lives beside the forest. Tests and captures that
## instantiate walk.tscn directly never read or overwrite the player's save.
const Caps := preload("res://forest/caps.gd")
const Trade := preload("res://trade.gd")
const Supplies := Trade.Supplies
const GUARD_HINT := "   ·   Tab  Slice Back"
const Desk := preload("res://forest/trading_desk.gd")
var saves := preload("res://save_store.gd").new()
var ledger := Trade.new()
var pull := preload("res://fauna/river_pull.gd").new()
var river := preload("res://fauna/river_hunt.gd").new()
var supply_art := preload("res://supply_art.gd").new()
var _using_supply := false
var _leaves: Node3D
var bribe_panel := preload("res://ui/bribe_panel.gd").new()
var park_meter := preload("res://ui/park_meter.gd").new()
var park := preload("res://forest/park_watch.gd").new()
var haul := preload("res://hauling.gd").new()
var instruments := preload("res://ui/instruments.gd").new()
var hotbar := preload("res://ui/hotbar.gd").new()
var controls := preload("res://ui/controls.gd").new()
var journal
var world_map
var camera := preload("res://ui/field_camera.gd").new()
var atlas_book := preload("res://ui/atlas_book.gd").new()
var board := preload("res://ui/fieldwork_board.gd").new()
var trail_display := preload("res://forest/trail_display.gd").new()
var gallery := preload("res://forest/photo_gallery.gd").new()
var posts := preload("res://forest/trail_posts.gd").new()
const Runs := Trade.Deliveries
var _modal: Control
var _recapture := false
var _last_xp := 0
var _last_level := 1
var _last_seen := 0
var encounter := preload("res://encounter.gd").new()
var lodge := preload("res://forest/lodge.gd").new()
const Trophy := preload("res://trophy_display.gd")
var _displayed := [-1, -1, -1, -1, -1, -1]
var panel := preload("res://trade_panel.gd").new()
var previous := {}
var active := false
var _focused := true
var _health_dirty := false
var _park_save := 0.
var _interval := 0.
var _aged_at := 0.
var _stopping := 0.
var _last_pos := Vector3.ZERO
var _leave
@onready var world = $"../Ituri"


func _ready() -> void:
	# Decide whether this is an active walk before the residents advance.
	process_physics_priority = -5
	world.wildlife.warning.connect(_warning)
	world.wildlife.contact.connect(_contact)
	world.river_life.warning.connect(_warning_for)
	world.river_life.contact.connect(_resolve_contact)
	var counter := Desk.new()
	world.add_child(counter)
	counter.setup(world)
	world.add_child(lodge)
	lodge.setup(world)
	var prints := preload("res://fauna/footprints.gd").new()
	world.add_child(prints)
	prints.setup(world)
	world.add_child(encounter)
	encounter.setup(world, ledger)
	encounter.river_event = river.resolve.bind(self)
	world.add_child(supply_art)
	supply_art.setup(world, encounter.art)
	world.add_child(haul)
	haul.setup(world, ledger)
	world.add_child(park)
	park.setup(self)
	encounter.ranger_event = park.resolve
	encounter.loud_event.connect(park.sound_event)
	encounter.recorded.connect(park.recorded)
	encounter.falling.connect(haul.begin_fall)
	haul.feedback.connect(_notice)
	haul.changed.connect(_haul_changed)
	encounter.changed.connect(_encounter_changed)
	encounter.feedback.connect(_notice)
	world.player.command.connect(_command)
	world.player.hunt_requested.connect(_hunt)
	world.player.action_cancelled.connect(_cancel_focus)
	world.inventory.expedition = self
	add_child(instruments)
	instruments.setup(self)
	add_child(hotbar)
	hotbar.setup(self)
	add_child(panel)
	panel.setup(self)
	add_child(park_meter)
	park_meter.setup(self)
	lodge.add_child(gallery)
	lodge.add_child(trail_display)
	world.add_child(posts)
	add_child(camera)
	camera.setup(self)
	add_child(atlas_book)
	atlas_book.dismissed.connect(_dismiss)
	atlas_book.changed.connect(_atlas_changed)
	add_child(board)
	board.dismissed.connect(_dismiss)
	board.changed.connect(_photo_pin)
	board.camera_requested.connect(_raise_camera)
	add_child(controls)
	controls.dismissed.connect(_dismiss)
	add_child(bribe_panel)
	bribe_panel.decided.connect(_settle_bribe)
	previous = saves.read_title(world, ledger)
	set_process_input(false)
	set_process(false)


func begin(continuing: bool) -> void:
	world.inventory.walk_number = saves.selected + 1
	var migrate: bool = continuing and previous.trade.get("version", 1) < 3
	if continuing:
		saves.restore(previous, world, ledger)
		lodge.furnish(ledger.furniture)
		_refresh_shelves()
	else:
		world.minimap.show()
		world.minimap.notes.clear()
		world.player.caps.restore({}, 0.)
		world.forest_lights.sync_harvest(world.player.caps.picked)
		ledger.start(world.inventory.slots)
		saves.album.restore({})
	_aged_at = world.clock.elapsed_days
	ledger.age_bodies(_aged_at)
	world.wildlife.resume_trails(ledger.tracks)
	world.shoals.bind_taken(ledger.river_taken)
	world.river_life.bind_taken(ledger.river_taken)
	encounter.refresh()
	encounter.set_deep_focus(world.player.caps.has(Caps.FOCUS))
	encounter.breath = encounter.breath_limit()
	_wear()
	haul.start()
	park.begin(previous.get("park", {}) if continuing else {})
	world.minimap.ledger = ledger
	world.minimap.album = saves.album
	posts.refresh(world, ledger.runs)
	gallery.refresh(saves.album)
	trail_display.refresh(ledger.atlas)
	camera.show()
	_last_xp = ledger.xp
	_last_level = ledger.level()
	_last_seen = ledger.journal.size()
	AudioServer.set_bus_mute(0, world.weather.muted)
	previous.clear()
	_last_pos = world.player.position
	active = true
	instruments.set_process(true)
	instruments.refresh()
	set_process(true)
	panel.show()
	if OS.has_feature("web"):
		_leave = JavaScriptBridge.create_callback(_pagehide)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _leave)
	if park.awaiting_bribe:
		_offer_bribe()
	elif migrate:
		_notice("Welcome back   ·   Previous collection at the desk   ·   / Controls")
		save()
	elif not continuing:
		_notice("Follow the gold camera to Mbau Hall   ·   /  Controls")
		save()
	elif saves.damaged:
		_notice("Recovered the previous save")
	else:
		_notice("Welcome back   ·   " + world.clock.date_text())


func _exit_tree() -> void:
	if _leave:
		JavaScriptBridge.get_interface("window").removeEventListener("pagehide", _leave)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		pull.release_key()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
	if active and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		save()


func _pagehide(_args: Array) -> void:
	save()


func _input(event: InputEvent) -> void:
	# The walker's usual X action stays disabled throughout both outcomes.
	if not pull.active or not event is InputEventKey:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if key != KEY_X:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		pull.release_key()
	elif _focused and not event.echo:
		pull.press(world.player)
		panel.queue_redraw()


func _on_foot() -> bool:
	return active and _focused and not pull.active and not (_modal or panel.trading or world.inventory.visible or world.player.flying)


func _camp() -> bool:
	return world.player.position.distance_squared_to(world.player.START) <= 81. or in_cabin()


func _physics_process(dt: float) -> void:
	if not active:
		return
	if pull.active:
		if _focused and pull.advance(world, dt):
			set_process_input(false)
			encounter.refresh()
			instruments.refresh()
			panel._duration = 0.
			panel._refresh = 0.
			save()
		panel.queue_redraw()
		return
	var walking := _on_foot()
	park.advance(dt, walking)
	if park.awaiting_bribe:
		return
	var camp := _camp()
	world.wildlife.defence_enabled = walking and not camp
	var caps: Caps = world.player.caps
	if caps.regrow(world.clock.elapsed_days):
		world.forest_lights.sync_harvest(caps.picked)
	if walking:
		var seconds := dt / Engine.time_scale
		var hp = world.player.health
		var recovering: bool = hp.stun > 0.
		hp.advance(dt, camp, seconds)
		if recovering and hp.stun == 0.:
			_health_dirty = true
		if caps.advance(seconds, hp):
			encounter.set_deep_focus(caps.has(Caps.FOCUS))
			instruments.refresh()
			_health_dirty = true
		ledger.supplies.cooldown = maxf(0., ledger.supplies.cooldown - dt)
	if ledger.atlas.active >= 0:
		_follow_trail(dt, walking)
	if _using_supply and (not walking or not supply_art.busy()):
		_end_supply()


func _follow_trail(dt: float, walking: bool) -> void:
	var player = world.player
	var still: bool = walking and not camera.raised and not haul.busy() and ledger.runs.current < 0
	still = still and player.velocity.length_squared() < .09 and player.is_on_floor()
	var here := Vector2(player.position.x, player.position.z)
	var result := ledger.atlas.advance(dt, world.clock, here, still,
		player.camera.position.y <= player.LOW + .06, world.weather.rain)
	if not result:
		return
	if result.xp:
		trail_display.refresh(ledger.atlas)
		ledger.credits += result.credits
		ledger.xp += result.xp
		var medal := "    ·    Cabin medal" if result.first else ""
		_notice("%s complete    ·    +%d cr%s" % [result.label, result.credits, medal])
	else:
		_notice("%s recorded    ·    Next stop   %s" % [result.label, ledger.atlas.current()[0]])
	_change_pin()


func _warning(kind: int) -> void:
	_warning_for(world.wildlife.H.NAMES[kind])
	if not _on_foot() or _camp():
		return
	var hp = world.player.health
	if kind == world.wildlife.H.ELEPHANT:
		hp.message = "Forest elephant   ·   Move clear of the stomp"
		hp.remaining = 5.5
		hp.last_hit = 0
	elif kind in world.wildlife.defence.APES and hp.protection <= 0.:
		hp.message = hp.message.replace("Give it space", "Back away")
		hp.remaining = 3.


func _warning_for(label: String) -> void:
	if _on_foot() and not _camp():
		var hp = world.player.health
		hp.warn(label)
		if hp.protection <= 0. and ledger.supplies.count[Supplies.BRIAR] and not _using_supply and not haul.busy() and ledger.supplies.cooldown <= 0.:
			hp.message += GUARD_HINT
		panel.queue_redraw()


func _contact(kind: int, damage: int) -> void:
	_resolve_contact(world.wildlife.H.NAMES[kind], damage, null, kind)


func _resolve_contact(label: String, damage: int, river_actor: Node3D, kind := -1) -> void:
	if not _on_foot() or _camp():
		return
	var hp = world.player.health
	var belt = ledger.supplies
	var stomp: bool = kind == world.wildlife.H.ELEPHANT and damage > 0
	if not stomp and belt.guarding and supply_art.busy() and damage > 0:
		belt.guarding = false
		var response = world.wildlife.defence
		if river_actor:
			world.step_ring(river_actor.position, -river_actor.basis.z * 4.)
		elif response.turn_away(kind):
			if not _leaves:
				_leaves = preload("res://forest/leaf_burst.gd").new()
				world.add_child(_leaves)
			_leaves.scatter(response.subject, world.player)
		hp.message = "Slice Back   ·   " + label
		hp.remaining = 2.
		hp.last_hit = 0
		panel.queue_redraw()
		return
	# A grab always leaves a chance to escape, even at one HP.
	if river_actor and not river_actor.hippo and damage > 0:
		if hp.hurt(label, belt.reduced(mini(damage, world.river_life.GRAB_DAMAGE))):
			hp.points = maxi(1, hp.points)
			_end_supply()
			haul.disconnect_load()
			pull.begin(world, river_actor)
			set_process_input(true)
			encounter.art.show_gear(0, 0)
			panel.queue_redraw()
			save()
		return
	# Only a planted forefoot can emit a stomp. A successful contact
	# ends the walk here even with full health and protective clothing.
	if stomp:
		hp.protection = 0.
	var reduced: int = hp.MAX_HP if stomp else ledger.supplies.reduced(damage)
	if not hp.hurt(label, reduced):
		return
	if reduced < damage:
		hp.message += "   ·   %d absorbed" % (damage - reduced)
	if hp.points == 0:
		_end_supply()
		# Recovering puts down a load and clears motion and input. The pack,
		# the wildlife population and the day all belong to the same walk.
		hp.rescue()
		if stomp:
			hp.message = "Elephant stomp   ·   Back at camp"
		world.player.recover()
		panel._duration = 0.
		panel._refresh = 0.
		instruments.refresh()
	panel.queue_redraw()
	_health_dirty = true


func park_contact(points: int) -> void:
	var hp = world.player.health
	if not _on_foot() or _camp():
		return
	# Stop before a fatal contact so a saved choice never has zero HP.
	var stolen := park.theft_chase or haul.in_patrol
	if not stolen and points >= hp.points and park.patrols.pursuing >= 0 and ledger.credits >= Trade.bribe_price(ledger.bribes_paid):
		park.hold_offer()
		_offer_bribe()
		save()
		return
	if not hp.pulse(points):
		return
	# Coalesce repeated contacts into one checkpoint. Leaving the window
	# still saves immediately, including while this is counting down.
	if _park_save <= 0.:
		_park_save = .56
	if hp.points == 0:
		_ranger_defeat(not stolen)
	panel.queue_redraw()


func _offer_bribe() -> void:
	_cancel_focus()
	_end_supply()
	_open(bribe_panel)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	bribe_panel.offer(Trade.bribe_price(ledger.bribes_paid), ledger.credits,
		Trade.bribe_price(ledger.bribes_paid + 1))


func _settle_bribe(pay: bool) -> void:
	if not active or _modal != bribe_panel or not park.awaiting_bribe:
		return
	var cost := Trade.bribe_price(ledger.bribes_paid)
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_dismiss()
	if pay and ledger.pay_bribe():
		park.end_chase(true)
		world.player.health.remaining = 0.
		_notice("Bribe paid   ·   −%d cr   ·   %d cr left" % [cost, ledger.credits])
	else:
		_ranger_defeat(pay)
	save()


func _ranger_defeat(short_funds: bool) -> void:
	var theft := park.theft_chase or haul.in_patrol
	var reclaimed := theft and park.reclaim_after_defeat()
	park.end_chase()
	_cancel_focus()
	_end_supply()
	var hp = world.player.health
	hp.rescue()
	var reason := "Needed %d cr" % Trade.bribe_price(ledger.bribes_paid) if short_funds else "Bribe declined"
	if theft:
		reason = "Patrol car pursuit   ·   Car reclaimed" if reclaimed else "Patrol car pursuit"
	hp.message = reason + "   ·   Lost credits, gear and cargo"
	ledger.lose_carried_goods()
	world.player.caps.clear_carried()
	world.player.recover()
	encounter.set_deep_focus(false)
	encounter.refresh()
	_wear()
	posts.refresh(world, ledger.runs)
	haul.after_decay()
	_notice("Reclaim your free starter at the trading desk")
	# Show the reminder once the recovery banner clears.
	panel._duration += hp.remaining
	panel._refresh = 0.
	instruments.refresh()
	_health_dirty = true


func _process(delta: float) -> void:
	# Browser pointer lock is asynchronous. A request from closing the pack
	# can finish after the desk opens, leaving the cursor trapped in the UI.
	if (_modal or panel.trading or world.inventory.visible) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if park.awaiting_bribe:
		return
	river.advance(self, delta)
	var real_time := delta / Engine.time_scale
	if (encounter.charge >= 0. or encounter.aiming) and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		_cancel_focus()
	if not camera.raised:
		encounter.update_focus(real_time, world.player.keys.has(KEY_SHIFT))
	world.player.focus_mode = encounter.aiming
	world.player.steady = encounter.steady
	# Elapsed forest time ignores the lighting and month previews.
	if world.clock.elapsed_days - _aged_at >= 1. / world.clock.DAY_SECONDS:
		_age_bodies()
	_interval += delta
	if _last_pos.distance_squared_to(world.player.position) > 0.01:
		_last_pos = world.player.position
		_stopping = 0.8
	elif _stopping > 0:
		_stopping -= delta
		if _stopping <= 0:
			save()
	if _park_save > 0.:
		_park_save = maxf(0., _park_save - real_time)
		if _park_save == 0.:
			_health_dirty = true
	if _health_dirty or _interval >= 15.:
		save()


func _age_bodies() -> void:
	_aged_at = world.clock.elapsed_days
	var gone := ledger.age_bodies(_aged_at)
	if gone:
		haul.after_decay()
		_notice("Decomposition   ·   %d expired" % gone)
		save()


func save(manual := false) -> bool:
	if not active:
		return false
	_interval = 0.
	_park_save = 0.
	if ledger.xp > _last_xp:
		panel.progress(ledger.xp - _last_xp, ledger.level() > _last_level)
		_last_xp = ledger.xp
		_last_level = ledger.level()
	var ok := saves.save(world, ledger, pull if pull.active else null, park.snapshot())
	_health_dirty = false
	if not ok or manual:
		var message := "Game saved   ·   Slot %d" % (saves.selected + 1) if ok else "Save failed. Check available storage."
		world.inventory.save_message = message
		world.inventory.queue_redraw()
		if not world.inventory.visible:
			_notice(message)
	return ok


func return_to_title() -> void:
	if save(true):
		active = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().reload_current_scene()


func nearby() -> bool:
	return not world.player.flying and world.player.position.distance_squared_to(Desk.CENTRE) < 2.75 * 2.75


func in_cabin() -> bool:
	return not world.player.flying and lodge.inside(world.player.position)


func _wear() -> void:
	supply_art.wear(ledger.supplies.vest, ledger.supplies.bracers)


func buy_supply(id: int) -> bool:
	if not at_desk() or panel.tab != panel.SURVIVAL or not ledger.buy_supply(id):
		return false
	_wear()
	save()
	return true


func toggle_protection(id: int) -> bool:
	if not active or _modal or not world.inventory.visible or not ledger.supplies.toggle(id):
		return false
	_wear()
	world.inventory.queue_redraw()
	save()
	return true


func _end_supply() -> void:
	if not _using_supply:
		return
	_using_supply = false
	ledger.supplies.guarding = false
	supply_art.stop()
	encounter.refresh()
	panel.queue_redraw()


# A quick action borrows the visible hands. Equipped gear and its saved
# inventory slot never change. Opening a menu cancels an unfinished guard.
func use_supply(id: int) -> bool:
	if not active or _modal or panel.trading or not _focused or id not in [Supplies.BANDAGE, Supplies.AID, Supplies.BRIAR]:
		return false
	var belt: Supplies = ledger.supplies
	var hp = world.player.health
	var pack = world.inventory
	var guard := id == Supplies.BRIAR
	var reason := ""
	if haul.busy():
		reason = "Put down your load first"
	elif world.player.flying:
		reason = "Land to use supplies"
	elif not belt.count[id]:
		reason = "Buy supplies at the desk   ·   Survival"
	elif _using_supply:
		return false
	elif guard and belt.cooldown > 0.:
		reason = "Guard ready in %.1f s" % belt.cooldown
	elif not guard and hp.points >= hp.MAX_HP:
		reason = "Already at full health"
	if reason:
		if pack.visible:
			pack.save_message = reason
			pack.queue_redraw()
		else:
			_notice(reason)
		return false
	if pack.visible:
		pack.close(true)
	_cancel_focus()
	encounter.art.show_gear(0, 0)
	_using_supply = true
	hp.message = hp.message.trim_suffix(GUARD_HINT)
	if guard:
		belt.raise_guard()
		supply_art.show_guard()
	else:
		var restored := belt.take(id, hp)
		if hp.last_hit > 0:
			hp.remaining = 0.
		supply_art.show_medicine()
		_notice("%s   ·   +%d HP" % [Supplies.NAMES[id], restored])
	panel.queue_redraw()
	save()
	return true


func _command(key: int) -> void:
	if not active or pull.active or _modal or panel.trading or world.inventory.visible:
		return
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		camera.toggle()
		return
	if camera.raised:
		if key == KEY_F:
			show_fieldwork(camera.last_print)
			return
		if key in [KEY_UP, KEY_DOWN]:
			camera.zoom(1 if key == KEY_UP else -1)
			return
		if key in [KEY_E, KEY_X, KEY_Z, KEY_U, KEY_TAB, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
			camera.lower()
			return
	# Raised photo camera, menus and overlays keep their own zoom controls.
	if key in [KEY_UP, KEY_DOWN]:
		if not _using_supply and not haul.busy() and encounter.change_zoom(1 if key == KEY_UP else -1):
			panel.queue_redraw()
			# Coalesce rapid scroll events into the existing autosave.
			_stopping = .8
		return
	if _using_supply and key in [KEY_E, KEY_X, KEY_Z, KEY_U, KEY_F]:
		return
	match key:
		KEY_TAB:
			if park.patrols.pursuing >= 0:
				park.counter()
			else:
				use_supply(Supplies.BRIAR)
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			use_supply(Supplies.BANDAGE if key == KEY_BRACKETLEFT else Supplies.AID)
		KEY_SLASH, KEY_QUESTION:
			show_controls()
		KEY_F1:
			show_atlas()
		KEY_M:
			show_map()
		KEY_O:
			show_journal()
		KEY_E:
			if ledger.equipped:
				encounter.toggle_aim()
				world.player.focus_mode = encounter.aiming
			else:
				_interact()
		KEY_F:
			_interact()
		KEY_Z:
			_cancel_focus()
			if park.toggle_ride():
				_haul_changed()
			else:
				haul.toggle()
		KEY_U:
			haul.unload()
		KEY_K:
			if world.player.caps.vision():
				world.player.caps.end_vision()
				instruments.refresh()
				_notice("Mushroom vision ended")
				save()
			elif ledger.owns(Trade.NIGHT) or ledger.owns(Trade.HEAT):
				instruments.cycle()
				if not ledger.vision:
					_notice("Goggles off")
				save()
			else:
				_notice("Goggles are available at the desk   ·   Field kit")
		KEY_COMMA:
			if ledger.owns(Trade.FLAG):
				var at: Vector3 = world.player.position
				if ledger.flag != null and ledger.flag.distance_to(at) < 3.:
					ledger.flag = null
					_notice("Flag removed")
				else:
					ledger.flag = at
					_notice("Flag placed   ·   Use comma nearby to remove")
				instruments.refresh()
				save()
			else:
				_notice("Trail flags are available at the desk   ·   Field kit")
		KEY_PERIOD:
			ledger.instruments = not ledger.instruments
			instruments.refresh()
			_notice("Instruments on" if ledger.instruments else "Instruments hidden")
			save()
		KEY_P:
			save(true)
		KEY_X:
			for i in range(1, Trade.CYCLE.size() + 1):
				var id: int = Trade.CYCLE[(Trade.CYCLE.find(ledger.equipped) + i) % Trade.CYCLE.size()]
				if id == 0 or ledger.owns(id):
					equip(id)
					break


func _interact() -> void:
	_cancel_focus()
	if _at_destination():
		var id: int = ledger.runs.current
		var reward := ledger.runs.finish(world.clock.day)
		if reward == Vector2i.ZERO:
			_notice("Post already supplied   ·   Cancel at the desk or return tomorrow")
			return
		ledger.credits += reward.x
		ledger.xp += reward.y
		posts.refresh(world, ledger.runs)
		haul.refresh()
		_change_pin()
		_notice("%s stocked   ·   +%d cr   ·   One bandage per day" % [Runs.NAMES[id], reward.x])
		return
	if haul.interact(nearby()):
		return
	var post := ledger.runs.rest_stop(world.player.position)
	if post >= 0 and not world.player.flying:
		if ledger.runs.last_visit[post] >= world.clock.day:
			_notice("Restocks tomorrow")
		elif ledger.supplies.count[Supplies.BANDAGE] >= Supplies.LIMIT[Supplies.BANDAGE]:
			_notice("Bandage pouch full")
		else:
			ledger.runs.last_visit[post] = world.clock.day
			ledger.supplies.count[Supplies.BANDAGE] += 1
			_notice("Bandage packed   ·   Press [ to use")
			save()
		return
	if nearby() or in_cabin():
		if nearby():
			haul.deliver_bag()
		panel.open()
		if at_desk():
			var lens := saves.album.lens_limit()
			var photo_xp := saves.album.due_xp()
			var amount := saves.album.submit(world.clock.day)
			if amount:
				ledger.credits += amount
				ledger.xp += photo_xp
				gallery.refresh(saves.album)
				_change_pin()
				var reward := saves.album.rank()
				if lens < saves.album.lens_limit():
					reward = "New %.1f× lens" % saves.album.LENSES[saves.album.lens_limit()]
				_notice("Photos   +%d cr   ·   +%d XP   ·   %s" % [amount, photo_xp, reward])
	else:
		var cluster := nearby_cap()
		if cluster:
			_pick_cap(cluster, world.player.keys.has(KEY_SHIFT))
		else:
			_notice("Move closer to interact   ·   R for camp   ·   / Controls")


# Prefer the group in front of the walker, including when looking down.
# Keep desks, cargo, deliveries and the photo camera on their existing F action.
func nearby_cap() -> Dictionary:
	if not _on_foot() or haul.busy() or camera.raised or _using_supply or nearby() or in_cabin():
		return {}
	var p = world.player
	var view: Vector3 = -p.camera.global_basis.z
	var eye: Vector3 = p.camera.global_position
	var best := INF
	var result := {}
	for cluster in world.forest_lights.clusters:
		var delta: Vector3 = cluster.at - p.position
		if absf(delta.y) > 1.25 or Vector2(delta.x, delta.z).length_squared() > Caps.REACH * Caps.REACH:
			continue
		var facing := eye.direction_to(cluster.at).dot(view)
		var score := delta.length() - 2.15 * facing
		if score >= best or (facing < .08 and delta.length() > .8):
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, cluster.at, 1)
		if not p.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		best = score
		result = cluster
	return result


func _pick_cap(cluster: Dictionary, store := false) -> void:
	var player = world.player
	var caps: Caps = player.caps
	var kind: int = cluster.kind
	if not caps.harvest(cluster, player, world.clock.elapsed_days, store):
		if store and caps.pouch[kind] == Caps.STACK:
			_notice("%s pouch full   ·   F to eat here" % Caps.NAMES[kind])
		return
	world.forest_lights.sync_harvest(caps.picked)
	panel._refresh = 0.
	if store:
		_notice("Packed %s  ×%d   ·   I then C to eat" % [Caps.NAMES[kind], caps.pouch[kind]])
		save()
	else:
		_cap_eaten(kind)


func eat_cap(kind: int) -> void:
	var pack = world.inventory
	if not active or _modal or panel.trading or not _focused or pull.active or not pack.visible or not pack.caps_open:
		return
	if world.player.flying or haul.busy() or _using_supply:
		pack.save_message = "Return to walking before eating"
		pack.queue_redraw()
		return
	if not world.player.caps.eat(kind, world.player):
		return
	pack.close(true)
	_cancel_focus()
	_cap_eaten(kind)


func _cap_eaten(kind: int) -> void:
	encounter.set_deep_focus(world.player.caps.has(Caps.FOCUS))
	instruments.refresh()
	if world.player.caps.last_dud:
		_notice("%s dud   ·   Hallucinations   ·   %d s   ·   B for less motion" % [Caps.NAMES[kind], Caps.TRIP_DURATION])
	else:
		_notice("%s   ·   %s   ·   %d s" % [Caps.NAMES[kind], Caps.EFFECTS[kind], Caps.DURATIONS[kind]])
	save()


func _at_destination() -> bool:
	return (not world.player.flying and not ledger.dragging and
		ledger.runs.can_deliver(world.player.position, ledger.cart_at) and haul.near_cart())


func post_hint() -> String:
	if world.player.flying:
		return ""
	if _at_destination():
		return "F   Stock %s   ·   %d kg crate" % [Runs.NAMES[ledger.runs.current], Runs.MASS[ledger.runs.current]]
	if haul.busy():
		return ""
	var id := ledger.runs.rest_stop(world.player.position)
	if id >= 0:
		return "F   Collect bandage" if ledger.runs.last_visit[id] < world.clock.day else "Restocks tomorrow"
	return ""


# Desk-only dispatch. The crate reserves the entire bed and stays with
# the cart even on recovery. Recall can never move a player's cargo.
func dispatch(id: int) -> String:
	if not at_desk() or panel.tab != panel.RUNS or id < -1 or id >= Runs.SITES.size():
		return "Visit the trading desk"
	if haul.busy() or ledger.cart_count():
		return "Park and empty the cart first"
	var runs := ledger.runs
	if id < 0:
		if runs.current >= 0:
			return "Cancel the delivery before recalling the cart"
		ledger.cart_at = Trade.CART_HOME
		ledger.cart_yaw = 0.
	elif runs.current == id:
		runs.current = -1
		runs.returning = false
	elif runs.current >= 0:
		return "Finish or cancel the current delivery first"
	elif not runs.available(id, world.clock.day):
		return "Supplied today   ·   New order tomorrow"
	elif not haul._landing(ledger.cart_at):
		return "Recall the empty cart first"
	else:
		runs.returning = runs.stocked(id)
		runs.current = id
	haul.refresh()
	_change_pin()
	if id < 0:
		return "Empty cart returned to camp"
	if runs.current < 0:
		return "Supply run cancelled"
	return "Crate loaded   ·   Z to push   ·   Follow the turquoise route and press F at the post"


func _encounter_changed() -> void:
	haul.refresh()
	if journal and journal.visible:
		journal.refresh()
	if ledger.journal.size() > _last_seen:
		_last_seen = ledger.journal.size()
		var page: Dictionary = ledger.sightings[ledger.journal.back()]
		if not page.count:
			_notice("Seen   ·   " + page.name + "   ·   O to open journal")
	save()


func _haul_changed() -> void:
	encounter.refresh()
	save()


func drop_item(index: int) -> bool:
	return active and world.inventory.visible and not _modal and haul.drop_item(index)


func _open(modal: Control) -> void:
	_modal = modal
	_recapture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.player.clear_keys()
	world.player.set_process_input(false)
	world.inventory.set_process_input(false)
	panel.queue_redraw()


func show_controls() -> void:
	if active and not _modal:
		_open(controls)
		controls.open()


func show_map() -> void:
	if not active or _modal or panel.trading or pull.active:
		return
	if not world_map:
		world_map = load("res://ui/world_map.gd").new()
		add_child(world_map)
		world_map.setup(world)
		world_map.changed.connect(save)
		world_map.closed.connect(_dismiss)
	_open(world_map)
	world_map.open_map()


func show_journal() -> void:
	if active and not _modal:
		if not journal:
			journal = load("res://ui/journal.gd").new()
			add_child(journal)
			journal.dismissed.connect(_dismiss)
		_open(journal)
		journal.open(ledger)


func show_atlas() -> void:
	if active and not _modal and not panel.trading:
		_open(atlas_book)
		atlas_book.open(ledger, world.clock)


func show_fieldwork(focus := -1) -> void:
	if active and not _modal and not panel.trading:
		_open(board)
		board.open(saves.album, world.clock, focus)


func _atlas_changed() -> void:
	if ledger.atlas.active >= 0 and not atlas_book.levels:
		if ledger.runs.current >= 0:
			_notice("Trail marked    ·    Finish the supply run first")
		else:
			_notice("%s    ·    Follow the coral marker" % ledger.atlas.ROUTES[ledger.atlas.active])
	_change_pin()


func _photo_pin() -> void:
	if saves.album.pinned >= 0 and ledger.atlas.active >= 0:
		ledger.atlas.select(-1, world.clock.day)
		_notice("Trail paused    ·    F1 to resume")
	_change_pin()


func _change_pin() -> void:
	camera.invalidate()
	panel._refresh = 0.
	world.minimap._refresh = 0.
	world.minimap._pins.queue_redraw()
	save()


func _raise_camera() -> void:
	if world.inventory.visible:
		world.inventory.close(true)
	camera.toggle()


func _dismiss() -> void:
	_modal = null
	camera.queue_redraw()
	world.inventory.queue_redraw()
	world.inventory.set_process_input(world.inventory.visible)
	world.player.set_process_input(not world.inventory.visible)
	if _recapture and not world.inventory.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	panel.queue_redraw()


func _cancel_focus() -> void:
	panel.clear_sighting()
	camera.lower()
	encounter.cancel_input()
	world.player.focus_mode = false
	world.player.steady = false


func equip(id: int) -> void:
	if id != 0 and (haul.busy() or id not in Trade.GEAR or not ledger.owns(id)):
		return
	ledger.equipped = id
	encounter.refresh()
	save()


func at_desk() -> bool:
	return active and nearby() and panel.trading and not panel.decorating


func purchase(id: int) -> bool:
	if not at_desk() or not ledger.buy(id):
		return false
	encounter.refresh()
	haul.refresh()
	save()
	return true


func customise(id: int, action: String) -> bool:
	if not at_desk() or not ledger.customise(id, action):
		return false
	encounter.refresh()
	save()
	return true


func apply_finish(id: int, index: int) -> bool:
	if not at_desk() or not ledger.set_finish(id, index):
		return false
	encounter.refresh()
	save()
	return true


func trade(index: int, part: int, keep: bool) -> bool:
	if not at_desk() or panel.tab not in [panel.MARKET, panel.PRIVATE]:
		return false
	if not ledger.exchange(index, world.clock.day, panel.tab == panel.PRIVATE, part, keep):
		return false
	save()
	return true


func sell_trophy(request: int, index: int, expected_round: int) -> int:
	if not at_desk() or panel.tab != panel.TRADING:
		return 0
	var amount := ledger.trade_trophy(request, index, world.clock.elapsed_days, expected_round)
	if amount > 0:
		# The display cache also stores array indices. Retain the existing
		# models for every trophy except the one the player just sold.
		for i in _displayed.size():
			if _displayed[i] > index:
				_displayed[i] -= 1
		_refresh_shelves()
		save()
	return amount


func upgrade_cabin() -> bool:
	if not active or not in_cabin() or not panel.trading or not panel.decorating:
		return false
	if not ledger.expand_house():
		return false
	_refresh_shelves()
	save()
	return true


func decorate(spot: int, id: int) -> bool:
	if not in_cabin() or not panel.trading or not panel.decorating:
		return false
	if panel.tab == panel.FURNITURE:
		if id and not lodge.can_place(spot, world.player.position):
			_notice("Step away from that spot before placing furniture")
			return false
		if not ledger.furnish(spot, id):
			_notice("Not enough credits")
			return false
		lodge.furnish(ledger.furniture)
	else:
		if not ledger.mount(spot, id):
			return false
		_refresh_shelves()
	save()
	return true


func _refresh_shelves() -> void:
	lodge.set_tier(ledger.house)
	while _displayed.size() < ledger.mounts.size():
		_displayed.append(-1)
	_displayed.resize(ledger.mounts.size())
	var shelves := lodge.trophy_slots()
	for i in shelves.size():
		var id: int = ledger.mounts[i]
		if _displayed[i] == id:
			continue
		_displayed[i] = id
		for old in shelves[i].get_children():
			old.queue_free()
		if id != -1:
			var display := Trophy.new()
			shelves[i].add_child(display)
			display.setup(ledger.trophies[id], world)


func _hunt(pressed: bool) -> void:
	if pull.active:
		return
	if camera.raised:
		if pressed and _on_foot():
			camera.snap()
		return
	if active and not _modal and not panel.trading and not world.inventory.visible and not haul.busy() and not _using_supply:
		encounter.primary(pressed)


func _notice(message: String) -> void:
	panel.notice(message)
