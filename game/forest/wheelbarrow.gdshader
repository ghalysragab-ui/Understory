shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
uniform bool loaded = false;
varying vec3 p;
varying vec3 n;
varying vec3 local;
varying vec3 face;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	n = MODEL_NORMAL_MATRIX * NORMAL;
	local = VERTEX;
	face = abs(NORMAL);
}

vec3 fabric(vec2 uv) {
	vec2 q = abs(uv - .5);
	vec2 tile = abs(fract(uv * 3.) - .5);
	float d = tile.x + tile.y;
	vec3 c = vec3(.047,.244,.286);
	if (d < .43) { c = vec3(.95,.61,.20); }
	if (d < .34) { c = vec3(.68,.15,.085); }
	if (d < .16) { c = vec3(1.,.80,.31); }
	if (q.x > .39) { c = vec3(.94,.59,.22); }
	if (q.x > .41) { c = vec3(.69,.12,.069); }
	if (q.x > .48) { c = vec3(.98,.71,.26); }
	return c;
}

void fragment() {
	float part = UV2.x;
	vec3 tint = COLOR.rgb;
	float facet = .74 + .19*n.y - .11*n.x + .065*n.z;
	if (part > .5 && part < 1.5) {
		// Anchor grain to the boards as the barrow turns or tilts.
		vec2 q = face.y > .68 ? local.xz : (face.x > .57 ? local.yz : local.yx);
		vec3 grain = texture(ink,q * vec2(3.6,.77)).rgb;
		tint += vec3(.48,.32,.24)*(dot(grain,vec3(.4,.32,.28))-.5);
	} else if (part > 1.5 && part < 2.5) {
		float shine = abs(dot(n, normalize(walker - p)));
		tint += vec3(.16,.29,.37) * smoothstep(.54,.63,shine) * (1.-smoothstep(.71,.86,shine));
		facet += .12;
	} else if (part > 2.5 && part < 3.5) {
		tint = fabric(UV);
	} else if (part > 3.5 && part < 4.5) {
		float band = fract(UV.y * 11. + UV.x * .125);
		tint += vec3(.05,.29,.24)*smoothstep(.0,.24,band);
		if (band < .08) { tint *= .65; }
	} else if (part > 4.5) {
		float reed = fract(local.z * 51. + .03*sin(local.x*13.));
		tint *= .74 + .26 * smoothstep(.0,.28,reed);
		if (fract(local.x * 9. + .5) < .06) { tint *= .44; }
		float edge = max(abs(local.x)*2.67, abs(local.z)*1.96);
		facet *= .98 - .46 * smoothstep(.74,1.,edge);
		if (loaded) { facet *= .53 + .47 * smoothstep(.46,1.,edge); }
	}
	shade = shade_at(p) * .31;
	vec3 painted = paint(tint*facet,p,n);
	ALBEDO = mix(tint*facet*sky_tint, painted, .66);
	EMISSION = ALBEDO;
}
