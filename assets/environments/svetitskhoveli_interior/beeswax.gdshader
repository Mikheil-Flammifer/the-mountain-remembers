shader_type spatial;

void fragment() {
	// Spent tapers carry a negative phase and only receive their neighbours' light.
	float height = 1.0 - UV.y;
	float lit = step(0.0, UV.x);
	float pulse = 0.95 + 0.05 * sin(TIME * 8.2 + UV.x * 13.0);
	float glow = lit * pulse * smoothstep(0.42, 1.0, height);
	ALBEDO = mix(vec3(0.77, 0.47, 0.15), vec3(0.95, 0.68, 0.29), height);
	EMISSION = vec3(1.0, 0.46, 0.09) * (0.09 * lit + 0.71 * glow * glow);
	ROUGHNESS = 0.56;
	SPECULAR = 0.27;
}
