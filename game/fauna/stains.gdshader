shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

varying vec4 pigment;

void vertex() {
	vec3 ink = mix(vec3(239.,52.,56.), vec3(198.,42.,51.), INSTANCE_CUSTOM.r) / 255.;
	float opacity = INSTANCE_CUSTOM.a;
	// The centre stays fixed. Each mark has its own scalloped rim and
	// satellite orientation, both stable as neighbours appear and fade.
	if (UV.x > .5) {
		VERTEX.xz *= 1. + .29 * sin((UV.x-1.) * 4. + TAU * INSTANCE_CUSTOM.g);
		ink = vec3(101.,17.,40.) / 255.;
		opacity *= .84;
	} else if (UV.x < -.5) {
		float angle = TAU * INSTANCE_CUSTOM.b;
		float c = cos(angle);
		float s = sin(angle);
		VERTEX.xz = mat2(vec2(c,s),vec2(-s,c)) * VERTEX.xz;
		opacity *= .84;
	}
	VERTEX.xz *= vec2(.425, .5);
	float d = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	pigment = vec4(ink, opacity * (1. - smoothstep(54.,78.,d)));
}

void fragment() {
	ALBEDO = pigment.rgb;
	ALPHA = pigment.a;
}
