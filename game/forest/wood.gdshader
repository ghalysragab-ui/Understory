shader_type spatial;
render_mode ambient_light_disabled,cull_disabled,specular_disabled;
#include "res://environment/paint.gdshaderinc"
uniform sampler2D rain_trace : hint_default_black, repeat_disable, filter_linear;
global uniform float season_moisture;

uniform sampler2D ink : repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying float variant;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	variant=fract(dot(MODEL_MATRIX[3].xz,vec2(0.312,0.535)));
	// Project from the local mesh before it sways. This avoids a radial
	// smear where the UV seams converge on crowns and river stones.
	if (COLOR.a < .12 || (COLOR.a > .36 && COLOR.a < .6)) {
		UV = VERTEX.xz + VERTEX.y * vec2(.63,-.84);
	}
	// Leave the grounded trunk and buttresses rigid. Only the crown
	// and suspended vines need a wind sample, including in shadow passes.
	bool vine = COLOR.a > 0.77 && COLOR.a < 0.89;
	if (gust_strength > 0.0 && (VERTEX.y > 3.8 || vine)) {
		float effort = detail > 0.5 ? 1.0 : 1.0 - smoothstep(9.,36.,length(p-walker));
		float flex = smoothstep(3.8,16.0,VERTEX.y);
		float movement = gust(p,TIME) * effort;
		float liana = vine ? sin(UV.x*3.14159)*0.22 : 0.;
		p.xz += gust_direction * movement * (0.32 * flex + liana);
	}
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
	vec3 norm=normalize(n);
	vec3 facet=normalize(cross(dFdx(p),dFdy(p)));
	facet*=sign(dot(facet,norm));
	float nd=abs(dot(norm,normalize(walker-p)));
	float facing=dot(mix(norm,facet,.36),vec3(.82,.41,-.39));
	vec3 c=COLOR.rgb*(0.83+0.31*variant);
	float kind=COLOR.a;
	vec3 glow = vec3(0.);
	float dusk = smoothstep(.67,1.17,lantern) * (.32+.68*(1.-smoothstep(.52,.95,sky_tint.r)));
	if(kind>0.91){
		vec3 bark=texture(ink,UV*vec2(0.66,0.24)).rgb;
		vec3 flake=texture(ink,UV*vec2(0.47,0.47)+0.42).rgb;
		float shadeband=.54+.29*smoothstep(-.46,-.24,facing)+.36*smoothstep(.11,.33,facing);
		float k=bark.b*0.27+bark.r*0.48+flake.g*0.25;
		c*=shadeband*(0.6+0.85*k);
		c+=vec3(0.09,0.094,0.094)*smoothstep(0.69,0.76,k);
		c*=mix(0.48,1.,smoothstep(0.049,0.10,bark.b));
		float scar=step(0.81,flake.g)*step(0.8,bark.r);
		c+=scar*vec3(0.22,0.11,0.065);
		// Long irregular islands of crust lichen, traced twice along their
		// contours. Both the contours and grain use the trunk's own UVs.
		float wash = sin(2.34*p.y + variant*18. + 1.23*p.x);
		float shelf = .38*bark.g + .27*flake.r + .22*norm.y + .27*wash;
		float moss = smoothstep(.735,.81,shelf);
		vec3 spore = mix(vec3(.03,.55,.43),vec3(.62,.23,.68),smoothstep(.29,.8,variant));
		c = mix(c,vec3(.11,.27,.095)*(1.+flake.g),moss*.86);
		float facing_sky = smoothstep(-.37,.88,norm.y);
		float glint = smoothstep(.18,.46,nd) * (1.-smoothstep(.54,.87,nd));
		c += mix(vec3(.17,.018,.25),vec3(.054,.25,.31),facing_sky) * (.25+.75*k) * glint;
		if (detail > .5) {
			float reach = 1.-smoothstep(5.,19.,distance(p,walker));
			float stroke = .74*wash + .34*sin(15.*UV.x + 1.41*UV.y + 2.8*wash);
			stroke += .75*(bark.r-.5) + .21*(bark.b-.5);
			float tip = 1.-smoothstep(.015,.095,abs(stroke-.87));
			float echo = 1.-smoothstep(.012,.063,abs(stroke-.63));
			float line = (tip + .38*echo) * (1.-smoothstep(.07,.32,fwidth(stroke)));
			c += spore * reach * (.36+.51*facing_sky) * (line + moss*.34);
			// Paired ink and gold cuts run along widening bark ridges.
			// Modulate spacing with the growth around the knot, then
			// suppress narrow lines when they approach a pixel.
			float u = 6.1*UV.x + 1.4*variant;
			float knot = sin(.64*u + wash + .53*UV.y);
			float grain = u + .55*knot + .38*sin(3.2*UV.y + u*.55) + .21*bark.r;
			float spacing = fwidth(grain);
			float furrow = fract(grain) - .5;
			float key = (1.-smoothstep(.09,.61,spacing))*reach*smoothstep(.11,.68,.73*flake.g+.31*wash);
			float groove = 1.-smoothstep(.01,.16,abs(furrow));
			float lip = 1.-smoothstep(.02,.21,abs(furrow-.17));
			float fleck = smoothstep(.33,.72,.54*flake.b+.46*bark.r);
			c *= 1. - key*(.21+.39*fleck)*groove;
			c += mix(vec3(.057,.052,.14),vec3(.315,.147,.076),.5+.5*knot)
				* key * lip * (.25+.75*fleck);
			// Moss follows the damp folds of the buttresses. Chartreuse
			// tips are just above a teal bed, deepest on upward planes.
			float region = .49*wash + .37*norm.y + .57*flake.b + .31*bark.g;
			float bed = smoothstep(.89,.99,region) * reach;
			vec3 velvet = mix(vec3(.03,.19,.18),vec3(.31,.57,.12),smoothstep(.42,.77,k));
			c = mix(c,velvet,.82*bed);
			c += vec3(.31,.34,.053)*bed*smoothstep(.71,.84,flake.g);
			// A soft wash around colonies of lichen leaves the bark grain intact.
			vec3 ice = mix(vec3(.025,.78,.9),vec3(.28,.35,1.),variant);
			float halo = 1.-smoothstep(.021,.24,abs(stroke-.86));
			float colony = smoothstep(.013,.64,wash) * (.28+.72*fleck);
			glow = ice * reach * colony * (.47*line+.103*halo);
			glow += vec3(.145,.84,.93) * bed * (.14+.54*smoothstep(.73,.89,flake.g));
		}
		// A broken edge of reflected sky, interrupted by bark ridges.
		float rim=(1.-smoothstep(0.12,0.29,nd))*smoothstep(0.14,0.32,dot(norm,solar));
		c+=mix(vec3(0.038,0.23,0.29),vec3(0.68,0.117,0.11),solar.x*0.7+0.3)*rim*(0.56+0.75*k);
		float soak = texture(rain_trace, p.xz/12288.0 + 0.5).r;
		c*=1.0-0.25*soak;
		c+=vec3(0.21,0.24,0.26)*step(0.88,facing)*step(0.63,flake.g)*soak;
	} else if(kind<0.12) {
		c*=mix(vec3(1.06,0.995,0.96),vec3(0.92,1.10,1.04),season_moisture);
		// Paint small leaf clusters across the rounded crowns. Layer
		// warmer upper edges over a mottled blue-green underside.
		vec3 dab = texture(ink,UV*.31).rgb;
		float canopy = .74*norm.y + .26*facet.y;
		float tips = smoothstep(.54,.68,dab.g*.56+dab.r*.31+canopy*.28);
		c *= .57+.22*smoothstep(-.54,-.37,facing)+.36*smoothstep(.21,.45,facing)+.30*(dab.b-.5);
		c += vec3(.01,.165,.088)*smoothstep(.34,.64,canopy);
		c += mix(vec3(.078,.006,.13),vec3(.014,.051,.107),variant)*(1.-smoothstep(.0,.72,canopy));
		c += vec3(.155,.22,.02)*tips;
		c += vec3(.045,.19,.112)*smoothstep(.58,.72,.63*dab.b+.37*dab.g);
		float crown = smoothstep(.68,.84,.63*dab.b+.37*dab.g);
		glow = vec3(.018,.15,.21)*crown*(1.-smoothstep(9.,30.,distance(p,walker)*visibility));
	} else if(kind<0.36){
		float x = abs(UV.x);
		float ribs = 9. * (UV.y - x*(.15-.084*x));
		float cut = abs(fract(ribs)-.5);
		float weight = 1.-smoothstep(.14,.64,fwidth(ribs));
		c *= .91 + .27*facing + .21*UV.y - .29*weight*(1.-smoothstep(.02,.17,cut));
		c += vec3(.04,.21,.25)*smoothstep(.58,.89,x);
		c *= 1.-.67*smoothstep(.89,.99,x);
		c += vec3(.37,.26,.032)*(1.-smoothstep(0.,.067,x))*weight;
	} else if(kind<0.6) {
		vec3 grain=texture(ink,UV*vec2(1.1,0.65)).rgb;
		float top = smoothstep(.19,.72,mix(norm.y,facet.y,.39));
		c *= .47+.23*smoothstep(-.36,-.21,facing)+.4*top+grain.r*.28;
		float moss = smoothstep(.68,.84,grain.g+p.y*.15+sin(p.x*2.)*.24);
		c = mix(c,vec3(.051,.28,.184)+vec3(.35,.27,.02)*grain.b,top*moss*.83);
		float mineral = smoothstep(.66,.79,grain.g*.45+grain.b*.55);
		c += vec3(.075,.117,.16)*mineral*(1.-moss*top);
		c *= .9+.19*grain.b;
		c+=vec3(0.08,0.45,0.45)*(1.0-smoothstep(0.0,0.052,abs(p.y)));
	}
	float edge=1.0-smoothstep(0.025,0.11,nd);
	c=mix(c,vec3(0.016,0.027,0.09),edge*0.86);
	shade=shade_at(p);
	ALBEDO=paint(c,p,norm) + glow*dusk*(1.-edge);
	EMISSION=ALBEDO;
}
