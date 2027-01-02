shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform bool heat = false;
uniform bool goggles = false;
uniform bool moonbell = false;
// Gain, walking time, motion amount. The HUD is drawn after this pass.
uniform vec3 reverie = vec3(0.);

// Amplify the blue-green shadows without turning the sky into a white sheet.
vec3 amplify(float luma) {
	float lifted = 1. - exp(-4.8 * luma);
	vec3 tint = mix(vec3(.011,.048,.062), vec3(.18,.86,.56), lifted);
	return mix(tint, vec3(.85,1.,.81), smoothstep(.34,.95,luma));
}

// The wildlife material writes a warm, narrow colour band on its visible
// fragments. Trees, steep banks and other opaque cover still block the view.
vec3 false_colour(vec3 rgb, float luma) {
	float warmth = smoothstep(.84,.986,rgb.r) * (1. - smoothstep(.05,.15,rgb.b));
	warmth *= smoothstep(.19,.32,rgb.g) * (1. - smoothstep(.81,.94,rgb.g));
	vec3 cold = mix(vec3(.027,.022,.125), vec3(.31,.21,.49), smoothstep(.008,.31,luma));
	cold = mix(cold, vec3(.44,.48,.71), smoothstep(.25,.95,luma));
	vec3 hot = mix(vec3(1.,.204,.075), vec3(1.,.958,.53), smoothstep(.33,.79,rgb.g));
	return mix(cold, hot, warmth);
}

// Apply one exposure to all three channels. Lift dark shades most,
// roll off highlights and let the brightest canopy wash out in daylight.
vec3 daylight_lift(vec3 rgb) {
	float peak = max(rgb.r,max(rgb.g,rgb.b));
	float gain = 1. + (1. - peak) * (2.6 - 2. * peak);
	float haze = .23 * smoothstep(.34,1.,peak);
	return mix(rgb * gain, vec3(1.), haze);
}

// Continuous waves travel through the canopy. Leave the middle of the
// view steadier, and taper the bend before we reach the texture border.
vec2 ripple(vec2 uv, float t) {
	vec2 p = uv * 2. - 1.;
	float r = length(p);
	float swell = .115 * sin(2.2*t - 6.2*r) + .025 * cos(3.1*t + p.y*4.);
	float twist = .14 * sin(1.42*t + 4.*r);
	vec2 flow = vec2(sin(6.*p.y - t*1.9), cos(5.*p.x + 2.35*t));
	vec2 shift = (.5 * p * swell + .5 * vec2(-p.y,p.x) * twist + .021*flow);
	return shift * (1. - p*p) * smoothstep(.0,.63,r);
}

vec3 prismatic(vec3 rgb, vec2 uv, float t) {
	float y = dot(rgb,vec3(.24,.62,.14));
	float swirl = sin(5.2*uv.y - t*1.1 + 1.4*sin(t*.71+uv.x*6.));
	float hue = t*.98 + uv.x*4.6 + 2.35*swirl + sin(uv.y*6.+y*5.+t*.73);
	vec3 dye = .5 + .5*cos(hue+vec3(0.,2.0944,4.1888));
	vec3 vivid = max(vec3(0.), (rgb-vec3(y))*1.32 + vec3(y));
	vec3 aura = dye * (.135 + 1.24*y) * (1. - .78*y);
	return vivid*(.46+.53*dye.brg) + aura;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float amount = reverie.x;
	float t = reverie.y;
	float motion = amount * reverie.z;
	if (motion > 0.) {
		uv += motion * ripple(uv, t);
	}
	vec3 rgb = textureLod(scene, uv, 0.).rgb;
	if (moonbell) {
		rgb = daylight_lift(rgb);
	} else if (heat || goggles) {
		float luma = dot(rgb, vec3(.22,.69,.09));
		rgb = heat ? false_colour(rgb,luma) : amplify(luma);
		vec2 p = uv * 2. - 1.;
		float lens = smoothstep(.41,1.91,dot(p,p));
		float scan = .988 + .012 * cos(FRAGCOORD.y * 3.14159);
		rgb *= (1. - .63 * lens) * scan;
	}
	if (amount > 0.) {
		vec2 fringe = (uv-.5)*(.009 + .006*sin(t*2.))*motion;
		if (motion > 0.) {
			rgb.r = mix(rgb.r,textureLod(scene, uv+fringe, 0.).r, .45*motion);
			rgb.b = mix(rgb.b,textureLod(scene, uv-fringe, 0.).b, .45*motion);
		}
		rgb = mix(rgb,prismatic(rgb,uv,t),amount);
	}
	COLOR = vec4(rgb, 1.);
}
