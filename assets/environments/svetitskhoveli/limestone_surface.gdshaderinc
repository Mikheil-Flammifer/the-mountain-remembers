uniform sampler2D limestone_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ground_tint : source_color = vec3(0.82, 0.96, 0.79);
uniform float bounce_height = 7.0;
uniform float bounce_strength = 0.44;
uniform bool sandstone = false;
uniform float sandstone_warmth : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform bool sanctuary_frame = false;

varying float ground_bounce;

void vertex() {
	// Both masonry meshes are authored in metres with their bases near local y=0.
	ground_bounce = (1.0 - smoothstep(0.0, bounce_height, VERTEX.y)) * bounce_strength;
}

// Retain the painted block joints and carving. Warm the pale ashlar without
// washing out the dark apertures or turning the terracotta roofs orange.
vec3 dressed_sandstone(vec3 color, vec2 uv) {
	float value = dot(color, vec3(0.30, 0.59, 0.11));
	float warm = smoothstep(0.15, 0.39, value) * smoothstep(0.63, 0.83, color.g / max(color.r, 0.001));
	vec3 honey = vec3(1.10, 1.035, 0.92);
	color *= mix(vec3(1.0), honey, warm * sandstone_warmth);

	if (!sanctuary_frame) {
		return color;
	}
	// Carved sanctuary surround in the 2464px Living Fresco elevation.
	// Follow both jambs, sill and lintel while keeping the inset window dark.
	vec2 p = abs(uv * 2464.0 - vec2(872.0, 1650.0));
	float outside = max(p.x - 24.5, p.y - 51.0);
	float inside = max(p.x - 13.0, p.y - 40.0);
	float frame = (1.0 - smoothstep(-0.8, 0.8, outside)) * smoothstep(-0.8, 0.8, inside);
	return mix(color, color * vec3(0.76, 0.40, 0.38), frame);
}

void fragment() {
	vec3 stone = texture(limestone_atlas, UV).rgb;
	if (sandstone) {
		stone = dressed_sandstone(stone, UV);
	}
	ALBEDO = stone * mix(vec3(1.0), ground_tint, ground_bounce);
	ROUGHNESS = 1.0;
	SPECULAR = 0.22;
}
