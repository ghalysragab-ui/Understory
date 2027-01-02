shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform vec3 centre;
uniform float phase;
uniform float strength;
varying vec3 offset;

void vertex() {
	offset = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz - centre;
}

void fragment() {
	float rim = pow(1. - abs(dot(NORMAL, VIEW)), 2.);
	float lum = dot(COLOR.rgb, vec3(.25,.63,.12));
	float height = offset.y + .12 * sin(offset.x*3. + phase);
	float flow = height * 8.4 + 2. * sin(offset.z*3.1 + phase) - phase*2.2;
	float glint = pow(.5+.5*sin(flow), 9.);
	float tint = height * 2.8 + phase + 1.4*lum;
	vec3 dye = .53 + .47*cos(tint + vec3(-1., 2.7,.8));
	float fringe = rim * .8 + glint * .28;
	ALBEDO = dye * (.59 + .55*lum) + .43*COLOR.rgb + vec3(.67,.85,1.)*fringe;
	ALPHA = strength * clamp(.28 + lum*.41 + fringe, .18, .95);
}
