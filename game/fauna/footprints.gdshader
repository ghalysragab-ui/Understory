shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

global uniform vec3 sky_tint;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec4 mark;
varying vec3 p;

void vertex() {
	mark = INSTANCE_CUSTOM;
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float pad(vec2 q, vec2 size) {
	return length(q/size) - 1.;
}

float impression(vec2 q, float shape) {
	if (shape < .05) {
		// A narrow cleft opens at the heel. One toe presses deeper.
		q.x += .048*q.y;
		q.x = abs(q.x) - .365 - .068*q.y;
		return pad(q,vec2(.292 + .085*q.y,.807));
	}
	if (shape < .15 || shape > .45) {
		// Four irregular toe pads and a softly scalloped heel.
		if (shape > .45) { q.x *= 1.18; q.y -= .075; }
		float heel = pad(q-vec2(.03,.31),vec2(.517,.394));
		vec2 toes = vec2(abs(q.x), q.y+.086*q.x);
		float tip = pad(toes-vec2(.213,-.55),vec2(.169,.247));
		float edge = pad(toes-vec2(.584,-.248),vec2(.159,.224));
		return min(min(tip,edge),heel+.093*cos(q.x*11.));
	}
	if (shape < .25) {
		// A broad compressed pad. Short scallops break the leading edge.
		float sole = pad(q-vec2(.032,.065),vec2(.768,.743));
		sole += .037*sin(12.*q.x+q.y)*smoothstep(.37,.71,-q.y);
		float nail = pad(vec2(mod(q.x+.17,.293)-.143,q.y+.79-.61*q.x*q.x),vec2(.116,.074));
		return min(sole,max(.17*nail,abs(q.x)-.59));
	}
	if (shape < .35) {
		// Splayed bird toes, shorter outside and behind.
		float middle = pad(q+vec2(.0,.19),vec2(.094,.72));
		q.x = abs(q.x) + .043*q.y;
		float toe = pad(vec2(q.x+q.y*.88-.194,q.y+.061),vec2(.114,.477));
		float heel = pad(q-vec2(.107,.55),vec2(.091,.298));
		return min(middle,min(toe,heel));
	}
	// A long palm and a shorter thumb set well back.
	float hand = pad(q-vec2(-.07,.275),vec2(.45,.522));
	vec2 finger = vec2(abs(q.x+.04), q.y+.088*q.x);
	float distal = pad(finger-vec2(.13,-.466),vec2(.094,.371));
	float side = pad(finger-vec2(.391,-.357),vec2(.103,.292));
	float thumb = pad(q-vec2(.556,.106),vec2(.136,.225));
	return min(min(hand,thumb),min(distal,side));
}

void fragment() {
	vec3 texture_ink = texture(ink,p.xz*1.65).rgb;
	vec2 q = (UV-.5)*2.;
	q.x *= mark.g > .5 ? -1. : 1.;
	q += (texture_ink.rg-.5)*.145;
	float d = impression(q,mark.r);
	// Broken pressure on the sides, reflected ochre at the raised lip.
	float lip = smoothstep(-.18,.21,d) * smoothstep(-.53,.64,q.y + q.x*.37);
	float depth = 1. - smoothstep(-.22,.24,d);
	float flecks = clamp(texture_ink.g*1.48+.27,.35,1.);
	float near = 1. - smoothstep(20.,60.,length(CAMERA_POSITION_WORLD-p));
	vec3 clay = mix(vec3(.092,.044,.091),vec3(.048,.047,.095),mark.b);
	if (mark.r > .15 && mark.r < .25) { clay *= vec3(.75,.91,1.1); }
	ALBEDO = mix(clay,vec3(.59,.354,.192),lip) * sky_tint;
	ALPHA = mark.a * depth * flecks * near;
}
