// Printed islands of color. A fine opal edge catches the light.
// Match the tile coordinates and .292 silhouette against patches.gd.
vec3 patch_paint(vec3 base, vec3 coord, vec4 pattern) {
	vec3 p = coord * pattern.x;
	vec2 uv = vec2(.74*p.x + p.z + .26*p.y, p.y - .28*p.z - .53*p.x) + pattern.yz;
	uv += .095 * sin(uv.yx * vec2(4.3, 3.6) + vec2(p.x, -p.z));
	float aa = clamp(max(length(dFdx(uv)), length(dFdy(uv))) * .55, .008, .22);
	uv.x += .5 * mod(floor(uv.y), 2.);
	vec2 cell = floor(uv);
	vec2 d = uv - cell - .5;
	float r = length(d) + .032 * sin(14.*d.x + p.y) * cos(13.*d.y - p.x);
	float id = mod(cell.x + 2.*cell.y + pattern.w, 4.);
	vec3 dye = id < .5 ? vec3(1.,.125,.69) : id < 1.5 ? vec3(.08,.53,1.) :
		id < 2.5 ? vec3(1.,.25,.105) : vec3(.11,1.,.54);
	float fill = 1. - smoothstep(.292-aa, .292+aa, r);
	float edge = 1. - smoothstep(.006, .021+aa, abs(r-.268));
	float fringe = 1. - smoothstep(.265, .37+aa, r);
	float light = clamp(dot(base, vec3(.29,.53,.18)), .0, .88);
	float grain = .063*sin(r*47. + .9*sin(18.*d.y + p.z));
	float vein = 1.-smoothstep(.005, .015+aa, abs(r-.164+.023*sin(20.*d.x)));
	float fine = 1.-smoothstep(.015,.09,aa);
	vec3 ink = dye * (.40 + .75*light + grain*fine);
	ink += (edge*.125 + vein*.074) * fine * vec3(1.,.91,.76);
	return mix(base, ink, .65*fill) + dye * (.05*fringe + .13*edge*fine);
}
