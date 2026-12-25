extends SceneTree
## Native and headless checks for the equipment, supply and free-arm handoff.
const Pose := preload("res://supply_art.gd")
const Art := preload("res://gear_art.gd")
const Walker := preload("res://walker.gd")
const SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
var supply := Pose.new()
var art := Art.new()
var player: Walker
var capture := false
var ok := true


func _initialize() -> void:
	run.call_deferred()


func check(state: bool, message: String) -> void:
	if not state:
		ok = false
		push_error(message)


func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	var forest = load("res://walk.tscn").instantiate() if capture else Node3D.new()
	root.add_child(forest)
	if capture:
		player = forest.player
	else:
		player = Walker.new()
		forest.add_child(player)
	forest.add_child(art)
	forest.add_child(supply)
	player.set_physics_process(false)
	art.setup({"player": player})
	supply.setup({"player": player}, art)
	await physics_frame
	await physics_frame
	player.body.reset()
	var hauling := preload("res://haul_arms.gd").new()
	player.add_child(hauling)
	hauling.setup(player)
	hauling._switch("push")
	hauling._switch("")
	check(not supply.busy() and not supply.visible, "No supply at spawn")
	supply.wear(false, false)
	check(not supply._vest and not supply._cuff, "No wardrobe cost on an empty walk")
	supply.show_guard()
	supply.set_process(false)
	supply._process(.5)
	check(supply.busy() and supply.visible and not player.body._parts[1].hand.visible, "Single hand")
	var silhouette := supply._prop.mesh
	await shot("plain-briar")
	supply._process(Pose.GUARD_TIME - .51)
	check(supply.busy(), "Guard lasts the indicated interval")
	supply._process(.02)
	check(not supply.busy() and player.body._parts[1].hand.visible, "Return to free")
	supply.wear(true, false)
	check(supply._vest.is_visible_in_tree() and supply._wrists.is_empty(), "Vest alone")
	supply.wear(false, true)
	check(not supply._vest.visible and supply._wrists[0].visible, "Bracers alone")
	var grip := player.global_position + Vector3(0., .8, -.7)
	for enabled in [true, false, true]:
		supply.wear(false, enabled)
		hauling.pose("push", grip, Vector3.FORWARD, 0., .01)
		for arm in hauling._arms:
			check(arm.forearm.get_node(^"Bracer").is_visible_in_tree() == enabled, "Hauling cuff")
	hauling._switch("")
	var cuff := supply._cuff.mesh
	supply.wear(true, true)
	supply.show_guard()
	supply.set_process(false)
	supply._process(1.1)
	check(supply._prop.mesh == silhouette and supply._cuff.is_visible_in_tree(), "Reused pose and cuff")
	await shot("briar")
	supply.stop()
	check(player.body._parts[1].forearm.visible, "Cancel releases both arms")
	supply.show_medicine()
	supply.set_process(false)
	supply._process(.45)
	check(supply._prop.mesh != silhouette and supply.busy(), "Medical pouch")
	await shot("kit")
	supply._process(Pose.MEDICINE_TIME - .44)
	check(not supply.busy() and player.body._parts[1].hand.visible, "Healing restores hand")
	player.camera.rotation.x = -1.52
	player.camera.position.z = -.267
	supply._process(0.)
	check(player.body._hour_hand.is_visible_in_tree(), "Watch retained")
	await shot("clothes")
	var i := 0
	for id in [1, 4, 1, 0]:
		art.show_gear(id, 0)
		art._process(.55)
		supply._process(0.)
		check((supply._wrists[1].cast_shadow == SHADOW) == (id != 0), "Single visible right sleeve")
		check(supply._held_cuff.is_visible_in_tree() == (id != 0), "Attached to carried gear")
		check((supply._held_cuff.mesh == cuff) == (id != 4), "Correct sleeve offset")
		if i < 2:
			await shot("bow" if id == 1 else "long")
		i += 1
	supply.show_guard()
	supply.set_process(false)
	supply._process(.6)
	await shot("briar-down")
	supply.stop()
	supply.wear(false, false)
	check(not supply._vest.visible and not supply._wrists[0].visible, "Removed")
	await shot("restored")
	if ok:
		print("PASS bracers, vest, guard, medicine and restoration")
	quit(0 if ok else 1)


func shot(label: String) -> void:
	if not capture:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/shots/supplies/")
	DirAccess.make_dir_recursive_absolute(path)
	check(root.get_texture().get_image().save_png(path.path_join(label + ".png")) == OK, "Save")
