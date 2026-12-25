extends Node
## The playable session lives beside the forest. Tests and captures that
## instantiate walk.tscn directly never read or overwrite the player's save.
const Trade := preload("res://trade.gd")
const Desk := preload("res://forest/trading_desk.gd")
var saves := preload("res://save_store.gd").new()
var ledger := Trade.new()
var charms := preload("res://charms.gd").new()
var panel := preload("res://trade_panel.gd").new()
var previous := {}
var active := false
var _interval := 0.
var _stopping := 0.
var _last_pos := Vector3.ZERO
var _leave
var _captured: Array[Dictionary] = []
@onready var world = $"../Ituri"


func _ready() -> void:
	var counter := Desk.new()
	world.add_child(counter)
	counter.setup(world)
	world.add_child(charms)
	charms.setup(world)
	charms.captured.connect(_capture)
	charms.feedback.connect(_notice)
	world.player.command.connect(_command)
	world.player.cast_requested.connect(_cast)
	world.inventory.expedition = self
	add_child(panel)
	panel.setup(self)
	previous = saves.latest(world, ledger)
	set_process(false)


func begin(continuing: bool) -> void:
	if continuing:
		saves.restore(previous, world, ledger)
		charms.equip(ledger.equipped)
	else:
		world.minimap.show()
	AudioServer.set_bus_mute(0, world.weather.muted)
	previous.clear()
	_last_pos = world.player.position
	active = true
	set_process(true)
	panel.show()
	if OS.has_feature("web"):
		_leave = JavaScriptBridge.create_callback(_pagehide)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _leave)
	if not continuing:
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


func _command(key: int) -> void:
	if not active:
		return
	match key:
		KEY_E:
			if nearby():
				panel.open()
			else:
				_notice("The trading desk is on the landing   ·   R to return")
		KEY_P:
			save(true)
		KEY_X:
			for i in range(1, 4):
				var id := (ledger.equipped + i) % 3
				if id == 0 or Trade.ITEMS[id] in world.inventory.slots:
					if ledger.equipped == id:
						_notice("Find spell weapons at the trading desk   ·   R to return")
					else:
						equip(id)
					break


func equip(id: int) -> void:
	if id not in [0, 1, 2] or (id != 0 and Trade.ITEMS[id] not in world.inventory.slots):
		return
	ledger.equipped = id
	charms.equip(id)
	save()


func purchase(id: int) -> bool:
	if not nearby() or not panel.trading or not ledger.buy(id, world.inventory.slots):
		return false
	charms.equip(ledger.equipped)
	save()
	return true


func sell(index: int) -> int:
	if not nearby() or not panel.trading:
		return 0
	var amount := ledger.sell(index, world.clock.day)
	if amount:
		save()
	return amount


func _cast() -> void:
	if not active or panel.trading or world.inventory.visible or not ledger.equipped:
		return
	if ledger.records.size() >= ledger.capacity:
		_notice("Folio full   ·   R to return to the market")
		return
	_captured.clear()
	if not charms.cast():
		return
	if _captured.is_empty():
		_notice("Already recorded   ·   Find a different individual")
		return
	var total := 0
	for item in _captured:
		total += Trade.price(item, world.clock.day)
	if _captured.size() > 1:
		_notice("%d imprints   ·   %d cr at today's market" % [_captured.size(), total])
	else:
		var item := _captured[0]
		_notice("%s   ·   %s %s   ·   %s   ·   %d cr" % [
			item.name, item.rarity, item.variant, Trade.weight(item.grams), total
		])
	save()


func _capture(animal) -> void:
	if not active or not is_instance_valid(animal) or not animal.life:
		return
	var item := Trade.Value.describe(animal)
	if ledger.collect(item, world.clock.day):
		_captured.append(item)


func _notice(message: String) -> void:
	panel.notice(message)
