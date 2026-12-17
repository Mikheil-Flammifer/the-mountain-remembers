shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// Painted sRGB palette, like the terrain. The main river carries more silt.
const vec3 MTKVARI = vec3(0.255, 0.324, 0.226);
const vec3 ARAGVI = vec3(0.080, 0.309, 0.343);
varying vec2 ground;
varying float depth;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	depth = (COLOR.r - 0.5) * 12.0;
}

void fragment() {
	// Project onto the first outgoing reach in valley.gd, from (400,218)
	// to (506,311). Leave a narrower tongue on the Aragvi side of the bend.
	vec2 delta = ground - vec2(400.0, 218.0);
	vec2 reach = normalize(vec2(106.0, 93.0));
	float along = dot(delta, reach);
	float across = dot(delta, vec2(reach.y, -reach.x)) - 10.0;
	float mixed = smoothstep(35.0, 255.0, along);
	float width = mix(9.0, 44.0, mixed);
	float bend = smoothstep(-65.0, 65.0, along);
	vec2 flow = mix(vec2(1.0, -0.08), vec2(0.0, 1.0), smoothstep(-27.0, 23.0, across));
	flow = normalize(mix(flow, vec2(1.0, mix(0.88, 1.65, mixed)), bend));

	// Crossfade two short passes so the pattern never stretches over time
	// where the current turns. Both samples reuse the terrain noise texture.
	float phase = fract(TIME / 8.0);
	float offset = fract(phase + 0.5);
	vec2 speed = flow * 9.0;
	vec2 a = texture(grain, (ground - speed * phase) / vec2(19.0, 9.0)).rg;
	vec2 b = texture(grain, (ground - speed * offset) / vec2(19.0, 9.0) + 0.37).rg;
	vec2 ripple = mix(a, b, abs(phase * 2.0 - 1.0)) - 0.5;
	// Elongate the mixing swirls along the current at the confluence.
	vec2 drift = vec2(across, along - TIME * 1.25) / vec2(76.0, 256.0);
	float eddy = texture(grain, drift + ripple * 0.007).r - 0.5;
	float seam = across + eddy * 16.0 + ripple.x * 2.0;
	float tributary = mix(smoothstep(-width, width, seam), 0.33, mixed);

	vec3 water = mix(MTKVARI, ARAGVI, tributary);
	float shallows = 1.0 - smoothstep(0.0, 1.9, depth);
	water = mix(water, vec3(0.353, 0.377, 0.255), 0.58 * shallows);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	water = mix(water, vec3(0.320, 0.400, 0.433), fresnel * 0.44);
	float close_up = 1.0 - smoothstep(60.0, 290.0, length(VERTEX));
	float foam = (1.0 - smoothstep(0.0, 0.62, depth)) * smoothstep(-0.08, 0.26, ripple.y);
	float glint = smoothstep(0.22, 0.38, ripple.y + ripple.x * 0.42);
	water *= 0.86 + 0.18 * eddy;
	water += (0.10 * ripple.x + 0.055 * ripple.y + 0.11 * glint) * close_up + 0.105 * foam;
	water = max(water, vec3(0.02));
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water, vec3(2.2));
	NORMAL = normalize(NORMAL + vec3(ripple, 0.0) * 0.22 * close_up);
	ROUGHNESS = 0.30;
}
