shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled, depth_draw_never;

void vertex() {
	// A single instanced batch of camera-facing warm halos.
	vec3 center = (MODELVIEW_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy * size,.12 * size), 1.);
}

void fragment() {
	float radius = length(UV - .5);
	ALBEDO = vec3(1., .61, .23);
	ALPHA = pow(max(0.,1.-2.*radius), 3.) * .57;
}
