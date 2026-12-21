shader_type spatial;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int region = 0;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=world.xz;
	vec3 earth=texture(dirt,p*0.26).rgb;
	vec3 leaves=texture(grass,p*0.38).rgb;
	float grain=texture(dirt,p*0.068).g;
	float broad=texture(grass,p*0.025).g;
	float edge=0.25*sin(p.y*0.75)+1.4*(grain-0.4)+0.75*(leaves.g-0.35);
	float line=min(abs(p.x)-2.5+edge,max(abs(p.y+11.0)-2.45+edge,abs(p.x)-28.0));
	if(region!=0){
		float diagonal=min(abs(p.x-p.y),abs(p.x+p.y))*0.7071;
		float road=min(diagonal-1.75, min(abs(p.x)-2.15,abs(p.y)-1.9));
		line=road+edge;
	}
	float lane=1.0-smoothstep(-0.25,0.22,line);
	float shore=smoothstep(25.0,28.5,p.x+edge*2.7);
	if(region==1){shore=0.0;}
	if(region==2){shore=smoothstep(15.,26.,p.y+edge*6.0);}
	float rut=1.0-smoothstep(0.10,0.37,abs(abs(p.x+sin(p.y*0.47)*0.084)-1.05)+grain*0.13);
	float puddle=smoothstep(0.52,0.6,grain*0.51+broad*0.46+rut*0.18)*lane;
	vec3 soil=earth*vec3(0.93,1.1,1.27)*(0.95-rut*0.28);
	soil=mix(soil,vec3(0.22,0.32,0.41)+earth*0.23,puddle);
	vec3 meadow=leaves*vec3(0.76,0.88,0.67)*(0.60+broad*0.69);
	if(region==1){
		meadow*=vec3(0.65,0.78,0.78);
		soil*=vec3(0.72,0.79,0.72);
	}
	ALBEDO=mix(mix(meadow,soil,lane),earth*vec3(1.14,1.52,1.88),shore);
	ROUGHNESS=mix(0.94,0.14,puddle);
	SPECULAR=0.16+puddle*0.68;
}
