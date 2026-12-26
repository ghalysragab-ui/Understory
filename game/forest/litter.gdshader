shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"
uniform sampler2D rain_trace : hint_default_black, repeat_disable, filter_linear;
global uniform float season_moisture;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 n = normalize(cross(dFdx(p), dFdy(p)));
	n *= sign(dot(n, walker-p));
	float sun = step(0.57, dot(n, vec3(0.51,0.52,0.36)));
	float stroke = texture(ink,UV * vec2(0.23, 0.4)).g;
	float x = abs(UV.x);
	float rib = 1.0 - smoothstep(0.0,0.075,x);
	if (COLOR.a < 0.28) {
		float vein = smoothstep(0.79,0.98,fract(5.0*UV.y - x*0.73));
		c *= 0.61 + 0.42*sun + 0.29*stroke - 0.18*vein;
		c += vec3(0.29,0.21,0.07)*rib;
		c *= 1.0 - 0.64 * smoothstep(0.84,0.97,x);
	} else if (COLOR.a < 0.75) {
		c *= 0.38 + 0.34*sun + 0.26*stroke;
		c += vec3(0.6,0.29,0.075)*smoothstep(0.76,0.83,x);
		c *= 1.0 - 0.81*smoothstep(0.9,0.97,x);
	} else {
		c *= (0.67 + 0.44*sun + 0.5*stroke)*(0.45+0.65*smoothstep(-0.35,0.53,n.y));
	}
	shade = shade_at(p);
	ALBEDO = paint(c*(1.0 - 0.24*texture(rain_trace,p.xz/12288.0+0.5).r - 0.06*season_moisture), p, n);
	EMISSION = ALBEDO;
}
