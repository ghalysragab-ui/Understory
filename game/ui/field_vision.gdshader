shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform bool heat = false;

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

void fragment() {
	vec3 rgb = textureLod(scene, SCREEN_UV, 0.).rgb;
	float luma = dot(rgb, vec3(.22,.69,.09));
	vec3 colour = heat ? false_colour(rgb,luma) : amplify(luma);
	vec2 p = SCREEN_UV * 2. - 1.;
	float lens = smoothstep(.41,1.91,dot(p,p));
	float scan = .988 + .012 * cos(FRAGCOORD.y * 3.14159);
	COLOR = vec4(colour * (1. - .63 * lens) * scan, 1.);
}
