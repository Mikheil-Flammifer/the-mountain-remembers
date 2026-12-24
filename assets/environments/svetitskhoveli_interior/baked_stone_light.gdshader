shader_type spatial;
render_mode specular_disabled;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D indirect_lightmap : filter_linear, repeat_disable;
uniform vec4 stone_tint : source_color = vec4(1.0);
uniform float bounce_strength = 1.0;
uniform bool receives_drum_sun = false;
uniform vec2 drum_patch_a;
uniform vec2 drum_patch_b;

uniform bool painted = false;
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	// The cathedral can be instanced away from the world origin.
	local_position = VERTEX;
	local_normal = NORMAL;
}

vec3 sample_layer(vec2 uv, float layer) {
	vec2 tile = vec2(mod(layer, 8.0), floor(layer / 8.0));
	return texture(indirect_lightmap, (tile + uv) / vec2(8.0, 4.0)).rgb;
}

vec3 room_light(vec3 pos) {
	// Match build_cathedral_lightmap. Sample texel centres to avoid neighbouring tiles.
	vec2 uv = clamp((pos.xz + vec2(12.4, 25.2)) / vec2(24.8, 49.4), 0.0, 1.0);
	uv = (uv * vec2(127.0, 255.0) + 0.5) / vec2(128.0, 256.0);
	float layer = sqrt(clamp(pos.y, 0.0, 31.0) * 31.0);
	return mix(sample_layer(uv, floor(layer)), sample_layer(uv, ceil(layer)), fract(layer));
}

float window_cast(vec2 relative) {
	vec2 axis = vec2(0.86, 0.51);
	vec2 shape = vec2(dot(relative, axis), dot(relative, vec2(-axis.y, axis.x)));
	return 1.0 - smoothstep(0.28, 1.0, length(shape / vec2(1.75, 0.83)));
}

void fragment() {
	vec2 uv = painted ? clamp(UV, vec2(0.001), vec2(0.999)) : UV;
	vec3 surface = texture(stone_albedo, uv).rgb * stone_tint.rgb;
	vec3 light = room_light(local_position);
	float visibility = 1.0 - 0.30 * light.b;
	float facing = dot(local_normal, vec3(0.48, 0.72, -0.50));
	// Keep spill close to each opening so the aisles stay in shadow.
	float sky = (0.52 + 0.15 * facing) * light.r * light.r;
	ALBEDO = surface * visibility;
	vec3 bounce = sky * vec3(0.76, 0.89, 1.0) + light.g * vec3(0.82, 0.46, 0.19);
	if (painted) {
		bounce += vec3(0.125, 0.11, 0.09);
	}
	if (receives_drum_sun) {
		float sun = max(window_cast(local_position.xz - drum_patch_a),
			window_cast(local_position.xz - drum_patch_b));
		bounce += vec3(1.08, 0.92, 0.65) * sun;
	}
	EMISSION = surface * visibility * bounce_strength * bounce;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
