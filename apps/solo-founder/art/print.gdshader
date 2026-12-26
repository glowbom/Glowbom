shader_type canvas_item;
render_mode unshaded;
void vertex() { VERTEX.x -= VERTEX.y * .085; }
void fragment(){
	vec2 p = FRAGCOORD.xy;
	float grain = fract(sin(dot(floor(p*.72), vec2(12.1,36.72))) * 4532.2);
	float streak = fract(sin(dot(floor(p*vec2(.18,1.3)),vec2(26.14,4.82)))*1051.43);
	COLOR.rgb *= .955 + grain*.07 - .19 * step(.962, grain) - .082*step(.95,streak);
}
