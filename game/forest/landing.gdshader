shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://environment/paint.gdshaderinc"

uniform sampler2D ink : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float part = UV2.x;
	float grip = 1.0;
	vec3 eye = normalize(walker - p);
	float edge_light = 1.0 - abs(dot(n, eye));
	float glow = 0.0;
	if (part < 0.5) {
		bool board = n.y > 0.7;
		vec2 q = board ? p.xz : vec2(p.y,p.x+p.z);
		q.y += 0.013*sin(q.x*4.3 + q.y*8.4);
		vec3 strokes = texture(ink, q.yx * vec2(0.81,0.28)).rgb;
		float grain = strokes.r*0.28 + strokes.b*0.58 + strokes.g*0.14;
		float rim = min(min(UV.x,1.0-UV.x)*12.0, min(UV.y,1.0-UV.y));
		base += vec3(0.57,0.39,0.22)*(grain-0.49);
		// Short, sweeping cuts in the timber. Filter the fine rings out
		// before they are smaller than a pixel at grazing angles.
		float cut = 274.0*q.y + 8.0*strokes.g + 5.0*strokes.r;
		float rings = smoothstep(.69,.97,cos(cut)) * (1.0-smoothstep(.42,2.8,fwidth(cut)));
		base += vec3(.13,.072,.018) * (smoothstep(.64,.77,grain)+.6*rings);
		base += vec3(.028,.051,.103)*edge_light*strokes.r;
		if (board) {
			float water = (1.0-smoothstep(0.0,0.18,rim)) * 0.45 + wetness * 0.70;
			base *= 1.0-water*0.38;
			base += vec3(0.26,0.53,0.65)*water*smoothstep(0.69,0.74,strokes.g);
			float contact = smoothstep(0.14,0.36,distance(p.xz,vec2(-1.42,29.28)));
			base *= 0.36+contact*0.64;
			grip = smoothstep(0.01,0.035,rim)*0.84*contact;
			base *= smoothstep(0.0,0.035,rim);
		} else {
			base *= 0.76+0.24*n.x;
			grip = 0.23;
		}
	} else if (part < 1.5) {
		grip = 0.022 + 0.11*max(n.y,0.0) + 0.05*max(n.x,0.0);
		float edge = smoothstep(0.91,0.95,UV.x) * step(0.42,n.y);
		base += vec3(0.34,0.16,0.02) * edge;
		base *= 0.84+0.26*n.x;
		// Lacquer catches a cool reflection from the river.
		base += vec3(.054,.116,.19)*pow(edge_light,2.5);
		if (p.y > 1.68 && p.y < 2.28) {
			vec2 band = p.xz - vec2(-1.42,29.28);
			float angle = atan(band.y,band.x);
			float wave = .5+.5*cos(36.0*angle+1.2);
			float scallop = abs(p.y-2.112-.014*wave);
			float width = clamp(fwidth(scallop),.001,.018);
			float trace = (1.0-smoothstep(.001,.002+width,scallop))*(1.0-smoothstep(.004,.018,width));
			base += vec3(.57,.32,.137)*trace;
			float holes = smoothstep(.41,.83,wave)*(1.-smoothstep(.007,.011,abs(p.y-2.19)));
			glow = holes*lantern*.88;
		}
	} else if (part < 2.5) {
		// The flame curls behind a hot core and a bevel of orange glass.
		vec2 pane = UV.yx;
		float flutter = sin(TIME*3.13) * .021 + sin(TIME*7.1) * .011;
		vec2 flame = pane - vec2(.5 + flutter * pane.y,.465);
		float rim = min(min(pane.x,1.-pane.x),min(pane.y,1.-pane.y));
		float heat = 1.-length(flame*vec2(1.36,1.05));
		base = mix(vec3(.90,.22,.022), vec3(1.,.76,.095),smoothstep(.01,.54,heat));
		float core = length(flame*vec2(2.5+flame.y*2.,1.5));
		base += vec3(.0,.27,.58)*(1.-smoothstep(.18,.73+flutter,core));
		base += vec3(.0,.14,.15)*(1.-smoothstep(.001,.016,abs(rim-.058)));
		float gleam = pane.x + .26*pane.y;
		base += vec3(.0,.16,.28)*(1.-smoothstep(.013,.051,abs(gleam-.34)))*smoothstep(.27,.85,pane.y);
		base *= .49 + .51*clamp(lantern,0.,1.);
	} else if (part < 3.5) {
		grip = .18;
		base *= .73+.36*max(n.y,0.);
		base += vec3(.35,.26,.13)*smoothstep(.43,.92,edge_light);
		glow = (.12+.2*max(0.,n.x))*lantern;
	} else if (part < 4.5) {
		float twist = 12.566*UV.y + 2.3*UV.x;
		base *= .83 + .15*cos(twist)*(1.-smoothstep(.8,2.8,fwidth(twist)));
		grip = .24;
	} else {
		grip = .14;
		base += vec3(.03,.4,.52)*(1.-edge_light);
	}
	shade = shade_at(p) * 0.32;
	vec3 lit = paint(base, p, n);
	ALBEDO = mix(base*sky_tint,lit,grip);
	if (part > 1.5 && part < 2.5) {
		ALBEDO = mix(base, haze_color, 0.5*smoothstep(13.0,52.0,distance(p,walker)));
		EMISSION = ALBEDO;
		ALBEDO = vec3(0.0);
		shade = 0.0;
	} else {
		EMISSION = ALBEDO + vec3(1.,.52,.083)*glow;
	}
}
