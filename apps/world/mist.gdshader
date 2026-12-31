shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform float speed;
varying vec3 point;
void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float t=TIME*speed;
	float a=texture(vapor,point.xz*0.046+vec2(0.007*t,0.15*point.y)).r;
	float b=texture(vapor,point.xz*0.131+vec2(0.011*t,-0.009*t)).r;
	float mask=smoothstep(0.34,0.71,a*0.63+b*0.37);
	vec2 edge=smoothstep(vec2(0.0),vec2(0.12),min(UV,1.0-UV));
	ALBEDO=vec3(0.94,0.95,0.98);
	ALPHA=mask*edge.x*edge.y*0.144;
}
