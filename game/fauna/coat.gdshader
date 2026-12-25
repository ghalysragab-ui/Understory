shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

// All pieces of a resting animal move together with the wood underfoot.
uniform vec3 colouring = vec3(0.0);
uniform vec4 support = vec4(0.0);
varying vec3 p;
varying vec3 n;

void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (support.w > 0.0) {
		float effort = 1.0 - (1.0 - detail) * smoothstep(9.0, 36.0, length(support.xyz - walker));
		p.xz += gust_direction * gust(support.xyz, TIME) * effort * 0.32 * support.w;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
	// Vary pigment warmth and lightness without recolouring ivory or eyes.
	float dark = min(COLOR.r, min(COLOR.g, COLOR.b));
	float bright = max(COLOR.r, max(COLOR.g, COLOR.b));
	float pigment = smoothstep(0.025, 0.17, bright) * (1.0 - smoothstep(0.52, 0.9, dark));
	vec3 tone = vec3(0.093, 0.009, -0.075) * colouring.x + vec3(0.116 * colouring.y);
	COLOR.rgb *= vec3(1.0) + tone * pigment;
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 normal = normalize(n);
	vec3 facet = normalize(cross(dFdx(p), dFdy(p)));
	normal = mix(normal, facet * sign(dot(facet, normal)), 0.32);
	float facing = dot(normal, vec3(0.53, 0.78, -0.32));
	float edge = abs(dot(normalize(normal), normalize(walker-p)));
	float value = 0.58 + 0.19*smoothstep(-0.35,-0.28,facing) + 0.24*smoothstep(0.15,0.22,facing);
	vec3 c = COLOR.rgb*value;
	// Cool sky on the shoulder, narrow sunset highlights, indigo contours.
	c += vec3(0.026,0.069,0.106)*smoothstep(0.41,0.91,normal.y);
	c += (1.0-smoothstep(0.18,0.48,edge))*smoothstep(0.14,0.32,dot(normal,solar))
		* mix(vec3(0.04,0.33,0.39),vec3(0.71,0.32,0.10),max(0.0,solar.x));
	c = mix(vec3(0.015,0.018,0.06), c, 0.14 + 0.86*smoothstep(0.035,0.14,edge));
	shade = shade_at(p) * 0.56;
	// Preserve dark markings in the two strong amber pools on the landing.
	float warm = max(pool(p,vec3(-1.42,1.92,29.28),3.65),pool(p,vec3(-2.62,0.6,25.82),3.9));
	ALBEDO = mix(paint(c,p,normal),c*sky_tint,0.79*warm*min(1.0,lantern));
	EMISSION = ALBEDO;
}
