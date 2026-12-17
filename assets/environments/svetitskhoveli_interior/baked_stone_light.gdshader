shader_type spatial;
render_mode specular_disabled;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D indirect_lightmap : filter_linear_mipmap, repeat_disable;
uniform vec4 stone_tint : source_color = vec4(1.0);
uniform float bounce_strength = 1.0;
uniform bool receives_drum_sun = false;
uniform vec2 drum_patch_a;
uniform vec2 drum_patch_b;

varying vec2 lightmap_uv;
varying float floor_bounce;
varying vec2 room_position;

void vertex() {
	room_position = VERTEX.xz;
	// Project the same baked lighting onto the flagstones and lower masonry.
	// Local coordinates make it independent of the portal's room offset.
	lightmap_uv = (VERTEX.xz + vec2(12.4, 25.2)) / vec2(24.8, 49.4);
	floor_bounce = 1.0 - smoothstep(0.12, 4.2, VERTEX.y);
}

float window_cast(vec2 relative) {
	// A soft, slightly elongated projection of the drum opening.
	vec2 axis = vec2(0.86, 0.51);
	vec2 shape = vec2(dot(relative, axis), dot(relative, vec2(-axis.y, axis.x)));
	return 1.0 - smoothstep(0.44, 1.0, length(shape / vec2(1.44, 0.65)));
}

void fragment() {
	vec3 surface = texture(stone_albedo, UV).rgb * stone_tint.rgb;
	vec3 light = vec3(0.0);
	// Unlit upper vaults receive no contribution from the lower-wall map.
	if (floor_bounce > 0.0) {
		light = texture(indirect_lightmap, lightmap_uv).rgb * floor_bounce;
		// Mirrored pools beneath the chapel lamps. No additional dynamic lights.
		vec2 vigil = vec2(abs(room_position.x), room_position.y) - vec2(9.06, -21.52);
		float pool = max(0.0, 1.0 - dot(vigil, vigil) / 13.0);
		light.rg += vec2(0.66, 1.45) * pool * pool * floor_bounce;
	}
	ALBEDO = surface * (1.0 - light.b * 0.22);
	EMISSION = surface * bounce_strength * (
		light.r * vec3(0.52, 0.41, 0.27) + light.g * vec3(0.39, 0.16, 0.058));
	if (receives_drum_sun) {
		float window_light = max(window_cast(room_position - drum_patch_a),
			window_cast(room_position - drum_patch_b));
		EMISSION += surface * vec3(0.28, 0.21, 0.13) * window_light;
	}
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
