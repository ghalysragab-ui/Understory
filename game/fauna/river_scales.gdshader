shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://fauna/river_specimen_art.gdshaderinc"
#include "res://fauna/patches.gdshaderinc"
global uniform float daylight;
global uniform vec3 solar;
global uniform vec3 sky_tint;
uniform int species;
uniform float patch_density = 0.;
varying vec2 patch_offset;
varying vec3 along;
varying vec3 world;
varying float phase;

// Swimmers point down local -Z. The wave travels from the shoulders
// to the tail. The CPU advances phase with distance, even during flight.
void vertex() {
	along = VERTEX;
	patch_offset = INSTANCE_CUSTOM.zw;
	if (specimen) {
		along.z = UV2.x;
		phase = UV2.y;
	} else {
		float f = VERTEX.z + .5;
		float beat = INSTANCE_CUSTOM.x * 6.283185;
		phase = INSTANCE_CUSTOM.y;
		float flex = max(0., f-.16);
		VERTEX.x += sin(beat - 6.1 * f) * (.008 + flex * flex * .19);
		VERTEX.y += .008 * cos(beat - 4.*f) * flex;
		if (UV.x > 1.5) {
			VERTEX.y += .13 * sin(beat + .8) * abs(VERTEX.x);
		}
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float sun = display_lamp ? 1. : clamp(daylight,.0,1.);
	vec3 pigment = COLOR.rgb;
	float shine = 0.;
	float edge = 1. - abs(dot(NORMAL,VIEW));
	if (UV.x < .5) {
		// UV.y follows the curved flank, from throat to back.
		float h = UV.y;
		float f = along.z;
		float angle = h * 15. + phase * 2. + f * 6.;
		float travel = .5 + .5 * sin(angle + edge * 5.);
		float flank = smoothstep(-.31,-.18,f);
		if (species == 0) {
			// A living opal stripe over a blue to violet flank.
			vec3 opal = mix(vec3(.21,.39,.95),vec3(.25,1.,.88),travel);
			pigment = mix(pigment,opal,.79*smoothstep(-.74,-.08,h));
			float line = abs(h - .14 - f * .22);
			shine = (1.-smoothstep(.12,.30,line)) * flank;
			pigment = mix(pigment,mix(vec3(1.,.37,.14),vec3(1.,.91,.38),travel),shine);
		} else if (species == 1) {
			// Tigerfish carry fine, nearly parallel charcoal pinstripes.
			float pin = 4.3*h + .35*cos(5.*f) + .3*phase;
			float stripe = 1.-smoothstep(.05,.16+min(.3,fwidth(pin)),abs(fract(pin)-.5));
			pigment *= 1. - .71*stripe*flank*smoothstep(-.7,-.32,h);
			shine = .24 * (1.-stripe)*travel;
		} else {
			// Two bowed ivory bands enclosing the dark saddle.
			float band = abs(abs(f-.125-.027*h*h) - .064);
			shine = 1.-smoothstep(.009,.022,band);
			pigment = mix(pigment,vec3(.91,1.,.88),shine);
		}
		// Broken rows of reflecting scales. Suppress distant sparkle.
		vec2 row = vec2(f*36., h*7.);
		float fade = 1.-smoothstep(.14,.62,max(fwidth(row.x),fwidth(row.y)));
		row.x += .5 * floor(row.y);
		vec2 arc = fract(row)-.5;
		float dots = smoothstep(.23,.37,arc.x+.8*arc.y*arc.y);
		pigment += vec3(.19,.28,.22)*dots*travel*fade*flank;
	}
	float light = specimen ? .68 : .5+.5*sin(world.x*7.+world.z*3.8-TIME*2.+sin(11.*world.z-TIME));
	vec3 wash = mix(vec3(.24,.39,.69),vec3(1.08,1.04,1.),sun);
	float rim = edge*edge;
	vec3 body = pigment * wash * (.84+.26*light+.08*phase);
	body += pigment*(.28*rim + (.27+.54*(1.-sun))*shine);
	// Only the live batches enable these markings. Keep the fine ink visible.
	if (patch_density > 0. && !specimen && abs(UV.x - 1.) > .5) {
		vec4 pattern = vec4(patch_density, patch_offset, floor(patch_offset.x * 4.));
		body = patch_paint(body, along, pattern);
	}
	float depth = smoothstep(.12,1.8,-world.y);
	ALBEDO = mix(body,vec3(.025,.17,.24),.39*depth);
	if (specimen) ALBEDO = specimen_tone(ALBEDO);
}
