shader_type spatial;
render_mode unshaded;
global uniform vec3 current_color;
global uniform vec3 sky_tint;
global uniform vec3 solar;
varying vec3 direction;

void vertex() {
	direction = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(direction);
	float gleam = dot(n, solar);
	vec3 glass = current_color * (0.54 + 0.34 * smoothstep(-.6, .0, gleam));
	vec3 glint = vec3(.84, 1., .96) * sky_tint;
	ALBEDO = mix(glass, glint, .29 + .71 * smoothstep(.24, .66, gleam + .26 * n.y));
}
