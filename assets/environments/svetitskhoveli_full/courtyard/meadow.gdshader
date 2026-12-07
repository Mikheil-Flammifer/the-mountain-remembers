shader_type spatial;
render_mode cull_disabled, diffuse_burley;

void vertex() {
	// UV.y goes from zero at the root to one at the tip.
	vec3 anchor = MODEL_MATRIX[3].xyz;
	float wind = sin(TIME * 1.7 + dot(anchor.xz, vec2(0.19, 0.35)));
	VERTEX.x += 0.10 * UV.y * UV.y * wind;
	VERTEX.z += 0.032 * UV.y * UV.y * wind;
}

void fragment() {
	vec3 pigment = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment, vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
