extends Node
## External Web-only probe. The host supplies a temporary main scene beside
## the release PCK. The normal start scene and wildlife code run unmodified.
const SAMPLE_TICKS := 8
var wild
var menu
var enter_us := 0
var handoff_us := 0
var start_us := 0
var clock_before := 0.
var prepared := 0
var first_count := 0
var first_draw_us := 0
var state_hash := 0
var pose_hash := 0
var timings := []
var title_times := []
var title_start := 0
var seed_id := 0


class Marker extends Node:
	var mark: Callable

	func _physics_process(_delta: float):
		mark.call()


class MenuMarker extends Node:
	var mark: Callable

	func _process(_delta: float):
		mark.call()


func _ready() -> void:
	run.call_deferred()


func bracket(target: Node, before: Node, after: Node) -> void:
	var parent := target.get_parent()
	parent.add_child(before)
	parent.move_child(before, target.get_index())
	parent.add_child(after)
	parent.move_child(after, target.get_index() + 1)


func run() -> void:
	seed_id = int(JavaScriptBridge.eval("window.benchSeed"))
	var frames := int(JavaScriptBridge.eval("window.benchFrames"))
	seed(seed_id)
	var setup := Time.get_ticks_usec()
	var game = load("res://start.tscn").instantiate()
	var forest = game.get_node("Ituri")
	wild = forest.wildlife
	wild.population_seed = seed_id
	menu = game.get_node("Menu")
	add_child(game)
	print("READY ", seed_id, " setup_us ", Time.get_ticks_usec() - setup)
	# Same processing priority, immediately either side in scene order.
	var begin := Marker.new()
	var end := Marker.new()
	begin.mark = before_wildlife
	end.mark = after_wildlife
	bracket(wild, begin, end)
	var left := MenuMarker.new()
	var right := MenuMarker.new()
	left.mark = func(): title_start = Time.get_ticks_usec()
	right.mark = func():
		if enter_us == 0:
			title_times.append(Time.get_ticks_usec() - title_start)
	bracket(menu, left, right)
	for i in frames:
		await RenderingServer.frame_post_draw
		if i == (frames >> 1):
			menu._show_maps(true)
	if not wild.active.is_empty():
		push_error("Population activated before map confirmation")
		return
	menu.visibility_changed.connect(func():
		if not menu.visible:
			prepared = wild._prepared.size()
			enter_us = Time.get_ticks_usec())
	forest.player.listen.connect(func(): handoff_us = Time.get_ticks_usec() - enter_us)
	print("ENTER ", seed_id)


func before_wildlife() -> void:
	clock_before = wild._seconds
	start_us = Time.get_ticks_usec()


func after_wildlife() -> void:
	var elapsed := Time.get_ticks_usec() - start_us
	if wild._seconds == clock_before or timings.size() >= SAMPLE_TICKS:
		return
	if not start_us or not enter_us or wild._seconds < clock_before:
		push_error("Unexpected activation order")
		return
	timings.append(elapsed)
	if timings.size() == 1:
		first_count = wild.active.size()
		first_render()
	# Hashing is outside the timed interval. Compare on equal Wasm builds.
	for a in wild.active:
		state_hash = hash([state_hash, a.life.individual, a.position, a._target, a.state, a._rng.state])
		pose_hash = hash([pose_hash, a.transform, a.rig.transform, a.rig.get_child(0).transform])
	if timings.size() == SAMPLE_TICKS:
		var result := {"seed": seed_id, "prepared": prepared, "active": first_count,
			"state": state_hash, "poses": pose_hash, "handoff_us": handoff_us,
			"wild_us": timings, "first_draw_us": first_draw_us, "title_us": title_times}
		print("RESULT ", JSON.stringify(result))


func first_render() -> void:
	await RenderingServer.frame_post_draw
	first_draw_us = Time.get_ticks_usec() - enter_us
	print("FIRST ", first_count, " ", timings[0])
