shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 solar;
global uniform vec3 sky_tint;
global uniform float wetness;
global uniform float daylight;
global uniform float lantern;

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float glow = lantern * (1.0 - smoothstep(0.85, 3.8, distance(p, vec3(-1.42,1.92,29.28))));
	float sky = clamp(daylight, 0., 1.);
	float rim = abs(dot(NORMAL,VIEW));
	float facing = dot(n, solar);
	float lit = 0.58 + 0.11*n.y + 0.19*smoothstep(-0.18,0.,facing) + 0.16*smoothstep(0.64,0.70,facing);
	vec3 tint = mix(vec3(0.63,0.66,0.85),sky_tint,0.76);
	vec3 coat = COLOR.rgb * tint * lit * (0.76+0.24*sky) * (1.-0.21*wetness);
	coat += vec3(0.017,0.033,0.065) * (0.76 + 0.24*n.y);
	coat += vec3(0.42,0.17,0.04) * (0.22+COLOR.r) * glow * max(0.,dot(n,vec3(-0.63,0.52,-0.56)));
	coat += (1.-smoothstep(0.1,0.34,rim))*mix(vec3(.09,.16,.17),vec3(.34,.16,.04),glow);
	ALBEDO = mix(vec3(0.04,0.043,0.095),coat,smoothstep(0.014,0.11,rim));
}
