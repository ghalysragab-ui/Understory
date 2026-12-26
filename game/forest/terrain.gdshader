shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"
uniform sampler2D rain_trace : hint_default_black, repeat_disable, filter_linear;
global uniform float season_moisture;

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){ p=VERTEX; }

void fragment(){
	vec2 uv = p.xz;
	uv.x += 0.17*sin(p.z*1.39+0.5*p.x);
	vec3 t = texture(ink,uv/vec2(2.7,3.8)).rgb;
	vec3 b = texture(ink,p.zx*0.13).rgb;
	// Cross the long clay brush strokes with fine, irregular flecks of
	// gravel. The mip chain integrates these at grazing angles.
	if (detail > .5) {
		vec2 mineral_uv = mat2(vec2(.61,.79),vec2(-.79,.61))*p.xz;
		vec3 grain = texture(ink,mineral_uv*.86).rgb;
		float near_soil = 1.-smoothstep(4.,18.,distance(p,walker));
		t = mix(t,grain,.31*near_soil);
		t.g += near_soil*.15*smoothstep(.71,.91,grain.r*.43+grain.b*.57);
	}
	float streaks = t.r*0.25+t.b*0.25+t.g*0.5;
	float trail = smoothstep(0.06,0.72,COLOR.r+(t.g-0.5)*0.5);
	vec3 base = mix(vec3(0.085,0.077,0.184),vec3(0.213,0.123,0.196),COLOR.g);
	base = mix(base,vec3(0.13,0.19,0.245), 1.0-smoothstep(-0.21,0.3,p.y));
	vec3 ochre = mix(vec3(0.259,0.191,0.332),vec3(0.57,0.29,0.26),COLOR.r*COLOR.r);
	float fleck = smoothstep(0.7,0.75,streaks);
	// Pale littoral sand and the green/gold mat beneath the open glades.
	base = mix(base, mix(vec3(0.15,0.21,0.097),vec3(0.54,0.46,0.14),b.g),UV2.x);
	base = mix(base, mix(vec3(0.14,0.22,0.22),vec3(0.67,0.44,0.24),smoothstep(-0.5,0.21,p.y)),UV2.y);
	base = mix(base,ochre,trail);
	base += (0.40*streaks+0.13*b.g-0.27)*vec3(0.82,0.62,0.5);
	base += (fleck*0.4+smoothstep(0.65,0.7,b.g*0.7+t.b*0.3)*0.18)*vec3(1.0,0.52,0.05)*(0.35+0.65*trail);
	// Oxidised clay, granite with streaks of lichen, and red ravine walls.
	// Keep the worn path continuous through the outer habitats.
	float reach = max(abs(p.x), abs(p.z));
	if ((reach > 106. && reach < 203.) || reach > 1280.) {
		float clay = length((p.xz - vec2(-158.,-39.)) * vec2(0.82,1.15));
		float dome = length(p.xz - vec2(-137.,-149.));
		vec2 cut = p.xz - vec2(165.,-44.);
		if (reach > 1280.) {
			clay = length((p.xz - vec2(1780., -570.))*vec2(.39,.48));
			dome = min(length(p.xz-vec2(-2130.,-2220.)),length(p.xz-vec2(2420.,-2470.)))*.75;
			cut = p.xz - vec2(-1470.,-1420.);
		}
		float gorge = abs(cut.x - 3.1 * sin(0.15*cut.y));
		vec3 silt = mix(vec3(0.28,0.153,0.173),vec3(0.67,0.43,0.22),0.30+b.g*0.55+0.15*fleck);
		base = mix(base,silt,(1.0-smoothstep(9.,17.,clay+3.0*t.g))*(1.0-0.64*trail));
		float grain = sin(p.x*1.52+p.z*2.4 + 2.6*b.g + 0.78*t.r);
		vec3 gneiss = mix(vec3(0.18,0.16,0.27),vec3(0.44,0.37,0.40),0.3*grain + 0.84*streaks);
		gneiss *= 1.0 - 0.38*smoothstep(0.89,0.995,grain);
		gneiss += vec3(0.13,0.22,0.044) * smoothstep(0.71,0.77,b.g*0.7+t.b*0.3);
		base = mix(base,gneiss,(1.0-smoothstep(16.,28.,dome+4.0*t.b))*(1.0-0.74*trail));
		float wall = smoothstep(2.,4.,gorge) * (1.0-smoothstep(8.,12.,gorge));
		wall *= 1.0-smoothstep(16.,28.,abs(cut.y));
		base += wall * vec3(0.40,0.14,0.008)*(0.57+0.54*t.g+0.2*sin(p.y*8.+b.r));
	}
	base *= 0.88+COLOR.b*0.31;
	float soak = texture(rain_trace,p.xz/12288.0+0.5).r;
	float damp = soak*(1.0-0.55*daylight*COLOR.b*(1.0-soak));
	base *= 1.0 - 0.075*season_moisture;
	// Slope curvature collects water first. Paired shallow impressions
	// on the worn trail catch a little more sky as the soil saturates.
	vec2 q=fract(p.xz*vec2(0.87,0.64))-0.5;
	q.x+=0.12*sign(q.y);
	float print_wear=1.-smoothstep(0.72,1.,length(vec2(q.x*15.,(abs(q.y)-0.22)*11.))+0.25*t.g);
	float hollow = smoothstep(0.80,0.865,0.40*b.g+0.22*t.g+0.41*COLOR.a+0.25*damp+0.38*print_wear*trail);
	// Plum shadow on the banks and coral silt along the worn path.
	base += mix(vec3(.048,-.019,.09),vec3(.093,-.012,.032),trail)*(.55+.75*streaks);
	base*=1.0-0.15*print_wear*trail;
	base *= 1.0-0.35*damp;
	base += haze_color*hollow*damp*(0.33+0.45*t.r);
	// Let the submerged brushwork read through the current. Ochre silt
	// gathers in runs between cooler, dark streaks on the channel floor.
	if (p.y < -0.22 && abs(p.x - 10.0) < 13.0) {
		float shoal = smoothstep(0.34, 0.68, b.g * 0.7 + t.b * 0.3);
		vec3 silt = mix(vec3(0.08, 0.18, 0.24), vec3(0.53, 0.36, 0.26), shoal);
		silt *= 0.58 + 0.74 * smoothstep(0.38, 0.56, streaks);
		silt += vec3(0.24, 0.29, 0.19) * smoothstep(0.61, 0.67, t.g);
		base = mix(base, silt, 0.79 * smoothstep(0.32, 0.79, -p.y));
	}
	// Broken ribbons of refracted sunlight on the streambed. The texture
	// follows the bed, so the pattern stays fixed when the camera turns.
	if (p.y < -.024 && detail > .5) {
		vec2 water = p.xz * .29 + vec2(.0, -.09) * TIME;
		float lens = texture(ink, water + .08*t.gb).g;
		float ripple = texture(ink, p.zx*.37 + vec2(-.036,.024)*TIME).b;
		float filaments = 1. - smoothstep(.008, .058, abs(lens + ripple - 1.04));
		float power = min(1.,daylight) * smoothstep(.024,.31,-p.y);
		base += vec3(.087,.25,.19) * filaments * power * smoothstep(.37,.65,lens);
	}
	shade=shade_at(p);
	ALBEDO=paint(base,p,vec3(0,1,0));
	EMISSION=ALBEDO;
}
