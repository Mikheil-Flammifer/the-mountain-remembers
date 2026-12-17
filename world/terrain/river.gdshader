shader_type spatial;
render_mode specular_schlick_ggx;

varying vec2 ground;
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Fine current lines turn south below the confluence.
	vec2 flow = normalize(vec2(1.0, smoothstep(210.0, 650.0, ground.x) * 1.9));
	float branch = (1.0 - smoothstep(90.0, 190.0, ground.y)) * (1.0 - smoothstep(44.0, 110.0, abs(ground.x - 400.0)));
	flow = normalize(mix(flow, vec2(0.0, 1.0), branch));
	vec2 p = ground - flow * TIME * 1.25;
	float a = sin(dot(p, vec2(1.3, 3.6)) + 1.4 * sin(p.x * 0.37));
	float b = sin(dot(p, vec2(-3.9, 1.4)) + sin(p.y * 0.6 + TIME));
	float wave = 0.5 * (a + b);
	float glint = smoothstep(0.72, 0.99, wave) * (1.0 - smoothstep(65.0, 300.0, length(VERTEX)));
	ALBEDO = mix(vec3(0.036, 0.17, 0.165), vec3(0.11, 0.29, 0.26), 0.5 + 0.25 * wave + 0.2 * branch) + glint * 0.15;
	NORMAL = normalize(NORMAL + vec3(a, b, 0.0) * 0.045);
	ROUGHNESS = 0.29;
}
