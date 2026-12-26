shader_type spatial;
render_mode world_vertex_coords;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 at;
void vertex(){
	at = VERTEX.xz;
}
void fragment(){
	// Stagger the joints and offset each strip's grain independently.
	vec2 uv = at / vec2(2.18,.165);
	uv.x += floor(uv.y)*.412;
	float seed = fract(sin(dot(floor(uv),vec2(19.2,109.1)))*321.05);
	vec2 edge = .5 - abs(fract(uv)-.5);
	vec2 seam = smoothstep(vec2(0.), max(fwidth(uv),vec2(.002,.02)), edge);
	vec3 oak = textureGrad(grain, uv+vec2(seed,seed*.34),dFdx(uv),dFdy(uv)).rgb;
	ALBEDO = oak * vec3(1.14,1.24,1.36) * (.85+.3*seed) * (.69+.31*seam.x*seam.y);
	ROUGHNESS = .43 + seed*.14;
	SPECULAR = .26;
}
