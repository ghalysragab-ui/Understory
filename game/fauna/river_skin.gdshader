shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"
#include "res://fauna/eye.gdshaderinc"
#include "res://fauna/river_specimen_art.gdshaderinc"
global uniform float field_vision;
// Visual size change about a common world pivot for every moving joint.
uniform vec4 mirage = vec4(0.);
// Hippo, juvenile, individual skin pattern, warmth.
uniform vec4 animal;
uniform bool journal_portrait = false;
varying vec3 joint;
varying vec3 p;
varying vec3 n;

void vertex() {
	joint = VERTEX;
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mirage.w > 0.) {
		p += (p - mirage.xyz) * mirage.w;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	}
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - p);
	vec3 normal = normalize(n);
	float edge = clamp(dot(view,normal),0.,1.);
	float rim = (1.-smoothstep(.06,.62,edge)) * smoothstep(-.49,.68,normal.y);
	float top = smoothstep(-.6,.84,normal.y);
	bool portrait = journal_portrait || display_lamp;
	float dist = portrait ? 0. : length(p-walker);
	float close = 1. - smoothstep(7.,21.,dist*visibility);
	float night = journal_portrait || specimen ? 0. : (1.-smoothstep(.49,.86,sky_tint.r))*smoothstep(.77,1.1,lantern)*close;
	float shine = pow(max(0.,dot(normal,normalize(view + vec3(.48,.86,-.16)))),37.);
	vec3 c = COLOR.rgb;
	float ink = smoothstep(.11,.31,max(c.g,c.r)) * (1.-smoothstep(.58,.87,min(c.g,c.r)));
	c *= 1. + animal.w*vec3(.142,.019,-.094)*ink + animal.y*vec3(.18,.094,.08)*ink;
	float phase = dot(joint,vec3(7.,5.,-6.)) + animal.z;
	float field = sin(phase+.51*sin(13.*joint.y-4.*joint.z));
	float mark = 0.;
	float across = abs(joint.x);
	// Coordinates belong to the joint, so even the finest scales follow a bend.
	vec2 tile = vec2(joint.z+.42*across,joint.y-.81*across)*20.;
	tile.x += .14*sin(phase);
	vec2 footprint = fwidth(tile);
	vec2 uv_width = fwidth(UV);
	if (close > 0. && ink > 0.) {
		if (animal.x < .5) {
			tile.x += .5 * mod(floor(tile.y),2.);
			vec2 cell = abs(fract(tile)-.5);
			float ridge = max(max(cell.x,cell.y),.64*(cell.x+cell.y));
			float detail_mix = (1.-smoothstep(.13,.64,max(footprint.x,footprint.y))) * close;
			c += ink*detail_mix*(.062*(1.-2.*ridge) - .082*smoothstep(.35,.49,ridge));
			mark = (1.-smoothstep(.08,.29,ridge))*detail_mix*smoothstep(.25,.77,field);
			if (UV2.y == 1.) {
				float bar = sin(23.*joint.z+animal.z+3.*sin(12.*joint.y+across*7.));
				float shadow = smoothstep(.31,.76,bar);
				c *= 1. - .38*ink*shadow;
				mark += (.22+.39*animal.y)*(1.-smoothstep(.021,.23,abs(bar-.3)))*top;
			}
		} else {
			// Short pink dapples round the cheek and broken tracks across the flanks.
			float sweep = UV.y-.66+.106*field+.097*cos(UV.x*7.+animal.z);
			float arc = sin(UV.x*27.+2.3*sin(12.*UV.y+animal.z));
			float dots = sin(43.*joint.y+3.*field)*sin(59.*joint.z+1.4*field);
			if (UV2.y == 1. || UV2.y == 2.) {
				mark = .54*(1.-smoothstep(.002,.026,abs(sweep)))*smoothstep(-.3,.52,arc);
				mark += .79*smoothstep(.58,.94,dots)*(1.-smoothstep(.04,.14,abs(sweep+.069)));
				mark *= smoothstep(.05,.34,abs(UV2.x-.5));
				c += mark * vec3(.29,.15,.09);
			}
			c += ink*vec3(.054,.027,.032)*(field+.21*dots)*close;
			if (UV2.y == 2. && joint.z < -.85 && joint.y > -.01) {
				vec2 muzzle = vec2(joint.y+.02*field,across-joint.z)*vec2(17.,11.);
				muzzle.y += .49*floor(muzzle.x);
				float speckle = 1.-smoothstep(.08,.186,length(fract(muzzle)-.5));
				c *= 1.-.54*speckle*smoothstep(.076,.22,across)*(1.-smoothstep(.124,.271,joint.y));
			}
		}
	}
	vec3 opal = mix(vec3(.04,.78,.78),vec3(.99,.32,.14),.5+.5*field);
	c *= .67 + .41*top;
	c += rim*(.096 + .33*ink)*mix(opal,vec3(.99,.66,.24),portrait ? .43 : daylight*.53);
	c += (portrait ? .26 : .19+.31*wetness)*shine + vec3(.036,.056,.095)*top;
	c *= .72 + .28*smoothstep(.0,.09,edge);
	shade = portrait ? 0. : shade_at(p)*.56;
	ALBEDO = portrait ? c*1.08+vec3(.06,.034,.02)*top : paint(c,p,normal);
	ALBEDO += (mark*.78+.36*rim)*night*opal*ink;
	if (UV2.y > 3.5) {
		vec2 tag = vec2(journal_portrait || specimen ? 0. : UV2.x, UV2.y);
		vec3 eye = eye_paint(UV, tag, COLOR.rgb, animal.z, night, TIME, uv_width);
		ALBEDO = mix(ALBEDO,eye,close);
	}
	if (specimen) {
		ALBEDO = specimen_tone(ALBEDO);
	} else if (!journal_portrait && field_vision > 1.5) {
		ALBEDO = vec3(1.,.34+.26*edge+.16*c.r,.02);
		shade = 0.;
	}
	EMISSION = ALBEDO;
}
