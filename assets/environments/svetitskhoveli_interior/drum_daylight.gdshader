shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 daylight : source_color = vec4(0.91, 0.88, 0.77, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.095;

void fragment() {
	// The imported OBJ flips V. Measure from the window toward the flagstones.
	float travel = 1.0 - UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float falloff = 1.0 - smoothstep(0.0, 1.0, across);
	float near_window = smoothstep(0.0, 0.045, travel);
	float near_floor = 1.0 - smoothstep(0.58, 0.998, travel);
	ALBEDO = daylight.rgb;
	// Fade the edge-on ribbon and the part closest to a walking camera.
	float frontal = abs(dot(VIEW, NORMAL));
	float distance_fade = smoothstep(0.4, 3.2, length(VERTEX));
	ALPHA = falloff * near_window * near_floor * frontal * distance_fade * strength;
}
