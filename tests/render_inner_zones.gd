extends SceneTree
## Isolated X-ray illustration. Only the review scene uses these materials.
## Run on a display with --script ../tests/render_inner_zones.gd.
const Animal := preload("res://fauna/animal.gd")
const Giant := preload("res://fauna/river_giants.gd")
const Zones := preload("res://fauna/inner_zones.gd")
const OUT := "res://../build/shots/zones/"
const DISPLAY := preload("res://ui/Cinzel.ttf")
const W := 1800
const H := 1400
var plate := SubViewport.new()
var camera := Camera3D.new()
var overlay := Control.new()


func _initialize() -> void:
	render.call_deferred()


func material(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\n" + code
	return m


func render() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Requires a graphics display")
		quit(1)
		return
	plate.size = Vector2i(W, H)
	plate.own_world_3d = true
	plate.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	plate.msaa_3d = Viewport.MSAA_4X
	root.add_child(plate)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = H
	camera.near = 1.
	camera.far = 5000.
	camera.position = Vector3(0., 0., 2000.)
	plate.add_child(camera)
	var bg := MeshInstance3D.new()
	bg.mesh = QuadMesh.new()
	bg.mesh.size = Vector2(W, H)
	bg.position.z = -1500.
	bg.material_override = material("""
render_mode unshaded;
void fragment() {
	vec2 p = UV * vec2(1800.,1400.);
	vec2 cell = abs(fract(p / 54.) - .5);
	float grid = 1. - smoothstep(.0,.02,min(cell.x,cell.y));
	float light = max(0.,1. - length((UV - vec2(.52,.52)) * 1.56));
	float dust = fract(sin(dot(floor(p),vec2(37.51,21.32))) * 3832.77);
	ALBEDO = vec3(.017,.048,.09) + vec3(.01,.075,.102)*light + vec3(.014,.022,.027)*grid + dust*.009;
}
""")
	plate.add_child(bg)
	plate.add_child(overlay)
	overlay.draw.connect(captions)
	place(Animal.H.GORILLA, Rect2(38, 147, 742, 596), 1.89, .08)
	place(Animal.H.HOG, Rect2(859, 156, 902, 578), 1.80, .08)
	place(-1, Rect2(72, 863, 1656, 397), 1.72, .12)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path(OUT).simplify_path()
	DirAccess.make_dir_recursive_absolute(out)
	var error := plate.get_texture().get_image().save_png(out.path_join("xray.png"))
	print("Saved ", out.path_join("xray.png"))
	quit(error)


func place(kind: int, frame: Rect2, yaw: float, tilt: float) -> void:
	var holder := Node3D.new()
	plate.add_child(holder)
	var model
	if kind == -1:
		model = Giant.new()
		holder.add_child(model)
		model.setup(false, false, 255)
		model.pose(.67,.32,.42,.0)
	else:
		model = Animal.model(kind)
		holder.add_child(model)
		model.appetite = 0.
		model.animate(.64, 1.18, .17, .28, 0.)
	holder.basis = Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, yaw)
	var hull := material("""
render_mode unshaded, depth_draw_never, cull_back;
void fragment() {
	float f = abs(dot(normalize(NORMAL), vec3(0.,0.,1.)));
	float rim = pow(max(1.-f,0.), 2.0);
	float key = max(0., dot(normalize(NORMAL),normalize(vec3(-.35,.9,.41))));
	float ink = dot(COLOR.rgb,vec3(.24,.56,.2));
	vec3 aqua = mix(vec3(.06,.36,.55),vec3(.41,.89,1.),key*.55+ink*.35);
	ALBEDO = mix(aqua,vec3(.66,.98,1.),rim);
	ALPHA = .15 + .12*key + .56*rim;
}
""")
	var low := Vector3.INF
	var high := -Vector3.INF
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or not mesh.is_visible_in_tree():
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
	var carrier: MeshInstance3D = model.get_child(0)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 96
	sphere.rings = 48
	core.mesh = sphere
	carrier.add_child(core)
	core.transform = Zones.frame(carrier.mesh)
	var color := material("""
render_mode unshaded;
uniform vec3 axis_u;
uniform vec3 axis_v;
uniform vec3 axis;
uniform vec3 pink : source_color;
uniform vec3 blue : source_color;
uniform vec3 red : source_color;
uniform vec3 mint : source_color;
uniform vec3 yellow : source_color;
uniform float center_radius;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec3 q = local - axis*dot(local,axis);
	float u = dot(q,axis_u);
	float v = dot(q,axis_v);
	vec3 paint = v > .00001 ? (u > .00001 ? mint : red) : (u > .00001 ? blue : pink);
	float r = length(q);
	float seam = min(min(abs(u),abs(v)),abs(r-center_radius));
	if (r <= center_radius) {
		paint = yellow;
		seam = center_radius-r;
	}
	float edge = pow(1.-abs(dot(normalize(NORMAL),vec3(0.,0.,1.))),1.4);
	float shine = pow(max(0.,dot(normalize(NORMAL),normalize(vec3(-.3,.52,1.)))),18.);
	float key = dot(normalize(NORMAL),normalize(vec3(-.28,.6,.7)));
	vec3 lit = pow(paint,vec3(1.5)) * (.72+.3*key) + vec3(.17)*shine + .27*edge;
	if (r < center_radius) {
		float relief = sqrt(max(0.,1.-pow(r/center_radius,2.)));
		lit = mix(vec3(1.,.61,.06),yellow,relief) + vec3(.11,.13,.31)*pow(relief,8.);
	}
	ALBEDO = mix(vec3(.045,.1,.17),lit,smoothstep(.004,.014,seam));
	ALPHA = r < center_radius ? .93 : .76 + .1*edge;
}
""")
	color.set_shader_parameter("axis_u", Zones.U)
	color.set_shader_parameter("axis_v", Zones.V)
	color.set_shader_parameter("axis", (core.global_basis.inverse() * Vector3.FORWARD).normalized())
	color.set_shader_parameter("center_radius", Zones.CENTER_RADIUS)
	for i in Zones.COLORS.size():
		color.set_shader_parameter(Zones.NAMES[i].to_lower(), Zones.COLORS[i])
	color.render_priority = 2
	core.material_override = color
	yellow_orb(model.get_focus(), core, kind == -1)


# An ornamental light in the review artwork only. It has no collision,
# shadow, encounter ID or connection to the scoring calculation.
func yellow_orb(parent: MeshInstance3D, core: MeshInstance3D, long_profile: bool) -> void:
	var gem := MeshInstance3D.new()
	parent.add_child(gem)
	var mesh := SphereMesh.new()
	mesh.radius = 1.
	mesh.height = 2.
	gem.mesh = mesh
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := parent.get_aabb()
	gem.position = box.get_center()
	if long_profile:
		gem.position.z += box.size.z * .16
	gem.scale = Vector3.ONE * box.get_shortest_axis_size() * (.185 if long_profile else .22)
	var glow := material("""
render_mode unshaded, depth_draw_never;
void fragment() {
	vec3 n = normalize(NORMAL);
	float lit = clamp(dot(n,normalize(vec3(-.4,.58,.85))),0.,1.);
	float pearl = pow(max(0.,dot(n,normalize(vec3(-.33,.44,1.)))),38.);
	float edge = pow(1.-abs(n.z),2.);
	ALBEDO = mix(vec3(.96,.51,.025),vec3(1.,.93,.26),lit)+vec3(.24,.35,.62)*pearl+edge*.54;
	ALPHA = .87;
}
""")
	glow.render_priority = 3
	gem.material_override = glow
	var aura := MeshInstance3D.new()
	gem.add_child(aura)
	aura.mesh = mesh
	aura.scale = Vector3.ONE * 1.48
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var halo := material("""
render_mode unshaded, blend_add, depth_draw_never;
void fragment() {
	float radius = length(normalize(NORMAL).xy);
	ALBEDO = vec3(1.,.56,.11);
	ALPHA = .22 * (1.-smoothstep(.655,1.,radius));
}
""")
	halo.render_priority = 4
	aura.material_override = halo
	# Thread overlapping pearls between the two ornaments. Work in the
	# plate's scale so the small lights stay round on every art rig.
	var outer := gem.to_global(gem.to_local(core.global_position).normalized() * .94)
	var end := core.to_global(core.to_local(gem.global_position).normalized() * .97)
	var span := outer.distance_to(end)
	var count := maxi(8, roundi(span / 9.))
	for i in count + 1:
		var bead := MeshInstance3D.new()
		plate.add_child(bead)
		bead.mesh = mesh
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bead.material_override = glow
		var f := float(i) / count
		bead.position = outer.lerp(end, f) + Vector3.UP * sin(PI * f) * .095 * span
		bead.scale = Vector3.ONE * span / count * .61


func captions() -> void:
	var teal := Color("70ccc9")
	var pale := Color("deeff7")
	var rule := Color("285059")
	var font := ThemeDB.fallback_font
	overlay.draw_string(DISPLAY, Vector2(63, 71), "UNDERSTORY", 0, -1, 42, pale)
	overlay.draw_string(font, Vector2(1040, 67), "WILDLIFE     /     X-RAY VIEW", HORIZONTAL_ALIGNMENT_RIGHT, 692, 24, teal)
	overlay.draw_line(Vector2(62,99), Vector2(W-62,99), rule, 2.)
	overlay.draw_line(Vector2(812,145), Vector2(812,755), rule, 2.)
	var names := ["Grauer’s gorilla", "Red river hog", "Nile crocodile"]
	var centers := [Vector2(409,793),Vector2(1310,793),Vector2(900,1280)]
	for i in 3:
		var c: Vector2 = centers[i]
		overlay.draw_string(DISPLAY, c - Vector2(360,0), names[i], HORIZONTAL_ALIGNMENT_CENTER, 720, 34, pale)
	overlay.draw_line(Vector2(62,841),Vector2(W-62,841),rule,2.)
	overlay.draw_line(Vector2(62,1311),Vector2(W-62,1311),rule,2.)
	overlay.draw_string(font, Vector2(68,1365), "HIDDEN COLOR ZONES", 0, -1, 23, teal)
	for i in 5:
		var x := 585. + 226. * i
		var dot := Vector2(x,1356)
		overlay.draw_circle(dot, 10., Zones.COLORS[i], true, -1, true)
		overlay.draw_string(font, dot+Vector2(24,9), Zones.NAMES[i], 0, -1, 26, pale)
