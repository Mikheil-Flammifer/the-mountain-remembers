shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
varying float tone;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	tone = fract(sin(float(INSTANCE_ID)*13.71)*153.41);
}
void fragment() {
	vec2 uv = vec2(pos.x * 0.6 + pos.y * 0.13, pos.z * 0.066);
	if (abs(pos.z-70.) > 2.15) { uv = vec2(pos.x * 0.05, pos.y * 0.82 + pos.z); }
	vec4 timber = texture(grain,uv);
	vec3 wood = mix(vec3(.175,.118,.079),vec3(.48,.36,.24),timber.r*.57 + timber.g*.31 + tone*.23);
	ALBEDO = OUTPUT_IS_SRGB ? wood : pow(wood,vec3(2.2));
	ROUGHNESS = 0.89;
}
