shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D weathering : filter_linear_mipmap, repeat_enable;
uniform bool raining = false;
varying vec3 point;

// Reflect each lamp across the pavement. The broad lobe models rain on rough concrete.
float streak(vec2 lamp, vec2 ripple, vec3 eye) {
	vec3 reflected = normalize(vec3(lamp.x,-3.62,lamp.y)-eye);
	vec3 ray = normalize(point-eye+vec3(ripple.x,0.0,ripple.y));
	float aim = max(dot(reflected,ray),0.0);
	return 0.28*pow(aim,32.0)+0.48*pow(aim,163.0)+0.52*pow(aim,790.0);
}

varying vec3 normal;
void vertex() {
	point = VERTEX;
	normal = NORMAL;
}
void fragment() {
	vec3 color = COLOR.rgb;
	vec2 plane = abs(normal.y)>.65 ? point.xz : vec2(abs(normal.x)>.55 ? point.z : point.x,point.y);
	float broad = texture(weathering,plane*0.088).r-0.5;
	float fine = texture(weathering,plane*1.5).r-0.5;
	float grit = texture(weathering,plane*4.0).r-0.5;
	float rough = 0.91;
	if (point.y <= 0.011 && normal.y > 0.98) {
		float road = float(point.y > -0.018 && point.y < -0.01);
		float lateral = point.z > 6.5 ? point.x : (point.z-3.0);
		float tracks = abs(abs(lateral)-1.65);
		float rubber = 1.0-smoothstep(0.08,0.55,abs(tracks-0.67)+fine*0.14);
		color *= 0.96+0.28*broad+0.23*fine+0.35*grit - road*rubber*0.115;
		rough = 0.85+0.17*fine-road*rubber*0.07;
	} else {
		float glass = float(color.b>color.r*1.31 && color.b>color.g && abs(normal.y)<0.1);
		color *= 0.97+0.19*broad+0.10*fine;
		color *= 0.8+0.2*smoothstep(0.0,0.5,point.y);
		float rim = pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0);
		color += vec3(0.19,0.23,0.28) * glass * (rim+0.35*smoothstep(0.0,7.0,point.y));
		rough = mix(rough,0.31,glass);
	}
	if (raining) {
		if (point.y<=0.016 && normal.y>0.9) {
			vec2 ripple = vec2(fine,broad)*0.39;
            vec3 eye = INV_VIEW_MATRIX[3].xyz;
			float lamp = streak(vec2(16.6,-4.3),ripple,eye)+streak(vec2(24.4,-2.5),ripple,eye);
			lamp += streak(vec2(24.98,-14.0),ripple,eye)+streak(vec2(16.6,-16.0),ripple,eye);
			lamp += streak(vec2(-4.9,-3.4),ripple,eye)+streak(vec2(4.78,12.35),ripple,eye)+streak(vec2(-20.5,-18.9),ripple,eye);
			float wet = smoothstep(-0.18,0.32,broad+grit*0.55);
			color *= 0.56+0.15*wet;
			rough = mix(0.46,0.17,wet);
			EMISSION = vec3(1.0,0.66,0.32)*lamp*(0.28+wet*0.4+0.36*grit);
		} else if (COLOR.a < 0.85) {
			EMISSION = vec3(1.0,0.68,0.34)*pow(1.0-COLOR.a,2.0)*1.75;
		}
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.23;
}
