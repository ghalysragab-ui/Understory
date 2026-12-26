shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform vec3 walker;
global uniform vec3 sky_tint;
global uniform vec3 haze_color;
global uniform vec3 solar;
global uniform float visibility;
global uniform float daylight;
global uniform float lantern;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
uniform float amount;
uniform vec2 crossing;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

// A closed row of umbrella trees. One projection per tier gives each crown
// a leaning trunk, two forked limbs and a broken lip of smaller leaf masses.
vec2 grove(float turn, float h, float count, float high, float spread, vec3 grain) {
	float u = turn * count;
	float cell = mod(floor(u),count);
	vec3 seed = fract((cell + count) * vec3(.1763,.4837,.231));
	seed = fract((seed.yzx+6.13)*seed.zxy*3.47);
	float top = high * (.28+.68*seed.x);
	float size = spread * (.56+.81*seed.z);
	float x = fract(u)-.5;
	float lean = .32*(seed.y-.5);
	x += lean * (.81-clamp(h/top,0.,1.));
	float y = (h-top)/size;
	float stem = abs(x + .02*sin(h*.74+3.*seed.y));
	float limb = abs(abs(x) - (.125+.08*seed.z)*(y+1.97+.7*seed.y*x));
	float bough = 1.-smoothstep(.008,.026,limb);
	bough *= smoothstep(-2.25,-1.82,y)*(1.-smoothstep(-.91,-.51,y));
	float trunk = 1.-smoothstep(.016,.027+.029*seed.x,stem);
	trunk = max(trunk,bough)*(1.-smoothstep(-.66,-.17,y));
	float foliage = .48*grain.g+.26*grain.b+.26*grain.r;
	// Two lateral canopies and an asymmetrical crown. The outer lobes dip
	// independently, breaking the skyline into tall and low clusters.
	float radius = .58+.57*seed.y;
	vec2 cap = vec2((x+lean*.33)*3.02/radius,(y+.19*x)*1.03);
	vec2 left = vec2((x+.23*radius)*6.21,(y+.32+.71*seed.z)*1.54);
	vec2 right = vec2((x-.224*radius)*5.43,(y+.02+.85*seed.x)*1.47);
	float edge = min(dot(cap,cap),min(dot(left,left),dot(right,right)));
	edge += 1.52*(foliage-.52) + .19*sin(32.*x+5.*seed.z+2.7*y);
	float mask = max(trunk,1.-smoothstep(.88,1.134,edge));
	float leaves = smoothstep(.39,.76,grain.r+.33*y);
	return vec2(mask, .38*leaves+.33*seed.z+.28*smoothstep(-.47,.67,y));
}

void fragment() {
	vec2 dir = normalize(p.xz-walker.xz);
	float turn = atan(dir.y,dir.x)/TAU;
	float phase = dot(dir,vec2(3.73,2.36));
	// Across the river the waterline follows the opposite bank, opening
	// out into a much longer view looking along the river.
	float bank = max(62.,crossing.y+5.-crossing.x*sign(dir.x));
	float depth = min(142.,bank/max(.29,abs(dir.x))) + 6.*sin(phase);
	float level = walker.y + (p.y-walker.y)*(depth/48.);
	float reflection = 1.-smoothstep(-.18,.03,level);
	float night = smoothstep(1.02,1.2,lantern);
	float dusk = (1.-smoothstep(.26,.57,solar.y))*(1.-night);
	float light = min(1.,daylight);
	float strength = 1.-smoothstep(.93,1.91,visibility);
	float envelope = 1.-smoothstep(19.,36.,level);
	// Only blend the reflection over water that is already distant.
	// Finish the blend before the first streamed terrain tile can end.
	float range_to_water = 48.*max(.38,walker.y)/max(.001,walker.y-p.y);
	float water_mask = smoothstep(42.,63.,range_to_water);
	float drift = .009*sin(dot(walker.xz,vec2(.043,.056))+phase);
	vec2 uv = vec2(turn*17.,level*.161);
	vec3 dab = texture(ink,uv).rgb;
	vec3 grain = texture(ink,uv*2.+vec2(.72,.32)).rgb;
	float bend = sin(5.*level+TIME*1.2+7.*dab.g);
	float h = min(abs(level),mix(64.,12.,reflection)) + (dab.r-.48)*.84;
	float u = turn + drift + .0018*reflection*bend + .0041*sin(94.24778*turn+phase);
	float mountain = 20.3 + 4.3*sin(phase*1.41) + 3.*sin(phase*2.917) + 3.4*dab.g;
	float distant = 1.-smoothstep(mountain-.44,mountain+.63,h);
	float reach = 9. + sin(phase*5.32)*2.1 + 2.6*grain.g + 2.1*dab.b;
	float fringe = 1.-smoothstep(reach-.31,reach+.12,h);
	float facing = smoothstep(.38,.97,dot(dir,normalize(solar.xz)));

	vec3 air = mix(haze_color, vec3(.315,.435,.742)*sky_tint, .67);
	vec3 violet = mix(vec3(.593,.512,.748),vec3(.155,.183,.446),night);
	vec3 lilac = mix(air,violet,.38+.22*dusk);
	lilac += vec3(.226,.045,.06)*facing*dusk;
	vec3 color = lilac * (.91 + .21*dab.g);
	float coverage = .72*distant;
	float relief = 1. - smoothstep(9.,22.,h);
	vec2 tall = grove(u+.12,h,28.,30.,3.16,grain);
	vec2 middle = grove(u+drift*.25+.37,h,41.,21.7,3.58,dab);
	vec2 short_row = grove(u+.037+.66*drift,h,74.,14.,2.78,grain);
	vec3 blue = mix(vec3(.122,.251,.495),vec3(.042,.078,.209),night);
	vec3 plume = mix(vec3(.105,.495,.565),vec3(.028,.21,.316),night);
	color = mix(color, mix(blue,plume,tall.g)*.72+.28*lilac, tall.r);
	color = mix(color, mix(blue,air,.21+.23*dab.b),fringe);
	color = mix(color, mix(blue,plume,.12+.81*middle.g)*.93, middle.r);
	float thicket = 1.-smoothstep(8.,9.7,h+sin(19.*phase)+3.7*(grain.g-.48));
	color = mix(color,mix(blue,plume,.82*dab.b+.31*grain.g),thicket*.84);
	color = mix(color, mix(blue*.59,plume*.91,short_row.g),short_row.r);
	coverage = max(coverage,max(max(tall.r,middle.r),max(fringe,short_row.r)));
	// Mist catches the low sun between the roots rather than the tops.
	float mist = exp(-.057*pow(abs(h-3.7+.9*dab.b),2.));
	color = mix(color,lilac, .073+.31*mist+.15*(1.-strength));
	color += vec3(.195,.129,.078)*dusk*facing*relief;
	color += vec3(.06,.069,.103)*(.64-dab.g)*light;
	// A scalloped margin of low shrubs, divided by occasional open sand.
	float under = 1.-smoothstep(3.1,4.1,h+3.5*(grain.b-.5)+1.2*sin(18.*phase));
	float shrub = smoothstep(.12,.82,.81*dab.r+.24*grain.g+.12*h);
	color = mix(color,mix(blue*.88,plume,shrub),under*.84);
	float sand = 1.-smoothstep(.09,.52,h+.28*(grain.b-.5));
	color = mix(color,air+vec3(.17,.081,.034)*light,sand*.57);
	color = mix(color,air,.62*(1.-strength));
	vec3 water = mix(color,air,.65+.055*bend);
	water = mix(water,mix(blue,air,.54+.065*bend),smoothstep(3.,12.,-level));
	color = mix(color,water,reflection);
	ALBEDO = color;
	ALPHA = amount * mix(coverage, water_mask, reflection) * envelope;
}
