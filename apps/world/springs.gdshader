shader_type spatial;
render_mode unshaded;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color;
uniform float speed;
varying vec3 surface;

void vertex() {
	surface = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ray = normalize(surface-eye);
	vec2 uv = surface.xz;
	float t = TIME*speed;
	float n = texture(ripples,uv*vec2(0.042,0.14)+t*vec2(0.005,0.015)).r-0.5;
	float q = texture(ripples,uv*vec2(0.18,0.51)+t*vec2(-0.013,0.041)+0.14*n).r-0.5;
	float r = texture(ripples,uv*vec2(0.61,1.16)+t*vec2(0.01,0.05)).r-0.5;
	float wave = n*0.35+q*0.47+r*0.18;
	float grazing = pow(1.0-abs(ray.y),2.5);
	vec3 reflection = mix(vec3(0.64,0.73,0.84),vec3(1.0,0.83,0.59),smoothstep(0.3,0.92,ray.x));
	// Project the long ochre hotel and its rows of white-trimmed windows.
	vec3 bounce = reflect(ray,normalize(vec3(0.048*n,1.0,0.085*wave)));
	float flight = (-132.5-surface.z)/min(-0.001,bounce.z);
	vec3 hit = surface+flight*bounce;
	if (flight>0.0 && bounce.z<0.0 && hit.x>-189.0 && hit.x< -143.0 && hit.y<16.8) {
		vec2 panel = abs(fract(hit.xy/vec2(2.6,3.0))-0.5);
		reflection = hit.y<6.9 ? vec3(0.34,0.39,0.42) : vec3(0.79,0.61,0.39);
		if(panel.x<0.23 && panel.y<0.32) reflection = vec3(0.17,0.23,0.26);
	} else {
		float tree = texture(ripples,vec2(atan(ray.z,ray.x)*1.03+0.043*q,0.33)).r;
		reflection = mix(vec3(0.18,0.26,0.23),reflection,smoothstep(tree*0.2-0.05,tree*0.2+0.08,bounce.y));
	}
	vec3 water = mix(tint*0.61,reflection,0.21+0.68*grazing);
	float sun = pow(max(0.0,dot(bounce,normalize(vec3(0.926,0.2,0.41)))),81.0);
	ALBEDO = water+vec3(1.0,0.72,0.4)*sun*(0.2+smoothstep(0.05,0.23,wave))+wave*0.32;
}
