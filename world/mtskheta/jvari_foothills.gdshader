shader_type spatial;
render_mode specular_disabled;

// F6 miniature only. Keep the riverbanks and settlement on the original
// mesh and roll the tall placeholder hills under the surveyed skyline.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float hill;
void vertex() {
	float rise = max(0.0, VERTEX.y + 45.0);
	hill = smoothstep(0.0, 30.0, rise);
	VERTEX.y -= rise * 0.67;
	NORMAL = normalize(NORMAL * vec3(1.0 - 0.67 * hill, 1., 1.0 - 0.67 * hill));
}

void fragment() {
	float cover = texture(grain, UV / 105.0).r;
	float detail = texture(grain, UV / 32.0).r;
	vec3 valley = mix(vec3(.21,.28,.16), vec3(.48,.45,.26), cover);
	vec3 woods = mix(vec3(.13,.22,.20), vec3(.33,.36,.22), cover);
	vec3 ground = mix(valley, woods, hill) * (0.67 + 0.56 * detail);
	ALBEDO = OUTPUT_IS_SRGB ? ground : pow(ground, vec3(2.2));
	ROUGHNESS = 1.0;
}
