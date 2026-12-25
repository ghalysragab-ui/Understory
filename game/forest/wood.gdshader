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
	float facing=dot(mix(norm,facet,0.76),vec3(0.82,0.41,-0.39));
	vec3 c=COLOR.rgb*(0.83+0.31*variant);
	float kind=COLOR.a;
	if(kind>0.91){
		vec3 bark=texture(ink,UV*vec2(0.66,0.24)).rgb;
		vec3 flake=texture(ink,UV*vec2(0.47,0.47)+0.42).rgb;
		float shadeband=0.54+0.29*step(-0.34,facing)+0.36*step(0.22,facing);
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
		}
		// A broken edge of reflected sky, interrupted by bark ridges.
		float rim=(1.-smoothstep(0.12,0.29,nd))*smoothstep(0.14,0.32,dot(norm,solar));
		c+=mix(vec3(0.038,0.23,0.29),vec3(0.68,0.117,0.11),solar.x*0.7+0.3)*rim*(0.56+0.75*k);
		float soak = texture(rain_trace, p.xz/6144.0 + 0.5).r;
		c*=1.0-0.25*soak;
		c+=vec3(0.21,0.24,0.26)*step(0.88,facing)*step(0.63,flake.g)*soak;
	} else if(kind<0.12) {
		c*=mix(vec3(1.06,0.995,0.96),vec3(0.92,1.10,1.04),season_moisture);
		c*=0.6+0.21*step(-0.48,facing)+0.36*step(0.33,facing);
		c+=vec3(0.01,0.165,0.088)*smoothstep(0.47,0.56,facet.y);
		c+=mix(vec3(.078,.006,.13),vec3(.014,.051,.107),variant) * (1.-smoothstep(.0,.72,facet.y));
		vec3 dab=texture(ink,UV*0.31).rgb;
		c+=vec3(0.155,0.22,0.02)*smoothstep(0.62,0.68,dab.g*0.61+dab.r*0.19+norm.y*0.31);
	} else if(kind<0.36){
		c*=0.83+0.36*step(0.,facing);
		c*=1.0-0.65*step(0.92,abs(UV.x));
		c+=vec3(0.23,0.11,0.025)*(1.-smoothstep(0.,0.053,abs(UV.x)));
	} else if(kind<0.6) {
		vec3 grain=texture(ink,UV*vec2(1.1,0.65)).rgb;
		c*=0.47+0.23*step(-0.3,facing)+0.4*step(0.5,facet.y)+grain.r*0.28;
		if(facet.y>0.53 && grain.g+p.y*0.15+sin(p.x*2.)*0.24>0.81) c=mix(c,vec3(0.27,0.36,0.09),0.81);
		c+=vec3(0.08,0.45,0.45)*(1.0-smoothstep(0.0,0.052,abs(p.y)));
	}
	float edge=1.0-smoothstep(0.025,0.11,nd);
	c=mix(c,vec3(0.016,0.027,0.09),edge*0.86);
	shade=shade_at(p);
	ALBEDO=paint(c,p,norm);
	EMISSION=ALBEDO;
}
