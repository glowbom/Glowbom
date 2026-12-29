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
	vec3 sky_color = mix(horizon, blue, 1.0-exp(-h*5.6));
	// Low marine layer breaking up above the headlands.
	vec2 p = (d.xz + vec2(0.19,-0.18)) / (h+0.30) * vec2(0.112,0.129);
	float f = texture(vapor, p).r * 0.67;
	f += texture(vapor, p*2.37).r * 0.23;
	f += texture(vapor, p*5.1).r * 0.10;
	float bank = 0.09 * (1.0-smoothstep(0.03,0.17,h));
	float edges = smoothstep(0.49,0.75,f+bank) * smoothstep(0.0,0.07,h);
	edges *= mix(0.45,1.0,smoothstep(-0.8,-0.2,d.z));
	float fill = 0.9-smoothstep(0.36,0.81,texture(vapor,p+vec2(0.018,-0.009)).r)*0.69;
	sky_color = mix(sky_color,mix(cloud_base,cloud_top,fill),edges*0.96);
	sky_color += vec3(1.0,0.76,0.52)*(0.36*pow(sun,16.0)+0.49*pow(sun,340.0));
	COLOR = sky_color;
}
