shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec4 chips = texture(grain,(p.xz+vec2(p.y,-p.y*1.8))/5.);
	vec4 bands = texture(grain,vec2(p.x+p.z,p.y*6.+chips.r)/17.);
	vec3 stone = mix(vec3(.27,.246,.195), vec3(.56,.528,.465), bands.r*.63 + chips.g*.35);
	stone *= 0.71 + chips.a*.27 + COLOR.r*.24;
	stone *= mix(.58,1.,smoothstep(51.,51.8,p.y));
	ALBEDO = OUTPUT_IS_SRGB ? stone : pow(stone,vec3(2.2));
	ROUGHNESS = .91;
}
