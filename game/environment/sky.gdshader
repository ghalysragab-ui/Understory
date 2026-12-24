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
	COLOR=c+vec3(1.0,0.72,0.26)*daylight*(0.32*pow(sun,32.)+step(0.9994,sun));
}
