shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://environment/paint.gdshaderinc"
global uniform vec3 current_color;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.g > 0.75) {
		// Ballistic spray. The generated diamond's thickness follows local volume.
		float age = fract(TIME*(1.6 + 0.52*COLOR.r) + COLOR.b);
		pos.x -= age * (0.35 + COLOR.r);
		pos.z += age * (COLOR.a - 0.5);
		pos.xz += gust_direction * gust(pos, TIME) * age * age * 0.11;
		pos.y += age * (1.-age) * (0.69 + COLOR.r*1.31);
	} else if (COLOR.g > 0.25) {
		pos.xz += gust_direction * 0.18 * UV.y * gust(pos, TIME);
		pos.y += UV.y * 0.15 * sin(3.*TIME + pos.z*3.0);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.);
}

void fragment() {
	float light = clamp(daylight, 0., 1.);
	vec3 pale = mix(current_color, vec3(0.87,1.0,0.95)*sky_tint, 0.36 + light*0.54);
	float opacity;
	if (COLOR.g > 0.75) {
		opacity = 0.81;
	} else if (COLOR.g > 0.25) {
		vec2 flow = vec2(UV.x,UV.y*0.45 - TIME*0.094);
		float mist = texture(ink,flow).g;
		opacity = smoothstep(0.0,0.22,UV.x)*(1.-smoothstep(0.78,1.,UV.x));
		opacity *= (1.-smoothstep(0.0,1.,UV.y)) * (0.16+0.44*mist);
	} else {
		// Flat elliptical eddies on the real receiving surface.
		vec2 delta = (UV - 0.5)*2.;
		float r = length(delta);
		float fleck = texture(ink, vec2(delta.x - TIME*0.27,delta.y*0.75)).b;
		float fringe = 1.-smoothstep(0.0,0.12,abs(sin(r*18.0-4.3*TIME+0.85*fleck)));
		float foam = 1.-smoothstep(0.26,0.54,r - 0.29*fleck);
		pale = mix(current_color, pale, max(0.45,foam*fleck*1.9));
		opacity = max(foam, fringe*smoothstep(0.2,0.48,fleck))*(1.-smoothstep(0.78,1.,r));
	}
	ALBEDO = pale;
	ALPHA = opacity * (1.-smoothstep(14.,43., distance(pos,walker)*visibility));
}
