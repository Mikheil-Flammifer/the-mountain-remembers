shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

varying float rise;
varying float seed;

void vertex() {
	// OBJ UV coordinates are flipped vertically at import.
	rise = 1.0 - UV.y;
	seed = UV.x * 13.0;
	VERTEX.x += sin(TIME * 9.0 + seed) * pow(rise, 1.8) * 0.010;
	VERTEX.z += cos(TIME * 7.0 + seed) * pow(rise, 1.8) * 0.007;
}

void fragment() {
	vec3 base = vec3(0.78, 0.32, 0.12);
	vec3 heart = vec3(1.0, 0.91, 0.66);
	vec3 tip = vec3(1.0, 0.64, 0.23);
	vec3 flame_color = mix(base, heart, smoothstep(0.0, 0.33, rise));
	flame_color = mix(flame_color, tip, smoothstep(0.55, 1.0, rise));
	ALBEDO = flame_color * (0.94 + 0.06 * sin(TIME * 10.0 + seed));
}
