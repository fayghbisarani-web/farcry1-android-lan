shader_type spatial;
uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D portraits : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	vec2 p=local.xy+local.z*vec2(0.61,0.43);
	float grain=texture(fabric,p*3.1).g;
	float variation=0.87+0.26*grain+0.045*sin(p.x*175.+p.y*282.);
	vec3 tex=texture(portraits,UV).rgb;
	float luma=dot(tex,vec3(.26,.60,.14));
	vec3 dyed=mix(COLOR.rgb*clamp(luma*2.3,0.2,1.85),tex,COLOR.a);
	float mapped=step(0.0001,UV.x);
	vec3 base=mix(COLOR.rgb*variation,dyed,mapped);
	ALBEDO=base;
	EMISSION=base*(0.08+mapped*0.26);
	ROUGHNESS=mix(.77,.49,smoothstep(0.36,0.84,base.r));
	METALLIC=.12*smoothstep(0.24,.59,base.r);
}
