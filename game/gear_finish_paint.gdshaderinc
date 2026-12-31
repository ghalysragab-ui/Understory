// A small two-colour print over the original painted shading. Distances
// are in illustration pixels, before the camera and idle animation move it.
uniform int finish_id = 0;
uniform bool upright;
uniform vec3 base_dye;
uniform vec3 foil;
uniform vec3 enamel;
varying vec2 brush;

float cut(float d, float aa) {
	return 1. - smoothstep(-aa, aa, d);
}

vec2 tile(vec2 p, vec2 span) {
	p.x += .5 * span.x * mod(floor(p.y / span.y + .5), 2.);
	return mod(p + .5 * span, span) - .5 * span;
}

vec2 print_inks(vec2 p, float aa) {
	if (finish_id == 3) {
		// Floating pads, each with a notch, a curled ripple and a gold seed.
		vec2 q = tile(p, vec2(34., 19.));
		q.y *= 1.35;
		float r = length(q);
		float pad = cut(r - 8., aa) * cut(q.x * .45 - abs(q.y + .21*q.x), aa);
		float ripple = cut(abs(r - 10.7) - .70, aa) * smoothstep(-5., 6., q.y);
		float seed = cut(length(q - vec2(2., -1.)) - 2.5, aa);
		float dash = cut(length((q - vec2(14., -5.)) * vec2(.46, 1.)) - 1.5, aa);
		return vec2(max(ripple, pad * (.66 + .036 * q.y)), max(seed, dash));
	}
	if (finish_id == 4) {
		// Overlapping feathers. A dark seam separates the two vanes.
		vec2 q = tile(p, vec2(24., 18.));
		float seam = abs(q.x - .69 * abs(q.y) + 2.);
		float taper = 1. - smoothstep(2., 9., abs(q.y));
		float vane = cut(seam - 2.5, aa) * (.55 + .45*taper);
		float spine = cut(abs(q.y) - .85, aa) * cut(abs(q.x + 4.) - 5., aa);
		float eye = cut(length((q - vec2(6., 0.)) * vec2(.72, 1.)) - 3.1, aa);
		return vec2(max(vane, spine), eye);
	}
	if (finish_id == 5) {
		// Silver crescent and the broken line of its reflection.
		vec2 q = tile(p, vec2(36., 24.));
		vec2 moon = q + vec2(0., 2.6);
		float c = cut(length(moon) - 7., aa) * (1. - cut(length(moon - vec2(3.8, -2.)) - 6., aa));
		float bead = cut(length(moon - vec2(8., -3.)) - 1.8, aa);
		float wave = abs(q.y - 7.5 - 1.25 * sin(q.x * .28));
		float ripple = cut(wave - 1.35, aa) * (1. - smoothstep(8., 17., abs(q.x)));
		return vec2(max(c, bead), ripple);
	}
	if (finish_id == 6) {
		// Five rounded petals around a warm eye, with pointed paired leaves.
		vec2 q = tile(p, vec2(33., 22.));
		float r = length(q);
		float u = q.x / max(r, .01);
		float bloom = u * (u*u*(16.*u*u - 20.) + 5.);
		float flower = cut(r - 7.2 - 1.85*bloom, aa);
		vec2 leaf = vec2(abs(q.x) - 12., q.y + 2.);
		float blade = cut(abs(leaf.x) * .52 + abs(leaf.y + .5*leaf.x) - 2.4, aa);
		float center = cut(r - 2.75, aa);
		return vec2(max(flower, .6 * blade), center);
	}
	// Alternating stars form a chain of fine luminous threads.
	vec2 q = tile(p, vec2(36., 20.));
	vec2 k = abs(q);
	float star = cut(k.x + k.y * .86 + .38*k.x*k.y - 8., aa * 1.55);
	float link = cut(abs(k.y - k.x * .556) - .77, aa);
	float pearl = cut(length(vec2(k.x - 14., q.y + 1.)) - 1.95, aa);
	return vec2(max(star, .74 * link), max(pearl, cut(length(q) - 2.45, aa)));
}

vec3 printed_finish(vec3 original, float surface, float edge) {
	// Keep the ink contours, varnish and highlights from each illustration.
	vec2 p = upright ? vec2(brush.y, -brush.x) : mat2(vec2(.894, -.447), vec2(.447, .894)) * brush;
	float aa = clamp(.67 * max(fwidth(brush.x), fwidth(brush.y)), .45, 1.75);
	float value = max(original.r, max(original.g, original.b));
	float body = smoothstep(.19, .30, value);
	bool polished = surface > .26;
	vec3 ground = mix(original, base_dye * (.54 + value), polished ? .33 : .36);
	if (surface < .08) {
		// Let the solid borders, enamel and tiny reflections frame the print.
		if (!upright) return original;
		vec3 shade = mix(base_dye, vec3(.086, .090, .184), .42);
		if (min(distance(original, base_dye), distance(original, shade)) > .04) return original;
	}
	vec2 inks = print_inks(p, aa);
	if (polished) {
		// A hairline of enamel at the border leaves the light streak visible.
		ground = mix(ground, enamel, .7 * (1. - smoothstep(.014, .046, abs(edge - .67))));
		inks *= .15;
	} else if (!upright) {
		float gold = smoothstep(.32, .9, original.r) * smoothstep(.07, .35, original.r - original.b);
		ground = mix(ground, foil * (.4 + .66*value), gold * .40);
	}
	vec3 pigment = mix(ground, foil, inks.x * .96);
	pigment = mix(pigment, enamel, inks.y);
	return mix(original, pigment, body);
}
