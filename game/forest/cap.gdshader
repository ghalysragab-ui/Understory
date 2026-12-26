shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 sky_tint;
global uniform vec3 walker;
global uniform float lantern;
global uniform vec3 solar;
varying vec2 pigment;
varying float visible;
void vertex() {
	pigment = INSTANCE_CUSTOM.xy;
	visible = 1.0-smoothstep(10.,15.5,distance(walker, MODEL_MATRIX[3].xyz));
	VERTEX *= visible;
}

void fragment() {
	float a = TAU * UV.x;
	float y = UV.y;
	float turn = dot(solar.xz, vec2(cos(a),sin(a)));
	float detail = 1.-smoothstep(.012,.052,fwidth(UV.x));
	float stripe = .5+.5*cos(a * 22.+.5*y);
	float ribs = mix(.5,stripe,detail);
	float night = smoothstep(.66,1.18,lantern) * (1.-.67*smoothstep(.54,.91,sky_tint.r));
	vec3 glow = mix(vec3(.054,.93,.94),vec3(.35,.54,1.),pigment.x);
	float top = smoothstep(3.9,6.85,y);
	float rim = 1.-smoothstep(.09,.62,abs(y-3.62));
	float stem = 1.-smoothstep(1.9,2.6,y);
	vec3 dye = mix(vec3(.68,.19,.13),vec3(.56,.21,.59),pigment.x);
	vec3 cap = mix(vec3(.21,.07,.2),dye,smoothstep(2.3,4.1,y)) + vec3(.29,.27,.06)*top;
	cap = mix(cap, vec3(.8,.56,.33), .59*rim);
	cap = mix(cap, vec3(.41,.22,.23),stem);
	cap *= .76 + .16*turn + .17*ribs;
	float gills = (1.-stem) * (1. - smoothstep(3.08,3.9,y));
	float spots = smoothstep(.8,.94,stripe)*(1.-smoothstep(.05,.39,abs(y-4.61-.24*cos(a*8.))))*detail;
	float inner = .17+.63*gills*(.49+.51*ribs)+.86*rim+.51*spots+.40*top;
	ALBEDO = sky_tint*(cap+spots*vec3(.36,.32,.21)) + glow*night*inner*(1.02+.18*pigment.y);
}
