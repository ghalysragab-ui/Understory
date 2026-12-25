extends Node
## The playable session lives beside the forest. Tests and captures that
## instantiate walk.tscn directly never read or overwrite the player's save.
const Trade := preload("res://trade.gd")
const Desk := preload("res://forest/trading_desk.gd")
var saves := preload("res://save_store.gd").new()
var ledger := Trade.new()
var encounter := preload("res://encounter.gd").new()
var lodge := preload("res://forest/lodge.gd").new()
const Trophy := preload("res://trophy_display.gd")
var _displayed := [-1, -1, -1, -1, -1, -1]
var panel := preload("res://trade_panel.gd").new()
var previous := {}
var active := false
var _interval := 0.
var _stopping := 0.
var _last_pos := Vector3.ZERO
var _leave
@onready var world = $"../Ituri"


func _ready() -> void:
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
	encounter.changed.connect(save)
	encounter.feedback.connect(_notice)
	world.player.command.connect(_command)
	world.player.hunt_requested.connect(_hunt)
	world.inventory.expedition = self
	add_child(panel)
	panel.setup(self)
	previous = saves.latest(world, ledger)
	set_process(false)


func begin(continuing: bool) -> void:
	var migrate: bool = continuing and not previous.trade.has("version")
	if continuing:
		saves.restore(previous, world, ledger)
		lodge.furnish(ledger.furniture)
		_refresh_shelves()
	else:
		world.minimap.show()
		ledger.start(world.inventory.slots)
	encounter.refresh()
	AudioServer.set_bus_mute(0, world.weather.muted)
	previous.clear()
	_last_pos = world.player.position
	active = true
	set_process(true)
	panel.show()
	if OS.has_feature("web"):
		_leave = JavaScriptBridge.create_callback(_pagehide)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _leave)
	if migrate:
		_notice("Gear updated   ·   Previous collection credited %d cr" % ledger.migrated_credit)
		save()
	elif not continuing:
		_notice("Trail bow equipped   ·   X to stow   ·   E for the desk")
		save()
	elif saves.damaged:
		_notice("Recovered the previous save")
	else:
		_notice("Welcome back   ·   " + world.clock.date_text())


func _exit_tree() -> void:
	if _leave:
		JavaScriptBridge.get_interface("window").removeEventListener("pagehide", _leave)


func _notification(what: int) -> void:
	if active and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		save()


func _pagehide(_args: Array) -> void:
	save()


func _process(delta: float) -> void:
	# Browser pointer lock is asynchronous. A request from closing the pack
	# can finish after the desk opens, leaving the cursor trapped in the UI.
	if (panel.trading or world.inventory.visible) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_interval += delta
	if _last_pos.distance_squared_to(world.player.position) > 0.01:
		_last_pos = world.player.position
		_stopping = 0.8
	elif _stopping > 0:
		_stopping -= delta
		if _stopping <= 0:
			save()
	if _interval >= 15.:
		save()


func save(manual := false) -> bool:
	if not active:
		return false
	_interval = 0.
	var ok := saves.save(world, ledger)
	if not ok or manual:
		var message := "Game saved" if ok else "Save failed. Check available storage."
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


func _command(key: int) -> void:
	if not active:
		return
	match key:
		KEY_E:
			if not world.player.flying and encounter.collect_nearby():
				return
			if nearby() or in_cabin():
				panel.open()
			else:
				_notice("R to return   ·   The trophy cabin is across the pier")
		KEY_P:
			save(true)
		KEY_X:
			for i in range(1, 6):
				var id := (ledger.equipped + i) % 5
				if id == 0 or ledger.owns(id):
					equip(id)
					break


func equip(id: int) -> void:
	if id != 0 and (id > 4 or not ledger.owns(id)):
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
	save()
	return true


func customise(id: int, action: String) -> bool:
	if not at_desk() or not ledger.customise(id, action):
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


func _hunt() -> void:
	if active and not panel.trading and not world.inventory.visible:
		encounter.attempt()


func _notice(message: String) -> void:
	panel.notice(message)
