shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"
uniform sampler2D rain_trace : hint_default_black, repeat_disable, filter_linear;
global uniform float season_moisture;

uniform int species;
varying vec3 world;
varying vec3 leaf_normal;
varying float green;
varying float dusk;


void vertex() {
	// Each petiole and its blade sample exactly the same deformation at the joint.
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	if (gust_strength > 0.0) {
		float motion = detail > 0.5 ? 1.0 : 1.0 - smoothstep(8.0, 27.0, distance(walker, world));
		float flutter = sin((species == 3 || species == 5 ? 6.2 : 3.0) * TIME + world.z*3.7 + world.x*2.6);
		float air = (species==12 ? 0.15 : 1.) * (0.12 + 0.035 * flutter) * gust(world, TIME) * COLOR.g * motion;
		world.xz += gust_direction * air;
		world.y += 0.29 * flutter * air;
	}
	leaf_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// UV2 is shared by a whole frond, including its stalk. A broad bend
	// increases toward the tip, with identical motion at each attachment.
	vec2 bend = INSTANCE_CUSTOM.xy;
	float angle = length(bend);
	if (angle > 0.0001) {
		vec2 dir = bend / angle;
		vec3 pivot = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 0.0)).xyz;
		vec3 root = base + pivot;
		vec2 side = pivot.xz;
		vec2 contact = INSTANCE_CUSTOM.zw;
		if (dot(side, side) > 0.00000001 && dot(contact, contact) > 0.00001) {
			float facing = dot(normalize(side), normalize(contact));
			angle *= 0.12 + 0.88 * smoothstep(-0.28, 0.82, facing);
		}
		vec3 axis = vec3(dir.y, 0.0, -dir.x);
		vec3 ray = world - root;
		float lever = dot(ray, ray);
		angle *= .32 + .68 * smoothstep(0., .36, lever);
		// A boot can press a tip flat, without sending it through the soil.
		float outward = dot(ray.xz, dir);
		if (outward > .001) {
			angle = min(angle, atan(max(0., ray.y - .012), outward));
		}
		float s = sin(angle);
		float c = cos(angle);
		world = root + c*ray + s*cross(axis, ray) + (1.0-c)*axis*dot(axis,ray);
		leaf_normal = c*leaf_normal + s*cross(axis, leaf_normal)
			+ (1.0-c)*axis*dot(axis, leaf_normal);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world,1.0);
	float seed = fract(dot(base.xz, vec2(0.5,0.314)));
	green = COLOR.r * 0.66 + 0.34 * seed;
	// Whole plants share a light cycle. A few retain a bright seam at
	// sunset, while their neighbours stay dark until the sky cools.
	dusk = smoothstep(.67,1.17,lantern) * (.37 + .63 * (1.-smoothstep(.52,.95,sky_tint.r)));
	dusk *= .17 + .83 * smoothstep(.21,.76,seed);
	dusk *= 1. - smoothstep(6.,20.,distance(world,walker)*visibility);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? leaf_normal : -leaf_normal);
	shade = shade_at(world);
	float sun = clamp(0.28 + 0.32*n.y + 0.22*n.x + green*0.52 - 0.14 * (1.0 - shade), 0.0, 1.0);
	float uplift = smoothstep(0.46, 0.50, sun);
	float lit = smoothstep(0.83, 0.86, sun);
	float age = 0.39 + 0.61 * COLOR.g;
	vec3 teal = mix(vec3(0.024,0.236,0.222), vec3(0.035,0.414,0.31), uplift);
	vec3 acid = mix(vec3(0.133,0.52,0.199), vec3(0.61,0.76,0.087), green);
	vec3 ink = vec3(0.016,0.033,0.118);
	vec3 gold = vec3(0.83,0.81,0.29);
	vec3 c = mix(teal, acid, lit);
	vec3 glow = vec3(0.);
	if(species==9) {
		c = mix(vec3(0.13,0.26,0.09),vec3(0.91,0.69,0.21), green*0.62+sun*0.32);
		age = 0.60 + 0.49*COLOR.g;
	} else if (species==10) {
		c = mix(vec3(0.013,0.106,0.146),vec3(0.03,0.43,0.23),sun);
	} else if (species==11) {
		c = mix(vec3(0.078,0.31,0.15),vec3(0.69,0.92,0.16), green*sun);
	} else if (species==12) {
		c = mix(vec3(0.012,0.23,0.17),vec3(0.23,0.53,0.21),green);
		age=1.0;
	} else if (species==13) {
		c = mix(vec3(0.017,0.14,0.24),vec3(0.11,0.51,0.44),green);
	} else if (species==14) {
		c = mix(vec3(0.012,0.32,0.27),vec3(0.69,0.87,0.075),sun*green);
	}
	if (species == 3) {
		c = mix(c,acid,0.22*COLOR.g);
	}
	if (species == 2 && !FRONT_FACING) {
		c = mix(vec3(0.31,0.036,0.31),vec3(0.69,0.22,0.59),sun);
	}
	// Blue vertex channel selects the papyrus rays, ginger bracts or petals.
	if (COLOR.b > 0.1) {
		if (species==15) {
			// Cream tepals, a rose throat, and an ochre tongue.
			c = COLOR.b > 0.78 ? mix(vec3(0.97,0.28,0.085),vec3(1.0,0.88,0.14), UV.y)
				: mix(vec3(0.75,0.035,0.23),vec3(1.,0.915,0.9),smoothstep(.06,.69,UV.y));
			c *= 1.-.17*smoothstep(.76,.96,abs(UV.x));
		} else if (species==13) {
			c = mix(vec3(0.13,0.06,0.56),vec3(0.21,0.87,1.),UV.y*UV.y);
		} else if(species==12 && COLOR.b>0.80){
			c = mix(vec3(0.91,0.87,1.),vec3(0.53,0.23,0.99),smoothstep(0.35,0.92,UV.y));
		} else if (COLOR.b < 0.4) {
			c = species==12 ? vec3(1.,0.69,0.12) : mix(c, gold, 0.21 + 0.54*UV.y);
		} else if (COLOR.b < 0.8) {
			c = mix(vec3(0.35,0.06,0.12),vec3(0.93,0.22,0.14),UV.y*0.59+0.41*green);
		} else {
			c = mix(vec3(0.87,0.10,0.26),vec3(1.0,0.94,0.81),smoothstep(0.22,0.72,UV.y));
			c = mix(c,vec3(0.99,0.42,0.53),smoothstep(0.60,1.0,abs(UV.x)));
		}
		c *= 0.70 + 0.36*sun;
		c += vec3(.12,.01,.32) * smoothstep(.28,.77,abs(UV.x));
		float petals = smoothstep(.18,.94,UV.y);
		glow = mix(vec3(.11,.59,.96),vec3(.67,.28,.88),green) * (.19+.46*petals);
	} else if (UV.y < 0.0) {
		c = mix(vec3(0.08,0.18,0.10),gold,sun*0.87);
		if(species==14) c=mix(vec3(0.38,0.09,0.14),vec3(0.83,0.61,0.15),sun);
	} else {
		// The broad leaves carry long chevrons between the ribs. Fine
		// fern pinnae and grass blades only catch a coloured edge.
		float x = abs(UV.x);
		float t = UV.y;
		float fine = 1.0 - smoothstep(3.0, 13.0, distance(world, walker));
		// Alternating lateral veins arch toward the tip. The taper of
		// the rib field keeps fine branches out of the narrow margins.
		float arch = x * (.91 + .3*x) * (.58*t*(1.-t) + .022);
		float ribs = (species == 1 ? 13.0 : 7.0) * (t - arch) + .15*UV.x;
		// Filter the fine ink before its spacing falls below a pixel.
		float rib_width = max(0.06, fwidth(ribs));
		float band = fract(ribs) - .5;
		float veins = max(0., 1.-abs(band)/rib_width)*.06/rib_width;
		float spine_width = max(.026,fwidth(UV.x));
		float spine = (1.-smoothstep(.004,spine_width,x))*fine*.023/spine_width;
		c *= 1. - .47*veins*fine;
		float eye = 1.0 - abs(dot(n, normalize(walker-world)));
		float roll = smoothstep(.05,.91,eye + .46*x - .23*green);
		vec3 oil = mix(vec3(.03,.89,.69),vec3(.36,.38,1.),roll);
		oil = mix(oil,vec3(1.,.18,.61),smoothstep(.37,.81,green)*roll);
		float curve = x + .18*(t-.5) + .062*green + .071*abs(band);
		float inlay = 1.-smoothstep(.017,.117,abs(curve-.64));
		float broad = (species == 0 || species == 1 || species == 2 || species == 10 || species == 11 || species == 14) ? 1. : 0.;
		float veins_lit = (1.-smoothstep(.12,.49,rib_width)) * broad * fine;
		c = mix(c,oil,.21*roll*(.86-.50*lit));
		// A narrow cut and a wider lip give each rib a round raised
		// side. Secondary veins fan out between it and the next rib.
		if (broad > .5 && detail > .5) {
			float lip = 1.-smoothstep(.015,.145,abs(band-.105));
			float branch = ribs * 3. - 4.8*x + .21*band;
			float hair = 1.-smoothstep(.014,.26,abs(fract(branch)-.5));
			hair *= (1.-smoothstep(.23,.57,rib_width*3. + spine_width*4.8));
			float relief = lip * (1.-.66*x) + hair * .43;
			float curl = clamp(1.-x*x, 0.,1.);
			vec3 silk = mix(vec3(.36,.73,.24),vec3(.83,.34,.43),green*.69);
			c *= 1. + veins_lit * (.12*curl - .16*x - .15*abs(band));
			c += veins_lit * (silk * (.218*relief + .088*curl) + oil * (inlay*.119 + .21*veins*x));
			c += oil * veins_lit * .31 * smoothstep(.82,.87,x) * (1.-smoothstep(.88,.936,x));
		}
		c *= 1.-.23 * fine * (1.-smoothstep(.02,.087,x));
		c = mix(c, mix(gold,vec3(.81,1.,.56),green), spine);
		float edge = smoothstep(0.79,0.95,x);
		c += oil * (.18 + .15*roll) * edge * fine;
		c += vec3(.04,.19,.17)*veins_lit*(1.-x)*(.6 + .4*green);
		c += vec3(0.016,0.37,0.42)*edge*step(0.48, n.y+green*0.5)*mix(1.0,0.3,lit);
		float wax = smoothstep(0.972, 0.988,dot(normalize(INV_VIEW_MATRIX[2].xyz + solar), n));
		c += smoothstep(0.34*shade,1.0,texture(rain_trace,world.xz/12288.0+0.5).r) * wax * vec3(0.32,0.66,0.66) * step(0.24,fract(ribs));
		c = mix(c,ink,smoothstep(0.946,0.98,x));
		// Light travels along a few existing veins into pearl-shaped ends.
		// Use leaf coordinates so the highlights move with wind and touch.
		if (dusk > .001) {
			vec3 ice = mix(vec3(.025,.94,.93),vec3(.28,.47,1.),roll);
			float pool_tip = smoothstep(.15,.71,t);
			float pearl = 1.-smoothstep(.013,.126,abs(band));
			float bead = 1.-smoothstep(.014,.074,abs(curve-.744));
			float points = pearl * bead * veins_lit;
			float tracery = (.34*veins_lit*veins + .094*spine) * (.39+.61*x);
			float lip = (1.-smoothstep(.019,.083,abs(x-.873))) * fine;
			float halo = (.14*inlay + .18*edge) * fine;
			float flare = (.095+.21*pool_tip)*lip + halo + tracery;
			glow = ice * flare * (.21+.79*broad) * (.31+.69*pool_tip);
			glow += points * vec3(.45,1.04,1.12) * (.52+.48*pool_tip);
		}
	}
	// Evergreen foliage stays green. New growth is cooler in the wet months.
	c *= mix(vec3(1.04,0.99,0.965),vec3(0.90,1.09,1.055),season_moisture);
	float shelter = pool(world, vec3(-1.42,1.92,29.28), 4.6);
	// The light washes the thin edges. Keep the colour of blades
	// close to the lamp, especially the yellow-green new growth.
	ALBEDO = mix(paint(c*age, world, n), c*age*sky_tint, .72*shelter);
	ALBEDO *= 1.-.17*shelter*lantern;
	ALBEDO += glow * dusk * (1.-.49*shelter);
	EMISSION = ALBEDO;
}
