shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float seconds;
uniform float menu;
uniform float portrait;
uniform float widescreen;
uniform float glare;
uniform vec2 source;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(frame, uv, 0.).rgb;
	vec2 d = (uv-.5) * vec2(1., .95);
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy + floor(seconds*11.),vec2(.06711,.00584))));
	// Cool shadows, amber highlights and a soft shoulder before the white point.
	c = max(c*1.045-.017,0.);
	c += vec3(.003,.016,.029) * (1.-smoothstep(.0,.48,c.b));
	c *= 1.0 - .59*dot(d,d);
	// Fade the warm veil as the real sun passes behind a prop or window upright.
	vec2 offset = (uv-source) * vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float radius2 = dot(offset,offset);
	float light = smoothstep(.55, .95, textureLod(frame,clamp(source,vec2(.001),vec2(.999)),0.).g);
	float halo = .19 / (1. + 42.*radius2) + .25 / (1. + 700.*radius2);
	float streak = .14 / (1. + 36.*radius2 + 6100.*offset.y*offset.y);
	c += glare * light * vec3(1.,.51,.17) * (halo+streak) * (1.-c);
	c += .024 * (grain - .5);
	float edge = mix(smoothstep(.56,1., abs(uv.y-.5)*2.) * .63, .0, menu);
	float gradient = mix(1.-smoothstep(.045,.56,uv.x),
			.89*(1.-smoothstep(.12,.44,uv.y))+.85*smoothstep(.46,1.,uv.y),portrait);
	c = mix(c, vec3(.014,.021,.031), max(edge,menu * .96 * gradient));
	float matte = smoothstep(.0,SCREEN_PIXEL_SIZE.y,min(uv.y,1.-uv.y)-widescreen);
	COLOR = vec4(c * matte, 1.);
}
