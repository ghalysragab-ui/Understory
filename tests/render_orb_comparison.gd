extends "render_inner_zones.gd"
## Render the current four game rigs and their arcade colors, outside gameplay.
## godot --path game --script ../tests/render_orb_comparison.gd
## Append -- --hogs for a red river hog and giant forest hog comparison.
const Ranger := preload("res://forest/ranger_art.gd")
const Ring := preload("res://forest/ranger_ring.gd")
const PAGE := Vector2i(2480, 1940)
const INK := Color("deeff7")
const AQUA := Color("75ded4")
const RULE := Color("245362")
const DETAIL := Vector2(844., 670.)
const TOKEN_ORIGIN := Vector2(1., 2.)
var badge: ImageTexture
var badge_center: Vector2
var badge_radius: float
var hogs := false


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Requires a graphics display")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	hogs = args.has("--hogs")
	if hogs:
		args.remove_at(args.find("--hogs"))
	plate.size = Vector2i(PAGE.x, 1104) if hogs else PAGE
	plate.own_world_3d = true
	plate.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	plate.msaa_3d = Viewport.MSAA_4X
	root.add_child(plate)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = plate.size.y
	camera.near = 1.
	camera.far = 5000.
	camera.position = Vector3(0., 0., 2000.)
	plate.add_child(camera)
	var bg := MeshInstance3D.new()
	bg.mesh = QuadMesh.new()
	bg.mesh.size = plate.size
	bg.position.z = -1500.
	bg.material_override = material("""
render_mode unshaded;
void fragment() {
	vec2 p = UV * VIEWPORT_SIZE;
	vec2 cell = abs(fract(p / 62.) - .5);
	float grid = 1. - smoothstep(.0,.025,min(cell.x,cell.y));
	float light = max(0.,1. - length((UV - vec2(.52,.52)) * 1.47));
	float dust = fract(sin(dot(floor(p),vec2(37.51,21.32))) * 3832.77);
	ALBEDO = vec3(.017,.048,.09) + vec3(.01,.075,.102)*light + vec3(.014,.022,.027)*grid + dust*.009;
}
""")
	plate.add_child(bg)
	plate.add_child(overlay)
	overlay.draw.connect(captions)
	if hogs:
		place(Animal.H.HOG, Rect2(85, 274, 1075, 650), 1.83, .08)
		place(Animal.H.GIANT_HOG, Rect2(1322, 274, 1075, 650), 1.83, .08)
	else:
		draw_ranger(Rect2(106, 272, 523, 652))
		place(Animal.H.ELEPHANT, Rect2(1322, 274, 1075, 650), 1.82, .08)
		place(Animal.H.BONGO, Rect2(85, 1102, 1075, 650), 1.85, .08)
		place(Animal.H.HOG, Rect2(1322, 1102, 1075, 650), 1.83, .08)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var name := "Understory-Hogs.png" if hogs else "Understory-Orbs.png"
	var out := ProjectSettings.globalize_path(OUT).simplify_path().path_join(name)
	if not args.is_empty():
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var error := plate.get_texture().get_image().save_png(out)
	print("Saved ", out)
	quit(error)


func draw_ranger(frame: Rect2) -> void:
	var holder := Node3D.new()
	plate.add_child(holder)
	var model := Ranger.new()
	holder.add_child(model)
	model.setup(0)
	model.pose(.8, 1.5, false, .88)
	model._shadow.hide()
	model._tracker.hide()
	holder.basis = Basis(Vector3.RIGHT, .37) * Basis(Vector3.UP, PI - .105)
	var hull := material("""
render_mode unshaded, depth_draw_never, cull_back;
void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(max(1.-abs(n.z),0.), 2.);
	float key = max(0., dot(n, normalize(vec3(-.35,.9,.41))));
	float ink = dot(COLOR.rgb,vec3(.24,.56,.2));
	vec3 aqua = mix(vec3(.06,.36,.55),vec3(.41,.89,1.),key*.55+ink*.35);
	ALBEDO = mix(aqua,vec3(.66,.98,1.),rim);
	ALPHA = .15 + .12*key + .56*rim;
}
""")
	var low := Vector3.INF
	var high := -Vector3.INF
	for mesh in model._parts:
		if not mesh.is_visible_in_tree():
			continue
		mesh.material_override = hull
		var pose := mesh.global_transform
		for v in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point: Vector3 = pose * v
			low = low.min(point)
			high = high.max(point)
	var s := minf(frame.size.x / (high.x - low.x), frame.size.y / (high.y - low.y))
	holder.scale *= s
	var center := frame.get_center() - plate.size * .5
	holder.position = Vector3(center.x, -center.y, 0.) - (low + high) * (.5 * s)
	var origin := Ring.center(model)
	badge_center = Vector2(origin.x, -origin.y) + plate.size * .5
	badge_radius = Ring.RADIUS * s
	badge = token_texture()


# Sample the actual 2D token in camera coordinates, including the six beads.
# Only the gloss on top is decorative. Blanks stay transparent.
func token_texture() -> ImageTexture:
	const R := 220
	var img := Image.create(R * 2, R * 3, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var q := (Vector2(x + .5, y + .5) / R - TOKEN_ORIGIN) * Vector2(1., -1.)
			var index := Ring.color(q)
			if index < 0:
				continue
			var local := q
			if index == Zones.YELLOW:
				local = (q - Ring.GEM) / Ring.GEM_SIZE
			var normal := Vector3(local.x, local.y, sqrt(maxf(0., 1. - local.length_squared())))
			var light := normal.dot(Vector3(-.28,.6,.7).normalized())
			var shine := pow(maxf(0., normal.dot(Vector3(-.3,.52,1.).normalized())), 18.)
			var rim := .22 * pow(1. - normal.z, 1.4)
			var ink: Color = Zones.COLORS[index] * (.80 + .22 * light) + Color.WHITE * (rim + .17 * shine)
			if index != Zones.YELLOW:
				ink = Color("061726").lerp(ink, smoothstep(.004,.017,minf(absf(q.x), absf(q.y))))
			ink.a = .94
			img.set_pixel(x, y, ink)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func token(at: Vector2, radius: float) -> void:
	overlay.draw_texture_rect(badge, Rect2(at - TOKEN_ORIGIN * radius, Vector2(2, 3) * radius), false)


func captions() -> void:
	var font := ThemeDB.fallback_font
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	overlay.draw_string(DISPLAY, Vector2(72, 96), "UNDERSTORY", 0, -1, 60, INK)
	overlay.draw_string(font, Vector2(1360, 91), "ORB X-RAY     /     GAME MODELS", HORIZONTAL_ALIGNMENT_RIGHT, 1046, 34, AQUA)
	for y in ([139, 974] if hogs else [139, 974, 1810]):
		overlay.draw_line(Vector2(72,y), Vector2(PAGE.x-72,y), RULE, 2.)
	overlay.draw_line(Vector2(PAGE.x/2,178), Vector2(PAGE.x/2,plate.size.y-170), RULE, 2.)
	var names := ["Ranger", "Forest elephant", "Bongo", "Red river hog"]
	if hogs:
		names = ["Red river hog", "Giant forest hog"]
	for i in names.size():
		var x := 74. if i % 2 == 0 else 1317.
		var y := 227. if i < 2 else 1061.
		overlay.draw_string(font, Vector2(x,y), "0%d" % (i+1), 0, -1, 32, AQUA)
		overlay.draw_string(DISPLAY, Vector2(x+76,y), names[i], 0, -1, 46, INK)
	if not hogs:
		token(badge_center,badge_radius)
		token(DETAIL,badge_radius * 2.5)
		overlay.draw_string(font, Vector2(DETAIL.x-288, 327), "CAMERA-FACING TOKEN", HORIZONTAL_ALIGNMENT_CENTER, 576, 27, AQUA)
		overlay.draw_string(font, Vector2(DETAIL.x-288, 922), "2.5× detail", HORIZONTAL_ALIGNMENT_CENTER, 576, 29, INK)
	overlay.draw_string(font, Vector2(74, plate.size.y-49), "ORB COLORS", 0, -1, 31, AQUA)
	for i in Zones.NAMES.size():
		var p := Vector2(663 + 388 * i, plate.size.y-60)
		overlay.draw_circle(p, 15., Zones.COLORS[i], true, -1, true)
		overlay.draw_string(font, p + Vector2(34,11), Zones.NAMES[i], 0, -1, 34, INK)
