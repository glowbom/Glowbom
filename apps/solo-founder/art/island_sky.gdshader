shader_type sky;

// A distant volcanic ridge and sunlit lagoon. Use event progress, never TIME,
// so a paused event holds still and a loaded one picks up at the same wave.
uniform float tide = 0.0;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 31.32);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 v = fract(p);
	v *= v * (3. - 2. * v);
	return mix(mix(hash(cell),hash(cell + vec2(1,0)),v.x),
		mix(hash(cell + vec2(0,1)), hash(cell + 1.), v.x),v.y);
}

float ridges(vec2 p) {
	return noise(p)*.49 + noise(p*2.6)*.26 + noise(p*6.7)*.15 + noise(p*16.3)*.10;
}

void sky() {
	vec3 eye = normalize(EYEDIR);
	vec2 p = vec2(atan(eye.x,-eye.z),eye.y);
	float sun = length(p-vec2(.073,.092));
	vec3 color = mix(vec3(1.,.617,.393),vec3(.165,.518,.773),smoothstep(.0,.34,p.y));
	color = mix(color,vec3(.092,.24,.53),smoothstep(.31,.85,p.y));
	if (p.y > -.013) {
		float haze = ridges(vec2(p.x*4.,p.y*24.));
		color = mix(color,vec3(.998,.809,.646),smoothstep(.42,.69,haze)*.73);
		color += vec3(.98,.69,.33)*(.45/(1.+sun*sun*108.) + 1.-smoothstep(.032,.035,sun));
		// The volcanic island has two high points with eroded, fluted slopes.
		float profile = max(.0,.167-abs(p.x+.368)*.47) + max(.0,.067-abs(p.x+.232)*.59);
		float height = profile*(.49+.64*ridges(vec2(16.*p.x,4.)));
		float slope = ridges(vec2(p.x*84.+p.y*36.,p.y*12.));
		vec3 land = mix(vec3(.066,.163,.22),vec3(.317,.411,.386),slope);
		land = mix(land,vec3(.23,.411,.46),smoothstep(.0,.19,p.y)*.45);
		float edge = 1.-smoothstep(height-.001,height+.001,p.y);
		color = mix(color,land,edge*smoothstep(.002,.017,height));
	} else {
		vec2 surface = eye.xz/(-eye.y+.008);
		vec2 uv = surface*vec2(5.,13.);
		float chop = noise(uv*.8+vec2(.0,tide*.52))*.48 + noise(uv*1.7-vec2(tide*.21,tide))*.37
			+ noise(uv*3.2+vec2(tide,0.))*.15;
		float depth = smoothstep(.0,.33,-p.y);
		color = mix(vec3(.066,.334,.527),vec3(.024,.776,.741),depth);
		color *= .67+.56*chop+.24*noise(uv*.1);
		float gold = 1./(1.+pow(abs(p.x-.073)*6.,2.));
		color += vec3(1.,.78,.45)*gold*(.41+smoothstep(.54,.703,chop)*1.7);
		color += vec3(.66,.87,.94)*smoothstep(.705,.81,chop);
		color = mix(color,vec3(.957,.893,.787),smoothstep(.73,.929,-p.y));
	}
	COLOR = color;
}
