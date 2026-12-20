shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 local;
varying flat float tone;
varying flat float roof;
varying flat float front;

void vertex() {
	front = step(0.9, NORMAL.z);
	roof = step(0.1, NORMAL.y);
	local = vec2(abs(NORMAL.z) > 0.5 ? VERTEX.x : VERTEX.z, VERTEX.y);
	tone = fract(float(INSTANCE_ID) * 0.618034);
}

void fragment() {
	vec4 dust = texture(grain, local / 7.5 + tone);
	vec3 clay = mix(vec3(.23,.16,.119), vec3(.49,.236,.142), tone);
	vec3 stone = mix(vec3(.48,.39,.29), vec3(.72,.60,.43), tone);
	float close_up = 1.0 - smoothstep(55.0, 145.0, length(VERTEX));
	if (roof > 0.5) {
		float course = fract(local.y * 6.0);
		clay *= 1.0 - close_up * .28 * (1.0 - course);
		stone = clay;
	} else {
		vec2 block = local * vec2(1.34, 2.72);
		block.x += .5 * mod(floor(block.y), 2.0);
		vec2 joint = smoothstep(vec2(.0), vec2(.052), fract(block));
		vec3 footing = vec3(.32,.272,.219) * (.65 + .35 * min(joint.x,joint.y));
		stone = mix(footing, stone, smoothstep(.47,.51,local.y));
		float door = max(abs(local.x) - .63, local.y - 2.35);
		float windows = max(abs(abs(local.x) - 2.32) - .4, abs(local.y - 1.98) - .62);
		float opening = mix(windows, min(door, windows), front);
		stone = mix(vec3(.22,.127,.068), stone, smoothstep(.09,.12,opening));
		float boards = .58 + .42 * smoothstep(.0,.09,fract(local.x * 5.0));
		float brace = step(.43,abs(fract(local.y - .45) - .5));
		vec3 timber = vec3(.275,.156,.086) * mix(boards, .47, brace);
		vec3 panel = mix(vec3(.09,.065,.044), timber, close_up * step(door, windows) * front);
		stone = mix(panel, stone, smoothstep(-.03, .01, opening));
		stone = mix(stone,vec3(.144,.081,.05),smoothstep(3.56,3.61,local.y));
		stone *= .5 + .5 * (1.0 - smoothstep(3.42,3.76,local.y));
	}
	stone *= .70 + .38 * dust.r + .22 * dust.b;
	ALBEDO = OUTPUT_IS_SRGB ? stone : pow(stone, vec3(2.2));
	ROUGHNESS = 1.0;
}
