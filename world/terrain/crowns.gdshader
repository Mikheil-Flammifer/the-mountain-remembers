shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 position;
varying float canopy;
void vertex(){
	// The original mesh carries warm brown bark and green crowns.
	canopy = smoothstep(0.60,0.86,COLOR.g/max(COLOR.r,0.01));

	float offset = sin(dot(VERTEX,vec3(16.5,13.8,7.1)));
	VERTEX += NORMAL * (0.12+offset*0.42) * canopy;
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x += sin(TIME*1.45+position.z+position.y*0.7)*0.042*canopy;
}
void fragment(){
	// Choose the dominant projection per face so vertical clumps keep detail.
	vec3 face = abs(cross(dFdx(position),dFdy(position)));
	vec2 p = face.y>max(face.x,face.z) ? position.xz : (face.x>face.z ? position.zy : position.xy);
	vec4 cluster = texture(grain,p/4.9);
	vec4 leaf = texture(grain,p/1.8);
	float d = length(VERTEX);
	float silhouette = 1.-abs(dot(VIEW,NORMAL));
	float cut = cluster.r*.48+cluster.g*.29+leaf.b*.23;
	float fade = 1.-smoothstep(63.,180.,d);
	if (canopy > 0.5 && cut < (0.392+silhouette*0.142)*fade + 0.65*(1.0-smoothstep(1.5,4.8,d))) { discard; }
	vec3 bark = vec3(.226,.161,.11)*(.62+cluster.g*.75);
	float light = clamp(1.1*COLOR.g+0.42*cut,0.,1.);
	vec3 foliage = mix(vec3(.055,.096,.047),vec3(.362,.389,.185),light);
	foliage *= (.41 + .78*cluster.r+.48*leaf.b) * (0.86 + 0.25*leaf.a);
	vec3 color = mix(bark,foliage,canopy);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	NORMAL = normalize((FRONT_FACING?NORMAL:-NORMAL)+vec3(leaf.gb-.5,.0)*.56);
}
