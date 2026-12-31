// The field and cabinet share a private material for each saved individual.
// An unmodified live river animal never uses these overrides.
uniform bool specimen = false;
uniform bool display_lamp = false;
uniform vec4 morph = vec4(0.);
uniform float weathering = 0.;

vec3 specimen_tone(vec3 colour) {
	colour *= 1. + .74 * morph.rgb;
	colour = mix(colour, vec3(.80,.92,1.), .28 * morph.w);
	float luma = dot(colour, vec3(.30,.57,.13));
	vec3 umber = vec3(.74,.58,.39)*luma + vec3(.051,.034,.018);
	return mix(colour, umber, .89 * weathering);
}
