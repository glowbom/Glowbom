shader_type canvas_item;
render_mode unshaded;
uniform vec4 rim : source_color = vec4(1.);
void fragment(){
	float d = distance(UV,vec2(.5));
	float aa = fwidth(d);
	COLOR = mix(texture(TEXTURE, UV, -.55), rim, smoothstep(.46-aa,.46,d));
	COLOR.a *= 1. - smoothstep(.5-aa,.5,d);
}
