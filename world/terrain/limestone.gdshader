shader_type spatial;

// All six UV islands share this painted atlas. The instance tint still
// varies within each patch and the wet strip follows the valley waterline.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
varying float wetness;

void vertex() {
	float height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	wetness = 1.0 - smoothstep(51.0, 51.8, height);
}

void fragment() {
	vec3 stone = texture(paint, UV).rgb;
	float brightness = mix(0.81, 1.04, smoothstep(0.66, 0.96, COLOR.r));
	if (COLOR.a < .75) {
		float flecks = dot(stone, vec3(.30, .58, .12));
		vec3 pigment = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
		stone = pigment * (.48 + .76 * flecks);
		brightness = 1.0;
	}
	float shade = brightness * mix(1.0, 0.58, wetness);
	ALBEDO = stone * (OUTPUT_IS_SRGB ? shade : pow(shade, 2.2));
	ROUGHNESS = mix(0.94, 0.71, wetness);
}
