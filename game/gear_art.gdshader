shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;
global uniform vec3 sky_tint;
global uniform float wetness;
global uniform float daylight;
uniform vec2 drift;

void vertex() {
	// Camera space keeps fine inlay steady even kilometres from the landing.
	// Painted coordinates start at screen centre in a 1280 x 720 composition.
	float fy = abs(PROJECTION_MATRIX[1][1]);
	float aspect = fy / PROJECTION_MATRIX[0][0];
	float scale = min(1.0, aspect * 0.5625);
	vec2 offset = vec2(max(0.0, aspect * 225.0 - 400.0), (1.0 - scale) * 360.0);
	vec2 xy = (VERTEX.xy + drift) * scale + offset;
	float depth = 0.14 - VERTEX.z * 0.001;
	VERTEX = vec3(xy * vec2(1., -1.) * depth / (360.0 * fy), -depth);
}

void fragment() {
	vec3 tint = mix(vec3(0.79, 0.83, 1.), sky_tint, 0.58);
	ALBEDO = COLOR.rgb * tint * (0.79 + 0.21 * daylight) * (1. - 0.17 * wetness);
}
