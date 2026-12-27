shader_type sky;

uniform sampler2D city : source_color, filter_linear_mipmap, repeat_disable;
// Position on the image looking straight ahead, then width per radian.
uniform vec3 framing = vec3(.448, .528, .437);
uniform float panorama_aspect = 2.51716247;
uniform bool city_preview = false;
uniform float evening = 0.0;
uniform float daylight = 0.0;

void sky() {
	vec3 eye = normalize(EYEDIR);
	vec2 ray = vec2(atan(eye.x, -eye.z), -asin(clamp(eye.y,-1.,1.)));
	vec2 p = framing.xy + ray * framing.z * vec2(1., panorama_aspect);
	p.x = 1.-abs(1.-mod(p.x,2.));
	// A clear view from the window extends beneath the photograph. Fade
	// into the controls before a second skyline could appear below them.
	float shade = city_preview ? smoothstep(.91,1.04,p.y) : 0.;
	// Reflect the cloud edge and foreground to avoid stretching a single
	// row of pixels across the upper or lower window panes.
	if (p.y < 0.) p.y = min(-p.y*.5,.12);
	p.y = 1.-abs(1.-clamp(p.y,0.,2.));
	vec3 image = textureLod(city,p,.25).rgb;
	// Preserve the cloud detail, replacing the sunset's amber cast with
	// skylight and letting the colour of the water follow the sky.
	float luminance = dot(image,vec3(.375,.465,.16));
	float haze = smoothstep(.13,.52,p.y);
	vec3 blue = mix(vec3(.17,.53,.86),vec3(.729,.886,.978),haze);
	vec3 morning = mix(.81*image+vec3(.102,.189,.248),blue*(.66+.66*luminance),smoothstep(.22,.61,luminance));
	morning = mix(morning,vec3(.9,.948,.979),.63*smoothstep(.57,.99,luminance));
	// Leave little pools of window light on the water after sunset.
	float windows = smoothstep(.59,.98,image.r)*smoothstep(.435,.636,p.y);
	vec3 dark = image*vec3(.111,.19,.344)+vec3(.008,.021,.053);
	dark += vec3(.94,.563,.252)*windows+vec3(.059,.073,.113)*smoothstep(.12,.81,p.y);
	vec3 city_color = mix(mix(image,morning,daylight),dark,evening);
	COLOR = mix(city_color,vec3(.043,.067,.105),shade);
}
