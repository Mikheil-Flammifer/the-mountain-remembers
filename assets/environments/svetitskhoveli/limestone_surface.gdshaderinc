uniform sampler2D limestone_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ground_tint : source_color = vec3(0.82, 0.96, 0.79);
uniform float bounce_height = 7.0;
uniform float bounce_strength = 0.44;
uniform bool correct_scan_apron = false;

varying float ground_bounce;
varying float scan_height;
varying vec2 apron_uv;

void vertex() {
	// Both masonry meshes are authored in metres with their bases near local y=0.
	ground_bounce = (1.0 - smoothstep(0.0, bounce_height, VERTEX.y)) * bounce_strength;
	if (correct_scan_apron) {
		scan_height = VERTEX.y;
		// Use the existing wall projections on steep patches of the scan apron
		// that otherwise sample roof tiles from the top slot.
		vec2 south = vec2(0.007036 * VERTEX.x + 0.187847, 0.362770 - 0.007034 * VERTEX.y);
		vec2 north = vec2(0.767134 - 0.007033 * VERTEX.x, south.y);
		vec2 east = vec2(0.112247 - 0.007041 * VERTEX.z, 0.738326 - 0.007044 * VERTEX.y);
		vec2 west = vec2(0.007043 * VERTEX.z + 0.372577, east.y);
		vec2 across = mix(north, south, step(0.0, VERTEX.z));
		vec2 along = mix(west, east, step(0.0, VERTEX.x));
		apron_uv = mix(across, along, step(abs(NORMAL.z), abs(NORMAL.x)));
	}
}

void fragment() {
	vec2 atlas_uv = UV;
	if (correct_scan_apron && scan_height < 3.4 && UV.x > 0.5 && UV.y > 0.376 && UV.y < 0.645) {
		atlas_uv = apron_uv;
	}
	vec3 stone = texture(limestone_atlas, atlas_uv).rgb;
	ALBEDO = stone * mix(vec3(1.0), ground_tint, ground_bounce);
	ROUGHNESS = 1.0;
	SPECULAR = 0.22;
}
