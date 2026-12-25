shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float daylight;
global uniform float gust_strength;
global uniform vec2 gust_direction;
uniform vec3 cell; // ground-plane centre and radius. Zero covers the map.
varying float opacity;

void vertex() {
	// Per-instance flight phase, speed, volume and wind deflection.
	float t = fract(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x);
	float volume = INSTANCE_CUSTOM.z;
	float lean = INSTANCE_CUSTOM.w * gust_strength;
	vec3 hit = MODEL_MATRIX[3].xyz;
	if (UV.x < 1.5) {
		float height = 11.0 * (1.0 - t / 0.78);
		float len = min(max(0.0, height), 0.38 * volume);
		float y = height - UV.y * len;
		vec3 world = hit + vec3(-lean * gust_direction.x, 1.0, -lean * gust_direction.y) * y;
		float dist = distance(CAMERA_POSITION_WORLD, world);
		opacity = smoothstep(0.6, 2.2, dist) * (1.0 - smoothstep(11.0, 15.0, dist));
		opacity *= volume * (0.14 + UV.y * 0.24);
		float width = min(0.016, 0.0035 + dist * 0.00075);
		world += INV_VIEW_MATRIX[0].xyz * width * UV.x * (0.35 + 0.65 * UV.y);
		VERTEX = t < 0.78 ? transpose(mat3(MODEL_MATRIX)) * (world - hit) : vec3(0.0);
	} else {
		float p = max(0.0, (t - 0.78) / 0.22);
		float radius = volume * p * 0.175;
		if (UV.x < 2.5) {
			VERTEX *= radius;
		} else {
			VERTEX.xz *= radius * 1.5;
			VERTEX.y = p * (1.0 - p) * volume * (VERTEX.y * 0.28 + 0.09);
		}
		opacity = volume * (1.0 - p) * 0.84;
	}
	if (cell.z > 0.0) {
		// Thin whole trajectories and their own splashes together along the front.
		float d = distance(hit.xz, cell.xy) / cell.z;
		float rate = 1.0 - smoothstep(0.48, 1.0, d);
		float threshold = 0.94 * INSTANCE_CUSTOM.x;
		opacity *= smoothstep(threshold, threshold + 0.06, rate);
	}
}

void fragment() {
	ALBEDO = mix(vec3(0.36, 0.65, 0.79), vec3(0.80, 1.0, 0.94), daylight);
	ALPHA = opacity;
}
