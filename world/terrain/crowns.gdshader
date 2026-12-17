shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 position;
void vertex(){
	// UV.x marks woody stems, foliage and flowers respectively.
	float sway = clamp(UV.x,0.,1.);
	float offset = sin(dot(VERTEX,vec3(16.5,13.8,7.1)));
	VERTEX += NORMAL * offset * min(VERTEX.y*.035,.19) * sway;
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x += sin(TIME*1.45+position.z+position.y*0.7)*0.042*sway;
}
void fragment(){
	vec3 face = abs(cross(dFdx(position),dFdy(position)));
	vec2 p = face.y>max(face.x,face.z) ? position.xz : (face.x>face.z ? position.zy : position.xy);
	vec4 cluster = texture(grain,p/4.9);
	vec4 leaf = texture(grain,p/1.8);
	float d = length(VERTEX);
	float silhouette = 1.-abs(dot(VIEW,NORMAL));
	float cut = cluster.r*.48+cluster.g*.29+leaf.b*.23;
	float fade = 1.-smoothstep(63.,180.,d);
	if (UV.x > 0.5 && UV.x < 1.5 && cut < (0.392+silhouette*0.142)*fade + 0.65*(1.0-smoothstep(1.5,4.8,d))) { discard; }
	vec3 color = COLOR.rgb;
	if (UV.x < 0.5) {
		color *= .53+cluster.g*.63;
	} else if (UV.x < 1.5) {
		color *= (.39+.78*cluster.r+.46*leaf.b)*(.86+.25*leaf.a);
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	NORMAL = normalize((FRONT_FACING?NORMAL:-NORMAL)+vec3(leaf.gb-.5,.0)*.56);
}
