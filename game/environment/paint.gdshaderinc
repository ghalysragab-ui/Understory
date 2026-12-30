// Palette values are authored in display space for Compatibility.
global uniform vec3 walker;
global uniform float gust_strength;
global uniform float gust_phase;
global uniform vec2 gust_direction;
global uniform float wetness;
global uniform float detail;
global uniform vec3 sky_tint;
global uniform vec3 haze_color;
global uniform float visibility;
global uniform float mist_amount;
global uniform vec3 solar;
global uniform float lantern;
global uniform float daylight;
varying float shade;

// Pockets of faster air pass along the bearing. Never bend against it.
// Use the same phase as the perch displacement in palette.gd.
float gust(vec3 p) {
	float t = gust_phase;
	float wave = dot(p.xz, gust_direction) * 0.33 - 1.84 * t + 0.11 * p.y;
	return gust_strength * (0.67 + 0.24*sin(wave) + 0.09*sin(1.7*wave + 0.42*t));
}

float pool(vec3 p, vec3 source, float radius) {
	vec3 d = (p-source) / radius;
	return pow(max(0.0,1.0-dot(d,d)),2.0);
}

float shade_at(vec3 p) {
	// Project gaps in the crown along the incident light. Bark, leaf litter,
	// roots and undergrowth share the same openings as the sun moves.
	float fog = length(p-walker)*visibility;
	vec2 q = p.xz + solar.xz * ((5.1 - p.y) / max(.52, solar.y));
	float broken = 0.;
	if (detail > .5) {
		q -= gust_direction * (.16 * gust_strength * sin(.94*TIME + .7*q.x));
		broken = sin(3.26*q.x + 2.47*q.y) * sin(1.64*q.x - 4.55*q.y);
	}
	float canopy = sin(q.x*.68 + q.y*.35) + sin(q.y*.92 - q.x*.14);
	float dapples = smoothstep(.12,.67, canopy + .59 * broken);
	return exp(-.00096*fog*fog)*(.34+.66*dapples);
}
// Haze shifts from the cool shadow of the nearest crowns to a band of
// blue-violet scattered light. The far canopy still meets the sky colour.
vec3 canopy_light(float depth) {
	float band = 4. * depth * (1. - depth);
	float twilight = 1. - smoothstep(.28,.67,solar.y);
	vec3 lilac = haze_color.b * vec3(.54, -.16, .37);
	return haze_color * (.79 + .21 * depth) + lilac * band * (.57 + .43 * twilight);
}

vec3 paint(vec3 c, vec3 p, vec3 n) {
	float d = length(p-walker);
	float fog = d*visibility;
	float aerial = min(1.0, (1.0-exp(-0.00096*fog*fog)) + mist_amount*0.7*exp(-max(0.,p.y)*0.52)*smoothstep(0.,15.,d));
	float glow = pool(p,vec3(-1.42,1.92,29.28),3.65);
	float spill = pool(p,vec3(-2.62,0.60,25.82),2.9)*0.84;
	float lights = (glow+spill)*lantern;
	vec3 base = c*sky_tint;
	// Reflected canopy light breaks the flat fill in shade. Copper bands
	// warm toward dusk and recede in heavy cloud or blue moonlight.
	float sunward = smoothstep(-.35,.46,dot(n,solar));
	float bright = min(1., daylight) * smoothstep(.52,.94,sky_tint.r);
	float patch = smoothstep(.45,.89,shade);
	vec3 amber = mix(vec3(.98,.39,.105),vec3(.95,.83,.41),smoothstep(.18,.77,solar.y));
	base += amber * bright * patch * (.46 + .54*sunward) * (.043 + .18*c.r + .076*c.g);
	base *= 1.-.088*bright*(1.-patch)*(1.-aerial);
	base += vec3(.013,.063,.094) * (1.-sunward)*(.31+.69*max(0.,n.y))*(1.-patch);
	// Bounce from the exposed windthrow and a much smaller canopy break.
	float gap=pool(p,vec3(-12.5,1.4,-30.8),11.8);
	float gaplight=gap+0.56*pool(p,vec3(-2.9,1.32,23.2),2.8);
	base+=vec3(0.97,0.55,0.15)*gaplight*daylight*(0.086+0.6*c.r+0.36*c.g);
	base*=1.-0.18*pool(p,vec3(-26.,2.,6.),13.5);
	base += vec3(1.0,0.41,0.036)*lights*(0.38+1.4*c.r+0.30*c.g);
	// Thin layers of humid air catch light most strongly toward the
	// source. The low river mist picks up blue-green scatter after dark.
	vec3 air = canopy_light(aerial);
	vec3 sight = (p-walker)/max(.01,d);
	float forward = smoothstep(.52,.987,dot(sight,solar));
	float night = smoothstep(1.02,1.19,lantern);
	float low = 1.-smoothstep(.69,5.2,p.y);
	float near_water = low*smoothstep(4.,21.,d);
	float sunset = (1.-smoothstep(.24,.55,solar.y))*bright;
	air += vec3(.151,.101,.041) * forward * sunset;
	air += mix(vec3(.062,.096,.071),vec3(.0,.138,.12),night)*near_water;
	float veil = (.036 + .17*night + .041*forward)*near_water;
	aerial += (1.-aerial)*veil;
	return mix(base,air,aerial);
}

// Keep a painted fill in shade. Direct light uses the actual sun shadow map.
void light() {
	float cos_l = dot(NORMAL,LIGHT);
	float band = smoothstep(0.0,0.12,cos_l)*0.33 + smoothstep(0.58,0.64,cos_l)*0.37;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * shade * band * (vec3(0.20)+ALBEDO) * 0.31;
}
