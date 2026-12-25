shader_type sky;
global uniform vec3 horizon;
global uniform vec3 zenith;
global uniform vec3 solar;
global uniform float clouds;
global uniform float daylight;
global uniform vec3 haze_color;
uniform sampler2D ink : repeat_enable,filter_linear_mipmap;

void sky() {
	vec3 d=EYEDIR;
	float h=max(0.0,d.y);
	vec2 uv=d.xz/(h+0.23)*0.32;
	vec3 strokes=texture(ink,uv.yx+vec2(0.0,TIME*0.002)).rgb;
	float t=smoothstep(0.,0.38,h+strokes.g*0.025);
	vec3 c=mix(horizon,zenith,t);
	c+=vec3(0.08,0.04,0.06)*(strokes.g-0.5);
	float puff=smoothstep(0.66,0.69,0.23*strokes.g+0.7*texture(ink,uv.yx*0.18).g+0.25*clouds);
	c=mix(c,zenith*0.74+0.09,puff*0.46);
	c=mix(c,haze_color,(1.0-smoothstep(0.02,0.23,d.y))*0.97);
	float sun=max(0.0,dot(d,solar));
	// Thin arcs in the painted cloud layer centred on the moving sun.
	float halo = 1.0-smoothstep(.003,.096,1.-sun);
	float angle = length(d-solar) + (strokes.g-.5)*.026;
	float arcs = 1.-smoothstep(.003,.017,abs(angle-.158));
	arcs += .60*(1.-smoothstep(.002,.012,abs(angle-.203)));
	c += mix(vec3(.20,.01,.31),vec3(.31,.014,.12),sun)*t*(1.-clouds)*.64;
	c += vec3(1.,.56,.19) * (.36*arcs+.24*halo) * daylight * (1.-clouds);
	COLOR=c+vec3(1.0,0.72,0.26)*daylight*(0.27*pow(sun,32.)+step(0.9994,sun));
}
