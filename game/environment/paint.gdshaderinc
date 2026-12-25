// Palette values are authored in display space for Compatibility.
global uniform vec3 walker;
global uniform float gust_strength;
global uniform vec2 gust_direction;
global uniform float wetness;
global uniform float detail;
global uniform vec3 sky_tint;
global uniform vec3 haze_color;
global uniform float visibility;
global uniform float mist_amount;
global uniform vec3 solar;
global uniform float lantern;
global uniform float daylight;
varying float shade;

// Pockets of faster air pass along the bearing. Never bend against it.
float gust(vec3 p, float t) {
	float wave = dot(p.xz, gust_direction) * 0.33 - 1.84 * t + 0.11 * p.y;
	return gust_strength * (0.67 + 0.24*sin(wave) + 0.09*sin(1.7*wave + 0.42*t));
}

float pool(vec3 p, vec3 source, float radius) {
	vec3 d = (p-source) / radius;
	return pow(max(0.0,1.0-dot(d,d)),2.0);
}

float shade_at(vec3 p) {
    float fog = length(p-walker)*visibility;
    return exp(-0.00096*fog*fog)*(0.40+0.60*smoothstep(0.04,0.5,sin(p.x*0.68+p.z*0.35)+sin(p.z*0.92-p.x*0.14)));
}
vec3 paint(vec3 c, vec3 p, vec3 n) {
	float d = length(p-walker);
	float fog = d*visibility;
	float aerial = min(1.0, (1.0-exp(-0.00096*fog*fog)) + mist_amount*0.7*exp(-max(0.,p.y)*0.52)*smoothstep(0.,15.,d));
	float glow = pool(p,vec3(-1.42,1.92,29.28),3.65);
	float spill = pool(p,vec3(-2.62,0.60,25.82),2.9)*0.84;
	float lights = (glow+spill)*lantern;
	vec3 base = c*sky_tint;
	// Bounce from the exposed windthrow and a much smaller canopy break.
	float gap=pool(p,vec3(-12.5,1.4,-30.8),11.8);
	float gaplight=gap+0.56*pool(p,vec3(-2.9,1.32,23.2),2.8);
	base+=vec3(0.97,0.55,0.15)*gaplight*daylight*(0.086+0.6*c.r+0.36*c.g);
	base*=1.-0.18*pool(p,vec3(-26.,2.,6.),13.5);
	base += vec3(1.0,0.41,0.036)*lights*(0.38+1.4*c.r+0.30*c.g);
	return mix(base,haze_color*(0.79+0.21*aerial),aerial);
}

// Keep a painted fill in shade. Direct light uses the actual sun shadow map.
void light() {
	float cos_l = dot(NORMAL,LIGHT);
	float band = smoothstep(0.0,0.12,cos_l)*0.33 + smoothstep(0.58,0.64,cos_l)*0.37;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * shade * band * (vec3(0.20)+ALBEDO) * 0.31;
}
