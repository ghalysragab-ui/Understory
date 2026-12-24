shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float part = UV2.x;
	float grip = 1.0;
	if (part < 0.5) {
		bool board = n.y > 0.7;
		vec2 q = board ? p.xz : vec2(p.y,p.x+p.z);
		q.y += 0.013*sin(q.x*4.3 + q.y*8.4);
		vec3 strokes = texture(ink, q.yx * vec2(0.81,0.28)).rgb;
		float grain = strokes.r*0.28 + strokes.b*0.58 + strokes.g*0.14;
		float rim = min(min(UV.x,1.0-UV.x)*12.0, min(UV.y,1.0-UV.y));
		base += vec3(0.57,0.39,0.22)*(grain-0.49);
		base += vec3(0.21,0.14,0.02)*smoothstep(0.68,0.70,grain);
		if (board) {
			float water = (1.0-smoothstep(0.0,0.18,rim)) * 0.45 + wetness * 0.70;
			base *= 1.0-water*0.38;
			base += vec3(0.26,0.53,0.65)*water*smoothstep(0.69,0.74,strokes.g);
			float contact = smoothstep(0.14,0.36,distance(p.xz,vec2(-1.42,29.28)));
			base *= 0.36+contact*0.64;
			grip = smoothstep(0.01,0.035,rim)*0.84*contact;
			base *= smoothstep(0.0,0.035,rim);
		} else {
			base *= 0.76+0.24*n.x;
			grip = 0.23;
		}
	} else if (part < 1.5) {
		grip = 0.022 + 0.11*max(n.y,0.0) + 0.05*max(n.x,0.0);
		float edge = smoothstep(0.91,0.95,UV.x) * step(0.42,n.y);
		base += vec3(0.34,0.16,0.02) * edge;
		base *= 0.84+0.26*n.x;
	} else if (part < 2.5) {
		// Viewed from any side, the light concentrates behind the panes.
		float heat = 1.0 - length((UV - vec2(0.54,0.5))*vec2(1.6,1.2));
		heat += 0.034*sin(TIME*5.3) + 0.013*sin(TIME*12.7);
		base = mix(vec3(0.93,0.25,0.008),vec3(1.0,0.74,0.04),smoothstep(0.01,0.4,heat));
		base += smoothstep(0.37,0.62,heat)*vec3(0.0,0.18,0.26);
		base *= 0.45 + 0.55 * clamp(lantern,0.0,1.0);
	} else if (part < 3.5) {
		grip = 0.36;
		base *= 0.58 + 0.42*smoothstep(0.025,0.09,UV.x);
	} else {
		base *= 0.7 + 0.3*smoothstep(0.32,0.56,fract(UV.y*2.0 + UV.x*0.48));
		grip = 0.24;
	}
	shade = shade_at(p) * 0.32;
	vec3 lit = paint(base, p, n);
	ALBEDO = mix(base*sky_tint,lit,grip);
	if (part > 1.5 && part < 2.5) {
		ALBEDO = mix(base, haze_color, 0.5*smoothstep(13.0,52.0,distance(p,walker)));
		EMISSION = ALBEDO;
		ALBEDO = vec3(0.0);
		shade = 0.0;
	} else {
		EMISSION = ALBEDO;
	}
}
