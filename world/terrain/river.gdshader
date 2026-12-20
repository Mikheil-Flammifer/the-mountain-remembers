shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// Painted sRGB palette, like the terrain. The main river carries more silt.
const vec3 MTKVARI = vec3(0.375, 0.284, 0.205);
const vec3 ARAGVI = vec3(0.342, 0.435, 0.495);
varying vec2 ground;
varying float depth;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	depth = (COLOR.r - 0.5) * 12.0;
}

void fragment() {
	// Follow the two outgoing segments in valley_layout.gd. Switching at
	// the angle bisector keeps both coordinates continuous around the bend.
	vec2 join = vec2(400.0, 250.0);
	vec2 elbow = vec2(506.0, 321.0);
	vec2 first = normalize(elbow - join);
	vec2 second = normalize(vec2(604.0, 493.0) - elbow);
	float turn = dot(ground - elbow, first + second);
	vec2 reach = turn < 0.0 ? first : second;
	vec2 delta = ground - (turn < 0.0 ? join : elbow);
	float along = dot(delta, reach) + (turn < 0.0 ? 0.0 : length(elbow - join));
	float across = dot(delta, vec2(reach.y, -reach.x)) - 10.0;
	float mixed = smoothstep(65.0, 365.0, along);
	float width = mix(6.0, 49.0, smoothstep(12.0, 320.0, along));
	vec2 downstream = mix(first, second, smoothstep(-88.0, 88.0, turn));
	vec2 flow = mix(vec2(1.0, -0.08), vec2(0.0, 1.0), smoothstep(-27.0, 23.0, across));
	flow = normalize(mix(flow, downstream, smoothstep(-65.0, 65.0, along)));

	// Crossfade two short passes so the pattern never stretches over time
	// where the current turns. Both samples reuse the terrain noise texture.
	float phase = fract(TIME / 8.0);
	float offset = fract(phase + 0.5);
	float faster = smoothstep(-18.0, 18.0, across) * (1.0 - mixed);
	vec2 speed = flow * mix(8.5, 11.5, faster);
	vec2 a = texture(grain, (ground - speed * phase) / vec2(19.0, 9.0)).rg;
	vec2 b = texture(grain, (ground - speed * offset) / vec2(19.0, 9.0) + 0.37).rg;
	vec2 ripple = mix(a, b, abs(phase * 2.0 - 1.0)) - 0.5;
	// Elongate the mixing swirls along the current at the confluence.
	vec2 drift = vec2(across, along - TIME * 1.25) / vec2(74.0, 354.0);
	float eddy = texture(grain, drift + ripple * 0.007).r - 0.5;
	// Small lateral curls travel with the current, strongest along the seam.
	float curl = sin(drift.y * 22.0 + eddy * 3.0);
	float seam = across + 3.8 * curl + eddy * mix(15.0, 26.0, mixed) + ripple.x * 1.6;
	float tributary = mix(smoothstep(-width, width, seam), 0.33, mixed);

	vec3 water = mix(MTKVARI, ARAGVI, tributary);
	float shallows = 1.0 - smoothstep(0.0, 1.9, depth);
	vec3 shoal = mix(vec3(0.490, 0.384, 0.270), vec3(0.475, 0.535, 0.565), tributary);
	water = mix(water, shoal, 0.58 * shallows);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	water = mix(water, vec3(0.320, 0.400, 0.433), fresnel * 0.32);
	float close_up = 1.0 - smoothstep(60.0, 290.0, length(VERTEX));
	float foam = (1.0 - smoothstep(0.0, 0.62, depth)) * smoothstep(-0.08, 0.26, ripple.y);
	float glint = smoothstep(0.22, 0.38, ripple.y + ripple.x * 0.42);
	// From the terrace the broad reaches reflect the muted hillside.
	vec3 far_water = mix(vec3(0.325, 0.284, 0.248), vec3(0.222, 0.369, 0.390), tributary);
	water = mix(far_water, water, close_up);
	water *= 0.86 + 0.18 * eddy;
	water += (0.10 * ripple.x + 0.055 * ripple.y + 0.11 * glint) * close_up + 0.105 * foam;
	water = max(water, vec3(0.02));
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water, vec3(2.2));
	NORMAL = normalize(NORMAL + vec3(ripple, 0.0) * 0.22 * close_up);
	ROUGHNESS = mix(0.78, 0.30, close_up);
}
