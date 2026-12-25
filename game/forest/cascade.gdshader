shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://environment/paint.gdshaderinc"
global uniform vec3 current_color;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (COLOR.g > 0.5) {
		// Anchor each sheet at its lip and break the tail into little flutes.
		float phase = 11.0 * UV.y - TIME * 5.0 + COLOR.b * 9.0;
		float tail = UV.y * (0.65 + 0.35 * sin(phase));
		pos.x += 0.047 * tail * cos(43.0 * pos.z + phase);
		pos.z += tail * 0.034 * sin(phase);
		pos.xz += gust_direction * tail * gust(pos, TIME) * 0.024;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}

void fragment() {
	// UV.y follows time of flight, so the painted ribbons stretch and
	// accelerate over each ledge. The stepped pigment is fixed in the flow.
	float t = UV.y;
	float v = t - TIME * 1.17 + COLOR.b;
	float along = pos.z + 0.012*sin(11.*v + 6.*pos.z);
	vec3 stripe = texture(ink, vec2(along*0.36, v*0.25), -0.6).rgb;
	vec3 cuts = texture(ink, vec2(along*0.62, v*0.41 + 0.035*TIME), -0.9).rgb;
	float pigment = 0.63*stripe.b + 0.37*cuts.r;
	float side = abs(UV.x*2.0-1.0);
	float light = clamp(daylight, 0., 1.);
	vec3 white = mix(vec3(0.37,0.89,1.0),vec3(0.96,1.,0.94),light)*sky_tint;
	vec3 fine = current_color*1.12;
	vec3 deep = vec3(0.015,0.19,0.27)*sky_tint;
	vec3 c;
	if (COLOR.g > 0.5) {
		float flutes = 0.083*sin(42.*along + 0.55*cos(8.*v)) + 0.07*sin(19.*along);
		float edge = smoothstep(0.82,0.97,side);
		float crest = 1.0-smoothstep(0.,0.15,t);
		float impact = smoothstep(0.79,1.,t);
		float power = pigment + flutes + 0.15*edge + 0.22*crest + 0.19*impact;
		c = mix(deep, fine, 0.17 + 0.75*smoothstep(0.40,0.54,power));
		c = mix(c, white, smoothstep(0.67,0.725,power));
	} else {
		float crest = smoothstep(0.91,1.,t) * 0.17;
		c = mix(deep, fine, 0.06 + pigment * 0.58);
		c = mix(c, fine, smoothstep(0.59,0.67,pigment + crest));
		c = mix(c, white, smoothstep(0.75,0.83,pigment + crest));
	}
	ALBEDO = mix(c, haze_color, smoothstep(13., 53., distance(pos, walker)*visibility));
}
