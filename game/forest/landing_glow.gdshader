shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
global uniform float lantern;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float halo = max(0.0,1.0-2.0*distance(UV,vec2(0.5)));
	ALBEDO = vec3(1.0,0.36,0.018);
	ALPHA = halo*halo*halo*lantern*0.73;
}
