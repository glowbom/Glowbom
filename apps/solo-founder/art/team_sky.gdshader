shader_type sky;
uniform sampler2D city : source_color,filter_linear_mipmap,repeat_disable;
uniform float dusk;
void sky() {
	// Compress elevation so the skyline also reads from overhead.
	vec3 ray = normalize(EYEDIR);
	vec2 p = vec2(.404+atan(ray.x,-ray.z)*.58,.06-asin(ray.y)*1.13);
	p.x = 1. - abs(1.-mod(p.x,2.));
	vec3 c = textureLod(city, p, .18).rgb;
	vec3 late = c*vec3(.39,.53,.81) + vec3(.022,.044,.09);
	late += vec3(.61,.34,.08)*smoothstep(.62,.96,c.r);
	COLOR = mix(c,late,dusk);
}
