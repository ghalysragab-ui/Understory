shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform int species;
varying vec3 world;
varying vec3 leaf_normal;
varying float green;

void vertex() {
	// Each petiole and its blade sample exactly the same deformation at the joint.
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float height = COLOR.g;
	float distant = smoothstep(8.0, 27.0, distance(walker, world));
	float motion = 1.0 - (1.0 - detail) * distant;
	float flutter = sin((species == 3 || species == 5 ? 6.2 : 3.0) * TIME + world.z*3.7 + world.x*2.6);
	float air = 0.065*gust(world, TIME) + 0.013*flutter*gust_strength;
	world += vec3(1.0, 0.37*flutter, 0.45)*height*air*motion;
	vec2 delta = world.xz - walker.xz;
	float brush = (1.0 - smoothstep(0.12, 0.78, length(delta))) * height * (species == 4 ? 0.3 : 1.0);
	world.xz += 0.39 * brush * delta / max(0.23, length(delta));
	world.y -= 0.22 * brush;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world,1.0);
	leaf_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	green = COLOR.r * 0.66 + 0.34 * fract(dot(base.xz, vec2(0.5,0.314)));
}

void fragment() {
	vec3 n = FRONT_FACING ? leaf_normal : -leaf_normal;
	shade = shade_at(world);
	float sun = clamp(0.28 + 0.32*n.y + 0.22*n.x + green*0.52 - 0.14 * (1.0 - shade), 0.0, 1.0);
	float uplift = smoothstep(0.46, 0.50, sun);
	float lit = smoothstep(0.83, 0.86, sun);
	float age = 0.39 + 0.61 * COLOR.g;
	vec3 teal = mix(vec3(0.024,0.236,0.222), vec3(0.035,0.414,0.31), uplift);
	vec3 acid = mix(vec3(0.133,0.52,0.199), vec3(0.61,0.76,0.087), green);
	vec3 ink = vec3(0.016,0.033,0.118);
	vec3 gold = vec3(0.83,0.81,0.29);
	vec3 c = mix(teal, acid, lit);
	if (species == 3) {
		c = mix(c,acid,0.22*COLOR.g);
	}
	if (species == 2 && !FRONT_FACING) {
		c = mix(vec3(0.31,0.036,0.31),vec3(0.69,0.22,0.59),sun);
	}
	// Blue vertex channel selects the papyrus rays, ginger bracts or petals.
	if (COLOR.b > 0.1) {
		if (COLOR.b < 0.4) {
			c = mix(c, gold, 0.21 + 0.54*UV.y);
		} else if (COLOR.b < 0.8) {
			c = mix(vec3(0.35,0.06,0.12),vec3(0.93,0.22,0.14),UV.y*0.59+0.41*green);
		} else {
			c = mix(vec3(0.87,0.10,0.26),vec3(1.0,0.94,0.81),smoothstep(0.22,0.72,UV.y));
			c = mix(c,vec3(0.99,0.42,0.53),smoothstep(0.60,1.0,abs(UV.x)));
		}
		c *= 0.70 + 0.36*sun;
	} else if (UV.y < 0.0) {
		c = mix(vec3(0.08,0.18,0.10),gold,sun*0.87);
	} else {
		float x = abs(UV.x);
		float t = UV.y;
		float fine = 1.0 - smoothstep(3.0, 13.0, distance(world, walker));
		float ribs = (species == 1 ? 14.0 : 7.0) * (t - x*(0.4*t*(1.0-t)+0.043));
		// Filter the fine ink before its spacing falls below a pixel.
		float rib_width = max(0.06, fwidth(ribs));
		float veins = max(0.0,1.0-abs(fract(ribs)-0.5)/rib_width)*0.06/rib_width;
		float spine_width = max(0.028,fwidth(UV.x));
		c *= (1.0 - 0.43*veins*fine);
		c = mix(c,gold,(1.0-smoothstep(0.004,spine_width,x))*fine*0.023/spine_width);
		float edge = smoothstep(0.87,0.953,x);
		c += vec3(0.016,0.45,0.49)*edge*step(0.48, n.y+green*0.5)*mix(1.0,0.3,lit);
		float wax = smoothstep(0.972, 0.988,dot(normalize(INV_VIEW_MATRIX[2].xyz + solar), n));
		c += smoothstep(0.34*shade,1.0,wetness) * wax * vec3(0.32,0.66,0.66) * step(0.24,fract(ribs));
		c = mix(c,ink,smoothstep(0.946,0.98,x));
	}
	float shelter = pool(world, vec3(-1.42,1.92,29.28), 4.6);
	ALBEDO = mix(paint(c*age, world, n), c*age*sky_tint, 0.60*shelter);
	EMISSION = ALBEDO;
}
