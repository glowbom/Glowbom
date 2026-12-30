shader_type spatial;
render_mode unshaded;

uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform vec3 sea : source_color;
uniform vec3 horizon : source_color;
uniform vec2 freighter;
uniform vec2 ferry;
uniform float speed;
uniform bool rain;
uniform bool sunset;
uniform bool open_water = false;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

// Foam curls away from the hull in two converging bands with a churned center.
float wake(vec2 p, vec2 heading, float size, float froth) {
	float aft = -dot(p, heading) / size;
	float side = abs(dot(p, vec2(-heading.y, heading.x))) / size;
	float bow = 1.0 - smoothstep(0.0, 1.8, abs(side - (aft+12.0)*0.21 + froth));
	float trail = 1.0 - smoothstep(1.0, 5.0, side + froth*2.0);
	return smoothstep(-13.0, -7.0, aft) * (1.0 - smoothstep(11.0, 114.0, aft)) *
		max(bow, trail*smoothstep(9.0, 15.0, aft));
}

void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ray = point - eye;
	float dist = length(ray);
	float t = TIME * speed;
	vec2 p = point.xz;
	float depth = texture(waves, p*0.0036).r;
	float swell = texture(waves, p*0.018 + vec2(t*0.005,0.0)).r - 0.5;
	float chop = texture(waves, p*vec2(0.073,0.175)+vec2(0.013,-0.023)*t).r - 0.5;
	float ripple = texture(waves, p*vec2(0.23,0.57)+vec2(0.036,0.019)*t+0.055*chop).r - 0.5;
	float wave = swell*0.15 + chop*0.72 + ripple;
	float grazing = pow(clamp(1.0-eye.y/max(0.1,dist),0.0,1.0), 5.0);
	vec3 water = sea * vec3(0.91,0.85,0.79) + vec3(0.21,0.13,0.06)*(depth-0.44);
	water = mix(water, horizon, 0.19*grazing);
	water += (wave*0.44 + 0.055*swell) * horizon;
	if (!open_water) {
		// Bridge deck and tower shadows fall west across the strait.
		float dx = sunset ? -43.0 : 24.0;
		float dz = sunset ? 26.4 : 13.7;
		float edge = abs(p.x+dx+chop*1.6);
		float shade = (1.0-smoothstep(8.1,10.6,edge)) * (1.0-smoothstep(287.0,304.0,abs(p.y+dz)));
		float reach = clamp(-p.x / dx, 0.0, 2.9);
		float tower = abs(abs(p.y+dz*reach)-140.0);
		shade = max(shade, (1.0-smoothstep(1.8,3.8,tower)) * step(0.0,-p.x/dx) * step(-2.9,p.x/dx));
		water *= mix(vec3(1.0), vec3(0.49,0.60,0.78), rain ? 0.18*shade : shade);

		// Reflect the underside and vertical supports, broken into flecks by chop.
		float scale = -eye.x / (abs(ray.x)>0.001 ? ray.x : 0.001);
		if (scale>=1.0 && scale<24.0) {
			float z = eye.z + ray.z*scale + wave*16.0;
			float height = eye.y*(scale-1.0) + 8.0*chop;
			float post = abs(abs(z)-140.0);
			float deck = 1.0-smoothstep(1.7,3.8,abs(height-20.0));
			float pillar = (1.0-smoothstep(1.3,4.0,post))*(1.0-smoothstep(57.0,67.0,height));
			float fade = 1.0-smoothstep(92.0,290.0,dist*scale);
			float reflected = max(deck,pillar)*step(abs(z),292.0)*fade;
			water = mix(water,vec3(0.25,0.11,0.09),reflected*0.25);
			if (rain) {
				water += vec3(0.64,0.27,0.09)*reflected*smoothstep(-0.05,0.15,wave);
			}
		}
		float froth = 3.0*chop + 4.5*ripple;
		float foam = max(wake(p-freighter,vec2(-0.6,0.8),1.0,froth),
		                 wake(p-ferry,vec2(-0.8,-0.6),0.4,froth));
		// Swash at the foot of the seawall and the Fort Point rocks.
		float seawall = length(vec2(max(abs(p.x-87.0)-68.0,0.0), 245.0-p.y));
		float fort = length(max(abs(p-vec2(5.75,227.0))-vec2(19.75,21.0),vec2(0.0)));
		float shore = min(seawall,fort);
		if (p.y > 215.0 && p.x > 20.0 && p.x < 105.0) {
			// The four offshore boulders from town.gd.
			float rock = min(min(distance(p, vec2(31.0,236.0)),distance(p,vec2(58.0,238.0))),
			                 min(distance(p, vec2(69.0,227.0)),distance(p,vec2(94.0,240.0))));
			shore = min(shore, max(0.0, (rock-1.55)*1.84+swell*5.0));
		}
		float surf = shore + 2.0*swell + 0.9*sin(t*1.6+1.7*swell+shore*1.1);
		float breaker = 1.0-smoothstep(0.45,2.4,abs(surf-2.3+froth));
		foam = max(foam, max(breaker,0.58*(1.0-smoothstep(0.4,6.0,surf))));
		vec3 whitecaps = rain || sunset ? horizon : vec3(0.93,0.97,0.98);
		water = mix(water, whitecaps, foam*(0.67+0.32*sin(froth*3.2)));
	}
	float glitter = smoothstep(0.26,0.36,wave)*(1.0-smoothstep(14.0,155.0,dist));
	ALBEDO = water + horizon*glitter*0.36;
}
