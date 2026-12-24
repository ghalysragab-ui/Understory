shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://environment/paint.gdshaderinc"
global uniform vec3 horizon;
global uniform vec3 current_color;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
uniform vec3 rings[8];
uniform vec3 stones[16];
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float s=p.x-UV.x;
	float ripple=0.0;
	float gleam=0.0;
	for(int i=0; i<8; i++){
		float age=rings[i].z;
		if(age<1.7 && age>=0.0) {
			float d=length(p.xz-rings[i].xy)-age*0.78;
			gleam+= (1.0-smoothstep(0.005,0.042,abs(d))) * (1.0-age*0.58);
		}
	}
	for(int i=0; i<16; i++){
		vec2 dif=p.xz-stones[i].xy;
		float dr=length(dif)-stones[i].z;
		float wake=max(0.,1.-abs(dr)*2.8);
		ripple+=wake*dif.x*0.55;
		gleam+=wake*step(0.83,sin(dr*31.-TIME*3.0))*0.76;
	}
	// Increasing z follows the meander. Gusts perturb across the flow.
	float u=s+ripple+gust(p,TIME)*0.055;
	vec2 flow=vec2(u,p.z-TIME*0.68);
	vec3 a=texture(ink,flow.yx*vec2(0.24,0.21),-1.26).rgb;
	vec3 b=texture(ink,(flow.yx+vec2(TIME*0.14,0.1))*vec2(0.51,0.18),-1.4).rgb;
	float band=smoothstep(0.614,0.68,a.b*0.64+0.36*b.g);
	float dash=smoothstep(0.625,0.71,b.r*0.72+0.28*a.r);
	// Two families of brush marks move with the same flow. At grazing
	// angles favour the crests across the sightline, avoiding radial streaks.
	vec2 sight=normalize(walker.xz-p.xz+vec2(0.0001));
	float crossbank=smoothstep(0.5,0.85,abs(sight.x));
	vec3 side=texture(ink,vec2(p.x+ripple+0.05*gust(p,TIME),flow.y)*vec2(0.24,0.27),-1.1).rgb;
	band=mix(band,smoothstep(0.69,0.79,side.b*0.68+a.g*0.32),crossbank);
	dash=mix(dash,smoothstep(0.62,0.74,side.r*0.6+side.g*0.4),crossbank);
	float depth=smoothstep(0.,0.72,UV.y);
	float distance_to_eye=distance(walker,p);
	vec3 base=vec3(0.012,0.116,0.189)*sky_tint+current_color*(0.12*a.g+0.15*b.g);
	float glow=1.0-smoothstep(0.,2.5,abs(s+1.2*(a.g-0.5)+1.2*sin(p.z*0.5)));
	base+=current_color*(0.13+0.42*glow)*(0.5+0.5*b.g);
	float sparkle=(0.42+0.58*depth)*(0.36+0.64*min(1.,daylight));
	base=mix(base,current_color*1.16,clamp(gleam+(band+dash*0.65)*sparkle,0.,1.));
	base=mix(base,horizon,glow*smoothstep(6.,25.,distance_to_eye)*step(0.48,b.g));
	ALBEDO=mix(base,haze_color,smoothstep(19.,54.,distance_to_eye*visibility));
	ALPHA=clamp(0.33+0.61*depth+band*0.35+gleam+dash*0.18,0.,1.);
}
