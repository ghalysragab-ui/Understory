shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying vec3 local;

void vertex() {
	local = VERTEX;
	p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	n = MODEL_NORMAL_MATRIX * NORMAL;
}

vec3 weave() {
	float x = abs(local.x);
	float strip = local.z - min(0., local.y);
	float diamond = abs(fract(x * 6. + .5) - .5) + abs(fract(strip * 6. + .5) - .5);
	vec3 dye = vec3(.035,.24,.29);
	if (diamond < .45) { dye = vec3(.21,.52,.46); }
	if (diamond < .36) { dye = vec3(.055,.18,.235); }
	if (diamond < .23) { dye = vec3(.85,.32,.16); }
	if (diamond < .11) { dye = vec3(1.,.74,.27); }
	if (x > .259) { dye = vec3(.91,.58,.26); }
	if (x > .268 && x < .326) {
		dye = vec3(.69,.17,.12);
		if (abs(x-.297) + abs(fract(strip*13.)-.5) * .058 < .023) { dye = vec3(1.,.79,.39); }
	}
	return dye;
}

void fragment() {
	float part = UV2.x;
	vec3 tint = COLOR.rgb;
	float glow = pool(local,vec3(.595,.178,-.197),.84) * lantern;
	float facet = .62 + .23*n.y - .105*n.x + .11*n.z;
	if (part > .5 && part < 1.5) {
		vec2 q = vec2(local.x+local.z,local.y);
		if (local.y < -.14 && abs(local.x) > .61) { q = q.yx; }
		if (n.y > .65) { q = local.xz; }
		vec3 grain = texture(ink,q.yx * vec2(2.5,.49)).rgb;
		tint += vec3(.54,.32,.18)*(dot(grain,vec3(.4,.32,.28))-.5);
	} else if (part > 1.5 && part < 2.5) {
		float shine = dot(n,normalize(walker-p));
		float band = smoothstep(.62,.7,shine) * (1.-smoothstep(.83,.9,shine));
		tint += vec3(.23,.37,.45)*band;
		facet *= .85 + .23*n.y + .13*step(.2, n.z);
	} else if (part > 2.5 && part < 3.5) {
		tint = weave();
	}
	// Contact shading under the ledger, scales, lamp, ink and coins.
	if (local.y < .008 && local.y > -.005 && n.y > .9) {
		vec2 v = local.xz;
		float d = min(length(v - vec2(-.531,.037))-.095, length(v - vec2(.595,-.197))-.101);
		d = min(d, length(v-vec2(.412,.09))-.055);
		d = min(d,length(max(abs(v-vec2(.0,.116))-vec2(.232,.155),vec2(0.))));
		d = min(d,length(max(abs(v-vec2(.61,.158))-vec2(.104,.033),vec2(0.))));
		facet *= .44 + .56*smoothstep(.0,.06,d);
	}
	if (local.y < -.1 && abs(local.z) < .34) {
		facet *= .56 + .43*smoothstep(.0,.18,-local.y-.1);
	}
	shade = shade_at(p) * .33;
	vec3 painted = paint(tint*facet,p,n);
	ALBEDO = mix(tint*facet*sky_tint, painted, .34);
	ALBEDO += glow * vec3(.42,.24,.07)*tint;
	EMISSION = ALBEDO;
	if (part > 3.5) {
		ALBEDO = vec3(0.);
		EMISSION = vec3(1.,.37,.035) + vec3(0.,.54,.43)*(1.-1.5*length(UV-.5));
		EMISSION *= .8 + .22*lantern + .028*sin(TIME*6.);
	}
}
