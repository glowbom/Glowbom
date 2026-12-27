shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Project two wind layers onto the view ray. The low cloud banks pass much
// faster than the ocean. Driving both from progress makes a paused shot still.
uniform float travel = 0.;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+31.32);
	return fract((q.x + q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t *= t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}

float fbm(vec2 p) {
	mat2 turn = mat2(vec2(1.79,1.26),vec2(-1.26,1.79));
	float f = .53*noise(p);
	p = turn*p;
	f += .26*noise(p);
	p = turn*p;
	f += .135*noise(p);
	return f + .075*noise(turn*p);
}

void fragment() {
	vec3 dir = (INV_VIEW_MATRIX * vec4(-VIEW,0.)).xyz;
	vec2 p = vec2(atan(dir.x,-dir.z),dir.y);
	vec2 sun = vec2(-.233,.064);
	float r = length(p-sun);
	vec3 gold = vec3(1.,.65,.32);
	vec3 haze = vec3(1.,.691,.46);
	vec3 sky = mix(haze,vec3(.60,.541,.66),smoothstep(.0,.16,p.y));
	sky = mix(sky,vec3(.12,.365,.626),smoothstep(.105,.28,p.y));
	sky = mix(sky,vec3(.052,.158,.32),smoothstep(.32,.90,p.y));
	if (p.y > -.025) {
		float veil = fbm(vec2(p.x*5.+travel*.24,p.y*47.-p.x*6.));
		float cover = smoothstep(.4,.72,veil);
		sky = mix(sky,mix(vec3(1.,.785,.67),vec3(.61,.49,.64),cover),cover*.73);
		sky += gold * (.67/(1.+r*r*154.) + .29/(1.+r*r*18.) + 2.*(1.-smoothstep(.021,.023,r)));
	}
	if (p.y < .003) {
		vec2 sea = dir.xz / max(.013,.015-dir.y);
		sea.x += travel*1.2;
		vec3 blue = mix(vec3(.47,.461,.566),vec3(.051,.275,.437),smoothstep(.0,.38,-p.y));
		float glitter = noise(sea*vec2(6.,22.));
		float reflection = 1./(1.+pow(abs(p.x-sun.x)*9.,2.));
		vec3 ocean = blue*(.91+.18*glitter)+gold*reflection*(.67+.86*smoothstep(.5,.81,glitter));
		vec2 wind = sea*.96 + vec2(travel*3.,22.);
		float mass = fbm(wind)*.76 + fbm(wind*5.)*.24;
		// Forward-scattering along the western edges of the cloud tops.
		float edge = clamp(.5+(mass-fbm(wind+vec2(-.089,-.037)))*4.,0.,1.);
		vec3 cloud = mix(vec3(.34,.32,.51),vec3(.907,.67,.59),edge);
		cloud = mix(cloud,vec3(1.,.856,.69),smoothstep(.53,.82,mass));
		cloud += gold*reflection*.27;
		vec3 below = mix(ocean,cloud,smoothstep(.439,.515,mass));
		below = mix(haze+gold*reflection*.42,below,smoothstep(.004,.19,-p.y));
		sky = mix(sky,below,1.-smoothstep(-.023,.003,p.y));
	}
	ALBEDO = sky;
}
