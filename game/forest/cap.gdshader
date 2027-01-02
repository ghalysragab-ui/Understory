shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 sky_tint;
global uniform vec3 walker;
global uniform float lantern;
global uniform vec3 solar;
varying vec3 dye;
varying float kind;
varying float seed;
varying float side;

void vertex() {
	dye = INSTANCE_CUSTOM.rgb;
	kind = floor(INSTANCE_CUSTOM.w);
	seed = fract(INSTANCE_CUSTOM.w);
	float a = TAU * UV.x;
	float r = UV2.y;
	float cap = smoothstep(3., 5., UV.y);
	float wave = sin(a * 3. + seed) + .42 * cos(a * 5.);
	float scallop = .03 * wave;
	float lift = .009 * wave;
	// Alter the radial profile around the curved stem. The central crown
	// stays at exactly the same local coordinates as the interaction point.
	if (kind < .5) {
		lift -= .033 * r;
	} else if (kind < 1.5) {
		lift += .071 * r;
		scallop += .093 * sin(a * 5.);
	} else if (kind < 2.5) {
		lift -= .067 * (1. - r);
		scallop += .12 * cos(a * 7.);
	} else if (kind < 3.5) {
		lift += .115 * r + .018 * cos(a * 8.);
		scallop += .10 * cos(a * 8.);
	} else if (kind < 4.5) {
		lift += .042 * r;
		scallop += .19 * cos(a * 9.);
	} else if (kind < 5.5) {
		lift -= .035 * r - .014 * cos(a * 5.);
		scallop += .13 * cos(a * 5.);
	} else {
		lift -= .045 * (1. - r) + .018 * cos(a * 6. + r * 2.);
		scallop += .14 * cos(a * 6. + r * 2.);
	}
	VERTEX.xz += (VERTEX.xz - vec2(UV2.x, 0.)) * scallop * cap;
	VERTEX.y += lift * r * cap;
	side = dot(solar.xz, (MODEL_MATRIX * vec4(cos(a), 0., sin(a), 0.)).xz) * .55;
	VERTEX *= 1. - smoothstep(10., 15.5, distance(walker, MODEL_MATRIX[3].xyz));
}

void fragment() {
	float a = TAU * UV.x;
	float y = UV.y;
	float r = UV2.y;
	float night = smoothstep(.71,1.2,lantern);
	float pulse = .96 + .04 * sin(TIME * 1.6 + seed * TAU);
	float detail = 1. - smoothstep(.012, .06, fwidth(UV.x));
	float ribs = .5 + .5 * cos(a * 24. + y * .33);
	float stem = 1. - smoothstep(3.72, 4.26, y);
	float rim = 1. - smoothstep(.12, .79, abs(y - 7.54));
	float gills = 1. - smoothstep(6.7, 7.65, y);
	float swell = .055 * sin(a * 3. + seed) + .024 * cos(a * 4.);
	vec3 ink = vec3(.065, .021, .128);
	vec3 pigment = dye * dye;
	vec3 light = mix(dye, vec3(1., .975, .925), .44);
	float motif;
	if (kind < .5) {
		// Two tides of pearls hanging beneath the bell.
		motif = smoothstep(.29, .35, cos(a * 11.)) * (1. - smoothstep(.033, .07, abs(r - .78 - swell)));
		motif += smoothstep(.55, .76, sin(a * 7.)) * (1. - smoothstep(.033, .079, abs(r - .56 + swell)));
	} else if (kind < 1.5) {
		// Glowing concentric bands.
		motif = smoothstep(.53, .86, cos((r + swell) * 22.));
	} else if (kind < 2.5) {
		// Folded violet flutes.
		motif = smoothstep(.65, 1., cos(a * 7. + r * 3.)) * smoothstep(.12, .7, r);
	} else if (kind < 3.5) {
		motif = smoothstep(.12,.25,cos(a * 8.)) * smoothstep(-.28,.15,sin(r * 24. + cos(a * 8.)));
	} else if (kind < 4.5) {
		motif = smoothstep(.25, .81, cos(a * 9.)) * (1. - smoothstep(.52, .96, r));
	} else if (kind < 5.5) {
		motif = smoothstep(.56, .85, sin(r * 12. + cos(a * 5.) * 1.74));
	} else {
		// Six swept streaks on a wine-red crown.
		motif = smoothstep(.61, .89, cos(a * 6. + 6. * r)) * smoothstep(.13, .45, r);
		light = vec3(1., .30, .135);
		ink = vec3(.16, .004, .025);
	}
	float crown = 1. - smoothstep(.12, .65, r);
	float border = 1. - smoothstep(.0, .047, abs(r - .92 + .025 * sin(a * 8.)));
	float shine = .75 + .14 * side + .09 * seed + .10 * crown;
	vec3 cap = mix(ink, pigment, shine) + dye * (.15 + .13 * crown);
	cap += light * (.39 * motif + .18 * border) * detail * smoothstep(8., 8.7, y);
	vec3 underside = ink + dye * (.38 + .49 * mix(.45, ribs, detail));
	cap = mix(cap, underside, gills);
	cap = mix(cap, light * 1.15, rim);
	vec3 stalk = mix(ink, vec3(.86,.68,.49) * sky_tint + .29 * dye, .26 + .55 * smoothstep(.42, 2.1, y));
	stalk *= .94 + .16 * side + .09 * ribs * detail;
	stalk = mix(stalk, pigment * .51, smoothstep(2.74, 4., y));
	ALBEDO = mix(cap * pulse * (.95 + .14 * night), stalk, stem);
}
