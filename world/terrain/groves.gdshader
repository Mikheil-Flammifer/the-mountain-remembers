shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float tone;
void vertex(){
	float range = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	VERTEX *= smoothstep(105.,155.,range);
	tone = fract(float(INSTANCE_ID)*0.618);
}
void fragment(){
	vec2 p = UV*2.-1.;
	vec4 sprigs = texture(grain,UV*.52 + tone);
	float radius = length(p*vec2(1.07,1.0));
	if (radius > 0.71+sprigs.r*.41 + sprigs.g*.09) {discard;}
	vec3 color = mix(vec3(.093,.136,.072),vec3(.345,.372,.214),.38*(1.-p.y)+.24*tone);
	color *= (.69+.57*sprigs.r) * COLOR.rgb * vec3(1.42,1.32,1.92);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
