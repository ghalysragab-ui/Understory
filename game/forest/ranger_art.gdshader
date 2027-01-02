shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

global uniform float field_vision;
uniform float dye = 0.0;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 normal = normalize(n);
	vec3 pigment = COLOR.rgb;
	float facing = dot(normal, solar);
	float edge = 1.0 - abs(dot(normal, normalize(walker-p)));
	float band = .77 + .11*normal.y + .16*smoothstep(-.35,-.19,facing)
		+ .11*smoothstep(.6,.66,facing);
	// Alternate the cloth dye from patrol to patrol. Keep faces and brass unchanged.
	if (pigment.g > pigment.r && pigment.g > pigment.b) {
		pigment += dye*vec3(.07,.02,-.04);
	}
	vec3 colour = pigment*band*(1.-.13*wetness);
	colour += vec3(.018,.046,.086)*(1.-smoothstep(-.3,.4,facing));
	colour += smoothstep(.68,.91,edge)*mix(vec3(.053,.17,.17),vec3(.19,.104,.038),daylight);
	colour = mix(colour, vec3(.04,.047,.103), .65*smoothstep(.92,.994,edge));
	shade = shade_at(p)*.33;
	if (field_vision > 1.5) {
		ALBEDO = vec3(.99,.35+.38*band,.11);
	} else {
		ALBEDO = paint(colour,p,normal);
	}
	EMISSION = ALBEDO;
}
