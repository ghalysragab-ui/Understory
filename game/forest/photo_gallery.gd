extends MeshInstance3D
## Contact prints hang on the six brass-trimmed cabinet doors. Pack them
## together on submission so the whole gallery costs one draw near camp.
const Album := preload("res://fieldwork.gd")
const PAPER := Color("f9dfaf")
const PANEL := Vector2i(512, 312)
var hung := 0


func refresh(album: Album) -> void:
	if hung == album.paid:
		return
	hung = album.paid
	mesh = null
	if not hung:
		return
	var sheet := Image.create(PANEL.x * 3, PANEL.y * 2, false, Image.FORMAT_RGB8)
	sheet.fill(Color("582d2e"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Album.ROUTE:
		if not (hung & (1 << i)):
			continue
		var photo := Image.new()
		if photo.load_jpg_from_buffer(album.prints[i].jpeg) != OK or photo.get_size() != Album.SIZE:
			continue
		var corner := Vector2i(i % 3, int(i / 3.)) * PANEL
		var frame := Rect2i(corner, PANEL)
		sheet.fill_rect(frame.grow(-4), Color("e19c46"))
		sheet.fill_rect(frame.grow(-7), PAPER)
		sheet.blit_rect(photo, Rect2i(Vector2i.ZERO, Album.SIZE), corner + Vector2i(16, 16))
		for x in [40, 472]:
			sheet.fill_rect(Rect2i(corner + Vector2i(x, 293), Vector2i(6, 5)), Color("64394e"))
		var centre := Vector3(i - 2.5, .46, -1.518)
		var extent := Vector2(PANEL) * .00146
		for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			st.set_uv((Vector2(corner) + Vector2.ONE + uv * Vector2(PANEL - 2 * Vector2i.ONE)) / Vector2(sheet.get_size()))
			st.add_vertex(centre + Vector3((uv.x - .5) * extent.x, (.5 - uv.y) * extent.y, 0.))
	sheet.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("e6d7cb")
	mat.albedo_texture = ImageTexture.create_from_image(sheet)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 14.
	material_override = mat
	mesh = st.commit()
