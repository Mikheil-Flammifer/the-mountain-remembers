shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 ground;
varying float depth;
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	depth = (COLOR.r - 0.5) * 12.0;
}
void fragment() {
	float north = (1.0-smoothstep(165.,245.,ground.y)) * smoothstep(245.,350.,ground.x);
	vec2 downstream = normalize(vec2(1.,smoothstep(320.,580.,ground.x)*1.9));
	vec2 flow = normalize(mix(downstream,vec2(0.,1.),north));
	vec2 p = ground - flow * TIME * 0.83;
	vec4 a = texture(grain,p/vec2(24.,9.));
	vec4 b = texture(grain,ground.yx/vec2(13.,27.) - flow.yx * TIME * 0.051);
	vec2 ripple = a.rg + b.gr - vec2(1.0);
	float fresnel = pow(1.-clamp(dot(NORMAL, VIEW),0.,1.), 3.);
	float close_up = 1.0-smoothstep(65.,310.,length(VERTEX));
	vec3 water = mix(vec3(.177,.322,.285),vec3(.089,.252,.255),north);
	water = mix(vec3(.242,.32,.25),water,smoothstep(0.,2.3,depth));
	water = mix(water,vec3(.254,.35,.376),fresnel * 0.59);
	float foam = (1.-smoothstep(.0,.52,depth)) * smoothstep(.32,.72,a.g + ripple.x*.42);
	water += (0.14*ripple.x+0.09*ripple.y)*close_up + .093*foam;
	// Soft reflections of the banks break up the uninterrupted sky colour.
	float mirror = texture(grain,ground/vec2(137.,92.)+ripple*.009).r;
	water *= 0.68+0.39*mirror;
	water = max(water,vec3(.02));
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water,vec3(2.2));
	NORMAL = normalize(NORMAL + vec3(ripple,0.) * .16 * close_up);
	ROUGHNESS = 0.30;
}
