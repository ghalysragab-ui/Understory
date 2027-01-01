shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"
#include "res://fauna/eye.gdshaderinc"
#include "res://fauna/patches.gdshaderinc"
uniform vec4 patch_layout = vec4(0.);

// All pieces of a resting animal move together with the wood underfoot.
// Coat family, contrast, juvenile mix and a phase unique to the individual.
uniform vec4 markings = vec4(0.0);
uniform float pattern_shift = 0.;
uniform float joint_scale = 1.;
uniform vec4 morph = vec4(0.0);
uniform vec3 colouring = vec3(0.0);
uniform vec4 support = vec4(0.0);
uniform float weathering = 0.;
uniform vec4 coat_stamp = vec4(0.);
uniform vec3 coat_units = vec3(1.);
uniform bool display_lamp = false;
uniform bool journal_portrait = false;
global uniform float field_vision;
uniform vec4 moon_mark = vec4(0.);
varying vec3 p;
varying vec3 n;
varying vec3 joint;

// Joint-local pigment. Simple curves and broken tips keep the painted
// markings legible at close range, with a soft transition at a distance.
vec3 pelt(vec3 base,vec2 uv,vec2 tag,float distance_to_eye) {
	float family=markings.x;
	float young=markings.z;
	float phase=markings.w;
	float cheek=tag.y;
	float u=uv.x;
	float h=uv.y;
	float across=tag.x;
	float light=min(base.r,min(base.g,base.b));
	float shade_level=max(base.r,max(base.g,base.b));
	float visible=1.0-smoothstep(6.,14.,distance_to_eye);
	if (visible <= 0. && young < .5) return base;
	float ink=1.-smoothstep(.64,.94,light);
	float warm=sin(phase+u*7.3+across*2.);
	float patch=0.;
	float dab=0.;
	float brightness=0.;
	if (cheek > 1.5 && cheek < 2.5) {
		// A forehead blaze or lighter cheek fur, preserving eye glints.
		float stripe=abs(across-.5+.063*colouring.z+.044*sin(17.*u+phase));
		float blaze=1.-smoothstep(.037,.127+.064*colouring.y,stripe);
		float forehead=blaze*smoothstep(.6,.784,h)*(1.-smoothstep(.521,.805,u));
		float chin=(1.-smoothstep(.19,.321+.087*colouring.z,h))*smoothstep(.06,.512,u);
		dab=forehead*(.49+.39*colouring.x)+chin*(.294+.13*warm+.46*young);
		brightness=.088*warm*forehead;
	} else if (family < .5) {
		// Short guard hairs above a variable side stripe.
		float band=h-.443-.112*colouring.z-.058*sin(u*4.5+phase);
		patch=1.-smoothstep(.023,.124,abs(band));
		dab=patch*(.29+.14*warm)+.127*smoothstep(.21,.77,h)*smoothstep(.43,.89,sin(phase+u*77.+h*18.));
		brightness=.1*warm-.18*smoothstep(.73,.94,h);
	} else if (family < 1.5) {
		// Wing bars and overlapping rows of pale-tipped coverts.
		float row=floor(h*7.);
		float quill=fract(u*8.5+h*1.7+.41*row+phase);
		float lip=sin(h*18.3+u*3.5+phase);
		float dot_center=fract(h*7.)-.497;
		float fleck=length(vec2(quill-.5,dot_center*.91));
		dab=(1.-smoothstep(.099,.214+.051*colouring.x,fleck))*(.67+.22*warm)*smoothstep(.26,.44,h);
		brightness=.14*warm-.23*smoothstep(.32,.65,lip);
	} else if (family < 4.5) {
		// Vary the contour of the dorsal mantle and the size of the bib.
		float edge=h-.778-.085*colouring.x-.075*warm-.018*cos(34.*u+phase);
		patch=smoothstep(-.045,.053,edge);
		dab=(1.-smoothstep(.13,.23,h))*(.593+.136*warm);
		brightness=.092*warm-.262*patch+.129*(1.-patch);
		if (family>2.5 && family<3.5) {
			brightness+=.22*smoothstep(.41,.71,light)*sin(phase+u*34.);
		}
	} else if (family < 5.5 || family > 7.5) {
		// Pigment varies within and between existing rosettes and spots.
		float ring=sin(phase+u*37.+5.14*h)*sin(phase*.5+18.*h+2.*across);
		float dark_mark=1.-smoothstep(.2,.43,shade_level);
		dab=dark_mark*smoothstep(.13,.672,ring)*.78;
		brightness=ring*(.17+.22*dark_mark)+.064*warm;
	} else if (family < 6.5) {
		// Varied weathering on scales or across the shoulders and flanks.
		float mottling=sin(h*9.4+phase)*sin(u*7.3+across*7.7+phase)+.237*warm;
		dab=smoothstep(.1,.63,mottling)*.38;
		brightness=.127*warm-.154*smoothstep(.13,.86,-mottling);
	} else {
		// A narrow grizzled saddle under the primate's shoulder ruff.
		float mantle=1.-smoothstep(.058,.228,abs(h-.71+.12*warm));
		dab=mantle*(.214+.119*colouring.z+.046*sin(phase+h*69.+u*82.));
		brightness=.18*warm;
	}
	vec3 wash=mix(vec3(.98,.73,.493),vec3(.68,.66,.739),smoothstep(4.7,7.,family));
	float blend=ink*markings.y*visible;
	vec3 colour=base*(1.+blend*brightness);
	colour=mix(colour,wash,.442*blend*dab);
	// Young plumage and hair have buff edges with less saturated ground
	// colour. The jaw and upper face stay clear of the darkest pigments.
	float juvenile_mix=ink*young*smoothstep(.09,.237,shade_level);
	vec3 down=vec3(.71,.481,.293);
	if(family>5.5 && family<7.5)down=vec3(.471,.347,.319);
	return mix(colour,down,juvenile_mix*(.21+.1*warm)*markings.y);
}

void vertex(){
	joint = VERTEX * joint_scale;
	// Move painted spots and bars very slightly along the contour. The
	// rosettes remain recognisable. Never move feet, pupils or teeth.
	if (pattern_shift>0.) {
		bool pale=UV2.y==1. && markings.x==3. && COLOR.g>.63;
		bool spots=UV2.y==1. && markings.x>=5. && max(COLOR.r,COLOR.b)<.211;
		bool coverts=UV2.y==3. && COLOR.b>.64;
		if (pale||spots||coverts) {
			float bend=sin(markings.w+UV.x*27.+UV.y*(6.+colouring.x));
			VERTEX.z+=pattern_shift*bend;
		}
	}
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (support.w > 0.0) {
		float effort = 1.0 - (1.0 - detail) * smoothstep(9.0, 36.0, length(support.xyz - walker));
		p.xz += gust_direction * gust(support.xyz) * effort * 0.32 * support.w;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
	// Vary pigment warmth and lightness without recolouring ivory or eyes.
	float dark = min(COLOR.r, min(COLOR.g, COLOR.b));
	float bright = max(COLOR.r, max(COLOR.g, COLOR.b));
	float pigment = smoothstep(0.025, 0.17, bright) * (1.0 - smoothstep(0.52, 0.9, dark));
	vec3 tone = vec3(0.093, 0.009, -0.075) * colouring.x + vec3(0.116 * colouring.y);
	COLOR.rgb *= vec3(1.0) + (tone + morph.rgb) * pigment * markings.y;
	// Silver guard hairs show up even over strongly saturated red fur.
	if (morph.w > 0.) {
		vec3 silver = vec3(.69, .85, .99) * (.15 + .84 * bright);
		COLOR.rgb = mix(COLOR.rgb, silver, morph.w * pigment * markings.y);
	}
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// Two bands of colour give each narrow mark a luminous heart and a
// much softer outer wash. Both are attached to the moving joint.
float quill(float line, float width, float aa) {
	float d = abs(line);
	float core = 1. - smoothstep(width*.36,width + aa,d);
	float fringe = 1. - smoothstep(width*.69, width*3.9 + aa,d);
	return (.74*core + .26*fringe) * width / (width + .47 * aa);
}

float moon_pattern(vec2 uv, vec2 tag, vec3 pigment, vec2 footprint, float nap) {
	float family = moon_mark.w;
	float tone = dot(pigment, vec3(.36,.45,.19));
	float u = uv.x;
	float h = uv.y;
	float phase = markings.w;
	float crest = sin(6.*u + phase)*.029;
	float aa = max(footprint.x,footprint.y);
	float x = abs(tag.x - .5);
	float amount = 0.;
	if (tag.y < 2.5 && tag.y > 1.5) {
		// Twin sweeps follow the temple. The blaze breaks into short
		// flecks at the temple and fades before it reaches the muzzle.
		float sweep = h - .78 + .97*x*x + .16*(u-.34) + .029*cos(11.*u);
		float temple = smoothstep(.09,.35,u)*(1.-smoothstep(.65,.94,u));
		float dash = .62 + .38*cos(92.*x - 12.*u);
		float side = smoothstep(.14,.36,x);
		amount = .76*quill(sweep,.018,aa);
		amount += .76*quill(sweep+.078,.014,aa)*side*dash;
		return temple*amount * (.41 + .38*nap);
	}
	if (family == 1.) {
		// Tapered, ember-coloured stripes on the red river hog.
		float end = smoothstep(.04,.36,u)*(1.-smoothstep(.68,.99,u));
		float stripe = (h - .57 - crest + .31*(u-.5)*(u-.5)) * 9.25;
		stripe += .044*sin(18.*u + 8.*h + phase) + .028*sin(27.*u - 13.*h);
		float taper = smoothstep(.29,.52,h)*(1.-smoothstep(.61,.84,h));
		amount = quill(fract(stripe)-.5,.115,aa*9.) * end * taper;
		amount *= .72 + .28*sin(u*14. + h*17. + phase);
	} else if (family == 2.) {
		// Ink only the broken loops of existing leopard rosettes.
		float rosette = 1. - smoothstep(.132,.24,tone);
		float flare = .5 + .5*sin(11.*h + phase + u*23.);
		amount = rosette * (.29+.69*flare) * smoothstep(.11,.47,h);
	} else if (family == 3.) {
		// Pearl tips and fans in the folded wings.
		float lip = h*5. + .26*sin(8.*u + phase) + .36*sin(31.*u + 8.*h);
		float quills = quill(fract(lip)-.5,.071,aa*6.);
		float flecks = smoothstep(.48,.81,tone);
		amount = .78*flecks + quills * (.21 + .43*smoothstep(.4,.83,h));
	} else if (family == 4.) {
		// Nested rings in the lacquer on aquatic skins.
		vec2 scale = vec2(u*8. + .61*sin(9.*h + phase), h*4. + .46*cos(7.*u));
		float d = length(fract(scale)-.5);
		amount = (.64*quill(d-.223,.057,aa*6.) + .51*quill(d,.074,aa*6.))*smoothstep(.12,.49,h);
	} else if (family == 5.) {
		// Twin sweeps of long, bright locks over a heavy shoulder ruff.
		float arc = h - .89 + .38*u + .076*sin(7.*u+phase);
		float bib = .74*quill(arc,.039,aa) + .43*quill(arc+.11,.021,aa);
		amount = bib * nap * (.45+.55*smoothstep(.09,.35,x));
	} else if (family == 6.) {
		// Bongo bars and okapi bands already follow the torso's taper.
		amount = smoothstep(.53,.78,tone) * (.54+.27*sin(h*7.+phase+u*6.));
		amount *= smoothstep(.11,.38,h);
	} else {
		float ridge = h - .57 - crest - .08*sin(4.*u+phase);
		float dash = smoothstep(.38,.96,cos(59.*u+phase));
		amount = (.67*quill(ridge,.021,aa) + dash*.72*quill(ridge+.074,.027,aa)) *
			smoothstep(.05,.37,u) * (1.-smoothstep(.69,.98,u));
	}
	return amount;
}

// Dashes run with the nap in joint coordinates. Filter both the width
// and the brightness of the strokes before they become subpixel.
float fibres(vec2 q, vec2 span) {
	vec2 seed = fract(floor(q) * vec2(.1031,.1137));
	seed += dot(seed, seed.yx + 19.19);
	float jitter = fract(seed.x * seed.y);
	vec2 local = fract(q) - .5;
	float d = abs(local.x + (.56*jitter-.28) * local.y);
	float blade = 1. - smoothstep(.04,.27 + min(.4, span.x),d);
	blade *= 1. - smoothstep(.05,.5,abs(local.y));
	return blade * (jitter - .34) * (1. - smoothstep(.4,1.25,max(span.x,span.y)));
}

void fragment() {
	// The analytic normals on the curved joints carry the light smoothly.
	// Face the visible side of two-sided hairs and plumage towards the eye.
	vec3 eye = journal_portrait ? vec3(0., 0., 1.) : normalize(CAMERA_POSITION_WORLD-p);
	vec3 normal = normalize(n);
	if (dot(normal,eye) < 0.) normal = -normal;
	float edge = clamp(dot(normal,eye),0.,1.);
	float facing = dot(normal, vec3(.53,.78,-.32));
	float value = .48 + .65 * smoothstep(-.79,.92,facing);
	float range_to_eye = journal_portrait ? 1. : length(walker-p);
	vec3 pigment=COLOR.rgb;
	bool ocular = UV2.y > 3.5;
	vec2 uv_width = fwidth(UV);
	if (UV2.y > 0.5 && !ocular) {
		pigment = mix(pigment, pelt(pigment, UV, UV2, range_to_eye), COLOR.a);
	}

	float family = markings.x;
	bool plumage = family == 1.;
	bool hair = !plumage && family != 6.;
	float proximity = 1. - smoothstep(3.,12.,range_to_eye);
	float ink = smoothstep(.044,.14,max(pigment.r,max(pigment.g,pigment.b)));
	ink *= 1.-smoothstep(.56,.91,min(pigment.r,min(pigment.g,pigment.b)));
	// A finer cut on small fur, coarser on the apes' long guard hairs.
	vec3 q = joint * (family == 0. ? 4.5 : plumage ? 2.4 : 1.);
	float turn = q.y + .11 * q.z;
	float grain = q.z - .48 * q.x + turn * (family == 7. ? .13 : .67);
	vec2 nap = vec2(grain * 196. + .64*sin(turn*21.+q.x*9.), turn*23. + q.x*11.);
	vec2 footprint = fwidth(nap);
	float comb = 0.;
	if (hair && proximity > 0. && !ocular) {
		comb = fibres(nap,footprint) + .67 * fibres(nap*.58+vec2(7.23,4.71), footprint*.58);
		comb *= COLOR.a;
		pigment += ink * proximity * comb * (pigment * .50 + (family == 7. ? .105 : .036));
	}
	// Fine rows overlap down the wing. The barb runs diagonally from a
	// short shaft, narrowing to a bright tip. Scale seams catch less light.
	if (proximity > 0. && (UV2.y == 1. || UV2.y == 3.) && (plumage || moon_mark.w == 4.)) {
		vec2 panel = UV * (plumage ? vec2(10., 5.) : vec2(18., 10.));
		panel.y += .79*UV.x + .17*sin(UV.x*6. + markings.w);
		panel.x += .5 * mod(floor(panel.y), 2.);
		vec2 leaf = fract(panel) - .5;
		float span = max(uv_width.x,uv_width.y)*(plumage ? 10. : 18.);
		float arc = leaf.y + .24 - 1.31*leaf.x*leaf.x;
		float fleck = quill(arc,.035,span) - .64*quill(arc+.095,.051,span);
		if (plumage) {
			float shaft = quill(leaf.x,.034,span);
			float vane = sin(43.*leaf.y - 48.*abs(leaf.x));
			fleck += (.39*shaft + .23*vane*(1.-smoothstep(.04,.16,span)))*smoothstep(.0,.19,arc);
		}
		pigment += vec3(.085,.134,.17)*ink*proximity*fleck;
	}
	if (weathering > 0.) {
		// Muted umber, with the individual's painted markings still visible.
		float luma = dot(pigment, vec3(.30, .57, .13));
		vec3 leaf_brown = vec3(.74,.58,.39) * luma + vec3(.051,.034,.018);
		pigment = mix(pigment, leaf_brown, .89 * weathering);
	}
	// A band of structural colour follows the angle of each curved
	// surface. It settles into the markings and dies away on old coats.
	vec3 c = pigment*value;
	float grazing = 1. - edge;
	float wave = dot(q, vec3(3.6,7.3,4.1)) + markings.w;
	float flow = wave + .63*sin(wave*2.1 - 4.8*q.z) + grazing*4.5;
	float hue = .5 + .5*cos(flow);
	vec3 prism = mix(vec3(.56,.18,.89),vec3(.025,.91,.86),smoothstep(.11,.85,hue));
	prism = mix(prism,vec3(1.,.46,.17),smoothstep(.49,.96,sin(flow))*smoothstep(-.3,.86,facing));
	float rim = grazing * grazing;
	float sheen = .043 + .31*rim + .13*smoothstep(.87,.99,cos(3.*flow))*(.29+.71*grazing);
	sheen *= (.55+.45*proximity) * (1.-weathering) * ink * (plumage ? 1.49 : 1.);
	sheen *= (.72 + .28 * COLOR.a) * (1. + .52 * comb);
	// Split the reflected canopy into cool shadow and a thin honey
	// edge. Hair breaks the gold band at the shoulders and cheeks.
	float facing_up = smoothstep(-.12,.78,normal.y);
	float broken = clamp(.68 + .32*sin(wave*3.) + .56*comb, .12, 1.);
	float light_rim = mix(.25, 1., facing_up) * smoothstep(.39,.91,grazing);
	float warmth = (.26 + .70*facing_up) * smoothstep(.31,.84,daylight);
	c += prism * sheen * 1.24;
	c += mix(vec3(.03,.39,.64),vec3(1.,.54,.11),warmth) * light_rim * broken * .58 * ink;
	c += vec3(.14,.09,.043) * max(0.,comb) * facing_up * ink;
	if (family == 7.) {
		// A cool sky reflection picks out the planes of dark ape faces.
		c += vec3(.074,.083,.115) * (1.-COLOR.a) * facing_up * ink;
	}
	c += vec3(.016,.054,.089)*smoothstep(.18,.96,normal.y);
	vec3 highlight = normalize(eye + vec3(.48,.86,-.16));
	float spec = pow(max(.0,dot(highlight,normal)),hair ? 14. : 38.);
	c += mix(vec3(.13,.12,.19),vec3(.98,.69,.35), max(.0,solar.x)) * spec * (.38+wetness*.34);
	c = mix(vec3(.03,.035,.102), c, .60 + .40*smoothstep(.008,.09,edge));
	shade = shade_at(p) * 0.56;
	// Preserve dark markings in the two strong amber pools on the landing.
	float warm = max(pool(p,vec3(-1.42,1.92,29.28),3.65),pool(p,vec3(-2.62,0.6,25.82),3.9));
	ALBEDO = mix(paint(c,p,normal),c*sky_tint,0.79*warm*min(1.0,lantern));
	if (display_lamp) {
		// The warm light inside each cabinet stays on after nightfall.
		float top = smoothstep(-.2,.65,normal.y);
		float lamp_rim = top * (1.-smoothstep(.14,.43,edge));
		ALBEDO = mix(ALBEDO,c*vec3(1.16,1.02,.94),.78);
		ALBEDO += vec3(.65,.34,.13) * (.038+.138*top+.48*lamp_rim);
	}
	if (journal_portrait) {
		float top = smoothstep(-.5,.69,normal.y);
		float portrait_rim = (1.-smoothstep(.07,.5,edge)) * top;
		ALBEDO = c + pigment * .09 + vec3(.10,.23,.29)*portrait_rim;
		ALBEDO += vec3(.12,.076,.03)*top;
		shade = 0.;
	}
	// Lamp power follows the existing clock. Daytime rain cannot switch
	// on an animal's markings. They recede naturally in the mist.
	float night = (1. - smoothstep(.49,.86,sky_tint.r)) * smoothstep(.77,1.1,lantern);
	float strength = night * (1. - smoothstep(6.,21.,range_to_eye*visibility));
	// The iris, pupil and glint occupy separate painted regions in a
	// single mesh. Keep the pupil readable even when the iris catches light.
	if (ocular && weathering <= 0.) {
		bool living = moon_mark.w > .5 && !journal_portrait && !display_lamp;
		vec2 tag = vec2(living ? UV2.x : 0., UV2.y);
		vec3 optic = eye_paint(UV, tag, COLOR.rgb, markings.w, living ? strength : 0., TIME, uv_width);
		ALBEDO = mix(ALBEDO, optic, 1.-smoothstep(6.,19.,range_to_eye*visibility));
	}
	if (moon_mark.w > .5 && !journal_portrait && !display_lamp) {
		if (field_vision > 1.5) {
			// Reserve a warm band for the field viewer. Normal depth testing
			// leaves the animal hidden behind terrain and vegetation.
			float heat = clamp(.53*value + .31*edge + .28*pigment.r - .19, 0., 1.);
			ALBEDO = vec3(1., mix(.37,.80,heat), .02);
			shade = 0.;
		} else if (strength > 0. && !ocular) {
			vec3 tint = moon_mark.rgb;
			float shift = .5 + .5*sin(wave*1.56 + 1.8*grazing);
			vec3 hue_shift = mix(tint, tint.brg, .39*shift*shift);
			float mask = 0.;
			if (UV2.y > .5) {
				mask = moon_pattern(UV, UV2, pigment, uv_width, COLOR.a);
			}
			if (family == 7.) {
				// Sparse brilliant tips woven into the ape's natural hair.
				float tufts = smoothstep(.22,.72,comb);
				mask += (.48*tufts + .16*rim) * smoothstep(-.5,.68,normal.y);
			}
			mask *= .92 + .42*comb;
			vec3 hot = mix(hue_shift, vec3(1.,.94,.78),.30*smoothstep(.62,1.,mask));
			vec3 aura = (.17*hue_shift + .22*prism) * rim * ink;
			ALBEDO += (aura + hot * mask) * strength;
		}
	}
	// A small irregular wash in joint coordinates. Retain the painted nap
	// below the red and let the existing weathering mute the colour.
	if (coat_stamp.w > 0. && field_vision < 1.5) {
		vec3 offset = (joint / joint_scale - coat_stamp.xyz) * coat_units / coat_stamp.w;
		float ripple = sin(dot(offset,vec3(7.,4.,9.)) + markings.w);
		offset.y += .11*ripple + .17*offset.z;
		float d = length(offset * vec3(1.06,1.4,1.12));
		float fringe = .08*sin(dot(offset,vec3(9.,-8.,5.))) + .22*comb;
		float wash = 1. - smoothstep(.53,1.,d + fringe);
		vec3 ink_red = mix(vec3(.85,.09,.145),vec3(.35,.016,.06),smoothstep(.17,.9,d));
		ink_red *= (.55 + .45*sky_tint.r) * (1. + .48*comb + .08*ripple);
		ALBEDO = mix(ALBEDO,ink_red,wash * (.91 - .68*weathering));
	}
	if (patch_layout.x > 0. && !journal_portrait && !display_lamp && !ocular) {
		ALBEDO = patch_paint(ALBEDO, joint / joint_scale, patch_layout);
	}
	EMISSION = ALBEDO;
}
