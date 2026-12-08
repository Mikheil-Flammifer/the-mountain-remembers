shader_type spatial;
render_mode specular_disabled;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D indirect_lightmap : filter_linear_mipmap, repeat_disable;
uniform vec4 stone_tint : source_color = vec4(1.0);
uniform float bounce_strength = 1.0;

varying vec2 lightmap_uv;
varying float floor_bounce;

void vertex() {
	// Project the same baked lighting onto the flagstones and lower masonry.
	// Local coordinates make it independent of the portal's room offset.
	lightmap_uv = (VERTEX.xz + vec2(12.4, 25.2)) / vec2(24.8, 49.4);
	floor_bounce = 1.0 - smoothstep(0.12, 4.2, VERTEX.y);
}

void fragment() {
	vec3 surface = texture(stone_albedo, UV).rgb * stone_tint.rgb;
	vec3 light = vec3(0.0);
	// Unlit upper vaults receive no contribution from the lower-wall map.
	if (floor_bounce > 0.0) {
		light = texture(indirect_lightmap, lightmap_uv).rgb * floor_bounce;
	}
	ALBEDO = surface * (1.0 - light.b * 0.22);
	EMISSION = surface * bounce_strength * (
		light.r * vec3(0.52, 0.41, 0.27) + light.g * vec3(0.39, 0.16, 0.058));
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
