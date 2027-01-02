shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
global uniform float lantern;
global uniform vec3 walker;
varying vec3 aura;

// One small depth-tested pool of light at the heart of a colony.
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float reach = 1.0 - smoothstep(10., 15.5, distance(walker, center));
	vec3 view = (VIEW_MATRIX * vec4(center, 1.)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view + VERTEX * reach * 1.16, 1.);
	aura = INSTANCE_CUSTOM.rgb * (.19 + .22 * smoothstep(.55, 1.23, lantern));
}

void fragment() {
	float radius = length(UV - .5) * 2.;
	ALBEDO = aura;
	ALPHA = pow(max(0., 1. - radius), 2.35);
}
