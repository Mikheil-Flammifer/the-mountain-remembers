// Baked clockwise from north (-Z), with equal angular resolution in both
// axes. Wrap the bearing at north and clamp the strip at the poles.
uniform sampler2D horizon : source_color, filter_linear, repeat_enable;

vec3 jvari_horizon(vec3 sky_color, vec3 direction, float sky_v) {
	float bearing = atan(direction.x, -direction.z) / TAU;
	vec2 size = vec2(textureSize(horizon, 0));
	float v = 0.5 + (sky_v - 0.5) * (0.5 * size.x / size.y);
	vec4 ridge = texture(horizon, vec2(bearing, clamp(v, 0.005, 0.995)));
	return mix(sky_color, ridge.rgb, ridge.a);
}
