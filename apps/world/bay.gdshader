shader_type sky;

uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform vec3 blue : source_color;
uniform vec3 horizon : source_color;
uniform vec3 cloud_top : source_color;
uniform vec3 cloud_base : source_color;
uniform vec3 sun_direction;

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	float sun = max(dot(d, sun_direction), 0.0);
	vec3 sky_color = mix(horizon, blue, 1.0-exp(-h*4.2));
	// Low marine layer breaking up above the headlands.
	vec2 p = (d.xz + vec2(0.8,0.24)) / (h+0.095) * vec2(0.095,0.18);
	float f = texture(vapor, p).r * 0.67;
	f += texture(vapor, p*2.37).r * 0.23;
	f += texture(vapor, p*5.1).r * 0.10;
	float edges = smoothstep(0.47, 0.62, f) * smoothstep(0.008,0.12,h);
	float fill = 0.9-smoothstep(0.36,0.81,texture(vapor,p+vec2(0.018,-0.009)).r)*0.69;
	sky_color = mix(sky_color,mix(cloud_base,cloud_top,fill),edges*0.96);
	sky_color += vec3(1.0,0.76,0.52)*(0.36*pow(sun,16.0)+0.49*pow(sun,340.0));
	COLOR = sky_color;
}
