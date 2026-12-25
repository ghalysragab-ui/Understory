shader_type spatial;
render_mode unshaded;
global uniform vec3 solar;
global uniform float daylight;
global uniform float lantern;

void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float glow = lantern * (1.0 - smoothstep(1.0, 3.8, distance(p, vec3(-1.42,1.92,29.28))));
	float fill = 0.54 + 0.46 * daylight;
	float edge = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	float facing = dot(n, solar);
	// Matte black with a little cool sky bounce and a warm edge at the landing.
	vec3 ink = vec3(0.033,0.036,0.055);
	ink += vec3(0.034,0.041,0.057) * (0.5 + 0.5*n.y);
	ink += vec3(0.068,0.072,0.079) * smoothstep(0.05,0.87,facing);
	ink += vec3(0.090,0.113,0.145) * edge;
	ink += vec3(0.114,0.063,0.022) * glow * max(0.0,dot(n,vec3(-0.63,0.52,-0.56)));
	ALBEDO = ink * fill;
}
