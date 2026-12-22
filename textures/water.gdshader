shader_type spatial;
render_mode cull_disabled;
varying vec2 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 p=world;
	float a=sin(dot(p,vec2(0.6,4.2))+TIME*2.0);
	float b=sin(dot(p,vec2(4.5,2.1))-TIME*1.6+a*1.9);
	float c=sin(p.x*1.45+p.y*0.87-TIME*1.7);
	float glint=smoothstep(0.87,1.0,(a+b+c)*0.33);
	ALBEDO=mix(vec3(0.018,0.29,0.41),vec3(0.14,0.73,0.72),0.42+0.12*c+0.14*b);
	ALBEDO+=vec3(glint*0.63);
	ROUGHNESS=0.23;
	SPECULAR=0.78;
}
