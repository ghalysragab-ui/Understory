shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.012, 0.009, 0.05);
	ALPHA = (1.0-smoothstep(0.25,1.0,r))*0.54;
}
