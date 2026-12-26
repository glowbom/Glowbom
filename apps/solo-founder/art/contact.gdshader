shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	ALBEDO = vec3(.015,.008,.025);
	ALPHA = .68 * (1.-smoothstep(.05,.5,distance(UV,vec2(.5))));
}
