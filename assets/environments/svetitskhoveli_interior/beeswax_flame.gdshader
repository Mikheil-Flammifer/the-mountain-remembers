shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, cull_disabled, depth_draw_never, fog_disabled;

varying float rise;
varying float pulse;
varying vec2 halo_uv;

void vertex() {
	// OBJ import flips V. The solid flame occupies [0,1] and its halo [2,3].
	rise = 1.0 - UV.y;
	float seed = UV.x * 13.0;
	halo_uv = vec2(UV.x, rise - 2.0) * 2.0 - 1.0;
	if (rise > 1.5) {
		// Turn only the glow towards the viewer. The wick and flame remain 3D.
		vec2 offset = halo_uv * 0.115;
		VERTEX.xy -= offset;
		seed = dot(VERTEX.xz, vec2(71.1, 43.7));
		VERTEX += transpose(mat3(MODELVIEW_MATRIX)) * vec3(offset, 0.0);
	} else {
		float sway = rise * rise;
		VERTEX.x += (sin(TIME * 7.0 + seed) + 0.42 * sin(TIME * 15.3 + seed)) * sway * 0.005;
		VERTEX.z += cos(TIME * 5.7 + seed) * sway * 0.004;
		VERTEX.y += sin(TIME * 9.5 + seed) * 0.004 * sway;
	}
	pulse = 0.94 + 0.08 * sin(TIME * 8.2 + seed) + 0.04 * sin(TIME * 16.9 + seed * 1.6);
}

void fragment() {
	if (rise > 1.5) {
		float radius2 = dot(halo_uv, halo_uv);
		float glow = exp(-5.0 * radius2) + 1.5 * exp(-44.0 * radius2);
		ALBEDO = vec3(1.0, 0.45, 0.10);
		ALPHA = glow * 0.28 * pulse;
	} else {
		vec3 core = mix(vec3(0.56, 0.23, 0.10), vec3(1.0, 0.96, 0.68), smoothstep(0.0, 0.26, rise));
		ALBEDO = mix(core, vec3(1.0, 0.47, 0.065), smoothstep(0.36, 1.0, rise)) * 1.9;
		ALPHA = pulse * 0.8;
	}
}
