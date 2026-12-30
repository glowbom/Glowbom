shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D weathering : filter_linear_mipmap, repeat_enable;
uniform bool raining = false;
uniform float lamplight = 0.0;
varying vec3 point;
varying vec3 normal;

void vertex() {
	point = VERTEX;
	normal = NORMAL;
}
void fragment() {
	vec3 color = COLOR.rgb;
	vec2 plane = abs(normal.y)>.55 ? point.xz : vec2(abs(normal.x)>.55 ? point.z : point.x,point.y);
	float broad = texture(weathering,plane*0.048).r-0.5;
	float fine = texture(weathering,plane*0.61).r-0.5;
	float grit = texture(weathering,plane*2.8).r-0.5;
	float rough = 0.88;
	if (normal.y > 0.52) {
		// Dry gravel and flecks of pale stone on the headlands.
		float dirt = float(color.r>color.b*1.25);
		color *= 0.96 + (0.24+0.42*dirt)*broad + (0.19+0.35*dirt)*fine + (0.32+0.57*dirt)*grit;
		color += vec3(0.17,0.14,0.11) * smoothstep(0.16,0.31,grit) * dirt;
		if (raining) {
			float wet = smoothstep(-0.18,0.32,broad+grit*0.55);
			color *= 0.58+0.21*wet;
			rough = mix(0.42,0.17,wet);
		}
	} else {
		color *= 0.94+0.25*broad+0.21*fine;
		if (COLOR.a < 0.35) {
			vec2 brick = plane * vec2(3.0,8.0);
			brick.x += 0.5 * mod(floor(brick.y),2.0);
			vec2 seam = smoothstep(vec2(0.021,0.049),vec2(0.021,0.049)+fwidth(brick),abs(fract(brick)-0.5));
			color += (1.0 - min(seam.x,seam.y)) * vec3(0.09,0.08,0.065) * (1.0 - smoothstep(0.2,0.65,fwidth(brick.y)));
		}
	}
	if (COLOR.a > 0.4 && COLOR.a < 0.85) {
		EMISSION = vec3(1.0,0.68,0.34)*(raining ? 1.2 : lamplight);
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.23;
}
