shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){ p=VERTEX; }

void fragment(){
	vec2 uv = p.xz;
	uv.x += 0.17*sin(p.z*1.39+0.5*p.x);
	vec3 t = texture(ink,uv/vec2(2.7,3.8)).rgb;
	vec3 b = texture(ink,p.zx*0.13).rgb;
	float streaks = t.r*0.25+t.b*0.25+t.g*0.5;
	float trail = smoothstep(0.06,0.72,COLOR.r+(t.g-0.5)*0.5);
	vec3 base = mix(vec3(0.085,0.077,0.184),vec3(0.213,0.123,0.196),COLOR.g);
	base = mix(base,vec3(0.13,0.19,0.245), 1.0-smoothstep(-0.21,0.3,p.y));
	vec3 ochre = mix(vec3(0.259,0.191,0.332),vec3(0.57,0.29,0.26),COLOR.r*COLOR.r);
	float fleck = smoothstep(0.7,0.75,streaks);
	base = mix(base,ochre,trail);
	base += (0.40*streaks+0.13*b.g-0.27)*vec3(0.82,0.62,0.5);
	base += (fleck*0.4+smoothstep(0.65,0.7,b.g*0.7+t.b*0.3)*0.18)*vec3(1.0,0.52,0.05)*(0.35+0.65*trail);
	base *= 0.88+COLOR.b*0.31;
	float damp = wetness*(1.0-0.55*daylight*COLOR.b*(1.0-wetness));
	// Slope curvature collects water first. Paired shallow impressions
	// on the worn trail catch a little more sky as the soil saturates.
	vec2 q=fract(p.xz*vec2(0.87,0.64))-0.5;
	q.x+=0.12*sign(q.y);
	float print_wear=1.-smoothstep(0.72,1.,length(vec2(q.x*15.,(abs(q.y)-0.22)*11.))+0.25*t.g);
	float hollow = smoothstep(0.80,0.865,0.40*b.g+0.22*t.g+0.41*COLOR.a+0.25*damp+0.38*print_wear*trail);
	base*=1.0-0.15*print_wear*trail;
	base *= 1.0-0.35*damp;
	base += haze_color*hollow*damp*(0.33+0.45*t.r);
	shade=shade_at(p);
	ALBEDO=paint(base,p,vec3(0,1,0));
	EMISSION=ALBEDO;
}
