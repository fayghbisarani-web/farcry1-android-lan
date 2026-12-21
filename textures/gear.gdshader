shader_type spatial;
uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	vec2 p=local.xy+local.z*vec2(0.61,0.43);
	float field=texture(fabric,p*0.68).g;
	float grain=texture(fabric,p*3.1).g;
	float camo=0.76+0.21*smoothstep(0.22,0.25,field)+0.23*smoothstep(0.45,0.49,field)+grain*0.24;
	float painted=step(0.77,max(COLOR.r,max(COLOR.g,COLOR.b)));
	ALBEDO=COLOR.rgb*mix(camo,0.92,painted);
	ROUGHNESS=mix(0.82,0.28,painted);
	METALLIC=painted*0.27;
}
