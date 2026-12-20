shader_type sky;
#include "res://world/lighting/jvari_horizon.gdshaderinc"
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
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		sky_color = pow(sky_color, vec3(2.2));
	#endif
	// Match the painted lower slopes to the atmospheric depth of the mesh.
	vec3 hills = jvari_horizon(sky_color, EYEDIR, uv.y);
	float haze = smoothstep(130.0,240.0,POSITION.y) * (1.0 - smoothstep(0.02,0.19,height));
	vec3 mist = vec3(.487,.537,.584);
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		mist = pow(mist, vec3(2.2));
	#endif
	COLOR = mix(hills, mist, .83 * haze);
}
