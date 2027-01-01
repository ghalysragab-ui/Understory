shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://environment/paint.gdshaderinc"

global uniform vec3 horizon;
global uniform vec3 zenith;
global uniform vec3 current_color;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
uniform bool backwater = false;
uniform int ring_count = 0;
uniform vec3 rings[8];
uniform vec3 impulses[8];
uniform vec4 wake_area;
uniform vec3 stones[16];
varying vec3 p;

void vertex() {
	p = VERTEX;
}

// Extend each root into the water along the reflected sightline. Break its
// silhouette at each wave crest, widening the reflection at the buttress.
float reflected_trunk(vec2 ray, vec2 to_root, float bend, float width) {
	float along = dot(ray, to_root);
	float across = abs(dot(vec2(ray.y, -ray.x), to_root) + bend);
	float spread = width + 0.38 / (1.0 + max(0.0, along));
	return (1.0 - smoothstep(spread * 0.63, spread, across)) * smoothstep(-0.35, 0.3, along);
}

float crest(float d, float width) {
	return 1.0 - smoothstep(0.0, width, abs(d));
}

void fragment() {
	float s = p.x - UV.x;
	// Streamed tiles carry the local half-width. The landing and ponds
	// retain their own smaller scale and hand-placed reflections.
	float reach = smoothstep(6.2, 17., UV2.x);
	float span = mix(5.25, UV2.x, reach);
	float depth = smoothstep(0.0, 0.76, UV.y);
	float range = max(0.01, distance(walker, p));
	vec2 ray = normalize(p.xz - walker.xz + vec2(0.0001));
	float grazing = 1.0 - clamp(walker.y / range, 0.0, 1.0);
	float breeze = gust(p) * gust_direction.x;
	float chop = 0.035 * breeze;
	float shine = 0.0;
	float trough = 0.0;
	float rock = 0.0;
	float wave = 0.0;
	float foam = 0.0;

	// A foot sends a pair of fading waves through the same reflection. The
	// trailing wave catches less light. Its centre drifts gently downstream.
	for (int i = 0; i < ring_count; i++) {
		float age = rings[i].z;
		if (age < 1.7 && age >= 0.0) {
			vec2 offset = p.xz - rings[i].xy;
			if (dot(offset, offset) > 5.8) continue;
			float power = impulses[i].z;
			vec2 along = impulses[i].xy;
			// Displaced water follows the foot before the current takes over.
			offset -= along * min(.055, age * .16);
			offset.y -= age * (backwater ? .015 : .18);
			vec2 q = offset - .009 * along * dot(along, offset);
			float radius = .074 + age * (1.03 + .55 * power - .27 * age);
			float d = length(q) - radius;
			float strength = (.36 + .74 * power) * (1. - smoothstep(.06, 1.7, age));
			float width = .026 + .027 * age;
			float rim = crest(d, width) + .48 * crest(d + .135, width * .76);
			float hollow = crest(d + .056, width);
			float drift = sin(dot(offset, vec2(21.,14.)) + age * 2.);
			shine += strength * rim * (.58 + .27 * drift);
			foam += strength * (crest(d, width * .58) + .34*crest(d + .126,width)) *
				smoothstep(-.47,.55,drift + .45*cos(34.*offset.y));
			trough += strength * hollow * .37;
			wave += (rim - hollow) * strength;
		}
	}

	// The current parts around stones. A broken bow wave hugs the upstream
	// side with a darker lee and two narrow glints trailing downstream.
	if (!backwater && p.x >= wake_area.x && p.z >= wake_area.y && p.x <= wake_area.z && p.z <= wake_area.w) {
		for (int i = 0; i < 16; i++) {
			vec2 delta = p.xz - stones[i].xy;
			if (dot(delta,delta) > 2.8 || stones[i].z < 0.01) continue;
			float radius = stones[i].z;
			float dr = length(delta) - radius;
			float upstream = smoothstep(-0.78, 0.34, -delta.y / radius);
			float wake = 1.0 - smoothstep(0.0, 0.46, abs(dr));
			chop += wake * delta.x * 0.39;
			rock = max(rock, wake);
			float bow = crest(dr - 0.04 + 0.022 * sin(TIME * 2.1 + 13.0 * delta.x), 0.057);
			float tail = crest(abs(delta.x) - radius + delta.y * 0.19, 0.064);
			shine += 0.75 * upstream * bow + 0.28 * tail * (1.0 - upstream) * wake;
		}
	}

	// Two speeds of downstream brushwork. The pool's second layer moves
	// more slowly too. Cross-stream views favour the transverse texture.
	float speed = backwater ? 0.044 : 0.63;
	float travel = p.z - TIME * speed;
	float crossbank = smoothstep(0.49, 0.83, abs(ray.x));
	float u = s + chop;
	// Bow the reflected strokes across broad swells, with a short
	// secondary wave breaking the parallel edges of the ink texture.
	float swell = sin(u*1.36 + travel*1.56);
	float sway = .074*swell + .025*sin(p.x*4.87 - .69*travel) + wave*.072;
	vec3 a = texture(ink, vec2((travel + sway) * 0.116, u * 0.166), -.04).rgb;
	vec3 b = texture(ink, vec2((travel + TIME * speed * 0.38 + sway*.83) * 0.235, u * 0.263), -.11).rgb;
	vec3 side = texture(ink, vec2((p.x + chop + sway + .046*sin(travel*3.37)) * 0.148, travel * 0.161), -.04).rgb;
	float coarse = mix(a.b, side.b, crossbank);
	float flake = mix(b.r, side.r, crossbank);
	float brush = mix(a.g, side.g, crossbank);
	// Fade subpixel glints out of the distance. Keep fine pen strokes
	// near the bank and round the tips of the longer reflected streaks.
	float resolved = 1.-smoothstep(.11,.29,fwidth(travel));
	float band = smoothstep(.564,.742,coarse*.73 + brush*.23 + flake*.04);
	float dash = smoothstep(.60,.749,flake*.75 + brush*.25)*resolved;
	float bend = 0.20 * breeze + 1.15 * (brush - 0.48) + 0.52 * (coarse - 0.48) + wave * 0.34;
	vec2 reflected = p.xz + ray * min(12.0, 2.8 * range / max(0.88, walker.y));
	reflected += vec2(bend, 0.73 * bend);
	float crowns = 0.5 + 0.25 * sin(reflected.x * 0.77 + reflected.y * 0.42)
		+ 0.25 * cos(reflected.y * 1.15 - reflected.x * 0.22);
	float opening = smoothstep(0.32, 0.79, crowns + 0.28 * (brush - 0.48));
	float trunk;
	vec3 base;
	float light = 0.38 + 0.62 * min(1.0, daylight);

	if (backwater) {
		trunk = max(reflected_trunk(ray, vec2(-86.,22.)-p.xz, bend, 0.81),
			reflected_trunk(ray, vec2(-76.,25.)-p.xz, bend, 0.42));
		base = vec3(0.013,0.061,0.12) * sky_tint + current_color * (0.11 + 0.25 * opening);
		base += horizon * 0.32 * smoothstep(0.68,0.98,crowns) * (0.36 + 0.64 * brush);
	} else {
		// Glimpses of the far bank alternate with the reflected opening
		// over the channel. The landing also reflects its three hero trees.
		float midline = mix(10., UV.x, reach);
		float bank = (span + 2.75 + sign(ray.x) * (midline - walker.x)) / max(.24, abs(ray.x));
		float z = walker.z + bank * ray.y + bend * (1. + 3.8 * reach);
		float columns = sin(z * 1.24 + 0.82 * sin(z * 0.57));
		trunk = (0.57 - 0.23*opening) * smoothstep(0.56,0.98,columns) * crossbank;
		if (abs(p.z - 24.0) < 17.0) {
			float shore = trunk;
			trunk = max(trunk, reflected_trunk(ray, vec2(0.61,21.1)-p.xz,bend,0.86));
			trunk = max(trunk, reflected_trunk(ray, vec2(12.76,24.3)-p.xz,bend,0.68));
			trunk = max(trunk, reflected_trunk(ray, vec2(5.0,14.0)-p.xz,bend,0.55));
			trunk = mix(trunk,shore,smoothstep(11.0,17.0,abs(p.z - 24.0)));
		}
		float channel = 1.0 - smoothstep(.3, span - .65, abs(s + 1.18 * sin(p.z * .52) + bend));
		// Broad open sky over the deeper course, with reflected crown
		// silhouettes gathering against the distant tree line.
		float open_sky = reach * smoothstep(.18, .84, channel);
		// A distant forest cannot cast a sharp reflection at our feet.
		trunk *= (1. - .79 * reach) * (1. - .83 * open_sky);
		opening = mix(opening, .77 + .21 * brush, open_sky);
		base = vec3(0.008,0.095,0.17)*sky_tint + current_color *
			(0.077 + 0.16*opening + 0.23*channel + 0.14*brush);
		// Bands of jade follow the submerged contours. Keep the low
		// indigo troughs distinct from turquoise water over pale sand.
		float clear = smoothstep(.1, .65, UV.y) * (1. - smoothstep(.64, 1.25, UV.y));
		base += reach * (vec3(.019, .146, .106) * clear + vec3(.04, .019, .12) * channel) * light;
		base = mix(base, mix(horizon, zenith, .31 + .29 * brush), .27 * grazing * open_sky);
		// Reflect the low sun in a narrow path broken up by horizontal marks.
		vec2 sun = normalize(solar.xz);
		float alignment = dot(ray, sun) + 0.012 * bend;
		float window = smoothstep(0.971,1.002,alignment) * (1.0 - smoothstep(0.4,0.77,solar.y));
		window *= smoothstep(0.45,0.86,grazing) * (0.45 + 0.55 * channel);
		vec3 coral = mix(zenith, horizon, 0.54 + 0.32*brush);
		base = mix(base, coral, window * (0.16 + 0.84*smoothstep(0.43,0.57,brush)));
	}

	trunk *= smoothstep(0.08,0.52,grazing);
	vec3 wave_shadow = vec3(0.023,0.049,0.135)*sky_tint;
	base = mix(base, wave_shadow, min(0.9, 0.81*trunk + 0.37*rock));
	float edge = crest(UV.y - 0.029 + (brush - 0.48) * 0.019, 0.025);
	shine += edge * smoothstep(0.26,0.68,brush) * 0.58;
	// Small curved trains of foam hug the outer lips of the sandbars.
	// Anchor the strokes to actual bed contours so they turn around the spits.
	float wash = UV.y + .024 * sin(2.9 * travel + 1.87 * s + 1.4 * brush);
	float lace = crest(wash - .129, .029) + .47 * crest(wash - .191, .019);
	float drift_mark = smoothstep(.11, .87, .5 + .5 * sin(2.31 * travel + 1.43 * u + 6. * coarse));
	foam += reach * lace * (.16 + .52 * drift_mark) * resolved * light;
	float glints = (0.85*band + 0.58*dash) * light * (backwater ? 0.56 : 1.0);
	float offshore = reach * smoothstep(9.,38.,range);
	glints *= (1.-.56*offshore) * (0.41 + 0.59*depth) * (1.0 - 0.46*trunk);
	// The troughs stay violet, with blue-green or rose colours washing
	// across the brighter strokes. The same current carries each colour.
	float sheen = .5 + .5*sin(2.47*u + .76*travel + 2.8*coarse + 1.2*wave);
	sheen = mix(sheen, .46 + .3 * (coarse - .5), reach * smoothstep(6., 25., range));
	float rose = smoothstep(.65,.96,sheen) * smoothstep(.38,.68,brush);
	vec3 tint = mix(vec3(.043,.065,.155),vec3(.152,.017,.193),sheen);
	base += tint * (.47+.53*light) * (.34+.66*depth) * (1.-.72*trunk);
	base *= 1.0 - min(0.45,trough);
	// Catch narrow flecks of sky where the flowing layers cross. At sunset
	// the lowest part of the reflected sky is a broken path of peach.
	vec3 silver = vec3(.83,1.,.95) * sky_tint;
	float spark = smoothstep(.66, .73, flake) * smoothstep(.52, .68, coarse);
	spark *= (.39 + .61 * depth) * (1. - trunk) * light;
	float low_sun = (1. - smoothstep(.24,.64,solar.y)) * smoothstep(.947,1.,dot(ray,normalize(solar.xz)));
	vec3 reflected_sky = mix(current_color, horizon, low_sun * grazing * .73);
	vec3 orchid = mix(vec3(.39,.39,1.),vec3(1.,.29,.64),rose);
	float silk = (.11+.73*rose+.51*wave) * (1.-low_sun*grazing);
	reflected_sky = mix(reflected_sky,orchid,clamp(silk,0.,.9));
	base = mix(base,reflected_sky,clamp(shine + glints,0.0,1.0));
	base = mix(base,silver,clamp(.47*spark + .84*foam + .36*shine*rock,0.,1.));
	// Low crests in the bright channel curl around each other, separating
	// warm reflected sky from viridian water. The mark travels downstream
	// with the current. In the pools the same motif is much more subdued.
	float night = smoothstep(1.02,1.19,lantern);
	float pool_light = backwater ? .35 : 1.;
	float fold = travel*4.1 + sway*4.8 + .14*bend + .12*coarse;
	float curl = abs(fract(fold)-.5);
	float aa = min(.45,.5*fwidth(fold));
	float lip = 1.-smoothstep(.017,.097 + aa,curl);
	lip *= .084/(.084 + aa);
	float gleam = smoothstep(.39,.71,.7*brush + .3*flake);
	float ink_light = (.22 + .78*depth)*(1.-.72*trunk)*pool_light;
	float flecks = (.09+.91*gleam)*lip;
	float glimmer = .41*band + .33*dash + .22*flecks;
	// A turquoise wash catches the bends. Silver-blue flecks remain
	// bright under moonlight even as the reflections turn dark indigo.
	vec3 pearl = mix(vec3(.71,1.,.87),vec3(1.,.73,.51),low_sun*daylight);
	base += pearl * flecks * ink_light * (.33 + .51*night);
	base += vec3(.02,.087,.044)*ink_light * (.32 + .68*sheen);
	base += night * ink_light * vec3(.014,.69,.53)*glimmer;
	float distance_fade = smoothstep(19.,54.,range*visibility);
	// At long range the channel picks up the violet canopy across the
	// water, with a few patches of broken sky between the reflections.
	vec3 air = canopy_light(distance_fade);
	vec3 bank = mix(vec3(.096,.249,.469),vec3(.253,.414,.568),brush)*sky_tint;
	air = mix(air,bank,offshore*.54);
	ALBEDO = mix(base,air,distance_fade);
	// The longest sightlines still catch the sky. Open a window onto the
	// bed when looking into the channel, including the deeper pools.
	float through = smoothstep(0.24, 0.88, UV.y) * (1.0 - smoothstep(0.15, 0.78, grazing));
	float veil = 0.19 + 0.63*depth + 0.28*grazing - through * (backwater ? 0.12 : 0.237);
	veil -= reach * (.07 + .068 * through) * depth * (1. - smoothstep(.63, .94, grazing));
	// Near a bank a sideways view can cross deep water almost immediately.
	// Let light through there too, easing back into the reflected treeline
	// at low angles. Keep the pond slightly darker than moving water.
	float nearby = (1. - smoothstep(5.5, 14., range)) * (1. - smoothstep(.62, .96, grazing));
	float local_veil = .14 + depth * (backwater ? .244 : .188) + .14 * grazing;
	veil = mix(veil, min(veil, local_veil), nearby);
	// Let the fine sky strokes show over a swimmer without erasing the
	// silhouette. Foot ripples, stone wakes and sandbar foam stay distinct.
	float glint_alpha = mix(.32 - .19 * through, .154, nearby);
	ALPHA = clamp(veil + glint_alpha * glints + shine + trough + foam, 0., 1.);
}
