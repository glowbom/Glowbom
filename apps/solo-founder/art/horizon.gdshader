shader_type sky;

uniform sampler2D city : source_color, filter_linear_mipmap, repeat_disable;
uniform float evening = 0.0;
uniform float shutter = 0.0;

void sky() {
	// Cylindrical projection keeps the skyline steady when the lens dollies.
	vec3 eye = normalize(EYEDIR);
	float azimuth = atan(eye.x, -eye.z);
	float altitude = asin(clamp(eye.y,-1.0,1.0));
	vec2 p = vec2(.448 + azimuth * .437, .528 - altitude * 1.10);
	p.x = 1.0 - abs(1.0 - mod(p.x, 2.0));
	p.y = clamp(p.y, 0., 1.);
	vec3 c = textureLod(city, p, .25).rgb;
	// Highlights survive nightfall, giving the windows and bridge their own light.
	float lights = smoothstep(.55,.95,c.r) * smoothstep(.43,.6,p.y);
	vec3 night = c * vec3(.117,.218,.399) + vec3(.01,.025,.061);
	night += vec3(.84,.52,.26) * lights * (.87+.13*sin(shutter*1.3 + p.x*951.+p.y*621.));
	night += vec3(.08,.098,.15)*smoothstep(.08,.72,p.y);
	COLOR = mix(c,night,evening);
}
