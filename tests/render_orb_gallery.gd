extends "render_inner_zones.gd"
## Render every game species at a readable individual scale.
## godot --path game --script ../tests/render_orb_gallery.gd -- <folder> [page 1..4]
const Schools := preload("res://fauna/shoals.gd")
const COLS := 4
const ROWS := 8
const COUNT := COLS * ROWS
const SIZE := Vector2i(2880, 3600)
const CELL := Vector2(696, 416)
const START := Vector2(48, 148)
const AQUA := Color("70d4d0")
const INK := Color("e4f2fa")
const RULE := Color("1f4655")
const BEAT := .13
var page := 0
var names := Animal.H.NAMES + ["Hippopotamus", "Nile crocodile"] + Schools.NAMES
var hull: ShaderMaterial
var body: ShaderMaterial
var sphere := SphereMesh.new()
var details: Array[int] = []


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphics display is required")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path(OUT).simplify_path() if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(out)
	plate.size = SIZE
	plate.own_world_3d = true
	plate.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	plate.msaa_3d = Viewport.MSAA_2X
	root.add_child(plate)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SIZE.y
	camera.near = 1.
	camera.far = 5000.
	camera.position = Vector3(0., 0., 2000.)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("061522")
	plate.add_child(camera)
	plate.add_child(overlay)
	overlay.draw.connect(captions)
	setup_materials()
	sphere.radius = 1.
	sphere.height = 2.
	var pages := ceili(float(names.size()) / COUNT)
	for sheet in range(pages):
		if args.size() > 1 and sheet + 1 != int(args[1]):
			continue
		page = sheet
		details.clear()
		var group := Node3D.new()
		plate.add_child(group)
		for i in mini(COUNT, names.size() - page * COUNT):
			draw_model(group, page * COUNT + i, Rect2(corner(i) + Vector2(28, 27), CELL - Vector2(56, 108)))
		overlay.queue_redraw()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var file := out.path_join("orb-gallery-%02d.png" % (page + 1))
		var error := plate.get_texture().get_image().save_png(file)
		group.free()
		if error != OK:
			push_error("Unable to save " + file)
			quit(error)
			return
		print("Saved ", file)
	quit()


func setup_materials() -> void:
	hull = material("""
render_mode unshaded, depth_draw_never, cull_back;
void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(max(1.-abs(n.z),0.),2.);
	float key = max(0.,dot(n,normalize(vec3(-.35,.9,.41))));
	vec3 aqua = mix(vec3(.06,.36,.55),vec3(.41,.89,1.),key*.55+dot(COLOR.rgb,vec3(.24,.56,.2))*.35);
	ALBEDO = mix(aqua,vec3(.66,.98,1.),rim);
	ALPHA = .15 + .12*key + .56*rim;
}
""")
	body = material("""
render_mode unshaded, depth_draw_never;
uniform vec3 axis_u;
uniform vec3 axis_v;
uniform vec3 view;
uniform vec3 pink : source_color;
uniform vec3 blue : source_color;
uniform vec3 red : source_color;
uniform vec3 mint : source_color;
uniform vec3 center;
uniform vec3 radii;
uniform vec3 link;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec3 q = (p-center)/radii;
	q -= view * dot(q,view);
	if (link.z > 0.) {
		q.z = 2.*((link.x+clamp(p.z/link.z,0.,1.))/link.y-.5);
		if (length(q) > ORB_SCALE) discard;
	}
	float u = dot(q,axis_u);
	float v = dot(q,axis_v);
	vec3 paint = v > 0. ? (u > 0. ? mint : red) : (u > 0. ? blue : pink);
	float edge = pow(1.-abs(normalize(NORMAL).z),1.4);
	float key = dot(normalize(NORMAL),normalize(vec3(-.28,.6,.7)));
	ALBEDO = mix(vec3(.045,.1,.17), pow(paint,vec3(1.5)) * (.72+.3*key) + .27*edge, smoothstep(.004,.018,min(abs(u),abs(v))));
	ALPHA = .8;
}
""".replace("ORB_SCALE", str(Zones.ORB_SCALE)))
	body.set_shader_parameter("axis_u", Zones.U)
	body.set_shader_parameter("axis_v", Zones.V)
	for i in Zones.YELLOW:
		body.set_shader_parameter(Zones.NAMES[i].to_lower(), Zones.COLORS[i])
	body.render_priority = 2


func draw_model(group: Node3D, kind: int, frame: Rect2) -> void:
	var holder := Node3D.new()
	group.add_child(holder)
	var rig
	var river := kind - Animal.H.IDS.size()
	if river < 0:
		rig = Animal.model(kind)
		holder.add_child(rig)
		rig.appetite = 0.
		rig.animate(.64, 1.18, .17, .28, 0.)
	elif river < 2:
		rig = Giant.new()
		holder.add_child(rig)
		rig.setup(river == 0, false, 255)
		rig.pose(.67, .32, .42, 0.)
	else:
		rig = Node3D.new()
		holder.add_child(rig)
		add_mesh(rig, swim(Schools.SCALES.new().build(river - 2), Transform3D.IDENTITY), hull)
	var linked: bool = "_segments" in rig
	holder.basis = Basis(Vector3.RIGHT, .07) * Basis(Vector3.UP, PI * .5 + (.015 if linked or river >= 2 else .21))
	var low := Vector3.INF
	var high := -Vector3.INF
	for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh or not part.is_visible_in_tree():
			continue
		part.material_override = hull
		var pose := part.global_transform
		for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point: Vector3 = pose * v
			low = low.min(point)
			high = high.max(point)
	var zoom := minf(frame.size.x / (high.x - low.x), frame.size.y / (high.y - low.y))
	holder.scale *= zoom
	var midpoint := frame.get_center() - Vector2(SIZE) * .5
	if linked:
		midpoint.y += 59.
	holder.position = Vector3(midpoint.x, -midpoint.y, 0.) - (low + high) * (.5 * zoom)
	if river >= 2:
		draw_fish(rig, river - 2)
		return
	if linked:
		# Project each joint with the same coordinate along the whole bend.
		for i in rig._segments.size():
			var part: MeshInstance3D = rig._segments[i]
			var box := part.get_aabb()
			var radii := box.size * Vector3(.41, .41, .55)
			var paint := color_material(part.global_basis, box.get_center(), radii)
			paint.set_shader_parameter("link", Vector3(i, rig._segments.size(), rig.STEP))
			add_mesh(part, part.mesh, paint)
	else:
		var carrier: MeshInstance3D = rig.get_child(0)
		var pose := Zones.frame(carrier.mesh)
		add_mesh(carrier, sphere, color_material(carrier.global_basis * pose.basis)).transform = pose
	var first: int = rig.get_child_count()
	yellow_orb(rig)
	if linked:
		# Reuse the same posed mesh and orb for a larger detail on long, thin rigs.
		var cell := kind % COUNT
		details.append(cell)
		var head: MeshInstance3D = rig.get_focus()
		var gem: MeshInstance3D = rig.get_child(first)
		var box := head.global_transform * head.get_aabb()
		var scale_by := minf(215. / box.size.x, 126. / box.size.y)
		var at := corner(cell) + Vector2(249, 95) - Vector2(SIZE) * .5
		var detail := Node3D.new()
		group.add_child(detail)
		detail.scale = Vector3.ONE * scale_by
		detail.position = Vector3(at.x, -at.y, 0.) - box.get_center() * scale_by
		add_mesh(detail, head.mesh, hull).transform = head.global_transform
		add_mesh(detail, gem.mesh, gem.material_override).transform = gem.global_transform


func color_material(basis: Basis, center := Vector3.ZERO, radii := Vector3.ONE) -> ShaderMaterial:
	var paint: ShaderMaterial = body.duplicate()
	paint.set_shader_parameter("center", center)
	paint.set_shader_parameter("radii", radii)
	paint.set_shader_parameter("view", ((basis.inverse() * Vector3.FORWARD) / radii).normalized())
	return paint


func add_mesh(parent: Node3D, mesh: Mesh, paint: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	parent.add_child(part)
	return part


func swim(mesh: Mesh, pose: Transform3D) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		points[i] = Schools.SCALES.bend(pose * points[i], BEAT, uv[i].x > 1.5)
	arrays[Mesh.ARRAY_VERTEX] = points
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


func draw_fish(rig: Node3D, kind: int) -> void:
	var pose := Schools.body_frame(kind)
	var paint := color_material(rig.global_basis, pose.origin, pose.basis.get_scale())
	add_mesh(rig, swim(sphere, pose), paint)
	var gold := material("""
render_mode unshaded, depth_draw_never;
void fragment() {
	float k = clamp(dot(normalize(NORMAL),normalize(vec3(-.4,.58,.85))),0.,1.);
	ALBEDO = mix(vec3(.96,.51,.025),vec3(1.,.93,.26),k);
	ALPHA = .92;
}
""")
	gold.render_priority = 3
	add_mesh(rig, sphere, gold).transform = Schools.yellow_frame(kind, BEAT)


func corner(i: int) -> Vector2:
	return START + Vector2(i % COLS, floori(float(i) / COLS)) * CELL


func captions() -> void:
	var font := ThemeDB.fallback_font
	overlay.draw_string(DISPLAY, Vector2(68, 97), "UNDERSTORY", 0, -1, 63, INK)
	overlay.draw_string(font, Vector2(900, 89), "WILDLIFE     /     ORB X-RAY", HORIZONTAL_ALIGNMENT_CENTER, 1080, 37, AQUA)
	overlay.draw_string(font, Vector2(2200, 89), "%03d – %03d     /     %03d" % [page*COUNT+1, mini((page+1)*COUNT, names.size()), names.size()], HORIZONTAL_ALIGNMENT_RIGHT, 610, 36, INK)
	for i in ROWS + 1:
		var y := START.y + CELL.y * i
		overlay.draw_line(Vector2(48, y), Vector2(SIZE.x-48, y), RULE, 2.)
	for i in range(1, COLS):
		var x := START.x + CELL.x * i
		overlay.draw_line(Vector2(x, START.y), Vector2(x, START.y + CELL.y * ROWS), RULE, 2.)
	for i in mini(COUNT, names.size() - page * COUNT):
		var index := i + page * COUNT
		if i in details:
			overlay.draw_string(font, corner(i) + Vector2(393, 105), "DETAIL", 0, -1, 26, AQUA)
		var base := corner(i) + Vector2(32, CELL.y - 28)
		overlay.draw_string(font, base, "%03d" % (index+1), 0, -1, 28, AQUA)
		var size := 36
		while font.get_string_size(names[index], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > CELL.x - 136:
			size -= 1
		overlay.draw_string(font, base + Vector2(74, 0), names[index], 0, -1, size, INK)
	overlay.draw_string(font, Vector2(74, SIZE.y-47), "ADULT MODELS     /     INDIVIDUALLY SCALED", 0, -1, 30, AQUA)
	for i in Zones.NAMES.size():
		var p := Vector2(1300 + 320 * i, SIZE.y - 59)
		overlay.draw_circle(p, 15., Zones.COLORS[i], true, -1, true)
		overlay.draw_string(font, p+Vector2(34, 11), Zones.NAMES[i], 0, -1, 34, INK)
