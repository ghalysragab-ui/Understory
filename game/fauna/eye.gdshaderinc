// UV is local to each cornea, from -1 to 1. Tags distinguish the
// iris, dark pupil and catchlight in the moving head's single surface.
// tag.x marks the eyes with mobile lids. Dry display mounts stay still.
vec3 eye_paint(vec2 point, vec2 tag, vec3 dye, float seed, float glow, float clock, vec2 footprint) {
	float radius = length(point);
	float lower = 1. - smoothstep(-.87,.41,point.y);
	float filter_width = max(footprint.x,footprint.y);
	vec3 c;
	if (tag.y < 4.5) {
		// A dark limbal ring, radial flecks and light under the lower lid.
		float psi = atan(point.y,point.x);
		float rays = sin(psi*18.+seed) * sin(psi*9.+radius*3.);
		float thread = .21*rays*(1.-smoothstep(.025,.19,filter_width));
		float light = .43 + lower*.76 + glow*.52 + thread;
		c = dye*light + vec3(.23,.16,.073)*lower;
		c *= 1. - .78*smoothstep(.84,1.,radius);
	} else {
		c = vec3(.018,.015,.059) + vec3(.027,.077,.093)*lower;
	}
	// Indigo canopy above the iris and a hairline of cool reflected water.
	c += vec3(.081,.175,.249)*smoothstep(.14,.66,point.y);
	float arc = point.y + .682 - .63*point.x*point.x;
	float bounce = (1.-smoothstep(.009,.045+filter_width,abs(arc)))*(1.-smoothstep(.18,.62,abs(point.x)));
	c += vec3(.48,.82,.87)*bounce*.59*(1.-smoothstep(.1,.4,filter_width));
	if (tag.y > 5.5) c = vec3(1.,.99,.89);

	// Stagger quiet blinks by the existing individual coat phase. The
	// upper lid closes faster than it lifts. Both eyes use the same time.
	if (tag.x > .5) {
		float phase = mod(clock + seed*3., 4.93 + 1.39*sin(seed));
		if (phase < .245) {
			float closure = smoothstep(.0,.074,phase)*(1.-smoothstep(.104,.245,phase));
			float seam = -.335 + .23*point.x*point.x;
			float top = mix(1.07,seam-.056,closure);
			float bottom = mix(-1.07,seam+.056,closure);
			float open = min(top-point.y,point.y-bottom);
			float ridge = smoothstep(.02,.37,abs(seam-point.y));
			vec3 lid = mix(vec3(.032,.019,.052), vec3(.154,.103,.146),ridge);
			c = mix(lid,c,smoothstep(-.04,.035,open));
		}
	}
	return c;
}
