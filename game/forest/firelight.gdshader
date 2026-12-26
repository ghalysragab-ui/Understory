shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
global uniform float lantern;
global uniform float gust_strength;
global uniform float wetness;
global uniform vec3 walker;
global uniform vec2 gust_direction;
varying vec3 glow;
varying float lit;
void vertex() {
	vec3 id = INSTANCE_CUSTOM.xyz;
	float t = TIME*(.67+.32*id.z)+id.x*48.;
	vec3 center = MODEL_MATRIX[3].xyz;
	center.xz += vec2(.84*sin(t*.57),.62*cos(t*.81));
	center.xz += gust_direction * .14 * sin(t * 1.58 + id.y * TAU);
	center.y += .23*cos(1.74*t)+.06*sin(3.13*t);
	float d = distance(center, walker);
	float flash = smoothstep(-.46,.74,cos(t*1.72)) * (.66+.34*sin(3.42*t));
	float air = (1.-.84*smoothstep(.97,2.6,gust_strength)) * (1.-.34*wetness);
	lit = smoothstep(.73,1.18,lantern) * flash * air;
	lit *= smoothstep(.6,2.,d)*(1.-smoothstep(9.,15.5,d));
	glow = mix(vec3(.097,.86,1.),vec3(1.,.71,.14),smoothstep(.39,.78,id.y));
	float width = (.192 + min(d, 9.)*.022)*smoothstep(.0,.10,lit);
	vec3 view = (VIEW_MATRIX*vec4(center,1.)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view + VERTEX * width,1.);
}
void fragment() {
	float r = length(UV - vec2(.5))*2.;
	float heart = 1.-smoothstep(.04,.114,r);
	float halo = pow(max(1.-r,0.),2.67);
	ALBEDO = glow*(1.9*heart+.70*halo) + vec3(.54,.49,.28)*heart;
	ALPHA = lit;
}
