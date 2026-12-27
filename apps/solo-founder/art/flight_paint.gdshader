shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

// In-flight reflections on the enamel pick up the blue upper atmosphere,
// warm horizon and cool water below. COLOR is the local livery.
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 v = (INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	if (dot(n,v)<0.) n = -n;
	vec3 r = reflect(-v,n);
	vec3 sun = normalize(vec3(-.25,.28,-1.));
	vec3 ambient = mix(vec3(.32,.367,.521),vec3(.929,.858,.845),smoothstep(-.86,.54,n.y));
	float diffuse = max(0.,dot(n,sun));
	float rim = pow(1.-clamp(dot(v,n),0.,1.),3.);
	vec3 warm = vec3(1.,.691,.38);
	vec3 finish = COLOR.rgb * (ambient+warm*diffuse*.54);
	finish += warm*(.68*rim*smoothstep(-.29,.39,n.y)+pow(max(0.,dot(r,sun)),72.)*.64);
	finish += vec3(.275,.185,.132)*exp(-abs(r.y)*17.)*(.44+.56*rim);
	ALBEDO = finish;
}
