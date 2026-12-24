shader_type spatial;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D contacts : filter_linear_mipmap, repeat_disable;
// Painted sRGB palette, like the terrain. The main river carries more silt.
const vec3 MTKVARI = vec3(.361, .292, .212);
const vec3 ARAGVI = vec3(.236, .308, .248);
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float depth = max(UV.x, 0.0);
	float branch = UV.y;
	float distance_to_eye = length(VERTEX);
	float nearby = 1.0 - smoothstep(55.0, 235.0, distance_to_eye);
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

	// Two staggered passes keep bends from stretching over time. UV2 is
	// world-space XZ velocity. Changing ripple scale leaves drift speed intact.
	float phase = fract(TIME / 6.0);
	float offset = fract(phase + 0.5);
	vec2 displacement = UV2 * 6.0;
	vec2 a = ground - displacement * phase;
	vec2 b = ground - displacement * offset;
	float blend = abs(phase * 2.0 - 1.0);
	vec2 swell = mix(texture(grain, a / vec2(31., 15.)).rg,
		texture(grain, b / vec2(31., 15.) + .37).rg, blend) - .5;
	// Elongate the mixing swirls along the current at the confluence.
	vec2 drift = vec2(across, along - TIME * .9) / vec2(74.0, 354.0);
	float eddy = texture(grain, drift + swell * 0.007).r - 0.5;
	// Take derivatives before divergent branches so mip selection stays
	// continuous. Distant ripples still affect the mixing seam.
	vec2 ra = a / vec2(9., 4.);
	vec2 rb = b / vec2(9., 4.) + .37;
	vec2 ax = dFdx(ra), ay = dFdy(ra), bx = dFdx(rb), by = dFdy(rb);
	vec2 wake_uv = (ground - UV2 * .86 + vec2(512.)) / vec2(2048.,1280.);
	vec2 wx = dFdx(wake_uv), wy = dFdy(wake_uv);
	bool at_join = along > -46. && along < 365.;
	vec2 ripple = vec2(0.);
	if (nearby > 0. || at_join) {
		ripple = mix(textureGrad(grain, ra, ax, ay).rg,
			textureGrad(grain, rb, bx, by).rg, blend) - .5;
	}
	float tributary = along >= 365. ? .22 : branch;
	if (at_join) {
		float curl = sin(drift.y * 22.0 + eddy * 3.0);
		float seam = across + 3.8 * curl + eddy * mix(15.0, 26.0, mixed) + ripple.x * 1.6;
		float plume = mix(smoothstep(-width, width, seam), .22, mixed);
		tributary = mix(branch, plume, smoothstep(-46., -14., along));
	}

	vec3 water = mix(MTKVARI, ARAGVI, tributary);
	float shallows = 1.0 - smoothstep(.0, mix(1.85, 1.12, tributary), depth);
	vec3 shoal = mix(vec3(.516,.397,.278), vec3(.402,.462,.366), tributary);
	water = mix(water, shoal, .72 * shallows);
	water *= 1.0 - .24 * smoothstep(1.05, 2.3, depth);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// A muted sky reflection keeps distant shallows from turning cyan.
	water = mix(water, vec3(.475,.496,.488), fresnel * .43);
	water *= .90 + .14 * eddy;
	ALPHA = 1.0;
	if (nearby > 0.) {
		vec2 waves = mix(swell, ripple, tributary);
		float glint = smoothstep(.19, .38, waves.y + waves.x * .47);
		float riffles = tributary * (1.0 - smoothstep(.25, .96, depth));
		float foam = 0.;
		if (distance_to_eye < 98.) {
			float wake = textureGrad(contacts, wake_uv, wx, wy).r;
			float bend = 13.0 * swell.x + 5.0 * ripple.x;
			float crest = mix(sin(a.y * 9. + 2.7 * sin(a.x * 1.48) + bend),
				sin(b.y * 9. + 2.7 * sin(b.x * 1.48) + bend), blend);
			float flecks = smoothstep(.16, .44, ripple.y + .76 * swell.x + .14 * crest);
			float broken = (.14 + .39 * riffles) * smoothstep(.06,.64,wake);
			float edge = (1.0 - smoothstep(.0, .12, depth)) * .21;
			foam = (broken + edge + .18 * riffles) * flecks * (1.0 - smoothstep(32., 98., distance_to_eye));
		}
		water += nearby * ((.065 * waves.x + .049 * waves.y) + glint * (.05 + .29 * riffles) + foam);
		NORMAL = normalize(NORMAL + vec3(waves, .0) * (.065 + .36 * tributary) * nearby);
		float clear = mix(.26 * shallows, .58 - .5 * smoothstep(.28, 1.68, depth), tributary);
		ALPHA = 1.0 - clear * nearby * (1.0 - fresnel) * max(0., 1.0 - .62 * glint - foam);
		ALPHA *= mix(1., smoothstep(0., .085 + .032 * ripple.y, depth), nearby);
	}
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(max(water, vec3(.01)), vec3(2.2));
	ROUGHNESS = mix(.74, .37, nearby);
}
