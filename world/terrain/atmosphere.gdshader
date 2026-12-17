shader_type sky;
uniform sampler2D horizon : source_color, filter_linear, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void sky(){
	vec2 uv = SKY_COORDS;
	vec2 p = EYEDIR.xz / max(EYEDIR.y+0.09,0.07);
	vec4 clouds = texture(grain,p*vec2(.045,.077));
	vec4 veil = texture(grain,p*.21);
	float cover = smoothstep(.47,.77,clouds.r*.78+veil.r*.22);
	float height = max(EYEDIR.y,0.);
	vec3 sky_color = mix(vec3(.95,.832,.654),vec3(.238,.471,.633),1.-exp(-height*3.9));
	sky_color = mix(sky_color,vec3(.96,.912,.795),cover*smoothstep(.025,.31,height)*.86);
	float sun = max(0.,dot(EYEDIR,normalize(vec3(-.43,.56,.71))));
	sky_color += vec3(.29,.195,.105)*pow(sun,12.);
	vec4 ridge = texture(grain,uv*vec2(15.,8.));
	uv.y += (ridge.r-.5)*.0055;
	vec3 source = texture(horizon,uv).rgb;
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
    source = pow(source, vec3(0.4545));
    #endif
	float peak = 1.-smoothstep(.61,.87,source.r);
	vec3 hills = mix(vec3(.427,.484,.453),vec3(.76,.744,.635),clamp((source.r-.31)*2.7,0.,1.));
	hills += (ridge.r-.5)*.043;
	vec3 color = mix(sky_color,hills,peak*(1.-smoothstep(.28,.56,height)));
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    COLOR = color;
    #else
    COLOR = pow(color,vec3(2.2));
    #endif
}
