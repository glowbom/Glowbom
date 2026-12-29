shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never;
varying float opacity;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = TIME*(9.8+2.2*fract(float(INSTANCE_ID)*0.359));
	origin.y = mod(origin.y-phase,13.0)-5.0+INV_VIEW_MATRIX[3].y;
	origin.x -= origin.y * 0.16;
	vec3 camera = INV_VIEW_MATRIX[3].xyz;
	opacity = smoothstep(0.6,2.0,distance(camera,origin)) * 0.34;
	VERTEX = (VIEW_MATRIX * vec4(origin + INV_VIEW_MATRIX[0].xyz * VERTEX.x + vec3(-0.16,1.,0.) * VERTEX.y,1.)).xyz;
}
void fragment() {
	ALBEDO = vec3(0.78,0.85,0.92);
	ALPHA = opacity * (1.0-abs(UV.y*2.0-1.0));
}
