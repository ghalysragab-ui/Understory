shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;
global uniform vec3 sky_tint;
global uniform float wetness;
global uniform float daylight;
global uniform vec3 solar;
global uniform float lantern;
uniform vec2 drift;
uniform float carry_height;
uniform float roll;
uniform float lower;
#include "res://gear_finish_paint.gdshaderinc"

void vertex() {
	brush = VERTEX.xy;
	// Camera space keeps fine inlay steady even kilometres from the landing.
	// Painted coordinates start at screen centre in a 1280 x 720 composition.
	float fy = abs(PROJECTION_MATRIX[1][1]);
	float aspect = fy / PROJECTION_MATRIX[0][0];
	float scale = min(1.0, aspect * 0.5625);
	vec2 offset = vec2(max(0.0, aspect * 225.0 - 400.0), (1.0 - scale) * 360.0);
	vec2 wrist = vec2(294., 264.);
	mat2 tilt = mat2(vec2(cos(roll), sin(roll)), vec2(-sin(roll), cos(roll)));
	vec2 xy = tilt * (VERTEX.xy - wrist) + wrist + drift;
	xy.y -= carry_height;
	if (UV.x > .5) {
		// Bring the sleeve in toward the shoulder on a downward glance.
		float reach = UV.y / .308;
		xy += vec2(-180., 28.) * lower * reach * reach;
		NORMAL = vec3((tilt * NORMAL.xy) * vec2(1., -1.), NORMAL.z);
	}
	xy = xy * scale + offset;
	float depth = 0.14 - VERTEX.z * 0.001;
	VERTEX = vec3(xy * vec2(1., -1.) * depth / (360.0 * fy), -depth);
}

void fragment() {
	if (UV.x > .5) {
		// Match the free arm's warm lantern reflections and cool silhouette.
		vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
		float glow = lantern * (1. - smoothstep(.85, 3.8, distance(INV_VIEW_MATRIX[3].xyz, vec3(-1.42, 1.92, 29.28))));
		float sun = dot(n, solar);
		float lit = .58 + .11 * n.y + .19 * smoothstep(-.18, 0., sun) + .16 * smoothstep(.64, .70, sun);
		vec3 tint = mix(vec3(.63, .66, .85), sky_tint, .76);
		vec3 paint = COLOR.rgb * tint * lit * (.76 + .24 * daylight) * (1. - .21 * wetness);
		paint += vec3(.017, .033, .065) * (.76 + .24 * n.y);
		paint += vec3(.42, .17, .04) * (.22 + COLOR.r) * glow * max(0., dot(n, vec3(-.63, .52, -.56)));
		float rim = abs(NORMAL.z);
		paint += (1. - smoothstep(.1, .34, rim)) * mix(vec3(.09, .16, .17), vec3(.34, .16, .04), glow);
		ALBEDO = mix(vec3(.04, .043, .095), paint, smoothstep(.014, .11, rim));
	} else {
		vec3 tint = mix(vec3(.79, .83, 1.), sky_tint, .58);
		vec3 ink = finish_id < 3 ? COLOR.rgb : printed_finish(COLOR.rgb, UV.x, UV.y);
		vec3 paint = ink * tint * (.79 + .21 * daylight) * (1. - .17 * wetness);
		if (UV.x > .08 && UV.x < .23) {
			// A few varnish lines follow the hand-carved profile. Let them
			// fade where the wood tapers so distant edges do not shimmer.
			float warp = sin(brush.x * .031 + UV.y * 8.) + .38 * sin(brush.x * .058);
			float ring = UV.y * 66. + brush.x * .029 + 2.6 * warp;
			float grain = smoothstep(.41, .94, sin(ring));
			float density = 1. - smoothstep(1.8, 4., fwidth(ring));
			paint *= 1.08 - density * (.18 * grain + .065 * sin(ring * .44));
		} else if (UV.x > .26) {
			// A narrow sky reflection rolls over the painted steel.
			float glint = dot(INV_VIEW_MATRIX[0].xyz, solar);
			float band = .27 + .16 * glint + .26 * roll;
			float reflection = 1. - smoothstep(.012, .078, abs(UV.y - band));
			paint += mix(vec3(.063, .096, .14), sky_tint * .23, daylight) * reflection;
		}
		ALBEDO = paint;
	}
}
