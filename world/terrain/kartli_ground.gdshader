shader_type spatial;
render_mode specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D courtyard : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D contacts : repeat_disable, filter_linear_mipmap;
uniform sampler2D trail : repeat_disable, filter_linear_mipmap;
varying vec3 world;
varying float incline;

void vertex() {
	world = VERTEX;
	incline = 1.0 - NORMAL.y;
}

void fragment() {
	vec2 p = world.xz;
	vec4 fields = texture(grain, p / 247.0);
	vec4 brush = texture(grain, (p + fields.rg * 2.2) / 36.0);
	vec4 soil = texture(grain, p / 7.6);
	float grit = (soil.a - 0.5) + (soil.b - 0.5) * 0.65;
	float streak = fields.r * 0.64 + brush.r * 0.36;
	float dry = smoothstep(0.19, 0.78, streak + 0.1 * incline + 0.06 * grit);
	vec3 meadow = mix(vec3(0.217,0.259,0.153), vec3(0.445,0.374,0.217), dry);
	float exposed = smoothstep(640.,825.,p.x)*smoothstep(70.,150.,world.y);
	meadow = mix(meadow,vec3(.435,.354,.192)*(.76+.42*streak),exposed*.51);
	meadow = mix(meadow,vec3(.17,.245,.13)*(.8+.43*streak),.62*(1.-smoothstep(53.,59.,world.y)));
	// Broken strips of stubble along the low terrace north of town.
	float flatness = 1.0 - smoothstep(0.004, 0.032, incline);
	float plots = flatness * smoothstep(52.0, 55.0, world.y) * (1.0 - smoothstep(69.0, 84.0, world.y));
	plots *= 1.0 - smoothstep(278.0, 411.0, length(p - vec2(70.0, -240.0)));
	vec2 rows = mat2(vec2(.96,.28), vec2(-.28,.96)) * (p + 5.0 * fields.rg) / vec2(86.0, 31.0);
	vec2 edge = abs(fract(rows) - 0.5);
	float strip = 1.0 - smoothstep(.40,.49,max(edge.x,edge.y));
	float crop = fract(dot(floor(rows), vec2(.738, .381)));
	meadow = mix(meadow, mix(vec3(.31,.32,.20), vec3(.60,.46,.28),crop), plots * strip * .83);
	float scree = smoothstep(0.057, 0.26, incline + 0.15 * (brush.g - 0.45) + 0.06 * grit);
	vec2 strata = vec2(p.x + 0.7*p.y, world.y * 2.9 + 1.7 * fields.r);
	float layers = texture(grain, strata / 29.0).g;
	vec3 shale = mix(vec3(0.245,0.208,0.169),vec3(0.476,0.441,0.357),layers);
	vec3 base = mix(meadow, shale, scree);
	float bank = 1.0 - smoothstep(52.0, 54.2, world.y + brush.r + 0.4 * grit);
	if (bank > 0.0) {
		// Vertex alpha follows the nearest channel. Keep each scale fixed in
		// metres so the stones stay round where the deposits meet.
		float aragvi = COLOR.a;
		vec2 bed = p + .06 * brush.rg + .48 * fields.rg;
		vec4 fine = texture(gravel, bed / 2.48);
		vec4 coarse = texture(gravel, bed / 4.15);
		float bar = smoothstep(.26, .72, .68 * brush.r + .32 * soil.r);
		vec4 stone = mix(fine, coarse, aragvi * (.55 + .45 * bar));
		vec3 cobble = vec3(.97, .99, 1.02) * stone.b + vec3(.055,.048,.039);
		cobble *= mix(vec3(1.), vec3(1.14,.73,.53), smoothstep(.65,.94,stone.a));
		vec3 silt = mix(vec3(.32,.245,.185), vec3(.62,.51,.375), .62 * brush.g + .38 * soil.r);
		vec3 dark = mix(vec3(.83,.80,.75), vec3(.87,.69,.51), smoothstep(.25,.51,fine.b));
		dark *= .095 + .70 * fine.b;
		float patches = smoothstep(.34,.64, brush.r + .30 * (soil.g - .5));
		float cover = mix(.15 + .68 * patches, .62 + .38 * bar, aragvi);
		vec3 deposit = mix(silt, mix(dark, cobble, aragvi), cover);
		float dry_bank = smoothstep(51.01,51.57,world.y + .28 * (soil.r - .5) + .07 * grit);
		base = mix(base, deposit * mix(.67,1.,dry_bank), bank);
		vec3 relief = (VIEW_MATRIX * vec4(stone.r - .5, 0., stone.g - .5, 0.)).xyz;
		NORMAL = normalize(NORMAL + relief * bank * cover * mix(.88,1.04,aragvi));
	}
	float road = texture(trail,(p+vec2(256.,128.))/vec2(1536.,640.)).r;
	float wear = smoothstep(0.47,0.73,road + (brush.r-0.5)*0.38 + grit*0.11);
	vec3 sand = mix(vec3(0.395,0.288,0.185), vec3(0.68,0.552,0.391), 0.55 * soil.b + 0.45 * brush.g);
	// Foot-worn earth around the church joins the summit trail.
	vec2 court = abs(p - vec2(1069.0,380.0)) - vec2(8.0,7.0);
	float rim = length(max(court, vec2(0.0))) + (brush.r - .5) * 2.8 + .5 * grit;
	float apron = 1.0 - smoothstep(6.0, 8.0, rim);
	base = mix(base, sand, wear);
	base = mix(base, mix(sand, vec3(.45,.405,.342),.54), apron);
	base *= .68 + .32 * smoothstep(1.0, 4.0, rim);
	base *= 0.66 + 0.32 * fields.g + 0.22 * soil.r + 0.31 * grit;
	// Erode the edges of the existing courtyard atlas into the meadow.
	vec2 yard = (vec2(3.7662,-5.8704) - p)/vec2(177.,168.);
	float perimeter = max(abs(yard.x),abs(yard.y));
	float inside = 1. - smoothstep(.37,.495,perimeter + (brush.r-.5)*.061);
	vec3 tile = texture(courtyard, yard+.5).rgb * (.54+.23*soil.r+.22*grit);
	// Foot traffic between the western gate and the porch.
	vec2 direction = vec2(34.,15.6);
	float progress = clamp(dot(p-vec2(-55.,-5.),direction)/dot(direction,direction),0.,1.);
	float approach = distance(p,vec2(-55.,-5.) + direction*progress);
	float footway = 1.-smoothstep(1.1,3.4,approach + (brush.r-.5)*1.5 + grit*.45);
	vec3 dust = sand * (.77+.26*soil.g+.28*grit);
	tile = mix(tile,OUTPUT_IS_SRGB ? dust : pow(dust,vec3(2.2)),footway*.75);
	tile *= .9+.19*brush.g;
	NORMAL = normalize(NORMAL + vec3(soil.gb - .5,0.) * .21);
	float shade = texture(contacts,(p+vec2(512.))/vec2(2048.,1280.)).r;
	base *= mix(1.,.65,smoothstep(240.,910.,length(VERTEX)));
	ALBEDO = mix(OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2)),tile,inside);
	ALBEDO *= 1.0 - .53*shade;
	ROUGHNESS = 0.95;
}
