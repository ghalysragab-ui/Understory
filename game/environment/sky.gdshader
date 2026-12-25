shader_type sky;
global uniform vec3 horizon;
global uniform vec3 zenith;
global uniform vec3 solar;
global uniform float clouds;
global uniform float lantern;
global uniform float daylight;
global uniform vec3 haze_color;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;

// Jittered coordinates on a stereographic sky chart. Each point has the
// same bearing from anywhere in the forest, including on a moving walk.
vec3 starlight(vec3 direction) {
	vec2 grid = direction.xz * (39. / (1. + max(0.,direction.y)));
	vec3 seed = fract(floor(grid).xyx * vec3(.2317, .1639, .3027));
	seed += dot(seed,seed.yzx + 17.71);
	seed = fract((seed.xxy + seed.yzz)*seed.zyx);
	vec2 p = abs(fract(grid)-.5 + (seed.xy-.5)*.57);
	float flare = smoothstep(.90,1.,seed.z);
	float radius = length(p);
	float core = 1.-smoothstep(.012,.062 + .022*flare,radius);
	float rays = 1.-smoothstep(.006,.027,min(p.x,p.y));
	rays *= (1.-smoothstep(.04,.18,radius))*flare;
	return mix(vec3(.48,.81,1.), vec3(1.,.73,.51),seed.x) *
		(core + .51*rays) * smoothstep(.68,.99,seed.z);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(0.,d.y);
	float night = smoothstep(1.02,1.19,lantern);
	float twilight = 1.-smoothstep(.27,.69,solar.y);
	float clear = 1.-clouds;
	float sun = max(0.,dot(d,solar));
	float angle = length(d-solar);

	// A low shelf of peach cloud beneath streaks of rose and lilac.
	// Widen the brushwork toward the zenith and break the leading edges
	// with a second, finer wash. Both are painted across the sky dome.
	vec2 uv = d.xz/(h+.24)*.32;
	vec2 roll = sin(uv.yx*21. + vec2(3.,-2.));
	uv += .017*roll + .007*sin(uv*51. + roll.yx*1.3);
	vec2 drift = vec2(.00035,.00061) * TIME;
	vec3 strokes = texture(ink, uv.yx-drift).rgb;
	vec3 bank = texture(ink,uv.yx*.24-drift*.34).rgb;
	float field = .46*bank.g + .19*bank.b + .18*strokes.g + .05*strokes.r;
	field += .12*(.5 + .42*roll.x*roll.y);
	float t = smoothstep(.012,.43,h + (field-.5)*.084);
	vec3 c = mix(horizon,zenith,t);
	c += mix(vec3(.20,.01,.30),vec3(.26,.01,.11),sun)*t*clear*(.58-.35*night);
	c = mix(c,vec3(.98,.225,.458),twilight*(1.-night)*clear*.44);
	vec3 cloud = mix(zenith*.81,horizon,.34 + .24*sun);
	cloud = mix(cloud,vec3(.27,.24,.61),night*.37*clear);
	float cover = field + .245*clouds;
	float puff = smoothstep(.545,.632,cover);
	float edge = (1.-smoothstep(.012,.061,abs(cover-.575)))*clear;
	c = mix(c,cloud,.54*puff);
	c += mix(vec3(.17,.113,.125),vec3(.016,.089,.115),night) * edge;
	c += vec3(.095,.077,.087)*(strokes.g-.5);

	// The distant humid air picks up cool, low bands of moonlight.
	float wisp = h + .048*bank.r + .021*strokes.g;
	vec3 veil = haze_color + vec3(.021,.032,.05)*clear;
	c = mix(veil,c,smoothstep(.044,.24,wisp));
	float ray = smoothstep(.68,.99,sun);
	c += vec3(.12,.163,.11)*ray*twilight*(1.-night)*clear*smoothstep(.0,.23,h);
	if (night > .0) {
		float band = 1.-smoothstep(.015,.123,abs(wisp-.19-.06*d.x));
		c += vec3(.026,.132,.195) * (band + .42*edge) * night*clear;
		c += starlight(d) * night*clear * smoothstep(.055,.245,h) * (1.-.83*puff);
	}

	// The light follows the clock's source direction. A thin blue outer
	// ring and warm inner one sit behind the clouds, with a soft limb.
	float halo = 1.-smoothstep(.012,.38,angle);
	float radius = angle + (strokes.g-.5)*.013;
	float gold = 1.-smoothstep(.001,.014,abs(radius-.151));
	float violet = 1.-smoothstep(.002,.019,abs(radius-.196));
	vec3 corona = mix(vec3(1.,.52,.22),vec3(.09,.61,.99),night);
	float open = clear*(1.-.64*puff);
	float iridescence = .33 + .67*smoothstep(.34,.61,field);
	c += open * (.24*halo + (.18*gold+.08*violet)*iridescence) * corona;
	c += open * vec3(.06,.077,.149) * iridescence * (1.-smoothstep(.001,.008,abs(radius-.201)));
	float disc = 1.-smoothstep(.023,.026,angle);
	float bloom = pow(sun,32.);
	c += open * mix(vec3(1.,.79,.49),vec3(.77,.98,1.),night) *
		(disc+.17*bloom*daylight);
	COLOR = c;
}
