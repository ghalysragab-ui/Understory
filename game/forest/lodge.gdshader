shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
uniform vec3 centre;
uniform vec4 furnishings;
varying vec3 p;
varying vec3 n;
varying vec3 local;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	n = MODEL_NORMAL_MATRIX * NORMAL;
	local = VERTEX;
}

vec3 weave(vec2 uv) {
	vec2 v = abs(uv - .5);
	float border = max(v.x, v.y);
	vec2 pattern = abs(fract(uv * vec2(5., 8.)) - .5);
	float d = pattern.x + pattern.y;
	vec3 dye = vec3(.58, .12, .095);
	if (d < .46) { dye = vec3(.97, .62, .22); }
	if (d < .4) { dye = vec3(.046, .19, .24); }
	if (d < .28) { dye = vec3(.11, .45, .45); }
	if (d < .14) { dye = vec3(.98, .73, .29); }
	if (border > .421) { dye = vec3(.98, .65, .26); }
	if (border > .432) { dye = vec3(.043, .22, .258); }
	if (border > .442 && border < .478) {
		float mid = min(v.x, v.y);
		if (abs(border - .46) + abs(fract(mid * 22.) - .5) * .036 < .015) {
			dye = vec3(.98, .63, .26);
		}
	}
	if (border > .48) { dye = vec3(.85, .32, .14); }
	if (border > .49) { dye = vec3(.096, .084, .164); }
	return dye;
}

void fragment() {
	vec3 room = (p - centre).zyx * vec3(1.,1.,-1.);
	vec3 tint = COLOR.rgb;
	vec3 axis = abs(n);
	float part = UV2.x;
	float facet = .65 + .22 * n.y - .12 * n.x + .095 * n.z;
	if (part > .5 && part < 1.5) {
		vec2 q = axis.y > .66 ? local.zx : vec2(local.y,local.x+local.z);
		if (local.z > 2.78 && axis.y > .66) { q = q.yx; }
		vec3 grain = texture(ink,q * vec2(2.7,.47)).rgb;
		tint += vec3(.50,.30,.18) * (dot(grain,vec3(.4,.32,.28))-.5);
	} else if (part > 1.5 && part < 2.5) {
		float shine = dot(n, normalize(walker - p));
		float band = smoothstep(.62,.69,shine) * (1.-smoothstep(.83,.9,shine));
		tint += vec3(.24,.35,.43) * band;
		facet += .13;
	} else if (part > 2.5 && part < 3.5) {
		tint = weave(UV);
	} else if (part > 4.5 && part < 5.5) {
		vec2 threads = abs(fract(UV * 21.)-.5);
		if (min(threads.x, threads.y) > .31) { tint *= .34; }
	} else if (part > 5.5) {
		float edge = abs(fract(local.z * 3.7 + floor(abs(local.x) * 2.7) * .5) - .5);
		tint *= 1. - .32 * smoothstep(.42,.49,edge);
	}

	shade = shade_at(p) * .25;
	vec3 mirror = vec3(abs(room.x), room.yz);
	float porch = pool(mirror,vec3(1.14,2.05,3.02),2.48);
	float lamps = pool(mirror,vec3(1.28,2.56,.22),3.35);
	float case_light = pool(vec3(fract(room.x),room.yz),vec3(.5,2.06,-2.19),1.63);
	float glow = (.44 + lantern * .56) * (porch + .64 * lamps + .77 * case_light);
	glow += .48 * pool(mirror, vec3(.75,.38,3.56), 2.38);
	// The four spots are mirrored across the rug. Move the contact shading
	// and the lantern table's amber spill with the purchased pieces.
	if (mirror.x > 1.13 && abs(room.z) < 2.65) {
		vec2 pair = room.x < 0. ? furnishings.xy : furnishings.zw;
		float near_id = room.z > .53 ? pair.x : pair.y;
		vec3 offset = mirror - vec3(2.50,0.,room.z > .53 ? 1.51 : -.45);
		if (room.y < .04 && near_id > 0.) {
			float spread = near_id == 3. ? .46 : .81;
			facet *= .41 + .59 * smoothstep(.08,spread,length(offset.xz));
		}
		if (near_id == 4.) { glow += .82 * pool(offset,vec3(0.,1.,0.),1.12); }
	}
	float indoor = 1. - smoothstep(2.56,2.78,abs(room.z));
	float contact = min(3.25-abs(room.x),room.z+1.59);
	contact = min(contact,2.57-room.z + 1. - smoothstep(.85,1.,abs(room.x)));
	if (room.y < .1 && abs(room.z) < 2.64) {
		facet *= .56 + .44 * smoothstep(.0,.39,contact);
	}
	vec3 base = paint(tint * facet, p, n);
	base = mix(base, tint * facet * vec3(1.03,.84,.83), indoor * .34);
	base += glow * vec3(.92,.53,.21) * (.089 + tint * facet);
	ALBEDO = base;
	EMISSION = base;
	if (part > 3.5 && part < 4.5) {
		ALBEDO = vec3(0.);
		EMISSION = vec3(1.,.44,.055) + vec3(0.,.53,.38) * (1.-1.56*length(UV-.5));
		EMISSION *= .84+.18*lantern+.027*sin(TIME*6.);
	}
}
